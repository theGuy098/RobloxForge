--!strict
-- Visée verrouillée au doigt (drapeau `verrouillage`, éteint) : un bouton « viseur » au-dessus des
-- capacités. Appui : verrouiller, puis cible suivante. Appui long : libérer. Ne change que le point
-- visé envoyé par le client ; le serveur reste seul juge des portées et des dégâts.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Visee = require(Shared.logic.combat.Visee)
local HudCurtain = require(script.Parent.Parent.Parent.ui.HudCurtain)
local Theme = require(script.Parent.Parent.Parent.ui.Theme)
local TouchMode = require(script.Parent.Parent.Parent.ui.TouchMode)

local LONG_PRESS = 0.4 -- s
local SIZE = 48
-- Depuis le coin bas droit de la zone sûre : au-dessus de la colonne Garde / compétence 2 (HudLayout).
local FROM_RIGHT, FROM_BOTTOM = 152, 258

local Verrouillage = {}

local etat = Visee.new()
local ids: { [BasePart]: string } = setmetatable({}, { __mode = "k" }) :: any
local count = 0
local current: BasePart? = nil

local function idOf(part: BasePart): string
	local id = ids[part]
	if not id then
		count += 1
		id = tostring(count)
		ids[part] = id
	end
	return id
end

local function rootOf(): BasePart?
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

-- Candidats vus par la logique pure, avec la ligne de vue mesurée ici.
local function candidates(monsters: { BasePart }, root: BasePart): ({ any }, { [string]: BasePart })
	local ignored: { Instance } = {}
	if Players.LocalPlayer.Character then
		table.insert(ignored, Players.LocalPlayer.Character)
	end
	-- Les monstres eux-mêmes et leurs habillages ne cachent pas la vue (le décor du Greybox, si).
	for _, name in { "MonsterVisuals", "VfxPool" } do
		local folder = Workspace:FindFirstChild(name)
		if folder then
			table.insert(ignored, folder)
		end
	end
	for _, monster in monsters do
		table.insert(ignored, monster)
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignored
	local list, parts = {}, {}
	for _, monster in monsters do
		local id = idOf(monster)
		parts[id] = monster
		local offset = monster.Position - root.Position
		table.insert(list, {
			id = id,
			x = monster.Position.X,
			z = monster.Position.Z,
			hostile = true,
			alive = true,
			boss = monster:GetAttribute("Boss") == true,
			visible = Workspace:Raycast(root.Position, offset, params) == nil,
		})
	end
	return list, parts
end

local function heading(): any
	local camera = Workspace.CurrentCamera
	local look = if camera then camera.CFrame.LookVector else Vector3.new(0, 0, -1)
	return { x = look.X, z = look.Z }
end

-- Point visé quand une cible est verrouillée, sinon nil.
function Verrouillage.point(): Vector3?
	local target = current
	return if target and target.Parent then target.Position else nil
end

function Verrouillage.start(monsters: () -> { BasePart })
	local gui = Instance.new("ScreenGui")
	gui.Name = "Verrouillage"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = -1
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local button = Instance.new("TextButton")
	button.Name = "viser"
	button.Text = ""
	button.AutoButtonColor = false
	button.AnchorPoint = Vector2.new(1, 1)
	button.Position = UDim2.new(1, -FROM_RIGHT, 1, -FROM_BOTTOM)
	button.Size = UDim2.fromOffset(SIZE, SIZE)
	button.BackgroundColor3 = Theme.night.shade
	button.BackgroundTransparency = 0.4
	button.Parent = gui
	Theme.corner(button, SIZE // 2)

	-- Un viseur dessiné : aucun texte à traduire.
	local ring = Instance.new("Frame")
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromScale(0.5, 0.5)
	ring.Size = UDim2.fromOffset(22, 22)
	ring.BackgroundTransparency = 1
	ring.Parent = button
	Theme.corner(ring, 11)
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Color = Theme.colors.cream
	stroke.Parent = ring

	local marker = Instance.new("BillboardGui")
	marker.Name = "Cible"
	marker.AlwaysOnTop = true
	marker.Size = UDim2.fromOffset(30, 30)
	marker.Enabled = false
	marker.ResetOnSpawn = false
	-- Hors du ScreenGui : un BillboardGui rangé dedans ne s'affiche pas.
	marker.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local mark = ring:Clone()
	mark.Size = UDim2.fromOffset(26, 26)
	mark.Parent = marker

	local function show(parts: { [string]: BasePart }, id: string?)
		current = if id then parts[id] else nil
		marker.Adornee = current
		marker.Enabled = current ~= nil
		stroke.Color = if current then Theme.night.warn else Theme.colors.cream
	end

	local pressedAt: number? = nil
	button.InputBegan:Connect(function(input: InputObject)
		if
			input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseButton1
		then
			pressedAt = os.clock()
		end
	end)
	button.Activated:Connect(function()
		local root = rootOf()
		if not root then
			return
		end
		local long = pressedAt ~= nil and os.clock() - pressedAt >= LONG_PRESS
		local list, parts = candidates(monsters(), root)
		show(parts, Visee.toucher(etat, root.Position, heading(), list, long))
	end)

	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt: number)
		local character = Players.LocalPlayer.Character
		gui.Enabled = TouchMode.isTouch()
			and not HudCurtain.covered()
			and character ~= nil
			and type(character:GetAttribute("WeaponCategory")) == "string"
		elapsed += dt
		if etat.cible == nil then
			elapsed = 0
			return
		end
		if elapsed < 0.1 then
			return
		end
		local step = elapsed
		elapsed = 0
		local root = rootOf()
		if not gui.Enabled or not root then
			etat = Visee.new()
			show({}, nil)
			return
		end
		local list, parts = candidates(monsters(), root)
		show(parts, Visee.maj(etat, root.Position, heading(), list, step))
	end)
end

return Verrouillage
