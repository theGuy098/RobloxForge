--!strict
-- Récompenses côté serveur : récompense quotidienne, succès et réputation. Le serveur décide de tout : le
-- client n'envoie que l'intention « réclamer », jamais le montant ni le jour. Les calculs (état suivant, gains,
-- plafonds) viennent de shared/logic/RewardFlow ; ce service applique le résultat au profil et via l'API
-- existante (écus par ProgressionService, matériaux par ForgeService).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AchievementData = require(Shared.data.AchievementData)
local ReputationData = require(Shared.data.ReputationData)
local Achievements = require(Shared.logic.Achievements)
local QuestFlow = require(Shared.logic.QuestFlow)
local RewardFlow = require(Shared.logic.RewardFlow)
local AuditLog = require(script.Parent.AuditLog)
local DataService = require(script.Parent.Parent.persistence.DataService)
local ForgeService = require(script.Parent.ForgeService)
local PlayerService = require(script.Parent.PlayerService)
local ProgressionService = require(script.Parent.ProgressionService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)

local RewardService = {}

-- Horloge injectable : les tests la remplacent par une valeur fixe. Toujours en secondes UTC (os.time).
RewardService.clock = os.time :: () -> number

-- Suivi des succès par joueur, gardé pendant la session. Chaque mise à jour recopie la sauvegarde
-- compacte dans le profil (data.achievements), qui est écrit automatiquement par DataService.
local trackers: { [Player]: any } = {}

local function trackerOf(player: Player, data: DataService.PlayerData): any
	local tracker = trackers[player]
	if tracker == nil then
		tracker = Achievements.new(AchievementData, data.achievements)
		trackers[player] = tracker
	end
	return tracker
end

-- Horloge de la cadence d'envoi de la progression des succès (secondes, monotone). Injectable pour les tests.
RewardService.progressClock = os.clock :: () -> number

-- Dernier envoi de la progression des succès, et envoi différé en attente, par joueur.
local progressSentAt: { [Player]: number } = {}
local progressPending: { [Player]: boolean } = {}

