--!strict
-- Quête principale et tutoriel côté serveur. C'est l'entrée unique des événements d'avancement :
-- `notify(player, eventName, payload)` est appelée par les autres services (combat, récolte, forge,
-- dialogue...). La logique vient de shared/logic/QuestFlow ; ce service ne fait que lire le profil,
-- appliquer les récompenses, écrire la sauvegarde et prévenir le client.
--
-- Anti-triche : le client ne peut jamais valider une étape. Il n'envoie que des intentions
-- (TutorialSkip, QuestTrack), validées par RemoteService puis contrôlées ici.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local QuestFlow = require(Shared.logic.QuestFlow)
local QuestJournal = require(Shared.logic.QuestJournal)
local RewardFlow = require(Shared.logic.RewardFlow)
local ConsumableData = require(Shared.data.ConsumableData)
local AuditLog = require(script.Parent.AuditLog)
local DataService = require(script.Parent.Parent.persistence.DataService)
local ForgeService = require(script.Parent.ForgeService)
local ProgressionService = require(script.Parent.ProgressionService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)
local TutorialService = require(script.Parent.TutorialService)
local ServerConfig = require(Shared.data.ServerConfig)
local ContinentData = require(Shared.data.ContinentData)
local MainQuestData = require(Shared.data.MainQuestData)
local NpcData = require(Shared.data.NpcData)
local Guide = require(Shared.logic.Guide)
local MainQuest = require(Shared.logic.MainQuest)
local NpcService = require(script.Parent.NpcService)
local GameEvents = require(script.Parent.GameEvents)

-- Quand l'histoire (StoryService) est allumée, elle remplace l'ancien prologue : ce service ne garde alors
-- que le tutoriel, et affiche dans le journal les quêtes que l'histoire lui fournit.
local storyOn = (ServerConfig.features :: any).story == true

-- Période de contrôle des délais du tutoriel : l'indice et le bouton « passer » apparaissent sans
-- qu'un événement de jeu soit nécessaire, donc le serveur doit pousser le changement lui-même.
local HEARTBEAT_SECONDS = 5
-- Attente maximale de la sauvegarde d'un joueur qui vient de se connecter.
local DATA_WAIT_TRIES = 60
local DATA_WAIT_SECONDS = 0.5

local QuestService = {}

-- Ce que l'histoire fournit à l'affichage (voir `useStory`).
type StoryView = {
	entries: (player: Player, data: any) -> { any },
	quest: (player: Player, data: any) -> any,
	target: (player: Player, data: any) -> Guide.Point?,
}
local story: StoryView? = nil

-- Un évènement peut en enchaîner d'autres (arrivée déjà faite, remise) : borne de sécurité.
local MAX_CHAIN = 8

local started = false
-- Dernier palier de tutoriel poussé à chaque joueur, pour ne pousser que lors d'un changement.
local lastStage: { [Player]: number } = {}

-- Avancement de départ : machine tutoriel (en mémoire) et intrigue du prologue (depuis le profil).
local function progressOf(player: Player, data: DataService.PlayerData): any
	return {
		plan = TutorialService.planOf(player, data),
		mainQuest = QuestFlow.mainFromSaved(data.mainQuest, data.level),
	}
end

-- Journal reconstruit à chaque fois depuis le prologue ; seule la quête suivie est stockée.
local function journalOf(player: Player, data: DataService.PlayerData): any
	if storyOn then
		local entries = if story ~= nil then story.entries(player, data) else {}
		return QuestJournal.new(entries, data.questJournal)
	end
	local mainState = QuestFlow.mainFromSaved(data.mainQuest, data.level)
	return QuestJournal.new(QuestFlow.journalEntries(mainState), data.questJournal)
end

-- Écrit l'avancement dans le profil : le seul endroit où `tutorial` et `mainQuest` sont modifiés.
local function commit(data: DataService.PlayerData, progress: any)
	TutorialService.commit(data, progress.plan)
	-- L'histoire garde elle-même son avancement dans le même champ : ne jamais l'écraser ici.
	if not storyOn then
		data.mainQuest = QuestFlow.mainToSaved(progress.mainQuest)
	end
