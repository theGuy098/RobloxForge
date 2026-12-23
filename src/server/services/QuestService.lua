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
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local QuestFlow = require(Shared.logic.QuestFlow)
local QuestJournal = require(Shared.logic.QuestJournal)
local RewardFlow = require(Shared.logic.RewardFlow)
local ConsumableData = require(Shared.data.ConsumableData)
local AuditLog = require(script.Parent.AuditLog)
local DataService = require(script.Parent.Parent.persistence.DataService)
local ForgeService = require(script.Parent.ForgeService)
local GameEvents = require(script.Parent.GameEvents)
local ProgressionService = require(script.Parent.ProgressionService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)
local TutorialService = require(script.Parent.TutorialService)
local ServerConfig = require(Shared.data.ServerConfig)
local ContinentData = require(Shared.data.ContinentData)
local MainQuestData = require(Shared.data.MainQuestData)
local NpcData = require(Shared.data.NpcData)
local Guide = require(Shared.logic.Guide)
local WorldPlaces = require(Shared.logic.WorldPlaces)
local MainQuest = require(Shared.logic.MainQuest)
local NpcService = require(script.Parent.NpcService)
local LocalZones = require(Shared.logic.LocalZones)
local QuestGuide = require(Shared.logic.QuestGuide)
local SideQuests = require(Shared.logic.SideQuests)
local SideQuestData = require(Shared.data.SideQuestData)
local Strings = require(Shared.data.Strings)
local WorldData = require(Shared.data.WorldData)

-- Période de contrôle des délais du tutoriel : l'indice et le bouton « passer » apparaissent sans
-- qu'un événement de jeu soit nécessaire, donc le serveur doit pousser le changement lui-même.
local HEARTBEAT_SECONDS = 5
-- Attente maximale de la sauvegarde d'un joueur qui vient de se connecter.
local DATA_WAIT_TRIES = 60
local DATA_WAIT_SECONDS = 0.5

-- Surveillance serveur des faits que aucun autre service n'émet : déplacement, arrivée dans un lieu, niveau.
-- Période de contrôle d'un joueur, en secondes (un contrôle ne coûte qu'une lecture de position).
local WATCH_SECONDS = 1.5
-- Distance parcourue (studs) à partir de laquelle le joueur « s'est déplacé » (étape du tutoriel).
local MOVED_DISTANCE = 6
-- Délai entre deux nouvelles tentatives de l'objectif « atteindre » tant que le joueur est dans le lieu :
-- un objectif tenté avant le niveau requis est ignoré, il doit être refait après la montée de niveau.
local REACH_RETRY_SECONDS = 10

local QuestService = {}

type Watch = {
	level: number?,
	place: string?,
	origin: Vector3?,
	moved: boolean,
	reachTriedAt: number,
	-- Empreinte des quêtes secondaires au dernier contrôle (voir QuestGuide.signature).
	sides: string?,
}

local started = false
local watches: { [Player]: Watch } = {}
-- Dernier palier de tutoriel poussé à chaque joueur, pour ne pousser que lors d'un changement.
local lastStage: { [Player]: number } = {}