-- Progression de chaque succès, dans l'ordre des données. Le seuil est le prochain palier, ou le dernier
-- si tous les paliers sont acquis : le client affiche ainsi toujours une cible.
local function achievementRows(tracker: any): { any }
	local rows = {}
	for _, def in AchievementData.achievements do
		local progress = tracker:progress(def.id)
		if progress ~= nil then
			local lastTier = def.tiers[#def.tiers]
			table.insert(rows, {
				id = def.id,
				current = progress.current,
				target = progress.nextTarget or lastTier.target,
				obtained = progress.tiersUnlocked > 0,
			})
		end
	end
	return rows
end

-- Envoie la progression des succès maintenant, et note l'heure de l'envoi pour la cadence suivante.
local function sendProgress(player: Player, data: DataService.PlayerData)
	progressSentAt[player] = RewardService.progressClock()
	progressPending[player] = nil
	local rows = achievementRows(trackerOf(player, data))
	RemoteService.push(player, "AchievementProgress", {
		entries = QuestFlow.compactAchievements(rows),
	})
end

-- Demande un envoi de la progression. Si la cadence l'interdit, un seul envoi différé est programmé à
-- l'échéance : le dernier état est lu à ce moment-là, donc aucune mise à jour n'est perdue ni dupliquée.
local function requestProgress(player: Player, data: DataService.PlayerData)
	local now = RewardService.progressClock()
	local interval = QuestFlow.ACHIEVEMENT_PUSH_INTERVAL
	if QuestFlow.mayPush(progressSentAt[player], now, interval) then
		sendProgress(player, data)
		return
	end
	if progressPending[player] == true then
		return
	end
	progressPending[player] = true
	task.delay(QuestFlow.pushDelay(progressSentAt[player], now, interval), function()
		-- Joueur parti entre-temps (forget a effacé le suivi) : on n'envoie rien.
		if progressPending[player] ~= true or trackers[player] == nil then
			return
		end
		local current = DataService.get(player)
		if current ~= nil then
			sendProgress(player, current)
		end
	end)
end

local function pushDailyState(player: Player, data: DataService.PlayerData, now: number)
	RemoteService.push(player, "DailyRewardState", RewardFlow.snapshot(data.dailyReward, now))
end

type Reward = { ecus: number, materials: { [string]: number } }

-- Accorde les écus et les matériaux d'une récompense. Un matériau refusé est journalisé, sans annuler le reste.
local function grantDaily(player: Player, reward: Reward)
	if reward.ecus > 0 then
		ProgressionService.grant(player, 0, reward.ecus)
	end
	for materialId, count in reward.materials do
		if not ForgeService.addMaterial(player, materialId, count) then
			AuditLog.record(
				"reward_material_refused",
				{ userId = player.UserId, material = materialId, count = count },
				"warn"
			)
		end
	end
end

local function claimDaily(player: Player): { [string]: any }
	local data = DataService.get(player)
	if data == nil then
		return { ok = false, reason = "no_profile" }
	end
	local now = RewardService.clock()
	local outcome = RewardFlow.claimDaily(data.dailyReward, now)
	local reward = outcome.reward
	if not outcome.ok or reward == nil then
		pushDailyState(player, data, now)
		return { ok = false, reason = outcome.reason, secondsUntilNext = outcome.secondsUntilNext }
	end
	-- L'état est enregistré AVANT l'octroi : une récompense ne peut jamais être réclamée deux fois, même si
	-- l'octroi échoue en cours de route (la perte reste rare et journalisée, le doublon serait pire).
	data.dailyReward = outcome.state
	grantDaily(player, reward)
	AuditLog.record("daily_reward", {
		userId = player.UserId,
		streak = outcome.streak,
		ecus = reward.ecus,
	})
	pushDailyState(player, data, now)
	return { ok = true, reward = reward, streak = outcome.streak }
end

-- Signale une progression de succès. `statName` est une métrique d'AchievementData (ex. "monsters_killed") ;
-- `key` est optionnel pour les métriques par entité (ex. "boss_killed" + "vieux_crabe_roi").
-- Un succès déjà obtenu n'est jamais redonné : Achievements ne signale qu'un palier franchi pour la première fois.
function RewardService.notifyStat(player: Player, statName: string, delta: number, key: string?)
	local data = DataService.get(player)
	if data == nil then
		return
	end
	local tracker = trackerOf(player, data)
	local unlocks, reason = tracker:record(statName, delta, key)
	-- Une métrique sans succès est normale (la plupart des statistiques n'en ont pas) : seul un montant
	-- ou une clé invalide révèle un bug d'appelant, et seul celui-là est journalisé.
	if reason == "amount_invalid" or reason == "metric_invalid" or reason == "key_invalid" then
		AuditLog.record(
			"achievement_stat_refused",
			{ userId = player.UserId, metric = statName, reason = reason },
			"warn"
		)
	end
	if reason == "unknown_metric" then
		return
	end
	data.achievements = tracker:serialize()
	-- Un montant accepté peut avoir fait progresser un succès sans franchir de palier : on le signale au client.
	if reason == nil then
		requestProgress(player, data)
	end
	if #unlocks == 0 then
		return
	end

	local grant = RewardFlow.achievementGrant(unlocks)
	if grant.ecus > 0 then
		ProgressionService.grant(player, 0, grant.ecus)
	end
	for _, unlock in unlocks do
		RemoteService.push(player, "AchievementUnlocked", {
			id = unlock.id,
			tier = unlock.tier,
			ecus = unlock.ecus,
			title = unlock.title,
			cosmetic = unlock.cosmetic,
		})
	end
	AuditLog.record("achievement_unlocked", {
		userId = player.UserId,
		count = #unlocks,
		ecus = grant.ecus,
	})
end

-- Ajoute de la réputation dans une ville, selon une source de ReputationData.gains (quest, delivery, monster).
-- Renvoie le résultat sous forme de table, pour que l'appelant sache si un gain a été accordé.
function RewardService.addReputation(
	player: Player,
	cityId: string,
	source: string
): { [string]: any }
	local data = DataService.get(player)
	if data == nil then
		return { applied = 0, reason = "no_profile" }
	end
	local outcome = RewardFlow.reputationGain(
		ReputationData,
		data.reputation,
		cityId,
		source,
		RewardService.clock()
	)
	data.reputation = outcome.state
	if outcome.rankUp then
		AuditLog.record("reputation_rank_up", {
			userId = player.UserId,
			city = cityId,
			rank = outcome.rankAfter,
		})
	end
	return {
		applied = outcome.applied,
		reason = outcome.reason,
		rank = outcome.rankAfter,
		rankUp = outcome.rankUp,
	}
end

-- Envoie l'état de la récompense quotidienne au client. À appeler une fois le profil chargé.
function RewardService.pushInitial(player: Player)
	local data = DataService.get(player)
	if data ~= nil then
		pushDailyState(player, data, RewardService.clock())
		-- Première progression de la session : jamais envoyée auparavant, donc toujours permise.
		sendProgress(player, data)
	end
end

-- À appeler quand le joueur quitte : libère le suivi des succès et la cadence d'envoi de la session.
function RewardService.forget(player: Player)
	trackers[player] = nil
	progressSentAt[player] = nil
	progressPending[player] = nil
end

function RewardService.start()
	RemoteService.on("DailyRewardClaim", function(player: Player): any
		return claimDaily(player)
	end)
	-- Sans ces deux abonnements, l'état du jour n'est jamais envoyé : la fenêtre ne s'ouvre pas.
	PlayerService.onReady(function(player: Player)
		RewardService.pushInitial(player)
	end)
	PlayerService.onLeaving(RewardService.forget)
end

return RewardService