end

-- Identifiants de consommables livrés : seuls ceux-ci peuvent entrer dans le stock d'un joueur.
local knownConsumables: { [string]: boolean } = {}
for _, consumable in ConsumableData.consumables do
	knownConsumables[consumable.id] = true
end

-- Applique une récompense. Les écus et l'XP passent par la progression ; les matériaux par la forge ; les
-- consommables entrent dans le stock du profil (`data.consumables`), sauvegardé avec le reste (correctif M1).
local function grantReward(player: Player, data: DataService.PlayerData, reward: any)
	local ok, err = pcall(function()
		if reward.xp > 0 or reward.ecus > 0 then
			ProgressionService.grant(player, reward.xp, reward.ecus)
		end
		for id, count in reward.materials do
			if not ForgeService.addMaterial(player, id, count) then
				AuditLog.record(
					"reward_material_refused",
					{ userId = player.UserId, material = id, count = count },
					"warn"
				)
			end
		end
	end)
	if not ok then
		AuditLog.record("reward_failed", { userId = player.UserId, error = tostring(err) }, "warn")
	end
	local stock, refused =
		RewardFlow.creditConsumables(data.consumables, reward.consumables, knownConsumables)
	data.consumables = stock
	for _, id in refused do
		AuditLog.record(
			"reward_consumable_refused",
			{ userId = player.UserId, consumable = id },
			"warn"
		)
	end
end

-- Guidage (drapeau `guide`) : cible de l'objectif courant, lieux découverts avec leur passeur, note de
-- niveau. Le client recalcule la direction en direct ; la cible et les lieux viennent d'ici, jamais du client.
local function passeurPoint(placeId: string): Guide.Point?
	local position = NpcService.positionOfId(placeId .. "_passeur")
	if position == nil then
		return nil
	end
	return { x = position.X, z = position.Z }
end

local function targetOf(objective: any): Guide.Point?
	if type(objective) ~= "table" or type(objective.target) ~= "string" then
		return nil
	end
	local lookup: Guide.Lookup = { places = {}, npcs = {}, zones = {} }
	for _, city in ContinentData.cities do
		lookup.places[city.id] = { x = city.x, z = city.z }
	end
	for _, region in ContinentData.regions do
		lookup.zones[region.id] = { x = region.x, z = region.z }
	end
	local position = NpcService.positionOfId(objective.target)
	if position ~= nil then
		lookup.npcs[objective.target] = { x = position.X, z = position.Z }
	end
	return Guide.targetOf(objective, lookup)
end

local function discoveredPlaces(data: any): { Guide.Place }
	local list: { Guide.Place } = {}
	local discovered: { [string]: boolean } = data.discovered or {}
	for _, city in ContinentData.cities do
		if discovered[city.id] == true then
			local place = NpcData.placeNames[city.id] or city.id
			table.insert(
				list,
				{
					id = city.id,
					name = place,
					x = city.x,
					z = city.z,
					passeur = passeurPoint(city.id),
				} :: any
			)
		end
	end
	return list
end

local function guideOf(player: Player, data: DataService.PlayerData, progress: any): any?
	if not ServerConfig.features.guide then
		return nil
	end
	if storyOn then
		local view = if story ~= nil then story.quest(player, data) else nil
		if story == nil or view == nil then
			return nil
		end
		return {
			label = view.label,
			target = story.target(player, data),
			places = discoveredPlaces(data),
			level = Guide.levelNote(view.level, (data :: any).level),
		}
	end
	local current = MainQuest.current(progress.mainQuest, MainQuestData)
	if current == nil then
		return nil
	end
	local quest = MainQuest.find(current.questId, MainQuestData)
	return {
		label = current.objective.label,
		target = targetOf(current.objective),
		places = discoveredPlaces(data),
		level = if quest ~= nil then Guide.levelNote(quest.level, (data :: any).level) else nil,
	}
end

