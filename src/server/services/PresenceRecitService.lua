--!strict
-- Présence des personnages d'histoire, propre à chaque joueur (drapeau `presenceRecit`, demande `story`).
-- Le serveur refuse l'interaction avec un absent (NpcService.setPresenceRule) et envoie au client seulement qui
-- cacher, parmi les personnages proches. Aucune règle ni quête ne part.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ServerConfig = require(Shared.data.ServerConfig)
local Textes = require(Shared.data.textes.PresenceRecit)
local Locale = require(Shared.logic.Locale)
local PresenceRecit = require(Shared.logic.PresenceRecit)
local StoryFlow = require(Shared.logic.StoryFlow)
local Presences = require(script.Parent.Parent.histoire.Presences)
local Recit = require(script.Parent.Parent.histoire.Chapitre2Recit) :: any
local DataService = require(script.Parent.Parent.persistence.DataService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)
local NpcService = require(script.Parent.NpcService) :: any

local PERIOD = 1
-- Au-delà de la distance d'apparition des personnages (NpcData.streaming) : l'état arrive avant qu'on les voie bien.
local SEND_RADIUS = 400

local PresenceRecitService = {}

local sent: { [Player]: string } = {}

local function regleDe(player: Player, npcId: string): PresenceRecit.Regle?
	local data = DataService.get(player) :: any
	if data == nil or Presences[npcId] == nil then
		return nil
	end
	local state = StoryFlow.load(Recit, data.mainQuest)
	return PresenceRecit.etat(Presences, npcId, {
		quete = state.current,
		objectif = state.index,
		drapeaux = data.storyFlags,
	})
end

-- Réponse à NpcService : nil = présent ; false = personne ; table = la forge, sans le forgeron.
local function rule(player: Player, npcId: string): any
	local regle = regleDe(player, npcId)
	if regle == nil then
		return nil
	end
	local shown = PresenceRecit.affichage(regle)
	if shown == "ici" then
		return nil
	elseif shown == "cache" then
		return false
	end
	local langue =
		Locale.resolve(player:GetAttribute("Language") :: any, Locale.SUPPORTED, player.LocaleId)
	local texts = if langue == "en" then Textes.en else Textes.fr
	return {
		name = texts.presence_forge,
		job = texts.presence_forge_metier,
		text = texts.presence_forge_texte,
		textKey = "presence_forge_texte",
	}
end

local function push(player: Player)
	local folder = Workspace:FindFirstChild("Npcs")
	local character = player.Character
	if folder == nil or character == nil then
		return
	end
	local at = character:GetPivot().Position
	local states: { [string]: string } = {}
	local parts: { string } = {}
	for npcId in Presences do
		local model = folder:FindFirstChild(npcId)
		if
			model ~= nil
			and model:IsA("Model")
			and (model:GetPivot().Position - at).Magnitude <= SEND_RADIUS
		then
			local regle = regleDe(player, npcId)
			if regle ~= nil then
				states[npcId] = PresenceRecit.affichage(regle)
				table.insert(parts, npcId .. "=" .. states[npcId])
			end
		end
	end
	table.sort(parts)
	local signature = table.concat(parts, ",")
	if signature ~= "" and sent[player] ~= signature then
		RemoteService.push(player, "PresenceState", states)
	end
	sent[player] = signature
end

function PresenceRecitService.start()
	local features = ServerConfig.features :: any
	if features.presenceRecit ~= true or features.story ~= true then
		return
	end
	if NpcService.setPresenceRule == nil then
		-- Sans le refus côté serveur, on ne cache rien.
		warn("[RobloxForge] presenceRecit : branchement de NpcService manquant")
		return
	end
	NpcService.setPresenceRule(rule)
	Players.PlayerRemoving:Connect(function(player: Player)
		sent[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(PERIOD)
			for _, player in Players:GetPlayers() do
				push(player)
			end
		end
	end)
end

return PresenceRecitService
