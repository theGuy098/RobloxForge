--!strict
-- Guidage à l'écran : une flèche au bord de l'écran pointe vers l'objectif de la quête principale, avec la
-- distance et la direction en texte. Quand le trajet par le passeur d'un lieu découvert est pertinent, la
-- flèche pointe ce passeur et le texte indique le trajet gratuit.
-- Le module ne décide rien d'important : la cible, les lieux et le trajet gratuit viennent du serveur
-- (charge « guide » de QuestState). La direction est recalculée à chaque image avec Guide.
-- Un bouton permet de désactiver le guidage pour la session ; aucune pénalité n'est liée à ce réglage.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared.data.Strings)
local Guide = require(Shared.logic.Guide)
local Theme = require(script.Parent.Theme)
local QuestController = require(script.Parent.Parent.controllers.QuestController)

local GuideHud = {}

-- Distance sous laquelle la cible est considérée atteinte (studs).
local ARRIVED_DISTANCE = 30
-- Marge entre la flèche et le bord de l'écran (pixels).
local EDGE_MARGIN = 70
local ARROW_SIZE = 44
local PANEL_TOP = 64
local PANEL_WIDTH = 360

local started = false
local enabled = true
local guide: any = nil
local parts: any = nil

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
	parts.objective.Text = Strings.get("guide_objective", label)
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
	parts.toggle.Text = if enabled
		then Strings.get("guide_toggle_on")
		else Strings.get("guide_toggle_off")
	parts.panel.Visible = enabled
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

local function hideArrow()
	if parts ~= nil then
		parts.arrow.Visible = false
		parts.distance.Visible = false
	end
end

local function renderFrame()
	if parts == nil then
		return
	end
	if not enabled or guide == nil or typeof(guide.target) ~= "table" then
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
		parts.arrow.Visible = false
		parts.distance.Text = Strings.get("guide_arrived")
		parts.distance.Visible = true
		return
	end

	parts.distance.Text =
		Strings.get("guide_bearing", sectorName(direction.sector), direction.metres)
	parts.distance.Visible = true

	local relative = relativeBearing(direction.bearing)
	if relative == nil then
		hideArrow()
		return
	end
	local viewport = camera.ViewportSize
	local radius = math.min(viewport.X, viewport.Y) / 2 - EDGE_MARGIN
	local radians = math.rad(relative)
	parts.arrow.Position = UDim2.fromOffset(
		viewport.X / 2 + math.sin(radians) * radius,
		viewport.Y / 2 - math.cos(radians) * radius
	)
	parts.arrow.Rotation = relative
	parts.arrow.Visible = true
end

local function build(gui: ScreenGui)
	-- Flèche au bord de l'écran.
	local arrow = Instance.new("TextLabel")
	arrow.Name = "Arrow"
	arrow.BackgroundTransparency = 1
	arrow.Text = "▲"
	arrow.Font = Theme.fonts.title
	arrow.TextSize = ARROW_SIZE
	arrow.TextColor3 = Theme.colors.accent
	arrow.Size = UDim2.fromOffset(ARROW_SIZE, ARROW_SIZE)
	arrow.AnchorPoint = Vector2.new(0.5, 0.5)
	arrow.Visible = false
	arrow.Parent = gui

	-- Panneau du haut : objectif, distance, passeur, niveau, et bouton d'activation.
	local panel = Theme.parchment(gui, UDim2.fromOffset(PANEL_WIDTH, 0))
	panel.AnchorPoint = Vector2.new(0.5, 0)
	panel.Position = UDim2.new(0.5, 0, 0, PANEL_TOP)
	panel.AutomaticSize = Enum.AutomaticSize.Y
	panel.Visible = false
	Theme.padding(panel, 8)
	local layout = Theme.listLayout(panel, 4)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center

	local objective = Theme.label(panel, "", 15, Theme.colors.text)
	objective.LayoutOrder = 1
	objective.TextWrapped = true
	local distance = Theme.label(panel, "", 14, Theme.colors.text)
	distance.LayoutOrder = 2
	local ferry = Theme.label(panel, "", 14, Theme.colors.accent)
	ferry.LayoutOrder = 3
	ferry.TextWrapped = true
	ferry.Visible = false
	local level = Theme.label(panel, "", 13, Theme.colors.text)
	level.LayoutOrder = 4
	level.Visible = false
	local toggle = Theme.button(panel, "", nil, UDim2.new(1, 0, 0, 30))
	toggle.LayoutOrder = 5
	toggle.TextSize = 14
	toggle.MouseButton1Click:Connect(function()
		enabled = not enabled
		updatePanelText()
		if not enabled then
			hideArrow()
		end
	end)

	return {
		arrow = arrow,
		panel = panel,
		objective = objective,
		distance = distance,
		ferry = ferry,
		level = level,
		toggle = toggle,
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
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	parts = build(gui)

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
		local ok, err = pcall(renderFrame :: any)
		if not ok then
			warn("[RobloxForge] GuideHud : " .. tostring(err))
		end
	end)
end

return GuideHud
