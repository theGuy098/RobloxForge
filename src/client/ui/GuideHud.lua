--!strict
-- Guidage à l'écran : un repère doré flotte au-dessus de l'objectif de la quête liée (principale ou secondaire).
-- Hors du champ de vision, une flèche au bord de l'écran prend le relais, avec la distance et la direction en texte.
-- Toucher le panneau ouvre le menu des quêtes. Quand le trajet par le passeur d'un lieu découvert est pertinent, la
-- flèche pointe ce passeur et le texte indique le trajet gratuit.
-- Le module ne décide rien d'important : la cible, les lieux et le trajet gratuit viennent du serveur
-- (charge « guide » de QuestState). La direction est recalculée à chaque image avec Guide.
-- Un bouton permet de désactiver le guidage pour la session ; aucune pénalité n'est liée à ce réglage.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared.data.Strings)
local Noms = require(Shared.data.noms.Noms)
local Guide = require(Shared.logic.Guide)
local HudLayout = require(Shared.logic.HudLayout)
local HudCurtain = require(script.Parent.HudCurtain)
local QuestMarker = require(script.Parent.QuestMarker)
local Theme = require(script.Parent.Theme)
local TouchMode = require(script.Parent.TouchMode)
local PageManager = require(script.Parent.PageManager)
local CombatPulse = require(script.Parent.CombatPulse)
local QuestController = require(script.Parent.Parent.controllers.QuestController)

local GuideHud = {}

-- Distance sous laquelle la cible est considérée atteinte (studs).
local ARRIVED_DISTANCE = 30
-- Marge entre la flèche et le bord de l'écran (pixels).
local EDGE_MARGIN = 70
local ARROW_SIZE = 44
-- Plus bas que cette part de la hauteur, la flèche tombait sur la barre de compétences et la barre d'état (mesuré en
-- essai complet sur 666 x 374) : quand la cible est derrière le joueur, elle reste au-dessus de la tête du personnage.
local ARROW_MAX_Y_RATIO = 0.28
local PANEL_TOP = 64
local PANEL_WIDTH = 360
-- Tactile : le guide tient dans la bande du haut (HudLayout « guide »), à droite de la minimap : 220 px de
-- large, texte à gauche et bouton d'activation de 44 px à droite.
local TOGGLE_SIZE = 44
local TOGGLE_GAP = 8

local started = false
local enabled = true
local guide: any = nil
local parts: any = nil

-- Le menu tactile (Hud) pose cet attribut quand il est ouvert : le panneau s'efface alors.
local function menuOpen(): boolean
	-- Au bureau, l'attribut n'est pas posé : la roue ouverte se lit sur PageManager.
	return Players.LocalPlayer:GetAttribute(HudLayout.DRAWER_ATTRIBUTE) == true
		or PageManager.current() == "menu"
end

-- Un bandeau transitoire (boss, évènement, indice du tutoriel) occupe la même bande : le panneau lui cède la place.
local function bannerBusy(): boolean
	-- Au doigt, la bande du haut touche les compétences : en combat, elles passent avant le chemin à suivre.
	if parts ~= nil and parts.compact and CombatPulse.active() then
		return true
	end
	for _, name in HudLayout.BANNER_ATTRIBUTES do
		if Players.LocalPlayer:GetAttribute(name) == true then
			return true
		end
	end
	return false
end

local function sectorName(sector: number): string
	return Strings.get("guide_sector_" .. tostring(sector))
end