-- Données du prologue selon le monde : continent (quêtes d'origine) ou monde local (variantes locales).
local mainDataByWorld: { [boolean]: any } = {}
local function mainData(): any
	local continent = WorldPlaces.isContinent(Workspace:FindFirstChild("World"))
	local data = mainDataByWorld[continent]
	if data == nil then
		data = MainQuestData.forWorld(continent)
		mainDataByWorld[continent] = data
	end
	return data
end
local function flowOptions(): any
	return { mainData = mainData() }
end

-- Avancement de départ : machine tutoriel (en mémoire) et intrigue du prologue (depuis le profil).
local function progressOf(player: Player, data: DataService.PlayerData): any
	return {
		plan = TutorialService.planOf(player, data),
		mainQuest = QuestFlow.mainFromSaved(data.mainQuest, data.level, flowOptions()),
	}
end

local sideQuests = SideQuests.new(SideQuestData)

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local root = if character ~= nil then character:FindFirstChild("HumanoidRootPart") else nil
	return if root ~= nil and root:IsA("BasePart") then root else nil
end

local function npcPoint(npcId: string): Guide.Point?
	local position = NpcService.positionOfId(npcId)
	return if position ~= nil then { x = position.X, z = position.Z } else nil
end

-- Objets du monde que le guidage montre : camps, gisements, forges. Relevés une fois (ils ne bougent pas), puis
-- relus tant que rien n'a été trouvé (le monde peut arriver après le service).
local campCache: { QuestGuide.Camp } = {}
local harvestCache: { [string]: { Vector3 } } = {}
local forgeCache: { Vector3 } = {}
local function scanWorld()
	local world = Workspace:FindFirstChild("World")
	if world == nil then
		return
	end
	if #campCache == 0 then
		local folder = world:FindFirstChild("Camps")
		for _, camp in (if folder ~= nil then folder:GetChildren() else {}) :: { Instance } do
			local level = camp:GetAttribute("Level")
			if camp:IsA("BasePart") and type(level) == "number" then
				table.insert(campCache, {
					key = camp.Name,
					x = camp.Position.X,
					z = camp.Position.Z,
					level = level,
					zone = LocalZones.ofCamp(camp.Name),
					-- Ni un boss ni une créature rare ne sont un bon endroit pour s'entraîner.
					boss = camp:GetAttribute("Boss") == true or camp:GetAttribute("Rare") == true,
				})
			end
		end
	end
	if next(harvestCache) == nil then
		local folder = world:FindFirstChild("Ressources")
		for _, node in (if folder ~= nil then folder:GetChildren() else {}) :: { Instance } do
			local core = if node:IsA("Model") then node.PrimaryPart else nil
			local kind = if core ~= nil then core:GetAttribute("Harvest") else nil
			local harvest = (WorldData.harvest :: any)[kind]
			if core ~= nil and harvest ~= nil then
				local list = harvestCache[harvest.material] or {}
				table.insert(list, core.Position)
				harvestCache[harvest.material] = list
			end
		end
	end
	if #forgeCache == 0 then
		for _, city in world:GetChildren() do
			for _, station in city:GetChildren() do
				if station.Name == "PosteForge" and station:IsA("Model") then
					table.insert(forgeCache, station:GetPivot().Position)
				end
			end
		end
	end
end

local function nearest(list: { Vector3 }?, from: Vector3?): Guide.Point?
	local best: Vector3? = nil
	local bestDistance = math.huge
	for _, position in (list or {}) :: { Vector3 } do
		local distance = if from ~= nil then (position - from).Magnitude else 0
		if best == nil or distance < bestDistance then
			best, bestDistance = position, distance
		end
	end
	return if best ~= nil then { x = best.X, z = best.Z } else nil
end

local function lookupFor(player: Player): QuestGuide.Lookup
	scanWorld()
	local root = rootOf(player)
	local from = if root ~= nil then root.Position else nil
	return {
		npc = npcPoint,
		harvest = function(material: string): Guide.Point?
			return nearest(harvestCache[material], from)
		end,
		forge = function(): Guide.Point?
			return nearest(forgeCache, from)
		end,
	}
end

local function npcName(npcId: string): string
	local npc = NpcData.byId[npcId]
	return if npc ~= nil then npc.name else npcId
end

local function npcPlace(npcId: string): string
	local npc = NpcData.byId[npcId]
	return if npc ~= nil then NpcData.placeNames[npc.place] or npc.place else ""
end

local guideTexts: QuestGuide.Texts = {
	kill = function(quest)
		if quest.hunt ~= nil then
			return Strings.get("quest_label_hunt", Strings.get("monster_" .. quest.hunt))
		end
		return Strings.get("quest_label_kill", quest.monsterLevel)
	end,
	harvest = function(quest)
		return Strings.get("quest_label_harvest", Strings.get("material_" .. quest.material))
	end,
	message = function(quest)
		return Strings.get("quest_label_message", npcName(quest.target), npcPlace(quest.target))
	end,
	back = function(npcId)
		return Strings.get("quest_label_back", npcName(npcId), npcPlace(npcId))
	end,
	pickup = function(npcId)
		return Strings.get("quest_label_pickup", npcName(npcId), npcPlace(npcId))
	end,
	train = function(level)
		return Strings.get("quest_label_train", level)
	end,
	titleKey = function(questId)
		local key = "quest_" .. questId .. "_title"
		return if Strings.has(key) then key else nil
	end,
}

local function sideState(data: DataService.PlayerData): any
	local state = (data :: any).quests
	return if type(state) == "table"
			and type(state.active) == "table"
			and type(state.done) == "table"
		then state
		else { active = {}, done = {} }
end

local function sideEntriesOf(player: Player, data: DataService.PlayerData): { any }
	return QuestGuide.sideEntries(
		SideQuestData.quests,
		sideQuests,
		sideState(data),
		(data :: any).level,
		(data :: any).materials or {},
		lookupFor(player),
		guideTexts
	)
end

-- Journal reconstruit à chaque fois : intrigue, puis quêtes secondaires. Seule la quête choisie est stockée.
-- Renvoie le journal et la quête réellement liée (le choix du joueur, sinon l'intrigue en cours).
local function journalOf(player: Player, data: DataService.PlayerData): (any, any?)
	local mainState = QuestFlow.mainFromSaved(data.mainQuest, data.level, flowOptions())
	local entries = QuestGuide.openTraining(
		QuestFlow.journalEntries(mainState, flowOptions()),
		mainState.current,
		mainState.level,
		guideTexts
	)
	-- Titres de l'intrigue de la place : le client les traduit par leur clé (quest_<id>_title). Ces textes sont ceux
	-- de la variante locale ; sur le continent les titres d'origine restent en français faute de clé.
	if not WorldPlaces.isContinent(Workspace:FindFirstChild("World")) then
		for _, entry in entries do
			if entry.source == "main" then
				entry.titleKey = guideTexts.titleKey(entry.id)
			end
		end
	end
	for _, entry in sideEntriesOf(player, data) do
		table.insert(entries, entry)
	end
	local saved = (data :: any).questJournal
	local chosen = if type(saved) == "table" and type(saved.tracked) == "string"
		then saved.tracked
		else nil
	local linked = QuestGuide.linked(entries, chosen, mainState.current)
	local journal =
		QuestJournal.new(entries, { tracked = if linked ~= nil then linked.id else nil })
	return journal, linked
end

-- Écrit l'avancement dans le profil : le seul endroit où `tutorial` et `mainQuest` sont modifiés.
local function commit(data: DataService.PlayerData, progress: any)
	TutorialService.commit(data, progress.plan)
	data.mainQuest = QuestFlow.mainToSaved(progress.mainQuest)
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

-- Vrai si le grand continent est chargé (attribut `Continent` sur Workspace.World, comme MapTeleportService).
local function isContinent(): boolean
	return WorldPlaces.isContinent(Workspace:FindFirstChild("World"))
end

-- Monde local : une zone de chasse du continent est montrée par la ville de la place qui lui répond
-- (« Grèves de Mareval » pour les Rives, bourg des Champs de Sel pour Brèchemoulin). Les autres zones
-- n'existent pas dans la place : pas de flèche plutôt qu'une flèche vers le vide.
local LOCAL_ZONE_CITY: { [string]: string } = {
	rives = "port_de_mareval",
	champs_de_sel = "brechemoulin",
}

local function targetOf(objective: any): Guide.Point?
	if type(objective) ~= "table" or type(objective.target) ~= "string" then
		return nil
	end
	local continent = isContinent()
	local lookup: Guide.Lookup = { places = {}, npcs = {}, zones = {} }
	for _, city in WorldPlaces.cities(continent) do
		lookup.places[city.id] = { x = city.x, z = city.z }
	end
	if continent then
		for _, region in ContinentData.regions do
			lookup.zones[region.id] = { x = region.x, z = region.z }
		end
	else
		for zoneId, cityId in LOCAL_ZONE_CITY do
			local place = lookup.places[cityId]
			if place ~= nil then
				lookup.zones[zoneId] = place
			end
		end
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
	for _, city in WorldPlaces.cities(isContinent()) do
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

-- Point à rejoindre pour la quête liée, principale ou secondaire.
local function linkedTarget(
	player: Player,
	data: DataService.PlayerData,
	progress: any,
	linked: any
): Guide.Point?
	local level = (data :: any).level
	local lookup = lookupFor(player)
	if linked.source == "side" then
		local quest = SideQuestData.byId[linked.id]
		if quest == nil then
			return nil
		end
		local status = if linked.ready then "ready" else linked.status
		return QuestGuide.sideTarget(quest, status, level, campCache, lookup)
	end
	if linked.training then
		local camp = QuestGuide.trainingCamp(campCache, level)
		return if camp ~= nil then { x = camp.x, z = camp.z } else nil
	end
	local current = MainQuest.current(progress.mainQuest, mainData())
	if current == nil then
		return nil
	end
	return QuestGuide.mainTarget(current.objective, level, campCache, lookup)
		or targetOf(current.objective)
end

local function guideOf(
	player: Player,
	data: DataService.PlayerData,
	progress: any,
	linked: any?
): any?
	if not ServerConfig.features.guide or linked == nil then
		return nil
	end
	return {
		questId = linked.id,
		source = linked.source,
		title = linked.title,
		titleKey = linked.titleKey,
		label = QuestJournal.objectiveLine(linked.label, linked.count, linked.required),
		target = linkedTarget(player, data, progress, linked),
		places = discoveredPlaces(data),
		level = if linked.training then nil else Guide.levelNote(linked.level, (data :: any).level),
	}
end

-- Règle du trajet gratuit, branchée sur NpcService : vrai seulement si le lieu choisi est celui que le
-- guidage propose depuis la position réelle du joueur.
local function guidedRide(player: Player, placeId: string, position: Vector3): boolean
	local data = DataService.get(player)
	if data == nil then
		return false
	end
	local _, linked = journalOf(player, data)
	if linked == nil then
		return false
	end
	return Guide.freeRide(
		placeId,
		linkedTarget(player, data, progressOf(player, data), linked),
		{ x = position.X, z = position.Z },
		discoveredPlaces(data)
	)
end

-- Envoie la vue compacte au client, avec les messages à afficher.
local function pushState(player: Player, data: DataService.PlayerData, messages: { string })
	local progress = progressOf(player, data)
	local journal, linked = journalOf(player, data)
	local view = QuestFlow.view(progress, journal:trackedLine(), flowOptions())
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
		guide = guideOf(player, data, progress, linked),
	}
	RemoteService.push(player, "QuestState", payload)
	lastStage[player] = view.tutorial.stage
end

-- Lieu (ville, relais) qui contient le point (x, z) dans le monde chargé, ou nil.
local function placeAt(x: number, z: number): string?
	local best: string? = nil
	local bestDistance = math.huge
	for _, place in WorldPlaces.cities(isContinent()) do
		local distance = math.sqrt((place.x - x) ^ 2 + (place.z - z) ^ 2)
		if distance <= place.radius and distance < bestDistance then
			best, bestDistance = place.id, distance
		end
	end
	return best
end

-- Point d'entrée unique : un autre service signale un fait de jeu. Renvoie true si l'événement a été
-- pris en compte. Les noms et charges utiles acceptés sont décrits dans docs/quetes_integration.md.
function QuestService.notify(player: Player, eventName: string, payload: any): boolean
	local data = DataService.get(player)
	if data == nil then
		return false
	end
	local progress = progressOf(player, data)
	local outcome = QuestFlow.apply(progress, eventName, payload, flowOptions())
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
	-- Étape de l'intrigue passée à « faite » par cet évènement : un fait de jeu par étape (succès « Premier
	-- chapitre »). Comparer avec l'état d'avant évite de recompter une étape déjà faite, quel que soit l'évènement.
	for questId in outcome.progress.mainQuest.done do
		if progress.mainQuest.done[questId] ~= true then
			pcall(GameEvents.emit, player, "questCompleted", { kind = "main" })
		end
	end
	-- Parler au destinataire d'une remise en cours remet le matériau : l'inventaire est débité ici, côté serveur.
	if eventName == "talk" and type(payload) == "table" and type(payload.target) == "string" then
		QuestService.deliverIfDue(player, payload.target)
	end
	return true
