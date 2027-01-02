--!strict
-- Réplique parlée du PNJ quand le joueur lui parle : salut, puis (de temps en temps) une phrase
-- de son métier. Les fichiers sont dans shared/data/NpcVoices.lua ; une ligne sans identifiant
-- d'asset reste muette (les audios s'envoient avec tools/assets/upload.py).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local NpcLines = require(Shared.data.NpcLines)
local NpcVoice = require(Shared.logic.NpcVoice)
local NpcVoices = require(Shared.data.NpcVoices)
local RemoteClient = require(script.Parent.RemoteClient)
local SonMixage = require(script.Parent.SonMixage)

local COOLDOWN = 20
local ROLE_CHANCE = 0.5

local NpcVoiceController = {}

local lastSpoken: { [string]: number } = {}
local female: { [string]: boolean } = {}
local current: Sound? = nil

for _, name in NpcLines.femaleNames do
	female[name] = true
end

local function isFemale(fullName: string): boolean
	local first = string.match(fullName, "^[^ ]+")
	return first ~= nil and female[first] == true
end

local function say(root: Instance?, line: NpcVoice.Line)
	if line.asset == "" then
		return
	end
	if current ~= nil then
		current:Destroy()
	end
	local sound = Instance.new("Sound")
	sound.SoundId = `rbxassetid://{line.asset}`
	sound.RollOffMaxDistance = 40
	sound.Volume = 0.9 * SonMixage.factor("voices")
	sound.Parent = root or Workspace
	sound.Ended:Connect(function()
		sound:Destroy()
	end)
	if line.start ~= nil then
		-- Réplique tirée d'une planche audio : on se place au bon endroit puis on coupe à la fin de la réplique.
		sound.TimePosition = line.start
		task.delay((line.length or 2) + 0.05, function()
			if sound.Parent ~= nil then
				sound:Destroy()
			end
		end)
	end
	sound:Play()
	SonMixage.announce("voice", line.length)
	current = sound
end

function NpcVoiceController.start()
	RemoteClient.listen("NpcOpen", function(view: any)
		local npcId: string = view.npcId
		local now = os.clock()
		if lastSpoken[npcId] ~= nil and now - lastSpoken[npcId] < COOLDOWN then
			return
		end
		lastSpoken[npcId] = now
		local archetype =
			NpcVoice.archetype(npcId, view.role, view.forge == true, isFemale(view.name))
		local voice = NpcVoice.voiceOf(NpcVoices, archetype, npcId)
		if voice == nil then
			return
		end
		local category = if math.random() < ROLE_CHANCE
			then NpcVoice.roleCategory(view.role, view.forge == true, archetype)
			else "salut"
		local line = NpcVoice.pick(voice, category, math.random())
		if line == nil then
			line = NpcVoice.pick(voice, "salut", math.random())
		end
		local folder = Workspace:FindFirstChild("Npcs")
		local model = folder and folder:FindFirstChild(npcId)
		local root = model and (model :: Model).PrimaryPart
		if line ~= nil then
			say(root, line)
		end
	end)
end

return NpcVoiceController