-- Textes du panneau : recalculés quand l'état de quête change, pas à chaque image.
local function updatePanelText()
	if parts == nil then
		return
	end
	if guide == nil then
		parts.panel.Visible = false
		return
	end
	local label = if typeof(guide.label) == "string" then guide.label else ""
	local titleKey = guide.titleKey
	parts.name.Text = if typeof(titleKey) == "string" and Strings.has(titleKey)
		then Strings.get(titleKey)
		elseif typeof(guide.title) == "string" then Noms.dire(guide.title)
		else ""
	local labelKey = guide.labelKey
	parts.objective.Text = if typeof(labelKey) == "string" and Strings.has(labelKey)
		then Strings.get(labelKey)
		else Noms.dire(label)
	local level = guide.level
	if typeof(level) == "table" then
		if level.kind == "above" then
			parts.level.Text = Strings.get("guide_level_above", level.level)
		else
			parts.level.Text = Strings.get("guide_level_below", level.level)
		end
		parts.level.Visible = true
	else
		parts.level.Visible = false
	end
	if parts.compact then
		-- Tactile : symbole seul (la couleur ne porte pas l'information : ▲ actif, ✕ coupé).
		parts.toggle.Text = if enabled then "▲" else "✕"
		parts.toggle.BackgroundColor3 = if enabled then Theme.colors.good else Theme.colors.bad
	else
		parts.toggle.Text = if enabled
			then Strings.get("guide_toggle_on")
			else Strings.get("guide_toggle_off")
	end
	-- Guidage coupé : seul le bouton reste, pour pouvoir le rallumer.
	parts.column.Visible = enabled
	parts.panel.Visible = not menuOpen() and not bannerBusy()
end

-- Position du joueur sur le plan (x, z), ou nil sans personnage.
local function playerPoint(): any?
	local character = Players.LocalPlayer.Character
	local root = if character ~= nil then character:FindFirstChild("HumanoidRootPart") else nil
	if root == nil or not root:IsA("BasePart") then
		return nil
	end
	return { x = root.Position.X, z = root.Position.Z }
end

-- Angle relatif à la caméra, en degrés (0 = devant, 90 = à droite), ramené dans [-180 ; 180[.
local function relativeBearing(bearing: number): number?
	local camera = workspace.CurrentCamera
	if camera == nil then
		return nil
	end
	local look = camera.CFrame.LookVector
	local cameraBearing = math.deg(math.atan2(look.X, -look.Z))
	return (bearing - cameraBearing + 540) % 360 - 180
end

-- Repère du monde : un point local invisible au-dessus de la cible et son losange, visible à travers le décor.
local BEACON_HEIGHT = 9
local BEACON_RAY = 600
local beacon: { part: Part, gui: BillboardGui, text: TextLabel }? = nil
local beaconKey = ""

local function ensureBeacon(): { part: Part, gui: BillboardGui, text: TextLabel }
	local existing = beacon
	if existing ~= nil and existing.part.Parent ~= nil then
		return existing
	end
	local part = Instance.new("Part")
	part.Name = "QuestBeacon"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.Size = Vector3.one
	local gui = Instance.new("BillboardGui")
	gui.Name = "QuestBeaconGui"
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.Size = UDim2.fromOffset(90, 56)
	gui.ResetOnSpawn = false
	gui.Enabled = false
	local icon = QuestMarker.icon(gui, 24, 1)
	icon.Position = UDim2.new(0.5, 0, 0, 20)
	icon.Visible = true
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.AnchorPoint = Vector2.new(0.5, 1)
	text.Position = UDim2.fromScale(0.5, 1)
	text.Size = UDim2.new(1, 0, 0, 18)
	text.Font = Theme.fonts.title
	text.TextSize = 15
	text.TextColor3 = Theme.night.text
	text.TextStrokeColor3 = Theme.night.panel
	text.TextStrokeTransparency = 0.2
	text.Parent = gui
	gui.Adornee = part
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	part.Parent = workspace
	local made = { part = part, gui = gui, text = text }
	beacon = made
	beaconKey = ""
	return made
end

local function hideBeacon()
	if beacon ~= nil then
		beacon.gui.Enabled = false
	end
end

-- Pose le repère sur le sol de la cible. Le lancer de rayon n'est refait que si la cible change.
local function showBeacon(aim: any, fallbackY: number, metres: number): BasePart
	local current = ensureBeacon()
	local key = string.format("%d:%d", aim.x, aim.z)
	if key ~= beaconKey then
		local hit = workspace:Raycast(
			Vector3.new(aim.x, BEACON_RAY, aim.z),
			Vector3.new(0, -2 * BEACON_RAY, 0)
		)
		local y = if hit ~= nil then hit.Position.Y else fallbackY
		current.part.Position = Vector3.new(aim.x, y + BEACON_HEIGHT, aim.z)
		if hit ~= nil then
			beaconKey = key
		end
	end
	current.text.Text = Strings.get("guide_beacon", metres)
	current.gui.Enabled = true
	return current.part
end

local function hideArrow()
	hideBeacon()
	if parts ~= nil then
		parts.arrow.Visible = false
		parts.distance.Visible = false
	end
end

local function renderFrame()
	if parts == nil then
		return
	end
	if guide ~= nil then
		parts.panel.Visible = not menuOpen() and not bannerBusy()
	end
	if
		not enabled
		or guide == nil
		or typeof(guide.target) ~= "table"
		or menuOpen()
		or PageManager.locked()
		or (parts.compact and not parts.panel.Visible)
	then
		hideArrow()
		return
	end
	local from = playerPoint()
	if from == nil then
		hideArrow()
		return
	end

	-- Le trajet gratuit par le passeur n'est pertinent que si le joueur doit encore faire un long chemin.
	local places = if typeof(guide.places) == "table" then guide.places else {}
	local ferry = Guide.bestFerry(guide.target, from, places)
	local aim = guide.target
	if ferry ~= nil and ferry.passeur ~= nil then
		aim = ferry.passeur
	end

	local direction = Guide.describe(from, aim)
	local camera = workspace.CurrentCamera
	if direction == nil or camera == nil then
		hideArrow()
		return
	end

	if ferry ~= nil and ferry.passeur ~= nil then
		parts.ferry.Text = Strings.get("guide_ferry", ferry.name or ferry.id)
		parts.ferry.Visible = true
	else
		parts.ferry.Visible = false
	end

	if ferry == nil and direction.distance < ARRIVED_DISTANCE then
		hideBeacon()
		parts.arrow.Visible = false
		parts.distance.Text = Strings.get("guide_arrived")
		parts.distance.Visible = true
		return
	end

	parts.distance.Text =
		Strings.get("guide_bearing", sectorName(direction.sector), direction.metres)
	parts.distance.Visible = true

	-- Cible dans le champ de vision : le repère du monde suffit, la flèche s'efface.
	local character = Players.LocalPlayer.Character
	local root = if character ~= nil then character:FindFirstChild("HumanoidRootPart") else nil
	local height = if root ~= nil and root:IsA("BasePart") then root.Position.Y else 0
	local spot = showBeacon(aim, height, direction.metres)
	local _, onScreen = camera:WorldToViewportPoint(spot.Position)
	if onScreen then
		parts.arrow.Visible = false
		return
	end

	local relative = relativeBearing(direction.bearing)
	if relative == nil then
		hideArrow()
		return
	end
	-- Zone réelle de l'interface (sans encoche ni barre Roblox), pas l'écran entier.
	local viewport = camera.ViewportSize
	local host = parts.arrow.Parent
	if host ~= nil and host:IsA("ScreenGui") and host.AbsoluteSize.X > 0 then
		viewport = host.AbsoluteSize
	end
	local radius = math.min(viewport.X, viewport.Y) / 2 - EDGE_MARGIN
	local radians = math.rad(relative)
	parts.arrow.Position = UDim2.fromOffset(
		viewport.X / 2 + math.sin(radians) * radius,
		math.min(viewport.Y / 2 - math.cos(radians) * radius, viewport.Y * ARROW_MAX_Y_RATIO)
	)
	parts.arrow.Rotation = relative
	parts.arrow.Visible = true
end

local function build(gui: ScreenGui, touch: boolean)
	-- Flèche au bord de l'écran.
	local arrow = Instance.new("TextLabel")
	arrow.Name = "Arrow"
	arrow.BackgroundTransparency = 1
	arrow.Text = "▲"
	arrow.Font = Theme.fonts.title
	arrow.TextSize = ARROW_SIZE
	arrow.TextColor3 = Theme.night.trim
	arrow.TextStrokeColor3 = Theme.night.panel
	arrow.TextStrokeTransparency = 0.2
	arrow.Size = UDim2.fromOffset(ARROW_SIZE, ARROW_SIZE)
	arrow.AnchorPoint = Vector2.new(0.5, 0.5)
	arrow.Visible = false
	arrow.Parent = gui

	-- Panneau du haut : objectif, distance, passeur, niveau, et bouton d'activation. Tactile : la place est
	-- lue dans HudLayout (texte à gauche, bouton de 44 px à droite, rien sous la minimap).
	local spec = HudLayout.get("guide")
	local panel = Theme.parchment(gui, UDim2.fromOffset(if touch then spec.w else PANEL_WIDTH, 0))
	if touch then
		TouchMode.place(panel, "guide")
		panel.Size = UDim2.fromOffset(spec.w, 0)
	else
		panel.AnchorPoint = Vector2.new(0.5, 0)
		panel.Position = UDim2.new(0.5, 0, 0, PANEL_TOP)
	end
	panel.AutomaticSize = Enum.AutomaticSize.Y
	panel.Visible = false
	Theme.padding(panel, 8)

	local column = Theme.frame(
		panel,
		nil,
		UDim2.new(1, if touch then -(TOGGLE_SIZE + TOGGLE_GAP) else 0, 0, 0)
	)
	column.BackgroundTransparency = 1
	column.AutomaticSize = Enum.AutomaticSize.Y
	column.LayoutOrder = 1
	local layout = Theme.listLayout(column, 4)
	layout.HorizontalAlignment = if touch
		then Enum.HorizontalAlignment.Left
		else Enum.HorizontalAlignment.Center

	-- Nom de la quête liée, au-dessus de son objectif.
	local name = Theme.label(column, "", 14, Theme.colors.muted)
	name.Font = Theme.fonts.title
	name.LayoutOrder = 0
	local objective = Theme.label(column, "", 15, Theme.colors.text)
	objective.LayoutOrder = 1
	objective.TextWrapped = true
	local distance = Theme.label(column, "", 14, Theme.colors.text)
	distance.LayoutOrder = 2
	local ferry = Theme.label(column, "", 14, Theme.colors.accent)
	ferry.LayoutOrder = 3
	ferry.TextWrapped = true
	ferry.Visible = false
	local level = Theme.label(column, "", 13, Theme.colors.text)
	level.LayoutOrder = 4
	level.Visible = false

	-- Tactile : carré de 44 px dans le coin haut droit du panneau ; bureau : bouton pleine largeur de 30 px.
	local toggle = Theme.button(
		panel,
		"",
		nil,
		if touch then UDim2.fromOffset(TOGGLE_SIZE, TOGGLE_SIZE) else UDim2.new(1, 0, 0, 30)
	)
	toggle.LayoutOrder = 5
	toggle.TextSize = if touch then 20 else 14
	if touch then
		toggle.AnchorPoint = Vector2.new(1, 0)
		toggle.Position = UDim2.fromScale(1, 0)
		TouchMode.bindPress(toggle, nil, nil)
	else
		-- Bureau : colonne de texte puis bouton, centrés.
		local panelLayout = Theme.listLayout(panel, 4)
		panelLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	end
	toggle.Activated:Connect(function()
		enabled = not enabled
		updatePanelText()
		if not enabled then
			hideArrow()
		end
	end)

	-- Toucher le texte ouvre le menu des quêtes, pour changer de quête liée.
	local open = Instance.new("TextButton")
	open.Name = "OpenQuests"
	open.Text = ""
	open.BackgroundTransparency = 1
	open.Size = UDim2.new(1, if touch then -(TOGGLE_SIZE + TOGGLE_GAP) else 0, 1, 0)
	open.ZIndex = 5
	if touch then
		open.Parent = panel
		open.Activated:Connect(function()
			PageManager.open("quests")
		end)
	else
		open:Destroy()
		panel.Active = true
		panel.InputBegan:Connect(function(input: InputObject)
			if input.UserInputType == Enum.UserInputType.MouseButton1 then
				PageManager.open("quests")
			end
		end)
	end

	return {
		arrow = arrow,
		panel = panel,
		column = column,
		name = name,
		objective = objective,
		distance = distance,
		ferry = ferry,
		level = level,
		toggle = toggle,
		compact = touch,
	}
end

-- Démarre le guidage : une fois par session. L'écran ne s'affiche que quand le serveur envoie une cible.
function GuideHud.start()
	if started then
		return
	end
	started = true

	local gui = Instance.new("ScreenGui")
	gui.Name = "GuideHud"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 2
	-- Tactile : même origine que la minimap et le menu (sous la barre Roblox).
	local touch = TouchMode.isTouch()
	gui.ScreenInsets = if touch
		then Enum.ScreenInsets.CoreUISafeInsets
		else Enum.ScreenInsets.DeviceSafeInsets
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	HudCurtain.add(gui)
	parts = build(gui, touch)
	local player = Players.LocalPlayer
	player:GetAttributeChangedSignal(HudLayout.DRAWER_ATTRIBUTE):Connect(updatePanelText)
	for _, name in HudLayout.BANNER_ATTRIBUTES do
		player:GetAttributeChangedSignal(name):Connect(updatePanelText)
	end

	QuestController.onChanged(function(view)
		local nextGuide = if typeof(view) == "table" then view.guide else nil
		guide = if typeof(nextGuide) == "table" then nextGuide else nil
		updatePanelText()
	end)
	local current = QuestController.getState()
	if typeof(current) == "table" then
		guide = if typeof(current.guide) == "table" then current.guide else nil
	end
	updatePanelText()

	RunService.RenderStepped:Connect(function()
		local result: { any } = { pcall(renderFrame) }
		if not result[1] then
			warn("[RobloxForge] GuideHud : " .. tostring(result[2]))
		end
	end)
end

return GuideHud