end

-- Remise de matériau de l'intrigue : si l'objectif courant est de remettre un matériau à ce PNJ, que le niveau
-- est atteint et que le stock suffit, le serveur débite le stock puis envoie l'évènement `deliver`.
-- Renvoie vrai si la remise a eu lieu.
function QuestService.deliverIfDue(player: Player, npcId: string): boolean
	local data = DataService.get(player)
	if data == nil then
		return false
	end
	local progress = progressOf(player, data)
	local current = MainQuest.current(progress.mainQuest, mainData())
	if current == nil then
		return false
	end
	local objective = current.objective
	local quest = MainQuest.find(current.questId, mainData())
	local item = objective.item
	if
		objective.type ~= "deliver"
		or objective.target ~= npcId
		or item == nil
		or quest == nil
		or progress.mainQuest.level < quest.level
	then
		return false
	end
	local needed = current.required - current.count
	local materials: { [string]: number } = (data :: any).materials
	local stock = materials[item] or 0
	if needed < 1 or stock < needed then
		return false
	end
	materials[item] = stock - needed
	if
		not QuestService.notify(player, "deliver", { target = npcId, item = item, amount = needed })
	then
		materials[item] = stock
		return false
	end
	ForgeService.pushInitial(player)
	return true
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

-- Geste d'interface signalé par le client (caméra, inventaire, carte) : transmis au tutoriel, sans récompense propre.
-- Seuls ces trois gestes viennent du client : tout autre nom (« attacked », « potionUsed »...) serait une étape validée
-- sans l'avoir faite, donc de l'XP gratuite.
local CLIENT_GESTURES: { [string]: boolean } = {
	cameraMoved = true,
	inventoryOpened = true,
	mapOpened = true,
}
local function onTutorialSignal(player: Player, eventName: string)
	if CLIENT_GESTURES[eventName] ~= true then
		AuditLog.record(
			"tutorial_signal_refused",
			{ userId = player.UserId, event = tostring(eventName) },
			"warn"
		)
		return
	end
	QuestService.notify(player, eventName, nil)
