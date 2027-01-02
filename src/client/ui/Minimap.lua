--!strict
-- Minimap : carte circulaire montrant les alentours du joueur (en haut à droite au bureau ; sur téléphone,
-- à gauche, à côté du bouton de menu : emplacement lu dans HudLayout).
-- Un clic ouvre la carte du monde : zoom (molette ou pincement), déplacement au glisser, et
-- téléportation par clic gauche (ou toucher) sur une ville ou un relais, pour tous les joueurs ;
-- le serveur revérifie le lieu et le personnage.
--
-- La carte est peinte par MapRender avec les mêmes fonctions de relief que le terrain du serveur :
--   * une image du continent entier (1024 x 1024, tracée en tâche de fond, aperçu d'abord) ;
--   * des images de détail plus fines autour du joueur (minimap) ou de la vue (carte agrandie).
-- Si l'API d'image modifiable n'est pas disponible, un repli en cadres de couleur est utilisé.
--
-- Deux mondes (voir WorldMode) : avec l'attribut Continent sur Workspace.World, la carte du continent de
-- 132 km ; sans lui, le monde local de 3072 studs, avec ses trois villes (WorldPlaces), dessiné d'après
-- Workspace.Terrain (LocalTerrainSampler, relevé réparti sur plusieurs images et gardé en mémoire).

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
local HudLayout = require(Shared.logic.HudLayout)
local LocalMapGrid = require(Shared.logic.LocalMapGrid)
local MapMath = require(Shared.logic.MapMath)
local Relief = require(Shared.logic.Relief)
local ServerConfig = require(Shared.data.ServerConfig)
local Strings = require(Shared.data.Strings)
local WorldPlaces = require(Shared.logic.WorldPlaces)
local RemoteClient = require(script.Parent.Parent.controllers.RemoteClient)
local HudCurtain = require(script.Parent.HudCurtain)
local LocalTerrainSampler = require(script.Parent.LocalTerrainSampler)
local MapRender = require(script.Parent.MapRender)
local QuestMarker = require(script.Parent.QuestMarker)
local Morph = require(script.Parent.Morph)
local PageManager = require(script.Parent.PageManager)
local Texte = require(script.Parent.Texte)
local Theme = require(script.Parent.Theme)
local TouchMode = require(script.Parent.TouchMode)
local WorldMode = require(script.Parent.WorldMode)

local Minimap = {}

local MAP = "map" -- nom de la carte pour PageManager
-- Déplacement maximal (pixels) d'un appui qui compte encore comme un clic.
local CLICK_SLOP = 6
-- Étendue du monde couverte par la carte : fixée au démarrage d'après le monde chargé (continent : 2 x 66 km ;
-- monde local : 3072 studs). Les fonctions du fichier la lisent à l'appel.
local fullSpan = 132000.0
local halfSpan = fullSpan / 2
local MINI_SPAN = 4400.0 -- étendue du monde visible dans la minimap (continent)
local LOCAL_MINI_SPAN = 640.0 -- idem dans le monde local : trois villes de 130 à 150 studs de rayon
local LOCAL_MAX_ZOOM = 4 -- le relevé du terrain (16 studs par case) ne gagne rien au-delà
local LOCAL_IMAGE = 768 -- image du monde local : 4 studs par pixel (la grille du relevé en a 32 par case)
-- Colonne de droite de la grande carte au tactile : titre, zoom, fermeture (px).
local TOUCH_COLUMN = 176
local MINI_REFRESH = 0.2
local CLIP_PX = 210 -- côté de la fenêtre circulaire de la minimap
local QUEST_RADIUS = CLIP_PX / 2 - 14 -- le repère de quête reste entier dans la fenêtre ronde
-- Largeur du cadre de la minimap avant réduction (px) : la réduction tactile l'amène à HudLayout (115 px).
local ZOOM_REFERENCE = 230
local DIALOG_BUTTON_HEIGHT = 44 -- px : cible tactile minimale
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
	return (halfSpan + x) / fullSpan, (halfSpan + z) / fullSpan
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
						holder.Size = UDim2.fromScale(span / fullSpan, span / fullSpan)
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
				label.Size = UDim2.fromScale(span / fullSpan, span / fullSpan)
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
	-- Le vrai continent a sa propre carte ; ce fichier ne dessine plus que l'ancien monde.
	if not ServerConfig.profiles[ServerConfig.profile].oldWorld then
		local controllers = script.Parent.Parent.controllers
		require(controllers.CarteController).start()
		Minimap.open = require(script.Parent.CartePage).ouvrir
		return
	end
	local player = Players.LocalPlayer
	local alive = true
	-- Monde chargé : continent (attribut posé sur Workspace.World) ou monde local de la place.
	local continentMode = WorldMode.isContinent()
	local touch = TouchMode.isTouch()
	fullSpan = WorldPlaces.span(continentMode)
	halfSpan = fullSpan / 2
	local cities = WorldPlaces.cities(continentMode)
	local miniSpan = if continentMode then MINI_SPAN else LOCAL_MINI_SPAN
	local worldSize = if continentMode then WORLD_IMAGE else LOCAL_IMAGE
	local maxZoom = if continentMode then MAX_ZOOM else LOCAL_MAX_ZOOM
	local relief = if continentMode then Relief.new(ContinentData, MapLayout) else nil
	local sampler = if continentMode then nil else LocalTerrainSampler.get(fullSpan)
	local cartoucheName = if continentMode
		then Texte.get("interfaces_carte_cartouche")
		else Strings.get("map_cartouche_local")
	local mapTitle = if continentMode
		then Texte.get("interfaces_carte_title")
		else Strings.get("map_title_local")

	-- Tracé d'une image : relief du continent, ou relevé du monde local (grille remplie par le sampler).
	local function render(opts: MapRender.Options, sink: MapRender.Sink): MapRender.Handle
		if continentMode then
			return MapRender.run(relief, ContinentData, MapLayout, opts, sink)
		end
		local current = sampler :: LocalTerrainSampler.Sampler
		local grid = current.grid
		local localRelief = {
			sample = function(x: number, z: number): (number, string)
				return LocalMapGrid.sample(grid, x, z)
			end,
		}
		-- Même forme que ContinentData pour MapRender : palette lue sur le terrain, mer sans limite, ni
		-- fleuve ni route (le monde local n'en déclare pas).
		local localWorld = {
			style = { materials = current.palette(), water = current.water() },
			radius = math.huge,
			river = {},
			roads = {},
		}
		return MapRender.run(localRelief, localWorld, { paths = {}, villages = {} }, opts, sink)
	end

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
	local worldImage: any? = MapRender.createSurface(worldSize)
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

	-- Cadre circulaire : en haut à droite au bureau.
	local holder = Instance.new("Frame")
	holder.Name = "Mini"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(1, 0)
	holder.Position = UDim2.new(1, -14, 0, 14)
	holder.Size = UDim2.fromOffset(230, 268)
	holder.Parent = gui
	if touch then
		-- Mobile : carte réduite de moitié, à gauche à côté du bouton de menu. Le coin haut droit ne lui
		-- appartient plus (il cachait des boutons) : l'emplacement vient de HudLayout, qui vérifie qu'aucun
		-- autre élément ne s'y trouve. Le menu latéral ouvert la recouvrirait : elle s'efface alors.
		local shrink = Instance.new("UIScale")
		shrink.Scale = HudLayout.get("minimap").w / ZOOM_REFERENCE
		shrink.Parent = holder
		TouchMode.place(holder, "minimap")
		local function syncDrawer()
			holder.Visible = player:GetAttribute(HudLayout.DRAWER_ATTRIBUTE) ~= true
				and not HudCurtain.covered()
		end
		player:GetAttributeChangedSignal(HudLayout.DRAWER_ATTRIBUTE):Connect(syncDrawer)
		HudCurtain.onChange(syncDrawer)
		syncDrawer()
	else
		HudCurtain.onChange(function(covered: boolean)
			holder.Visible = not covered
		end)
	end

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
	local miniPxPerStud = CLIP_PX / miniSpan
	local miniWorld = newWorldContainer(clip)
	miniWorld.Size = UDim2.fromOffset(fullSpan * miniPxPerStud, fullSpan * miniPxPerStud)
	for _, city in cities do
		newIcon(miniWorld, city, 0.8, 5)
	end
	local miniDetail: DetailLayer? = nil
	if continentMode then
		local layer = newDetailLayer(miniWorld, relief, MINI_DETAIL_IMAGE, 2, 0.004)
		layer.setVisible(true)
		miniDetail = layer
	end

	local north = Instance.new("TextLabel")
	north.BackgroundTransparency = 1
	north.Text = Texte.get("interfaces_carte_north")
	north.Font = Theme.fonts.title
	-- Tactile : la pastille est réduite de moitié ; 24 px donnent 12 px à l'écran.
	north.TextSize = if touch then 24 else 16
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
	arrow.TextSize = if touch then 30 else 22
	arrow.TextColor3 = Theme.map.capital
	arrow.TextStrokeColor3 = Theme.night.panel
	arrow.TextStrokeTransparency = 0.15
	arrow.AnchorPoint = Vector2.new(0.5, 0.5)
	arrow.Position = UDim2.fromScale(0.5, 0.5)
	arrow.Size = if touch then UDim2.fromOffset(36, 36) else UDim2.fromOffset(26, 26)
	arrow.ZIndex = 5
	arrow.Parent = ring

	-- Repère de la quête liée, au-dessus de la carte et sous la flèche du joueur.
	local questIcon = QuestMarker.icon(ring, if touch then 26 else 18, 4)
	local eventIcon = QuestMarker.iconeEvenement(ring, if touch then 22 else 16, 4)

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
	-- Tactile : l'intitulé serait à 9 px à l'écran ; ZoneTitle affiche le lieu sous la pastille en 12 à 15 px.
	zoneLabel.Visible = not touch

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

	-- Colonne de droite (tactile) : titre, état du tracé, aide, zoom et fermeture. Au bureau, ces éléments
	-- restent aux angles de la fenêtre.
	local side: Frame? = nil
	if touch then
		-- Téléphone : la fenêtre prend tout l'écran sous la barre Roblox, la carte est un grand carré à gauche.
		panel.Size = UDim2.new(1, -16, 1, -8)
		ratio:Destroy()
		local column = Instance.new("Frame")
		column.Name = "Side"
		column.BackgroundTransparency = 1
		column.AnchorPoint = Vector2.new(1, 0)
		column.Position = UDim2.new(1, -8, 0, 8)
		column.Size = UDim2.new(0, TOUCH_COLUMN, 1, -16)
		column.ZIndex = 23
		column.Parent = panel
		Theme.listLayout(column, Theme.gap)
		side = column
	end

	local title = Theme.title(side or panel, mapTitle)
	if side == nil then
		title.AnchorPoint = Vector2.new(0.5, 0)
		title.Position = UDim2.new(0.5, 0, 0, 10)
		title.Size = UDim2.fromOffset(300, 30)
		title.TextXAlignment = Enum.TextXAlignment.Center
	else
		title.LayoutOrder = 1
		title.ZIndex = 23
	end

	-- « ✕ » n'existe pas dans la police du jeu (bouton vide mesuré en capture) : « X » au bureau, « Fermer » au doigt.
	local closeButton = Theme.button(
		side or panel,
		if side then Strings.get("page_close") else "X",
		Theme.colors.bad,
		if side then UDim2.new(1, 0, 0, Theme.touchSize) else UDim2.fromOffset(36, 36)
	)
	if side == nil then
		closeButton.AnchorPoint = Vector2.new(1, 0)
		closeButton.Position = UDim2.new(1, -10, 0, 6)
	else
		closeButton.LayoutOrder = 9
	end
	closeButton.TextSize = 18
	closeButton.ZIndex = 23

	local mapLabel = Instance.new("Frame")
	mapLabel.BackgroundColor3 = Theme.colors.panelAlt
	mapLabel.BorderSizePixel = 0
	mapLabel.Position = UDim2.fromOffset(16, 48)
	mapLabel.Size = UDim2.new(1, -32, 1, -96)
	if touch then
		-- Le plus grand carré qui tient à gauche de la colonne.
		mapLabel.Position = UDim2.fromOffset(8, 8)
		mapLabel.Size = UDim2.new(1, -(TOUCH_COLUMN + 24), 1, -16)
	end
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
	if continentMode then
		bigDetail = newDetailLayer(expandedWorld, relief, BIG_DETAIL_IMAGE, 2, 0.006)
	end

	-- Noms des régions, en grandes lettres discrètes (visibles tant que la carte n'est pas très zoomée).
	local regionLabels: { TextLabel } = {}
	-- Le monde local n'a pas de régions : seul le continent en nomme.
	local regions: { any } = if continentMode then ContinentData.regions else {}
	for _, region in regions do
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
	cartoucheText.Text = cartoucheName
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
	roseNorth.Text = Texte.get("interfaces_carte_north")
	roseNorth.Font = Theme.fonts.title
	roseNorth.TextSize = 15
	roseNorth.TextColor3 = Theme.map.ink
	roseNorth.AnchorPoint = Vector2.new(0.5, 1)
	roseNorth.Position =
		UDim2.fromScale(MapRender.ROSE.x, MapRender.ROSE.y - MapRender.ROSE.r - 0.004)
	roseNorth.Size = UDim2.fromOffset(16, 16)
	roseNorth.ZIndex = 4
	roseNorth.Parent = expandedWorld

	-- Villages perchés : petits noms visibles seulement de près.
	local villageLabels: { TextLabel } = {}
	local villages: { any } = if continentMode then MapLayout.villages else {}
	for _, village in villages do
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
	for _, city in cities do
		local iconPx = newIcon(expandedWorld, city, 1, 9)
		local name = placeName(city.id)
		-- Noms lisibles : 18 px au moins au tactile, 16 px au bureau (contour crème pour le contraste).
		local size = if city.kind == "capitale"
			then 19
			elseif city.kind == "ville" then (if touch then 18 else 16)
			else 14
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
			(halfSpan + city.x) / fullSpan,
			0,
			(halfSpan + city.z) / fullSpan,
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
	hint.Text = Texte.get("interfaces_carte_hintall")
	hint.Font = Theme.fonts.body
	hint.TextSize = 15
	hint.TextColor3 = Theme.colors.muted
	hint.ZIndex = 23
	if side ~= nil then
		-- Tactile : l'aide a sa place dans la colonne de droite (dessous la carte elle recouvrait le relevé).
		hint.Text = Strings.get("map_hint_touch")
		hint.TextColor3 = Theme.colors.text
		hint.TextWrapped = true
		hint.TextXAlignment = Enum.TextXAlignment.Left
		hint.TextYAlignment = Enum.TextYAlignment.Top
		hint.Size = UDim2.fromScale(1, 0)
		hint.AutomaticSize = Enum.AutomaticSize.Y
		hint.LayoutOrder = 5
		hint.Parent = side
	else
		hint.AnchorPoint = Vector2.new(0.5, 1)
		hint.Position = UDim2.new(0.5, 0, 1, -8)
		hint.Size = UDim2.fromOffset(640, 20)
		hint.Parent = panel
	end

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
	if side ~= nil then
		-- Au doigt : dans la colonne, sous le titre ; sur la carte il recouvrait le nom des lieux.
		progress.Size = UDim2.fromScale(1, 0)
		progress.AutomaticSize = Enum.AutomaticSize.Y
		progress.TextWrapped = true
		progress.LayoutOrder = 2
		progress.Parent = side
	end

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
	local questBigIcon = QuestMarker.icon(expandedWorld, 20, 29)
	local eventBigIcon = QuestMarker.iconeEvenement(expandedWorld, 20, 28)

	-- Fenêtre de la vue agrandie : zoom 1 = continent entier.
	local view = { zoom = 1.0, cx = 0.0, cz = 0.0 }
	local function pxPerStud(): number
		return mapLabel.AbsoluteSize.X / fullSpan * view.zoom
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

	-- Fenêtre de confirmation de téléportation.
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
	local yesButton = Theme.button(
		dialog,
		Texte.get("interfaces_carte_yes"),
		Theme.colors.good,
		UDim2.fromOffset(130, DIALOG_BUTTON_HEIGHT)
	)
	yesButton.AnchorPoint = Vector2.new(0.5, 1)
	yesButton.Position = UDim2.new(0.28, 0, 1, -16)
	yesButton.ZIndex = 42
	local noButton = Theme.button(
		dialog,
		Texte.get("interfaces_carte_no"),
		Theme.colors.bad,
		UDim2.fromOffset(130, DIALOG_BUTTON_HEIGHT)
	)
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
		if teleporting then
			return
		end
		asked = city
		question.Text = Texte.get("interfaces_carte_confirm", placeName(city.id))
		dialogBlock.Visible = true
	end

	local dragging = false
	local dragStart: Vector3? = nil
	-- Appui en cours : un relâchement sans déplacement (moins de CLICK_SLOP pixels) est un clic sur la carte.
	local pressPos: Vector3? = nil
	local pressMoved = false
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
		-- Ouverture centrée sur le joueur, le centre restant dans les limites de la carte. Continent : zoom 2. Monde
		-- local (3072 studs) : zoom 1, le monde entier et ses trois villes d'un coup d'oeil.
		view.zoom = if continentMode then 2 else MIN_ZOOM
		local root = characterRoot()
		if root ~= nil then
			view.cx = MapMath.clampCenter(root.Position.X, halfSpan, view.zoom)
			view.cz = MapMath.clampCenter(root.Position.Z, halfSpan, view.zoom)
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
		if city == nil or teleporting then
			return
		end
		teleporting = true
		local name = placeName(city.id)
		showToast(Texte.get("interfaces_carte_teleporting", name))
		task.spawn(function()
			local callOk, result = RemoteClient.invoke("MapTeleport", city.id)
			teleporting = false
			if not alive then
				return
			end
			if callOk and result ~= nil and result.ok then
				closeMap()
				showToast(Texte.get("interfaces_carte_arrived", result.message or name))
			else
				showToast(Texte.get("interfaces_carte_refused"))
			end
		end)
	end)
	noButton.Activated:Connect(closeDialog)
	dialogBlock.InputBegan:Connect(function(input: InputObject)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			closeDialog()
		end
	end)

	openButton.Activated:Connect(openMap)
	closeButton.Activated:Connect(closeMap)
	backdrop.InputBegan:Connect(function(input: InputObject)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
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
		view.cx = MapMath.clampCenter(wx - (rx - before.w / 2) / s, halfSpan, view.zoom)
		view.cz = MapMath.clampCenter(wz - (ry - before.h / 2) / s, halfSpan, view.zoom)
		refreshView()
	end

	-- Propose la téléportation vers le lieu sous le pointeur (position écran), s'il y en a un.
	local function tryTeleportAt(position: Vector3)
		local rel = Vector2.new(position.X, position.Y) - mapLabel.AbsolutePosition
		local boxes: { [string]: MapMath.LabelBox } = {}
		for _, entry in entries do
			if entry.label.Visible then
				boxes[entry.city.id] = entry.box
			end
		end
		local found = MapMath.placeAtPixel(
			cities :: any,
			mapView(),
			rel.X,
			rel.Y,
			boxes,
			if touch then MapMath.TOUCH_HIT else MapMath.MIN_HIT
		)
		if found == nil then
			return
		end
		for _, entry in entries do
			if entry.city.id == found.id then
				askTeleport(entry.city)
				return
			end
		end
	end

	-- Début de glisser ; le relâchement sans déplacement sur un lieu propose la téléportation.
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
			pressPos = input.Position
			pressMoved = false
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
			tryTeleportAt(input.Position)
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
						MapMath.wheelZoom(view.zoom, input.Position.Z, MIN_ZOOM, maxZoom),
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
					local windowStuds = fullSpan / view.zoom
					local dx = (input.Position.X - dragStart.X) / abs.X * windowStuds
					local dy = (input.Position.Y - dragStart.Y) / abs.Y * windowStuds
					if pressPos ~= nil and (input.Position - pressPos).Magnitude > CLICK_SLOP then
						pressMoved = true
					end
					view.cx = MapMath.clampCenter(view.cx - dx, halfSpan, view.zoom)
					view.cz = MapMath.clampCenter(view.cz - dy, halfSpan, view.zoom)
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
					local press = pressPos
					local wasClick = dragging and press ~= nil and not pressMoved
					dragging = false
					dragStart = nil
					pressPos = nil
					if wasClick and backdrop.Visible and not dialogBlock.Visible then
						tryTeleportAt(press :: Vector3)
					end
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
						pressPos = nil
					elseif state == Enum.UserInputState.Change and pinchScale ~= nil then
						local abs = mapLabel.AbsoluteSize
						zoomAround(
							MapMath.pinchZoom(view.zoom, pinchScale, scale, MIN_ZOOM, maxZoom),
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
						local visible = fullSpan / view.zoom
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
			QuestMarker.placeRound(questIcon, px, pz, miniPxPerStud, QUEST_RADIUS)
			local event = QuestMarker.evenement()
			if event ~= nil then
				QuestMarker.placeRound(eventIcon, px, pz, miniPxPerStud, QUEST_RADIUS, event)
			else
				eventIcon.Visible = false
			end
			if backdrop.Visible then
				marker.Position = UDim2.fromScale(toScale(px, pz))
				eventBigIcon.Visible = event ~= nil
				if event ~= nil then
					eventBigIcon.Position = UDim2.fromScale(toScale(event.x, event.z))
				end
				local quest = QuestMarker.target()
				questBigIcon.Visible = quest ~= nil
				if quest ~= nil then
					questBigIcon.Position = UDim2.fromScale(toScale(quest.x, quest.z))
				end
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
			progress.Text = Texte.get("interfaces_carte_drawing", math.floor(fraction * 100))
		end
	end

	task.spawn(function()
		if sampler ~= nil then
			-- Monde local : le relief vient de Workspace.Terrain, relevé sur plusieurs images (gardé en mémoire
			-- pour les ouvertures suivantes). La carte se peint une fois le relevé terminé.
			sampler.start()
			while alive and not sampler.isReady() do
				progress.Text = string.format(
					Strings.get("map_surveying"),
					math.floor(sampler.progress() * 100)
				)
				task.wait(0.25)
			end
			if not alive then
				return
			end
		end
		if not supported then
			table.insert(
				worldHandles,
				render({
					size = FALLBACK_IMAGE,
					cx = 0,
					cz = 0,
					span = fullSpan,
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
			render({
				size = COARSE_IMAGE,
				cx = 0,
				cz = 0,
				span = fullSpan,
				world = true,
				lineScale = 0.3,
				decor = false,
				budget = 0.008,
			}, {
				finish = function(pixels: buffer, size: number)
					MapRender.write(
						worldImage,
						0,
						worldSize,
						worldSize,
						MapRender.upscale(pixels, size, worldSize)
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
			render({
				size = worldSize,
				cx = 0,
				cz = 0,
				span = fullSpan,
				world = true,
				lineScale = 1,
				decor = true,
				budget = 0.005,
			}, {
				band = function(y0: number, rows: number, data: buffer)
					MapRender.write(worldImage, y0, rows, worldSize, data)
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
				local city, distance = MapMath.nearest(cities :: any, px, pz)
				if city ~= nil and distance < (city :: any).radius * 2 + 400 then
					zoneLabel.Text = placeName(city.id)
				elseif continentMode then
					local region = MapMath.nearest(ContinentData.regions :: any, px, pz)
					zoneLabel.Text = if region ~= nil then prettify(region.id) else ""
				else
					zoneLabel.Text = Strings.get("map_zone_wild")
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
