--!strict
-- Hub des faits de jeu côté serveur. Les services signalent ce qui vient de se passer (monstre abattu,
-- récolte, coffre ouvert...) ; GameEvents calcule le plan avec shared/logic/GameEventMap, puis le transmet
-- à QuestService.notify (quêtes) et à RewardService.notifyStat (succès).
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
local ServerConfig = require(Shared.data.ServerConfig)

local GameEvents = {}

-- Renvoie le service voisin si son drapeau de fonctionnalité est activé, qu'il existe, se charge sans
-- erreur et expose la fonction demandée. Drapeau coupé = aucun effet, aucun chargement : le service n'a
-- alors jamais été démarré par init.server.lua, donc ne doit pas recevoir de fait de jeu.
local function serviceNamed(name: string, functionName: string, flag: string): any?
	if not ServerConfig.features[flag] then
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

-- Signale un fait de jeu. Les quêtes reçoivent leurs évènements dans l'ordre du plan, puis les succès.
-- Une erreur dans un destinataire est journalisée et n'empêche ni les autres destinataires ni le jeu.
function GameEvents.emit(player: Player, eventName: string, payload: any?)
	local plan, reason = GameEventMap.plan(eventName, payload)
	if plan == nil then
		-- Un service n'émet que des noms connus : toute autre raison est un bug d'appelant à signaler.
		warn("[GameEvents] fait refusé « " .. tostring(eventName) .. " » : " .. tostring(reason))
		return
	end

	local questService = serviceNamed("QuestService", "notify", "quests")
	if questService ~= nil then
		for _, signal in plan.quests do
			local ok, err = pcall(questService.notify, player, signal.name, signal.payload)
			if not ok then
				warn(
					"[GameEvents] quête « " .. signal.name .. " » en erreur : " .. tostring(err)
				)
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
