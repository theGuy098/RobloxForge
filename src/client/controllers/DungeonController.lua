--!strict
-- Donjons, côté joueur : phrases courtes, nom de la salle où l'on entre, repères à toucher dans sa langue. Rien de
-- permanent à l'écran et aucune décision : tout vient du serveur (DungeonNotice, DungeonState).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared.data.Strings)
local RemoteClient = require(script.Parent.RemoteClient)

local DungeonController = {}

local MESSAGE_SECONDS = 5
local TITLE_SECONDS = 3
local PROMPT_TAG = "DonjonRepere"
local IVORY = Color3.fromRGB(236, 228, 208)
local INK = Color3.fromRGB(38, 34, 30)

local started = false
local title: TextLabel? = nil
local message: TextLabel? = nil
local tokens: { [TextLabel]: number } = {}
local lastRoom: string? = nil

local function label(parent: Instance, name: string, y: number, size: number): TextLabel
	local text = Instance.new("TextLabel")
	text.Name = name
	text.AnchorPoint = Vector2.new(0.5, 0)
	text.Position = UDim2.fromScale(0.5, y)
	text.Size = UDim2.new(0.5, 0, 0, size * 2 + 8)
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.Merriweather
	text.TextSize = size
	text.TextColor3 = IVORY
	text.TextStrokeColor3 = INK
	text.TextStrokeTransparency = 0.35
	text.TextWrapped = true
	text.Text = ""
	text.Parent = parent
	return text
end

local function build(): (TextLabel, TextLabel)
	if title ~= nil and message ~= nil then
		return title, message
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "Donjon"
	gui.ResetOnSpawn = false
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local top, line = label(gui, "Salle", 0.16, 24), label(gui, "Phrase", 0.27, 18)
	title, message = top, line
	return top, line
end

local function show(target: TextLabel, text: string, seconds: number)
	local token = (tokens[target] or 0) + 1
	tokens[target] = token
	target.Text = text
	task.delay(seconds, function()
		if tokens[target] == token then
			target.Text = ""
		end
	end)
end

local function onNotice(payload: any)
	if
		type(payload) ~= "table"
		or type(payload.key) ~= "string"
		or not Strings.has(payload.key)
	then
		return
	end
	local _, line = build()
	local args = if type(payload.args) == "table" then payload.args else {}
	show(line, Strings.get(payload.key, table.unpack(args)), MESSAGE_SECONDS)
end

local function onState(payload: any)
	if type(payload) ~= "table" or payload.closed then
		lastRoom = nil
		return
	end
	if type(payload.roomKey) == "string" and payload.roomKey ~= lastRoom then
		lastRoom = payload.roomKey
		show((build()), Strings.get(payload.roomKey), TITLE_SECONDS)
	end
end

local function translate(prompt: Instance)
	if not prompt:IsA("ProximityPrompt") then
		return
	end
	local action, object = prompt:GetAttribute("DonjonAction"), prompt:GetAttribute("DonjonObjet")
	if type(action) == "string" then
		prompt.ActionText = Strings.get(action)
	end
	if type(object) == "string" then
		prompt.ObjectText = Strings.get(object)
	end
end

local function guarded(name: string, callback: (any) -> ()): (any) -> ()
	return function(payload: any)
		local ok, err = (pcall :: any)(callback, payload)
		if not ok then
			warn(`[RobloxForge] DungeonController {name} : {tostring(err)}`)
		end
	end
end

function DungeonController.start()
	if started then
		return
	end
	started = true
	for _, prompt in CollectionService:GetTagged(PROMPT_TAG) do
		translate(prompt)
	end
	CollectionService:GetInstanceAddedSignal(PROMPT_TAG):Connect(translate)
	-- `listen` attend le remote : chacun dans son fil, pour ne pas retarder les autres contrôleurs.
	task.spawn(function()
		RemoteClient.listen("DungeonNotice", guarded("phrase", onNotice))
	end)
	task.spawn(function()
		RemoteClient.listen("DungeonState", guarded("état", onState))
	end)
	-- La fenêtre d'entrée et le bouton de sortie ; en erreur, les pierres restent utilisables comme avant.
	local ok, err = (pcall :: any)(function()
		require(script.Parent.FenetreDonjonController).start()
	end)
	if not ok then
		warn(`[RobloxForge] DungeonController fenêtre : {tostring(err)}`)
	end
end

return DungeonController
