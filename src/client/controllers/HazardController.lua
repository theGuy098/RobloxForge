--!strict
-- Affichage discret de la règle de région (PD §20.5) : rien à l'écran tant que la jauge est vide. Une barre
-- fine avec le nom du danger, et la phrase d'alerte quelques secondes. Aucune décision ici.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared.data.Strings)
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

local function label(name: string, parent: Instance, y: number, height: number): TextLabel
	local text = Instance.new("TextLabel")
	text.Name = name
	text.BackgroundTransparency = 1
	text.Position = UDim2.fromOffset(0, y)
	text.Size = UDim2.new(1, 0, 0, height)
	text.Font = Enum.Font.Gotham
	text.TextSize = 14
	text.TextColor3 = IVORY
	text.TextStrokeTransparency = 0.5
	text.TextWrapped = true
	text.Text = ""
	text.Parent = parent
	return text
end

local function build(): ScreenGui
	local screen = Instance.new("ScreenGui")
	screen.Name = "Hazard"
	screen.ResetOnSpawn = false
	screen.Enabled = false
	holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0)
	holder.Position = UDim2.new(0.5, 0, 0, 56)
	holder.Size = UDim2.new(0.4, 0, 0, 64)
	holder.Parent = screen
	title = label("Title", holder, 0, 18)
	local back = Instance.new("Frame")
	back.BackgroundColor3 = DARK
	back.BackgroundTransparency = 0.35
	back.BorderSizePixel = 0
	back.Position = UDim2.fromOffset(0, 20)
	back.Size = UDim2.new(1, 0, 0, 6)
	back.Parent = holder
	fill = Instance.new("Frame")
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(0, 1)
	fill.Parent = back
	message = label("Message", holder, 30, 34)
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
		title.Text = Strings.get(`monde_{payload.kind}_nom`)
	end
	if typeof(payload.message) == "string" then
		message.Text = Strings.get(payload.message)
		messageToken += 1
		local token = messageToken
		task.delay(MESSAGE_SECONDS, function()
			if token == messageToken then
				message.Text = ""
			end
		end)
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
end

return HazardController
