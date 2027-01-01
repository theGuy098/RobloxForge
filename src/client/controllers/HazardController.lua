--!strict
-- Affichage discret de la règle de région (PD §20.5) : rien à l'écran tant que la jauge est vide. Une petite jauge
-- sous la minicarte avec le nom du danger (et « à l'abri »), la phrase d'alerte quelques secondes en haut, et la
-- poussière qui monte au-dessus des poches de fracture. Aucune décision ici.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared.data.Strings)
local HazardData = require(Shared.data.HazardData)
local Hazard = require(Shared.logic.Hazard)
local Region = require(Shared.logic.Region)
local RemoteClient = require(script.Parent.RemoteClient)

local HazardController = {}

local MESSAGE_SECONDS = 5
local IVORY = Color3.fromRGB(236, 228, 208)
local DARK = Color3.fromRGB(38, 34, 30)
local COLORS = {
	alerte = Color3.fromRGB(196, 160, 96),
	epuise = Color3.fromRGB(176, 92, 64),
}

local started = false
local gui: ScreenGui? = nil
local holder: Frame
local fill: Frame
local title: TextLabel
local message: TextLabel
local messageToken = 0
local dust: { [string]: BasePart } = {}

local function label(name: string, parent: Instance, height: number): TextLabel
	local text = Instance.new("TextLabel")
	text.Name = name
	text.BackgroundTransparency = 1
	text.Size = UDim2.new(1, 0, 0, height)
	text.Font = Enum.Font.Gotham
	text.TextSize = 13
	text.TextColor3 = IVORY
	text.TextStrokeTransparency = 0.5
	text.TextWrapped = true
	text.Text = ""
	text.Parent = parent
	return text
end

local function place(frame: GuiObject, box: any)
	frame.Position = UDim2.fromOffset(box.x, box.y)
	frame.Size = UDim2.fromOffset(box.w, box.h)
end

local function show(text: string)
	message.Text = text
	message.Visible = text ~= ""
	-- Le guide s'efface sous le bandeau (HudLayout.BANNER_ATTRIBUTES).
	Players.LocalPlayer:SetAttribute("HazardVisible", text ~= "")
end

local function build(): ScreenGui
	local screen = Instance.new("ScreenGui")
	screen.Name = "Hazard"
	screen.ResetOnSpawn = false
	screen.Enabled = false
	holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	place(holder, Hazard.layout.gauge)
	holder.Parent = screen
	title = label("Title", holder, 13)
	title.TextXAlignment = Enum.TextXAlignment.Left
	local back = Instance.new("Frame")
	back.BackgroundColor3 = DARK
	back.BackgroundTransparency = 0.35
	back.BorderSizePixel = 0
	back.Position = UDim2.fromOffset(0, 14)
	back.Size = UDim2.new(1, 0, 0, 4)
	back.Parent = holder
	fill = Instance.new("Frame")
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(0, 1)
	fill.Parent = back
	message = label("Message", screen, 0)
	place(message, Hazard.layout.message)
	message.Visible = false
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return screen
end

local function apply(payload: any)
	if typeof(payload) ~= "table" or typeof(payload.ratio) ~= "number" then
		return
	end
	local ratio = math.clamp(payload.ratio, 0, 1)
	if ratio <= 0 and gui == nil then
		return
	end
	local screen = gui or build()
	gui = screen
	screen.Enabled = ratio > 0
	fill.Size = UDim2.fromScale(ratio, 1)
	fill.BackgroundColor3 = (COLORS :: any)[payload.stage] or IVORY
	if typeof(payload.kind) == "string" then
		local name = Strings.get(`monde_{payload.kind}_nom`)
		local sheltered = typeof(payload.flags) == "table" and payload.flags.sheltered == true
		title.Text = if sheltered then `{name} · {Strings.get("felure_abri")}` else name
	end
	if ratio <= 0 then
		show("")
	elseif typeof(payload.message) == "string" then
		show(Strings.get(payload.message))
		messageToken += 1
		local token = messageToken
		task.delay(MESSAGE_SECONDS, function()
			if token == messageToken then
				show("")
			end
		end)
	end
end

local function dustAt(x: number, y: number, z: number): BasePart
	local part = Instance.new("Part")
	part.Name = "PoussiereDeFracture"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.Transparency = 1
	local side = HazardData.fracture.radius * 1.4
	part.Size = Vector3.new(side, 1, side)
	part.CFrame = CFrame.new(x, y, z)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Color = ColorSequence.new(Color3.fromRGB(214, 190, 150))
	emitter.Size = NumberSequence.new(1.6)
	emitter.Transparency = NumberSequence.new(0.5, 1)
	emitter.Lifetime = NumberRange.new(3, 4)
	emitter.Speed = NumberRange.new(3, 6)
	emitter.Rate = 14
	emitter.Parent = part
	part.Parent = workspace
	return part
end

-- La poussière monte là où le monde penche : mêmes poches que celles que le serveur connaît (Hazard.inFracture).
local function refreshDust()
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local wanted: { [string]: { number } } = {}
	if root ~= nil and Region.regionAt(root.Position.X, root.Position.Z) == "confins_brises" then
		local size = HazardData.fracture.cell
		local cx, cz = math.floor(root.Position.X / size), math.floor(root.Position.Z / size)
		for i = -1, 1 do
			for j = -1, 1 do
				local x, z = Hazard.fractureOfCell(cx + i, cz + j)
				if x ~= nil and z ~= nil then
					wanted[`{cx + i}|{cz + j}`] = { x, z }
				end
			end
		end
	end
	for key, part in dust do
		if wanted[key] == nil then
			part:Destroy()
			dust[key] = nil
		end
	end
	for key, at in wanted do
		if (dust[key] :: BasePart?) == nil and root ~= nil then
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Include
			params.FilterDescendantsInstances = { workspace.Terrain }
			local hit = workspace:Raycast(
				Vector3.new(at[1], root.Position.Y + 300, at[2]),
				Vector3.new(0, -900, 0),
				params
			)
			if hit ~= nil then
				dust[key] = dustAt(at[1], hit.Position.Y + 1, at[2])
			end
		end
	end
end

function HazardController.start()
	if started then
		return
	end
	started = true
	task.spawn(function()
		RemoteClient.listen("HazardState", function(payload: any)
			local ok, err = pcall(apply :: any, payload)
			if not ok then
				warn("[RobloxForge] HazardController : " .. tostring(err))
			end
		end)
	end)
	task.spawn(function()
		while true do
			task.wait(2)
			local ok, err = pcall(refreshDust :: any)
			if not ok then
				warn("[RobloxForge] HazardController : " .. tostring(err))
			end
		end
	end)
end

return HazardController