end

-- Récit de l'intrigue : quand le joueur parle au donneur de sa quête principale en cours (premier objectif), le PNJ
-- raconte la quête. Les clés (`quest_<id>_title`, `_line<n>`) servent au client pour traduire ; le texte français
-- reste en repli. Sur le continent les textes d'origine n'ont pas de clé : ils s'affichent tels quels.
local function storyFor(player: Player, npcId: string): any?
	local data = DataService.get(player)
	if data == nil then
		return nil
	end
	local progress = progressOf(player, data)
	local current = MainQuest.current(progress.mainQuest, mainData())
	local quest = if current ~= nil then MainQuest.find(current.questId, mainData()) else nil
	if quest == nil or current == nil or current.index ~= 1 or quest.giver ~= npcId then
		return nil
	end
	local keyed = not WorldPlaces.isContinent(Workspace:FindFirstChild("World"))
	local lineKeys: { string } = {}
	for index in quest.dialogue do
		local key = "quest_" .. quest.id .. "_line" .. index
		table.insert(lineKeys, if keyed and Strings.has(key) then key else "")
	end
	return {
		questId = quest.id,
		title = quest.title,
		titleKey = if keyed then guideTexts.titleKey(quest.id) else nil,
		level = quest.level,
		lines = quest.dialogue,
		lineKeys = lineKeys,
	}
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