-- Règle du trajet gratuit, branchée sur NpcService : vrai seulement si le lieu choisi est celui que le
-- guidage propose depuis la position réelle du joueur.
local function guidedRide(player: Player, placeId: string, position: Vector3): boolean
	local data = DataService.get(player)
	if data == nil then
		return false
	end
	local target: Guide.Point? = nil
	if storyOn then
		target = if story ~= nil then story.target(player, data) else nil
	else
		local progress = progressOf(player, data)
		local current = MainQuest.current(progress.mainQuest, MainQuestData)
		target = if current ~= nil then targetOf(current.objective) else nil
	end
	if target == nil then
		return false
	end
	return Guide.freeRide(
		placeId,
		target,
		{ x = position.X, z = position.Z },
		discoveredPlaces(data)
	)
end

-- Envoie la vue compacte au client, avec les messages à afficher.
local function pushState(player: Player, data: DataService.PlayerData, messages: { string })
	local progress = progressOf(player, data)
	local journal = journalOf(player, data)
	local view: any = QuestFlow.view(progress, journal:trackedLine())
	if storyOn then
		view.quest = if story ~= nil then story.quest(player, data) else nil
	end
	-- Journal complet et quête suivie : la liste est bornée et nettoyée par QuestFlow.compactJournal.
	local tracked = journal:tracked()
	local compact =
		QuestFlow.compactJournal(journal:entries(), if tracked ~= nil then tracked.id else nil)
	local payload = {
		tutorial = view.tutorial,
		quest = view.quest,
		tracked = view.tracked,
		journal = compact.journal,
		trackedId = compact.trackedId,
		messages = messages,
		guide = guideOf(player, data, progress),
	}
	RemoteService.push(player, "QuestState", payload)
	lastStage[player] = view.tutorial.stage
end

-- Après un évènement : une remise due au PNJ à qui l'on parle est faite (matériaux retirés d'abord, tout ou
-- rien, puis `deliveryDone`), et un objectif « aller à » est validé si le joueur y est déjà.
local function followUp(player: Player, eventName: string, payload: any, depth: number)
	local data = DataService.get(player)
	if data == nil or storyOn or depth >= MAX_CHAIN then
		return
	end
	local current = MainQuest.current(progressOf(player, data).mainQuest, MainQuestData)
	if current == nil then
		return
	end
	local talkingTo = if eventName == "talk" and type(payload) == "table"
		then payload.target
		else nil
	local due = QuestFlow.deliveryDue(
		current.objective,
		current.count,
		{ materials = data.materials, talkingTo = talkingTo }
	)
	if due ~= nil then
		if QuestFlow.takeMaterial(data.materials, due.item, due.amount) then
			ForgeService.pushInitial(player)
			GameEvents.emit(player, "deliveryDone", {
				target = current.objective.target,
				item = due.item,
				amount = due.amount,
			})
		end
		return
	end
	local name, standing =
		QuestFlow.standingEvent(current.objective, { places = NpcService.placesOf(player) })
	if name ~= nil and QuestService.notify(player, name, standing) then
		followUp(player, name, standing, depth + 1)
	end
end

-- Point d'entrée unique : un autre service signale un fait de jeu. Renvoie true si l'événement a été
-- pris en compte. Les noms et charges utiles acceptés sont décrits dans docs/quetes_integration.md.
function QuestService.notify(player: Player, eventName: string, payload: any): boolean
	local data = DataService.get(player)
	if data == nil then
		return false
	end
	if storyOn and QuestFlow.isQuestEvent(eventName) then
		return false
	end
	local progress = progressOf(player, data)
	local outcome = QuestFlow.apply(progress, eventName, payload)
	if not outcome.accepted then
		if outcome.reason == "invalid_payload" then
			AuditLog.record(
				"quest_event_rejected",
				{ userId = player.UserId, event = tostring(eventName) },
				"warn"
			)
		end
		return false
	end
	commit(data, outcome.progress)
	grantReward(player, data, outcome.reward)
	pushState(player, data, outcome.messages)
	return true
end

-- Reçu de GameEvents : l'évènement, puis ce qu'il rend possible (remise, arrivée déjà faite).
function QuestService.receive(player: Player, eventName: string, payload: any)
	QuestService.notify(player, eventName, payload)
	followUp(player, eventName, payload, 0)
