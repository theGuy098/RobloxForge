--!strict
-- Minimap : carte circulaire en haut à droite montrant les alentours du joueur.
-- Un clic ouvre la carte du monde : zoom (molette ou pincement), déplacement au glisser, et
-- téléportation par clic droit sur une ville ou un relais (administrateur seulement, vérifié aussi
-- par le serveur ; les autres joueurs ne voient ni menu ni indice).
--
-- La carte est peinte par MapRender avec les mêmes fonctions de relief que le terrain du serveur :
--   * une image du continent entier (1024 x 1024, tracée en tâche de fond, aperçu d'abord) ;
--   * des images de détail plus fines autour du joueur (minimap) ou de la vue (carte agrandie).
-- Si l'API d'image modifiable n'est pas disponible, un repli en cadres de couleur est utilisé.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ContinentData = require(Shared.data.ContinentData)
local MapLayout = require(Shared.data.MapLayout)
local NpcData = require(Shared.data.NpcData)
local MapAdmin = require(Shared.logic.MapAdmin)
local MapMath = require(Shared.logic.MapMath)
local Relief = require(Shared.logic.Relief)
local RemoteClient = require(script.Parent.Parent.controllers.RemoteClient)
local MapRender = require(script.Parent.MapRender)
local Morph = require(script.Parent.Morph)
local PageManager = require(script.Parent.PageManager)
local Theme = require(script.Parent.Theme)

local Minimap = {}

-- Textes de la carte (gardés ici : la table Strings n'est pas modifiée par cette fonctionnalité).
local TEXT = {
	title = "Carte du Valdrenne",
	cartouche = "Valdrenne",
	north = "N",
	hintAll = "Molette : zoom · glisser : déplacer",
	hintAdmin = "Molette : zoom · glisser : déplacer · clic droit sur un lieu : téléporter",
	confirm = "Se téléporter à %s ?",
	yes = "Oui",
	no = "Non",
	noPlace = "Aucun lieu ici.",
	teleporting = "Téléportation : %s",
	arrived = "Arrivée : %s",
	refused = "Téléportation refusée.",
	drawing = "Tracé de la carte… %d %%",
}

local MAP = "map" -- nom de la carte pour PageManager
local FULL_SPAN = 132000.0 -- étendue du monde couverte par la carte (2 x 66 km)
local HALF_SPAN = FULL_SPAN / 2
local MINI_SPAN = 4400.0 -- étendue du monde visible dans la minimap
local MINI_REFRESH = 0.2
local CLIP_PX = 210 -- côté de la fenêtre circulaire de la minimap
local MIN_ZOOM, MAX_ZOOM = 1, 8

local WORLD_IMAGE = 1024 -- image du continent entier
local COARSE_IMAGE = 256 -- aperçu rapide avant le tracé fin
local FALLBACK_IMAGE = 160 -- repli en cadres
local MINI_DETAIL_IMAGE = 320 -- détail autour du joueur
local MINI_DETAIL_SPAN = 6000.0
local MINI_DETAIL_DRIFT = 700.0 -- écart au centre du détail qui déclenche un nouveau tracé
local BIG_DETAIL_IMAGE = 512 -- détail de la carte agrandie
local DETAIL_MIN_ZOOM = 2.5
local LABEL_HEIGHT = 22

local prettify = MapMath.prettify

local function placeName(id: string): string
	return NpcData.placeNames[id] or prettify(id)
end

-- Monde -> coordonnées relatives (0..1) du conteneur de carte (nord = -Z en haut).
local function toScale(x: number, z: number): (number, number)
	return (HALF_SPAN + x) / FULL_SPAN, (HALF_SPAN + z) / FULL_SPAN
end

local function textWidth(text: string, size: number, font: Enum.Font): number
	local ok, bounds = pcall(function()
		return TextService:GetTextSize(text, size, font, Vector2.new(1000, 100))
	end)
	if ok then
		return bounds.X
	end
	return #text * size * 0.55
end

-- Icône d'un lieu : capitale (losange doré), ville (rond), relais (carré). Taille fixe en pixels.
local function newIcon(parent: Instance, city: any, k: number, zindex: number): number
	local kind: string = city.kind
	local px = (if kind == "capitale" then 18 elseif kind == "ville" then 13 else 9) * k
	local holder = Instance.new("Frame")
	holder.Name = "Icon_" .. city.id
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(toScale(city.x, city.z))
	holder.Size = UDim2.fromOffset(px, px)
	holder.ZIndex = zindex
	holder.Parent = parent

	local body = Instance.new("Frame")
	body.AnchorPoint = Vector2.new(0.5, 0.5)
	body.Position = UDim2.fromScale(0.5, 0.5)
	body.Size = UDim2.fromScale(
		if kind == "capitale" then 0.78 else 1,
		if kind == "capitale" then 0.78 else 1
	)
	body.BackgroundColor3 = if kind == "relais"
		then Theme.map.ink
		else if kind == "capitale" then Theme.map.capital else Theme.map.place
	body.BorderSizePixel = 0
	body.ZIndex = zindex
	body.Rotation = if kind == "capitale" then 45 else 0
	body.Parent = holder
	if kind == "ville" then
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = body
	end
	local stroke = Instance.new("UIStroke")
	stroke.Color = Theme.map.ink
	stroke.Thickness = if kind == "relais" then 1 else 2
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = body
	if kind ~= "relais" then
		local dot = Instance.new("Frame")
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.Position = UDim2.fromScale(0.5, 0.5)
		dot.Size = UDim2.fromScale(0.36, 0.36)
		dot.BackgroundColor3 = Theme.map.ink
		dot.BorderSizePixel = 0
		dot.ZIndex = zindex
		dot.Parent = body
		local dotCorner = Instance.new("UICorner")
		dotCorner.CornerRadius = UDim.new(0.5, 0)
		dotCorner.Parent = dot
	end
	return px
end

-- Couche de détail : une image fine, retracée à la demande, posée dans un conteneur à échelle relative
-- (elle suit donc le zoom du conteneur). Double tampon : l'ancienne image reste jusqu'à la fin du tracé.
type DetailLayer = {
	request: (cx: number, cz: number, span: number) -> boolean,
	busy: () -> boolean,
	window: () -> { number }?,
	setVisible: (visible: boolean) -> (),
	destroy: () -> (),
}

local function newDetailLayer(
	parent: Instance,
	relief: any,
	imageSize: number,
	zindex: number,
	budget: number
): DetailLayer
	local label = Instance.new("ImageLabel")
	label.Name = "Detail"
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.Visible = false
	label.ZIndex = zindex
	label.Parent = parent

	local image: any? = nil
	local handle: MapRender.Handle? = nil
	local current: { number }? = nil
	local wanted = true
	local destroyed = false
	-- Sans EditableImage : le détail est construit en cadres (voir MapRender.buildFrames).
	local frameMode = not MapRender.supportsImages()
	local frameLayer: Frame? = nil
	local building = false
	local frameSize = if frameMode then math.floor(imageSize * 0.4) else imageSize

	local layer = {} :: DetailLayer

	function layer.busy(): boolean
		return building or (handle ~= nil and not handle.isDone())
	end

	function layer.window(): { number }?
		if current == nil then
			return nil
		end
		return current
	end

	function layer.setVisible(visible: boolean)
		wanted = visible
		label.Visible = visible and current ~= nil
		if frameLayer ~= nil then
			frameLayer.Visible = visible
		end
	end

	function layer.request(cx: number, cz: number, span: number): boolean
		if destroyed then
			return false
		end
		if handle ~= nil then
			handle.cancel()
			handle = nil
		end
		local fresh = if frameMode then nil else MapRender.createSurface(imageSize)
		if fresh == nil and not frameMode then
			return false
		end
		handle = MapRender.run(relief, ContinentData, MapLayout, {
			size = frameSize,
			cx = cx,
			cz = cz,
			span = span,
			world = false,
			lineScale = 1.3,
			decor = true,
			budget = budget,
		}, {
			finish = function(pixels: buffer, size: number)
				if frameMode then
					building = true
					task.spawn(function()
						local holder = Instance.new("Frame")
						holder.Name = "DetailFrames"
						holder.BackgroundTransparency = 1
						holder.BorderSizePixel = 0
						holder.Visible = false
						holder.ZIndex = zindex
						holder.AnchorPoint = Vector2.new(0, 0)
						holder.Position = UDim2.fromScale(toScale(cx - span / 2, cz - span / 2))
						holder.Size = UDim2.fromScale(span / FULL_SPAN, span / FULL_SPAN)
						holder.Parent = parent
						local frames = MapRender.buildFrames(holder, pixels, size, function()
							return not destroyed
						end)
						if frames == nil or destroyed then
							building = false
							holder:Destroy()
							return
						end
						frames.Visible = true
						holder.Visible = wanted
						if frameLayer ~= nil then
							frameLayer:Destroy()
						end
						frameLayer = holder
						current = { cx, cz, span }
						building = false
					end)
					return
				end
				if destroyed then
					MapRender.destroy(fresh)
					return
				end
				if not MapRender.write(fresh, 0, size, size, pixels) then
					MapRender.destroy(fresh)
					return
				end
				local content = MapRender.content(fresh)
				if content == nil then
					MapRender.destroy(fresh)
					return
				end
				label.ImageContent = content
				label.AnchorPoint = Vector2.new(0, 0)
				label.Position = UDim2.fromScale(toScale(cx - span / 2, cz - span / 2))
				label.Size = UDim2.fromScale(span / FULL_SPAN, span / FULL_SPAN)
				label.Visible = wanted
				MapRender.destroy(image)
				image = fresh
				current = { cx, cz, span }
			end,
		})
		return true
	end

	function layer.destroy()
		destroyed = true
		if handle ~= nil then
			handle.cancel()
		end
		MapRender.destroy(image)
		image = nil
		if frameLayer ~= nil then
			frameLayer:Destroy()
			frameLayer = nil
		end
		label:Destroy()
	end

	return layer
end

-- Ouvre la grande carte (menu en rond, bouton de la mini-carte) ; branchée par start().
Minimap.open = function() end

function Minimap.start()
	local player = Players.LocalPlayer
	local isAdmin = MapAdmin.isAdmin(player.Name, player.UserId)
	local relief = Relief.new(ContinentData, MapLayout)
	local alive = true

	local gui = Instance.new("ScreenGui")
	gui.Name = "Minimap"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = player:WaitForChild("PlayerGui")

	-- Connexions vers des services globaux : toujours rangées, toujours déconnectées.
	local lifeConnections: { RBXScriptConnection } = {}
	local openConnections: { RBXScriptConnection } = {}
	local function disconnectAll(list: { RBXScriptConnection })
		for _, connection in list do
			connection:Disconnect()
		end
		table.clear(list)
	end

	local function characterRoot(): BasePart?
		local character = player.Character
		if character == nil then
			return nil
		end
		return character:FindFirstChild("HumanoidRootPart") :: BasePart?
	end

	-- Image du continent : EditableImage si possible, sinon cadres de couleur.
	local worldImage: any? = MapRender.createSurface(WORLD_IMAGE)
	local worldContent: Content? = nil
	if worldImage ~= nil then
		worldContent = MapRender.content(worldImage)
		if worldContent == nil then
			MapRender.destroy(worldImage)
			worldImage = nil
		end
	end
	local supported = worldImage ~= nil
	local fallbackTargets: { Instance } = {}

	-- Fond de carte posé dans un conteneur à échelle relative.
	local function attachWorld(container: Instance)
		if supported and worldContent ~= nil then
			local layer = Instance.new("ImageLabel")
			layer.Name = "WorldImage"
			layer.BackgroundColor3 = Theme.map.paper
			layer.BorderSizePixel = 0
			layer.Size = UDim2.fromScale(1, 1)
			layer.ImageContent = worldContent
			layer.ZIndex = 1
			layer.Parent = container
		else
			table.insert(fallbackTargets, container)
			local plain = Instance.new("Frame")
			plain.Name = "WorldPlain"
			plain.BackgroundColor3 = Theme.map.paper
			plain.BorderSizePixel = 0
			plain.Size = UDim2.fromScale(1, 1)
			plain.ZIndex = 1
			plain.Parent = container
		end
	end

	-- Conteneur de carte : suit le zoom (taille) et le déplacement (position) de son parent.
	local function newWorldContainer(parent: Instance): Frame
		local container = Instance.new("Frame")
		container.Name = "World"
		container.BackgroundTransparency = 1
		container.AnchorPoint = Vector2.new(0.5, 0.5)
		container.Position = UDim2.fromScale(0.5, 0.5)
		container.Parent = parent
		attachWorld(container)
		return container
	end

	-- Cadre circulaire en haut à droite.
	local holder = Instance.new("Frame")
	holder.Name = "Mini"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(1, 0)
	holder.Position = UDim2.new(1, -14, 0, 14)
	holder.Size = UDim2.fromOffset(230, 268)
	holder.Parent = gui

	local ring = Theme.parchment(holder, UDim2.new(1, 0, 1, -38))
	ring.Position = UDim2.fromOffset(0, 0)
	local ringCorner = Instance.new("UICorner")
	ringCorner.CornerRadius = UDim.new(0, 110)
	ringCorner.Parent = ring

	local clip = Instance.new("Frame")
	clip.BackgroundTransparency = 1
	clip.Position = UDim2.fromOffset(10, 10)
	clip.Size = UDim2.new(1, -20, 1, -20)
	clip.ClipsDescendants = true
	clip.Parent = ring
	local clipCorner = Instance.new("UICorner")
	clipCorner.CornerRadius = UDim.new(0, 100)
	clipCorner.Parent = clip

	-- Carte du monde en miniature : le conteneur entier suit le joueur.
	local miniPxPerStud = CLIP_PX / MINI_SPAN
	local miniWorld = newWorldContainer(clip)
	miniWorld.Size = UDim2.fromOffset(FULL_SPAN * miniPxPerStud, FULL_SPAN * miniPxPerStud)
	for _, city in ContinentData.cities do
		newIcon(miniWorld, city, 0.8, 5)
	end
	local miniDetail: DetailLayer? = nil
	do
		local layer = newDetailLayer(miniWorld, relief, MINI_DETAIL_IMAGE, 2, 0.004)
		layer.setVisible(true)
		miniDetail = layer
	end

	local north = Instance.new("TextLabel")
	north.BackgroundTransparency = 1
	north.Text = TEXT.north
	north.Font = Theme.fonts.title
	north.TextSize = 16
	north.TextColor3 = Theme.map.place
	north.TextStrokeColor3 = Theme.night.panel
	north.TextStrokeTransparency = 0.2
	north.AnchorPoint = Vector2.new(0.5, 0)
	north.Position = UDim2.new(0.5, 0, 0, 4)
	north.Size = UDim2.fromOffset(20, 20)
	north.ZIndex = 5
	north.Parent = ring

	local arrow = Instance.new("TextLabel")
	arrow.BackgroundTransparency = 1
	arrow.Text = "▲"
	arrow.Font = Theme.fonts.body
	arrow.TextSize = 22
	arrow.TextColor3 = Theme.map.capital
	arrow.TextStrokeColor3 = Theme.night.panel
	arrow.TextStrokeTransparency = 0.15
	arrow.AnchorPoint = Vector2.new(0.5, 0.5)
	arrow.Position = UDim2.fromScale(0.5, 0.5)
	arrow.Size = UDim2.fromOffset(26, 26)
	arrow.ZIndex = 5
	arrow.Parent = ring

	local zoneLabel = Instance.new("TextLabel")
	zoneLabel.BackgroundTransparency = 1
	zoneLabel.Text = ""
	zoneLabel.Font = Theme.fonts.title
	zoneLabel.TextSize = 18
	zoneLabel.TextColor3 = Theme.map.place
	zoneLabel.TextStrokeColor3 = Theme.night.panel
	zoneLabel.TextStrokeTransparency = 0.25
	zoneLabel.AnchorPoint = Vector2.new(0.5, 0)
	zoneLabel.Position = UDim2.new(0.5, 0, 1, 4)
	zoneLabel.Size = UDim2.fromOffset(230, 24)
	zoneLabel.ZIndex = 5
	zoneLabel.Parent = holder

	local openButton = Instance.new("TextButton")
	openButton.Text = ""
	openButton.BackgroundTransparency = 1
	openButton.Size = UDim2.fromScale(1, 1)
	openButton.ZIndex = 6
	openButton.Parent = ring

	-- Message passager (téléportation, erreurs) : visible même carte fermée.
	local toast = Theme.parchment(gui, UDim2.fromOffset(0, 34))
	toast.AutomaticSize = Enum.AutomaticSize.X
	toast.AnchorPoint = Vector2.new(0.5, 0)
	toast.Position = UDim2.new(0.5, 0, 0, 16)
	toast.Visible = false
	toast.ZIndex = 60
	Theme.padding(toast, 6)
	local toastText = Instance.new("TextLabel")
	toastText.BackgroundTransparency = 1
	toastText.Font = Theme.fonts.body
	toastText.TextSize = 18
	toastText.TextColor3 = Theme.colors.text
	toastText.AutomaticSize = Enum.AutomaticSize.X
	toastText.Size = UDim2.fromOffset(0, 22)
	toastText.ZIndex = 61
	toastText.Parent = toast
	local toastToken = 0
	local function showToast(text: string)
		toastToken += 1
		local token = toastToken
		toastText.Text = text
		toast.Visible = true
		task.delay(3, function()
			if token == toastToken and alive then
				toast.Visible = false
			end
		end)
	end

	-- Carte du monde agrandie.
	local backdrop = Instance.new("Frame")
	backdrop.Name = "Expanded"
	backdrop.BackgroundColor3 = Theme.colors.backdrop
	backdrop.BackgroundTransparency = 0.45
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.Visible = false
	backdrop.Active = true
	backdrop.ZIndex = 20
	backdrop.Parent = gui

	local panel = Theme.parchment(backdrop, UDim2.fromScale(0.82, 0.82))
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Active = true
	panel.ZIndex = 21
	local ratio = Instance.new("UIAspectRatioConstraint")
	ratio.AspectRatio = 1
	ratio.Parent = panel

	local title = Theme.title(panel, TEXT.title)
	title.AnchorPoint = Vector2.new(0.5, 0)
	title.Position = UDim2.new(0.5, 0, 0, 10)
	title.Size = UDim2.fromOffset(300, 30)
	title.TextXAlignment = Enum.TextXAlignment.Center

	local closeButton = Theme.button(panel, "✕", Theme.colors.bad, UDim2.fromOffset(36, 36))
	closeButton.AnchorPoint = Vector2.new(1, 0)
	closeButton.Position = UDim2.new(1, -10, 0, 6)
	closeButton.TextSize = 18
	closeButton.ZIndex = 23

	local mapLabel = Instance.new("Frame")
	mapLabel.BackgroundColor3 = Theme.colors.panelAlt
	mapLabel.BorderSizePixel = 0
	mapLabel.Position = UDim2.fromOffset(16, 48)
	mapLabel.Size = UDim2.new(1, -32, 1, -96)
	mapLabel.ClipsDescendants = true
	mapLabel.Active = true
	mapLabel.ZIndex = 22
	mapLabel.Parent = panel
	Theme.stroke(mapLabel, Theme.colors.stroke, 2)
	local mapRatio = Instance.new("UIAspectRatioConstraint")
	mapRatio.AspectRatio = 1
	mapRatio.Parent = mapLabel

	-- Carte agrandie : le conteneur est redimensionné et déplacé pour zoomer et naviguer ;
	-- ses enfants (en échelle relative) suivent automatiquement.
	local expandedWorld = newWorldContainer(mapLabel)
	local bigDetail: DetailLayer? = nil
	do
		bigDetail = newDetailLayer(expandedWorld, relief, BIG_DETAIL_IMAGE, 2, 0.006)
	end

	-- Noms des régions, en grandes lettres discrètes (visibles tant que la carte n'est pas très zoomée).
	local regionLabels: { TextLabel } = {}
	for _, region in ContinentData.regions do
		local text = Instance.new("TextLabel")
		text.Name = "Region_" .. region.id
		text.BackgroundTransparency = 1
		text.Text = string.upper(prettify(region.id))
		text.Font = Theme.fonts.title
		text.TextSize = 22
		text.TextColor3 = Theme.map.ink
		text.TextTransparency = 0.38
		text.TextStrokeColor3 = Theme.map.place
		text.TextStrokeTransparency = 0.8
		text.AnchorPoint = Vector2.new(0.5, 0.5)
		text.Position = UDim2.fromScale(toScale(region.x, region.z))
		text.Size = UDim2.fromOffset(240, 26)
		text.ZIndex = 4
		text.Parent = expandedWorld
		table.insert(regionLabels, text)
	end

	-- Cartouche et rose des vents (dessinés dans l'image ; le texte vient d'ici).
	local cartouche = MapRender.CARTOUCHE
	local cartoucheText = Instance.new("TextLabel")
	cartoucheText.BackgroundTransparency = 1
	cartoucheText.Text = TEXT.cartouche
	cartoucheText.Font = Theme.fonts.title
	cartoucheText.TextScaled = true
	cartoucheText.TextColor3 = Theme.map.ink
	cartoucheText.Position = UDim2.fromScale(cartouche.x0 + 0.01, cartouche.y0 + 0.012)
	cartoucheText.Size =
		UDim2.fromScale(cartouche.x1 - cartouche.x0 - 0.02, cartouche.y1 - cartouche.y0 - 0.024)
	cartoucheText.ZIndex = 4
	cartoucheText.Parent = expandedWorld
	local roseNorth = Instance.new("TextLabel")
	roseNorth.BackgroundTransparency = 1
	roseNorth.Text = TEXT.north
	roseNorth.Font = Theme.fonts.title
	roseNorth.TextScaled = true
	roseNorth.TextColor3 = Theme.map.ink
	roseNorth.AnchorPoint = Vector2.new(0.5, 1)
	roseNorth.Position =
		UDim2.fromScale(MapRender.ROSE.x, MapRender.ROSE.y - MapRender.ROSE.r - 0.004)
	roseNorth.Size = UDim2.fromScale(0.026, 0.026)
	roseNorth.ZIndex = 4
	roseNorth.Parent = expandedWorld

	-- Villages perchés : petits noms visibles seulement de près.
	local villageLabels: { TextLabel } = {}
	for _, village in MapLayout.villages do
		local text = Instance.new("TextLabel")
		text.BackgroundTransparency = 1
		text.Text = village.name
		text.Font = Theme.fonts.title
		text.TextSize = 14
		text.TextColor3 = Theme.map.ink
		text.TextStrokeColor3 = Theme.map.place
		text.TextStrokeTransparency = 0.35
		text.AnchorPoint = Vector2.new(0.5, 0)
		text.Position = UDim2.fromScale(toScale(village.x, village.z))
		text.Size = UDim2.fromOffset(textWidth(village.name, 14, Theme.fonts.title) + 8, 18)
		text.Visible = false
		text.ZIndex = 8
		text.Parent = expandedWorld
		table.insert(villageLabels, text)
	end

	-- Lieux : icône et libellé. Les zones cliquables sont calculées par MapMath.placeAtPixel.
	type CityEntry = { city: any, label: TextLabel, box: MapMath.LabelBox }
	local entries: { CityEntry } = {}
	for _, city in ContinentData.cities do
		local iconPx = newIcon(expandedWorld, city, 1, 9)
		local name = placeName(city.id)
		local size = if city.kind == "capitale" then 19 elseif city.kind == "ville" then 16 else 14
		local width = textWidth(name, size, Theme.fonts.title) + 10
		local label = Instance.new("TextLabel")
		label.Name = "Label_" .. city.id
		label.BackgroundTransparency = 1
		label.Text = name
		label.Font = Theme.fonts.title
		label.TextSize = size
		label.TextColor3 = Theme.map.ink
		label.TextStrokeColor3 = Theme.map.place
		label.TextStrokeTransparency = 0.3
		label.AnchorPoint = Vector2.new(0.5, 0)
		label.Position = UDim2.new(
			(HALF_SPAN + city.x) / FULL_SPAN,
			0,
			(HALF_SPAN + city.z) / FULL_SPAN,
			iconPx / 2 + 2
		)
		label.Size = UDim2.fromOffset(width, LABEL_HEIGHT)
		label.ZIndex = 10
		label.Parent = expandedWorld
		table.insert(entries, {
			city = city,
			label = label,
			box = { w = width, h = LABEL_HEIGHT, dy = iconPx / 2 + 2 },
		})
	end

	-- Cadre de la carte agrandie : texte d'aide, tracé en cours.
	local hint = Instance.new("TextLabel")
	hint.BackgroundTransparency = 1
	hint.Text = if isAdmin then TEXT.hintAdmin else TEXT.hintAll
	hint.Font = Theme.fonts.body
	hint.TextSize = 15
	hint.TextColor3 = Theme.colors.muted
	hint.AnchorPoint = Vector2.new(0.5, 1)
	hint.Position = UDim2.new(0.5, 0, 1, -8)
	hint.Size = UDim2.fromOffset(640, 20)
	hint.ZIndex = 23
	hint.Parent = panel

	local progress = Instance.new("TextLabel")
	progress.BackgroundTransparency = 1
	progress.Text = ""
	progress.Font = Theme.fonts.body
	progress.TextSize = 15
	progress.TextColor3 = Theme.colors.muted
	progress.AnchorPoint = Vector2.new(0, 0)
	progress.Position = UDim2.fromOffset(16, 14)
	progress.Size = UDim2.fromOffset(200, 20)
	progress.TextXAlignment = Enum.TextXAlignment.Left
	progress.ZIndex = 23
	progress.Parent = panel

	-- Marqueur du joueur sur la carte agrandie.
	local marker = Instance.new("TextLabel")
	marker.BackgroundTransparency = 1
	marker.Text = "▲"
	marker.Font = Theme.fonts.body
	marker.TextSize = 26
	marker.TextColor3 = Theme.map.capital
	marker.TextStrokeColor3 = Theme.night.panel
	marker.TextStrokeTransparency = 0.1
	marker.AnchorPoint = Vector2.new(0.5, 0.5)
	marker.Size = UDim2.fromOffset(30, 30)
	marker.ZIndex = 30
	marker.Parent = expandedWorld

	-- Fenêtre de la vue agrandie : zoom 1 = continent entier.
	local view = { zoom = 1.0, cx = 0.0, cz = 0.0 }
	local function pxPerStud(): number
		return mapLabel.AbsoluteSize.X / FULL_SPAN * view.zoom
	end
	local function mapView(): MapMath.View
		local abs = mapLabel.AbsoluteSize
		return { w = abs.X, h = abs.Y, cx = view.cx, cz = view.cz, s = pxPerStud() }
	end

	-- Libellés des relais seulement de près ; régions seulement de loin.
	local function refreshLabels()
		for _, entry in entries do
			entry.label.Visible = entry.city.kind ~= "relais" or view.zoom >= 2
		end
		for _, text in regionLabels do
			text.Visible = view.zoom < 3
		end
		for _, text in villageLabels do
			text.Visible = view.zoom >= 3
		end
		if bigDetail ~= nil then
			bigDetail.setVisible(view.zoom >= DETAIL_MIN_ZOOM)
		end
	end

	local function refreshView()
		local abs = mapLabel.AbsoluteSize
		if abs.X <= 1 then
			return
		end
		local px = abs.X * view.zoom
		expandedWorld.Size = UDim2.fromOffset(px, px)
		local s = pxPerStud()
		expandedWorld.Position = UDim2.new(0.5, -view.cx * s, 0.5, -view.cz * s)
		refreshLabels()
	end

	-- Fenêtre de confirmation de téléportation (administrateur).
	local dialogBlock = Instance.new("Frame")
	dialogBlock.Name = "TeleportBlock"
	dialogBlock.BackgroundColor3 = Theme.night.panel
	dialogBlock.BackgroundTransparency = 0.55
	dialogBlock.BorderSizePixel = 0
	dialogBlock.Size = UDim2.fromScale(1, 1)
	dialogBlock.Active = true
	dialogBlock.Visible = false
	dialogBlock.ZIndex = 40
	dialogBlock.Parent = panel
	local dialog = Theme.parchment(dialogBlock, UDim2.fromOffset(340, 150))
	dialog.AnchorPoint = Vector2.new(0.5, 0.5)
	dialog.Position = UDim2.fromScale(0.5, 0.5)
	dialog.Active = true
	dialog.ZIndex = 41
	local question = Instance.new("TextLabel")
	question.BackgroundTransparency = 1
	question.Font = Theme.fonts.title
	question.TextSize = 22
	question.TextWrapped = true
	question.TextColor3 = Theme.colors.text
	question.Position = UDim2.fromOffset(14, 14)
	question.Size = UDim2.new(1, -28, 0, 60)
	question.ZIndex = 42
	question.Parent = dialog
	local yesButton = Theme.button(dialog, TEXT.yes, Theme.colors.good, UDim2.fromOffset(130, 40))
	yesButton.AnchorPoint = Vector2.new(0.5, 1)
	yesButton.Position = UDim2.new(0.28, 0, 1, -16)
	yesButton.ZIndex = 42
	local noButton = Theme.button(dialog, TEXT.no, Theme.colors.bad, UDim2.fromOffset(130, 40))
	noButton.AnchorPoint = Vector2.new(0.5, 1)
	noButton.Position = UDim2.new(0.72, 0, 1, -16)
	noButton.ZIndex = 42

	local asked: any? = nil
	local teleporting = false
	local function closeDialog()
		asked = nil
		dialogBlock.Visible = false
	end
	local function askTeleport(city: any)
		if not isAdmin or teleporting then
			return
		end
		asked = city
		question.Text = string.format(TEXT.confirm, placeName(city.id))
		dialogBlock.Visible = true
	end

	local dragging = false
	local dragStart: Vector3? = nil
	local pinchScale: number? = nil
	local openToken = 0

	local function closeMap()
		if not backdrop.Visible then
			return
		end
		openToken += 1
		backdrop.Visible = false
		closeDialog()
		disconnectAll(openConnections)
		dragging = false
		PageManager.release(MAP)
		PageManager.finished(MAP)
	end
	-- Les gestionnaires d'entrée sont connectés à l'ouverture seulement et retirés à la fermeture.
	local connectOpenInputs: () -> ()

	local function showMap(origin: PageManager.Rect?)
		if backdrop.Visible then
			return
		end
		-- Ouverture à zoom 2 centrée sur le joueur ; le centre reste dans les limites de la carte.
		view.zoom = 2
		local root = characterRoot()
		if root ~= nil then
			view.cx = MapMath.clampCenter(root.Position.X, HALF_SPAN, view.zoom)
			view.cz = MapMath.clampCenter(root.Position.Z, HALF_SPAN, view.zoom)
		else
			view.cx, view.cz = 0, 0
		end
		openToken += 1
		backdrop.Visible = true
		-- Tant que la carte est ouverte, la souris est libre et le combat ne lit pas les clics.
		PageManager.capture(MAP, closeMap)
		Morph.grow(
			panel,
			origin,
			GuiService.ReducedMotionEnabled or not PageManager.animationsEnabled,
			function()
				if backdrop.Visible then
					refreshView()
				end
			end
		)
		connectOpenInputs()
	end

	local function openMap()
		if backdrop.Visible or PageManager.page() ~= nil then
			return
		end
		PageManager.request(MAP, showMap)
	end
	Minimap.open = openMap

	yesButton.Activated:Connect(function()
		local city = asked
		closeDialog()
		if city == nil or teleporting or not isAdmin then
			return
		end
		teleporting = true
		local name = placeName(city.id)
		showToast(string.format(TEXT.teleporting, name))
		task.spawn(function()
			local callOk, result = RemoteClient.invoke("MapTeleport", city.id)
			teleporting = false
			if not alive then
				return
			end
			if callOk and result ~= nil and result.ok then
				closeMap()
				showToast(string.format(TEXT.arrived, result.message or name))
			else
				showToast(TEXT.refused)
			end
		end)
	end)
	noButton.Activated:Connect(closeDialog)
	dialogBlock.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			closeDialog()
		end
	end)

	openButton.Activated:Connect(openMap)
	closeButton.Activated:Connect(closeMap)
	backdrop.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			closeMap()
		end
	end)

	local function insideMap(position: Vector3): boolean
		local origin, size = mapLabel.AbsolutePosition, mapLabel.AbsoluteSize
		return position.X >= origin.X
			and position.X <= origin.X + size.X
			and position.Y >= origin.Y
			and position.Y <= origin.Y + size.Y
	end

	-- Zoom en gardant le point sous le pointeur immobile.
	local function zoomAround(newZoom: number, rx: number, ry: number)
		local before = mapView()
		local wx, wz = MapMath.screenToWorld(before, rx, ry)
		view.zoom = newZoom
		local s = pxPerStud()
		view.cx = MapMath.clampCenter(wx - (rx - before.w / 2) / s, HALF_SPAN, view.zoom)
		view.cz = MapMath.clampCenter(wz - (ry - before.h / 2) / s, HALF_SPAN, view.zoom)
		refreshView()
	end

	-- Début de glisser, ou clic droit sur un lieu (administrateur).
	mapLabel.InputBegan:Connect(function(input: InputObject)
		if not backdrop.Visible or dialogBlock.Visible then
			return
		end
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			dragging = true
			dragStart = input.Position
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
			if not isAdmin then
				return
			end
			local rel = Vector2.new(input.Position.X, input.Position.Y) - mapLabel.AbsolutePosition
			local boxes: { [string]: MapMath.LabelBox } = {}
			for _, entry in entries do
				if entry.label.Visible then
					boxes[entry.city.id] = entry.box
				end
			end
			local found =
				MapMath.placeAtPixel(ContinentData.cities :: any, mapView(), rel.X, rel.Y, boxes)
			if found == nil then
				showToast(TEXT.noPlace)
				return
			end
			for _, entry in entries do
				if entry.city.id == found.id then
					askTeleport(entry.city)
					return
				end
			end
		end
	end)

	function connectOpenInputs()
		disconnectAll(openConnections)
		-- Zoom : molette au-dessus de la carte.
		table.insert(
			openConnections,
			UserInputService.InputChanged:Connect(function(input: InputObject)
				if not backdrop.Visible or dialogBlock.Visible then
					return
				end
				if
					input.UserInputType == Enum.UserInputType.MouseWheel
					and insideMap(input.Position)
				then
					local rel = Vector2.new(input.Position.X, input.Position.Y)
						- mapLabel.AbsolutePosition
					zoomAround(
						MapMath.wheelZoom(view.zoom, input.Position.Z, MIN_ZOOM, MAX_ZOOM),
						rel.X,
						rel.Y
					)
				elseif
					dragging
					and dragStart ~= nil
					and (
						input.UserInputType == Enum.UserInputType.MouseMovement
						or input.UserInputType == Enum.UserInputType.Touch
					)
				then
					local abs = mapLabel.AbsoluteSize
					local windowStuds = FULL_SPAN / view.zoom
					local dx = (input.Position.X - dragStart.X) / abs.X * windowStuds
					local dy = (input.Position.Y - dragStart.Y) / abs.Y * windowStuds
					view.cx = MapMath.clampCenter(view.cx - dx, HALF_SPAN, view.zoom)
					view.cz = MapMath.clampCenter(view.cz - dy, HALF_SPAN, view.zoom)
					dragStart = input.Position
					refreshView()
				end
			end)
		)
		-- Fin du glisser : un seul écouteur, au lieu d'un `Changed` par appui.
		table.insert(
			openConnections,
			UserInputService.InputEnded:Connect(function(input: InputObject)
				if
					input.UserInputType == Enum.UserInputType.MouseButton1
					or input.UserInputType == Enum.UserInputType.Touch
				then
					dragging = false
					dragStart = nil
				end
			end)
		)
		-- Zoom tactile : pincement.
		table.insert(
			openConnections,
			UserInputService.TouchPinch:Connect(
				function(
					_touches: { Vector2 },
					scale: number,
					_velocity: number,
					state: Enum.UserInputState
				)
					if not backdrop.Visible or dialogBlock.Visible then
						return
					end
					if state == Enum.UserInputState.Begin then
						pinchScale = scale
						dragging = false
					elseif state == Enum.UserInputState.Change and pinchScale ~= nil then
						local abs = mapLabel.AbsoluteSize
						zoomAround(
							MapMath.pinchZoom(view.zoom, pinchScale, scale, MIN_ZOOM, MAX_ZOOM),
							abs.X / 2,
							abs.Y / 2
						)
						pinchScale = scale
					elseif state == Enum.UserInputState.End then
						pinchScale = nil
					end
				end
			)
		)
		-- Détail fin de la carte agrandie : retracé quand la vue sort de la fenêtre déjà dessinée.
		local detail = bigDetail
		if detail ~= nil then
			local token = openToken
			task.spawn(function()
				while alive and backdrop.Visible and token == openToken do
					if view.zoom >= DETAIL_MIN_ZOOM and not detail.busy() then
						local visible = FULL_SPAN / view.zoom
						local window = detail.window()
						local covered = false
						if window ~= nil then
							covered = math.abs(view.cx - window[1]) + visible / 2 <= window[3] / 2
								and math.abs(view.cz - window[2]) + visible / 2 <= window[3] / 2
								and window[3] <= visible * 3.5
						end
						if not covered then
							detail.request(view.cx, view.cz, visible * 1.7)
						end
					end
					task.wait(0.4)
				end
			end)
		end
	end

	-- Flèche du joueur et suivi : la minimap glisse sous la fenêtre circulaire.
	local lastDetailCheck = 0
	table.insert(
		lifeConnections,
		RunService.RenderStepped:Connect(function()
			local root = characterRoot()
			if root == nil then
				return
			end
			local px, pz = root.Position.X, root.Position.Z
			local look = root.CFrame.LookVector
			local angle = math.deg(math.atan2(look.X, -look.Z))
			arrow.Rotation = angle
			marker.Rotation = angle
			miniWorld.Position = UDim2.new(0.5, -px * miniPxPerStud, 0.5, -pz * miniPxPerStud)
			if backdrop.Visible then
				marker.Position = UDim2.fromScale(toScale(px, pz))
			end
			local detail = miniDetail
			if detail ~= nil and os.clock() - lastDetailCheck > 1 and not detail.busy() then
				lastDetailCheck = os.clock()
				local window = detail.window()
				if
					window == nil
					or (px - window[1]) ^ 2 + (pz - window[2]) ^ 2 > MINI_DETAIL_DRIFT ^ 2
				then
					detail.request(px, pz, MINI_DETAIL_SPAN)
				end
			end
		end)
	)

	-- Tracé du continent : aperçu rapide, détail autour du joueur, puis image fine.
	local worldHandles: { MapRender.Handle } = {}
	local function waitFor(condition: () -> boolean)
		while alive and not condition() do
			task.wait(0.1)
		end
	end
	local function setProgress(fraction: number)
		if fraction >= 1 then
			progress.Text = ""
		else
			progress.Text = string.format(TEXT.drawing, math.floor(fraction * 100))
		end
	end

	task.spawn(function()
		if not supported then
			table.insert(
				worldHandles,
				MapRender.run(relief, ContinentData, MapLayout, {
					size = FALLBACK_IMAGE,
					cx = 0,
					cz = 0,
					span = FULL_SPAN,
					world = true,
					lineScale = 0.2,
					decor = false,
					budget = 0.006,
				}, {
					finish = function(pixels: buffer, size: number)
						for _, target in fallbackTargets do
							local frames = MapRender.buildFrames(target, pixels, size, function()
								return alive
							end)
							if frames ~= nil then
								frames.ZIndex = 1
								frames.Visible = true
							end
						end
					end,
				})
			)
			return
		end

		local coarseDone = false
		table.insert(
			worldHandles,
			MapRender.run(relief, ContinentData, MapLayout, {
				size = COARSE_IMAGE,
				cx = 0,
				cz = 0,
				span = FULL_SPAN,
				world = true,
				lineScale = 0.3,
				decor = false,
				budget = 0.008,
			}, {
				finish = function(pixels: buffer, size: number)
					MapRender.write(
						worldImage,
						0,
						WORLD_IMAGE,
						WORLD_IMAGE,
						MapRender.upscale(pixels, size, WORLD_IMAGE)
					)
					coarseDone = true
				end,
			})
		)
		waitFor(function()
			return coarseDone
		end)

		-- Détail de la minimap en premier : c'est ce que le joueur voit tout de suite.
		waitFor(function()
			return characterRoot() ~= nil
		end)
		local root = characterRoot()
		local detail = miniDetail
		if root ~= nil and detail ~= nil then
			detail.request(root.Position.X, root.Position.Z, MINI_DETAIL_SPAN)
			waitFor(function()
				return not detail.busy()
			end)
		end

		local fineDone = false
		table.insert(
			worldHandles,
			MapRender.run(relief, ContinentData, MapLayout, {
				size = WORLD_IMAGE,
				cx = 0,
				cz = 0,
				span = FULL_SPAN,
				world = true,
				lineScale = 1,
				decor = true,
				budget = 0.005,
			}, {
				band = function(y0: number, rows: number, data: buffer)
					MapRender.write(worldImage, y0, rows, WORLD_IMAGE, data)
				end,
				progress = setProgress,
				finish = function(pixels: buffer, size: number)
					MapRender.write(worldImage, 0, size, size, pixels)
					fineDone = true
				end,
			})
		)
		waitFor(function()
			return fineDone
		end)
		setProgress(1)
	end)

	-- Étiquette de la zone proche du joueur.
	task.spawn(function()
		while alive and gui.Parent ~= nil do
			local root = characterRoot()
			if root ~= nil then
				local px, pz = root.Position.X, root.Position.Z
				local city, distance = MapMath.nearest(ContinentData.cities :: any, px, pz)
				if city ~= nil and distance < (city :: any).radius * 2 + 400 then
					zoneLabel.Text = placeName(city.id)
				else
					local region = MapMath.nearest(ContinentData.regions :: any, px, pz)
					zoneLabel.Text = if region ~= nil then prettify(region.id) else ""
				end
			end
			task.wait(MINI_REFRESH)
		end
	end)

	-- Nettoyage complet quand l'interface disparaît.
	gui.Destroying:Connect(function()
		alive = false
		disconnectAll(openConnections)
		disconnectAll(lifeConnections)
		for _, handle in worldHandles do
			handle.cancel()
		end
		if miniDetail ~= nil then
			miniDetail.destroy()
		end
		if bigDetail ~= nil then
			bigDetail.destroy()
		end
		MapRender.destroy(worldImage)
	end)
end

return Minimap