-- Un contrôle : niveau (évènement `level`), premier déplacement (`moved`), entrée dans un lieu
-- (`zoneEntered:<id>`) et objectif « atteindre » du lieu où se tient le joueur (`reach`).
local function watchPlayer(player: Player)
	local data = DataService.get(player)
	local root = rootOf(player)
	if data == nil or root == nil then
		return
	end
	local watch = watches[player]
	if watch == nil then
		watch = { level = nil, place = nil, origin = nil, moved = false, reachTriedAt = 0 }
		watches[player] = watch
	end
	local level = (data :: any).level
	if type(level) == "number" and level ~= watch.level then
		-- Le premier relevé n'est pas un gain : l'état de l'intrigue est déjà reconstruit depuis le profil.
		local gained = watch.level ~= nil
		watch.level = level
		if gained then
			QuestService.notify(player, "level", { level = level })
		end
	end

	-- Quête prise, rendue, avancée par une chasse ou une récolte : le menu et le repère sont renvoyés aussitôt.
	local sides = QuestGuide.signature(sideEntriesOf(player, data))
	if sides ~= watch.sides then
		local first = watch.sides == nil
		watch.sides = sides
		if not first then
			pushState(player, data, {})
		end
	end

	local position = root.Position
	if watch.origin == nil then
		watch.origin = position
	elseif not watch.moved and (position - watch.origin).Magnitude >= MOVED_DISTANCE then
		watch.moved = true
		QuestService.notify(player, "moved", nil)
	end

	local place = placeAt(position.X, position.Z)
	if place ~= watch.place then
		watch.place = place
		watch.reachTriedAt = 0
		if place ~= nil then
			QuestService.notify(player, "zoneEntered:" .. place, nil)
		end
	end
	if place == nil then
		return
	end
	local current = MainQuest.current(progressOf(player, data).mainQuest, mainData())
	local now = os.clock()
	if
		current ~= nil
		and current.objective.type == "reach"
		and current.objective.target == place
		and now - watch.reachTriedAt >= REACH_RETRY_SECONDS
	then
		watch.reachTriedAt = now
		QuestService.notify(player, "reach", { target = place })
	end
end

local function watchLoop()
	while started do
		task.wait(WATCH_SECONDS)
		QuestFlow.forEachIsolated(Players:GetPlayers(), watchPlayer, function(player, message)
			AuditLog.record("watch_failed", { userId = player.UserId, error = message }, "warn")
		end)
	end
end

function QuestService.start()
	assert(not started, "QuestService already started")
	started = true

	RemoteService.on("TutorialSkip", onTutorialSkip)
	RemoteService.on("TutorialSignal", onTutorialSignal)
	RemoteService.on("QuestTrack", onQuestTrack)
	-- Trajet gratuit proposé par le guidage : branché seulement si le drapeau est actif.
	if ServerConfig.features.guide then
		NpcService.setGuidedRule(guidedRide)
	end
	NpcService.setStoryProvider(storyFor)

	Players.PlayerAdded:Connect(announce)
	for _, player in Players:GetPlayers() do
		announce(player)
	end

	-- Un joueur qui quitte ne laisse aucune machine ni aucun palier en mémoire.
	Players.PlayerRemoving:Connect(function(player: Player)
		TutorialService.forget(player)
		lastStage[player] = nil
		watches[player] = nil
	end)

	task.spawn(heartbeat)
	task.spawn(watchLoop)
end

return QuestService