end

-- Branche l'histoire sur l'affichage (journal, suivi, flèche). Appelé par StoryService au démarrage.
function QuestService.useStory(view: StoryView)
	story = view
end

-- Verse une récompense de quête (même chemin que l'ancien prologue). Appelé par StoryService.
function QuestService.reward(player: Player, reward: any)
	local data = DataService.get(player)
	if data ~= nil then
		grantReward(player, data, {
			xp = reward.xp or 0,
			ecus = reward.ecus or 0,
			materials = reward.materials or {},
			consumables = reward.consumables or {},
		})
	end
end

-- Renvoie l'état affiché, avec d'éventuels messages. L'histoire l'appelle après chaque progrès.
function QuestService.refresh(player: Player, messages: { string }?)
	local data = DataService.get(player)
	if data ~= nil then
		pushState(player, data, messages or {})
	end
end

-- Passe le tutoriel (« step » ou « tutorial ») à la demande du joueur.
local function onTutorialSkip(player: Player, choice: string)
	local data = DataService.get(player)
	if data == nil then
		return
	end
	local plan = TutorialService.planOf(player, data)
	local ok, _, message = QuestFlow.skip(plan, choice)
	if not ok then
		-- Un refus normal (délai non écoulé) n'est pas une tentative de triche : on ne le journalise pas.
		return
	end
	TutorialService.commit(data, plan)
	pushState(player, data, if message ~= nil then { message } else {})
end

-- Choisit la quête suivie. Chaîne vide : ne plus rien suivre. Une quête verrouillée est refusée.
local function onQuestTrack(player: Player, questId: string)
	local data = DataService.get(player)
	if data == nil then
		return
	end
	local journal = journalOf(player, data)
	if questId == "" then
		journal:untrack()
	else
		local ok, reason = journal:track(questId)
		if not ok then
			AuditLog.record(
				"quest_track_refused",
				{ userId = player.UserId, quest = questId, reason = reason },
				"warn"
			)
			return
		end
	end
	data.questJournal = journal:serialize()
	pushState(player, data, {})
end

-- Attend que la sauvegarde du joueur soit chargée, puis lui envoie son état initial.
local function announce(player: Player)
	task.spawn(function()
		for _ = 1, DATA_WAIT_TRIES do
			local data = DataService.get(player)
			if data ~= nil then
				pushState(player, data, {})
				return
			end
			if player.Parent ~= Players then
				return
			end
			task.wait(DATA_WAIT_SECONDS)
		end
	end)
end

-- Relance le contrôle des délais : un palier qui change (indice, bouton « passer ») est poussé.
-- Un joueur dont le contrôle échoue est journalisé, sans arrêter celui des autres (correctif M2).
local function checkPlayer(player: Player)
	local plan = TutorialService.peek(player)
	local data = DataService.get(player)
	if plan ~= nil and data ~= nil then
		local stage = plan:status().stage
		if stage ~= lastStage[player] then
			pushState(player, data, {})
		end
	end
end

local function heartbeat()
	while true do
		task.wait(HEARTBEAT_SECONDS)
		QuestFlow.forEachIsolated(Players:GetPlayers(), checkPlayer, function(player, message)
			AuditLog.record("heartbeat_failed", { userId = player.UserId, error = message }, "warn")
		end)
	end
end

function QuestService.start()
	assert(not started, "QuestService already started")
	started = true

	RemoteService.on("TutorialSkip", onTutorialSkip)
	RemoteService.on("QuestTrack", onQuestTrack)
	-- Trajet gratuit proposé par le guidage : branché seulement si le drapeau est actif.
	if ServerConfig.features.guide then
		NpcService.setGuidedRule(guidedRide)
	end

	Players.PlayerAdded:Connect(announce)
	for _, player in Players:GetPlayers() do
		announce(player)
	end

	-- Un joueur qui quitte ne laisse aucune machine ni aucun palier en mémoire.
	Players.PlayerRemoving:Connect(function(player: Player)
		TutorialService.forget(player)
		lastStage[player] = nil
	end)

	task.spawn(heartbeat)
end

return QuestService
