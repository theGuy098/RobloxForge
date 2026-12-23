--!strict
-- Hub des faits de jeu côté serveur. Les services signalent ce qui vient de se passer (monstre abattu,
-- récolte, coffre ouvert...) ; GameEvents calcule le plan avec shared/logic/GameEventMap, puis le transmet
-- à QuestService.receive et StoryService.receive (quêtes) et à RewardService.notifyStat (succès).
--
-- Contrat : les services appellent `pcall(GameEvents.emit, player, nom, charge)` APRÈS que leur action a
-- réussi. Si le drapeau de QuestService (`quests`) ou de RewardService (`rewards`) est coupé dans
-- ServerConfig, si le service est absent ou ne se charge pas, l'appel ne fait rien : le comportement de jeu
-- ne dépend jamais de ce hub, et tant que les drapeaux sont coupés, le hub est sans effet.
--
-- Pas de `require` au chargement pour QuestService et RewardService : ils sont résolus à chaque appel.
-- QuestService dépend de ProgressionService, lui-même appelé par les services de combat ; un require
-- direct créerait donc un cycle selon l'ordre de chargement.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameEventMap = require(Shared.logic.GameEventMap)
local WorldEventFlow = require(Shared.logic.WorldEventFlow)
local ServerConfig = require(Shared.data.ServerConfig)

local GameEvents = {}

-- Fait qui signale la mort d'un boss mondial. Il n'est pas un fait de quête : il va à WorldEventService.
local WORLD_KILL_EVENT = "kill"

-- Services qui font avancer des quêtes, dans l'ordre, avec leur drapeau.
local QUEST_RECEIVERS = {
	{ service = "QuestService", flag = "quests" },
	{ service = "StoryService", flag = "story" },
}

-- Renvoie le service voisin si son drapeau de fonctionnalité est activé, qu'il existe, se charge sans
-- erreur et expose la fonction demandée. Drapeau coupé = aucun effet, aucun chargement : le service n'a
-- alors jamais été démarré par init.server.lua, donc ne doit pas recevoir de fait de jeu.
local function serviceNamed(name: string, functionName: string, flag: string): any?
	if not (ServerConfig.features :: any)[flag] then
		return nil
	end
	local module = script.Parent:FindFirstChild(name)
	if module == nil then
		return nil
	end
	local ok, service = pcall(require, module)
	if not ok or type(service) ~= "table" or type(service[functionName]) ~= "function" then
		return nil
	end
	return service
end

-- Identifiants des boss mondiaux annoncés, lus dans le planning de WorldEventFlow (module pur, sans service).
local function announcedBossIds(): { string }
	local ids: { string } = {}
	for _, def in WorldEventFlow.bosses do
		table.insert(ids, def.id)
	end
	return ids
end

-- Enregistre la mort d'un boss mondial auprès de WorldEventService. Un monstre ordinaire, une charge mal
-- formée ou un boss non annoncé ne font rien : c'est le cas courant, pas une erreur. Le service n'est résolu
-- que si le drapeau worldEvents est activé ; l'appel est en pcall pour qu'un souci d'annonce ne bloque pas le combat.
local function recordWorldBossKill(payload: any)
	local enabled = ServerConfig.features.worldEvents == true
	local service = if enabled
		then serviceNamed("WorldEventService", "recordKill", "worldEvents")
		else nil
	local bossId = GameEventMap.worldBossKill(payload, announcedBossIds(), enabled, service ~= nil)
	if bossId == nil or service == nil then
		return
	end
	-- L'instant de la mort est l'heure UTC du serveur : WorldEventFlow compare cet instant aux créneaux UTC.
	local ok, err = pcall(service.recordKill, bossId, os.time())
	if not ok then
		warn(
			"[GameEvents] mort du boss mondial « " .. bossId .. " » en erreur : " .. tostring(err)
		)
	end
end

-- Signale un fait de jeu. Les quêtes reçoivent leurs évènements dans l'ordre du plan, puis les succès.
-- Une erreur dans un destinataire est journalisée et n'empêche ni les autres destinataires ni le jeu.
function GameEvents.emit(player: Player, eventName: string, payload: any?)
	if eventName == WORLD_KILL_EVENT then
		recordWorldBossKill(payload)
		return
	end
	local plan, reason = GameEventMap.plan(eventName, payload)
	if plan == nil then
		-- Un service n'émet que des noms connus : toute autre raison est un bug d'appelant à signaler.
		warn("[GameEvents] fait refusé « " .. tostring(eventName) .. " » : " .. tostring(reason))
		return
	end

	-- Tutoriel et ancien prologue (QuestService), puis histoire (StoryService) : chacun derrière son drapeau.
	for _, receiver in QUEST_RECEIVERS do
		local service = serviceNamed(receiver.service, "receive", receiver.flag)
		if service ~= nil then
			for _, signal in plan.quests do
				local ok, err = pcall(service.receive, player, signal.name, signal.payload)
				if not ok then
					warn(
						"[GameEvents] quête « "
							.. signal.name
							.. " » en erreur : "
							.. tostring(err)
					)
				end
			end
		end
	end

	local rewardService = serviceNamed("RewardService", "notifyStat", "rewards")
	if rewardService ~= nil then
		for _, signal in plan.stats do
			local ok, err =
				pcall(rewardService.notifyStat, player, signal.stat, signal.delta, signal.key)
			if not ok then
				warn(
					"[GameEvents] succès « " .. signal.stat .. " » en erreur : " .. tostring(err)
				)
			end
		end
	end
end

return GameEvents
