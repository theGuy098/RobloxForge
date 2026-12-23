--!strict
-- Pont pur entre les événements du jeu et les deux avancements de départ : le tutoriel (TutorialPlan)
-- et l'intrigue du prologue (MainQuest). `apply` route un nom d'événement vers la bonne progression et
-- renvoie les récompenses et les messages à afficher. Aucun service Roblox ici : le serveur applique
-- le résultat (voir src/server/services/QuestService.lua).
--
-- Les noms d'événements ne se chevauchent pas : « gather » (intrigue) et « gathered » (tutoriel),
-- « craft » et « crafted »... Un même geste de jeu qui compte pour les deux envoie donc deux événements.

-- Chargement d'un module voisin, dans Roblox comme dans les tests Lune.
local function load(group: string, name: string): any
	if game ~= nil then
		return (require :: any)((script :: any).Parent.Parent[group][name])
	end
	return (require :: any)("../" .. group .. "/" .. name)
end

local ItemStats = load("logic", "ItemStats")
local MainQuest = load("logic", "MainQuest")
local TutorialData = load("data", "TutorialData")
local MainQuestData = load("data", "MainQuestData")

export type Reward = {
	xp: number,
	ecus: number,
	materials: { [string]: number },
	consumables: { [string]: number },
}

-- État de l'intrigue du prologue, niveau compris (le niveau vient du profil, pas de la sauvegarde).
export type MainState = {
	current: string?,
	index: number,
	count: number,
	done: { [string]: boolean },
	level: number,
}

-- Avancement complet d'un joueur. `plan` est une machine TutorialPlan, mutée en place (elle garde les
-- délais d'indice). `mainQuest` est renvoyé neuf à chaque événement : l'état reçu n'est jamais muté.
export type Progress = {
	plan: any,
	mainQuest: MainState,
}

export type Options = {
	tutorialData: any?,
	mainData: any?,
}

export type Outcome = {
	accepted: boolean,
	-- Raison d'un refus : « unknown_event », « invalid_payload », « invalid_choice » ou raison de passage.
	reason: string?,
	progress: Progress,
	-- Récompenses accordées par cet événement seulement (zéro si rien ne vient d'être accompli).
	reward: Reward,
	-- Messages à afficher au joueur, en français, dans l'ordre des évènements.
	messages: { string },
}

-- Vue compacte envoyée au client (remote QuestState). Ne contient aucune donnée de sauvegarde brute.
export type View = {
	tutorial: {
		finished: boolean,
		skipped: boolean,
		stage: number,
		hint: string?,
		canSkipStep: boolean,
		step: { id: string, title: string, pc: string, touch: string }?,
	},
	quest: {
		questId: string,
		title: string,
		index: number,
		total: number,
		label: string,
		count: number,
		required: number,
	}?,
	tracked: string?,
}

-- Événements de l'intrigue : tout autre nom relève du tutoriel.
local QUEST_EVENTS = { "talk", "reach", "kill", "gather", "craft", "deliver", "level" }
local SKIP_CHOICES = { "step", "tutorial" }
local ZONE_PREFIX = "zoneEntered:"

-- Bornes des charges utiles : elles protègent les calculs et les messages d'un contenu trop grand.
local MAX_IDENTIFIER_LENGTH = 64
local MAX_AMOUNT = 1000
local MAX_LEVEL = 9999

local QuestFlow = {}

local function emptyReward(): Reward
	return { xp = 0, ecus = 0, materials = {}, consumables = {} }
end

local function addCounts(total: { [string]: number }, extra: { [string]: number }?)
	if extra == nil then
		return
	end
	for id, count in extra do
		total[id] = (total[id] or 0) + count
	end
end

-- Additionne une récompense à un total. Les champs absents comptent pour zéro.
local function addReward(total: Reward, extra: any)
	if typeof(extra) ~= "table" then
		return
	end
	total.xp += extra.xp or 0
	total.ecus += extra.ecus or 0
	addCounts(total.materials, extra.materials)
	addCounts(total.consumables, extra.consumables)
end

-- Entier fini et borné. Un nombre NaN, infini ou fractionnaire est refusé.
local function isInteger(value: any, min: number, max: number): boolean
	return typeof(value) == "number"
		and value == value
		and value == math.floor(value)
		and value >= min
		and value <= max
end

local function isIdentifier(value: any): boolean
	return typeof(value) == "string" and value ~= "" and #(value :: string) <= MAX_IDENTIFIER_LENGTH
end

-- Vérifie la forme d'une charge utile venant du serveur (ou d'un test). Une charge absente est valide.
local function validPayload(payload: any): boolean
	if payload == nil then
		return true
	end
	if typeof(payload) ~= "table" then
		return false
	end
	local fields = payload :: { [string]: any }
	if fields.target ~= nil and not isIdentifier(fields.target) then
		return false
	end
	for _, key in { "item", "species", "region", "kind", "value" } do
		if fields[key] ~= nil and not isIdentifier(fields[key]) then
			return false
		end
	end
	if fields.amount ~= nil and not isInteger(fields.amount, 1, MAX_AMOUNT) then
		return false
	end
	if fields.level ~= nil and not isInteger(fields.level, 1, MAX_LEVEL) then
		return false
	end
	return true
end

-- Vrai si le nom appartient au tutoriel : un événement fixe, ou « zoneEntered:<identifiant> ».
local function isTutorialTrigger(name: string, tutorialData: any): boolean
	if string.sub(name, 1, #ZONE_PREFIX) == ZONE_PREFIX then
		return #name > #ZONE_PREFIX
	end
	return table.find(tutorialData.fixedTriggers, name) ~= nil
end

-- Entier affiché sans décimale (les récompenses sont déjà entières, ceci protège l'affichage).
local function show(value: number): string
	return tostring(math.floor(value))
end

local function newOutcome(progress: Progress): Outcome
	return {
		accepted = false,
		reason = nil,
		progress = { plan = progress.plan, mainQuest = progress.mainQuest },
		reward = emptyReward(),
		messages = {},
	}
end

-- Tutoriel : relaie l'événement à la machine d'état. Les étapes validées donnent leur récompense.
local function applyTutorial(outcome: Outcome, eventName: string, payload: { [string]: any })
	local plan = outcome.progress.plan
	local wasFinished = plan:isFinished()
	local result = plan:onEvent(eventName, { target = payload.target })
	outcome.accepted = true
	for _, step in result.completedSteps do
		addReward(outcome.reward, step.reward)
		table.insert(
			outcome.messages,
			"Tutoriel : " .. step.title .. " (+" .. show(step.reward.xp) .. " XP)"
		)
	end
	if not wasFinished and result.finished then
		table.insert(outcome.messages, "Tutoriel terminé. Les quêtes t'attendent.")
	end
end

-- Intrigue : fait avancer le prologue, puis traduit chaque changement en récompense et en message.
local function applyQuest(
	outcome: Outcome,
	eventName: string,
	payload: { [string]: any },
	mainData: any
)
	local event = {
		type = eventName,
		target = payload.target,
		species = payload.species,
		region = payload.region,
		item = payload.item,
		amount = payload.amount,
		level = payload.level,
	}
	local nextState, changes = MainQuest.advance(outcome.progress.mainQuest, event, mainData)
	outcome.accepted = true
	outcome.progress = { plan = outcome.progress.plan, mainQuest = nextState }
	for _, change in changes do
		if change.kind == "objectiveDone" then
			local quest = MainQuest.find(change.questId, mainData)
			local objective = if quest ~= nil then quest.objectives[change.index] else nil
			if objective ~= nil then
				table.insert(outcome.messages, "Objectif accompli : " .. objective.label)
			end
		elseif change.kind == "questDone" then
			addReward(outcome.reward, change.reward)
			local quest = MainQuest.find(change.questId, mainData)
			local title = if quest ~= nil then quest.title else change.questId
			table.insert(
				outcome.messages,
				"Quête terminée : "
					.. title
					.. " (+"
					.. show(change.reward.xp)
					.. " XP, +"
					.. show(change.reward.ecus)
					.. " écus)"
			)
		elseif change.kind == "questStarted" then
			local quest = MainQuest.find(change.questId, mainData)
			if quest ~= nil then
				table.insert(outcome.messages, "Nouvelle quête : " .. quest.title)
			end
		elseif change.kind == "chapterDone" then
			table.insert(outcome.messages, "Le prologue est terminé. La suite t'attend.")
		end
	end
end

-- Vrai si cet évènement relève de l'intrigue (et non du tutoriel).
function QuestFlow.isQuestEvent(eventName: any): boolean
	return table.find(QUEST_EVENTS, eventName) ~= nil
end

-- Fait avancer tout l'avancement avec un événement. `options` (facultatif) remplace les données par
-- défaut : utile aux tests. Un événement refusé ne modifie rien et renvoie la raison.
function QuestFlow.apply(
	progress: Progress,
	eventName: any,
	payload: any,
	options: Options?
): Outcome
	local outcome = newOutcome(progress)
	local tutorialData = if options ~= nil and options.tutorialData ~= nil
		then options.tutorialData
		else TutorialData
	local mainData = if options ~= nil and options.mainData ~= nil
		then options.mainData
		else MainQuestData

	if typeof(eventName) ~= "string" or eventName == "" then
		outcome.reason = "unknown_event"
		return outcome
	end
	if not validPayload(payload) then
		outcome.reason = "invalid_payload"
		return outcome
	end
	local fields = (payload or {}) :: { [string]: any }

	if table.find(QUEST_EVENTS, eventName) ~= nil then
		applyQuest(outcome, eventName, fields, mainData)
		return outcome
	end
	if not isTutorialTrigger(eventName, tutorialData) then
		outcome.reason = "unknown_event"
		return outcome
	end
	applyTutorial(outcome, eventName, fields)
	return outcome
end

-- Ce que le serveur sait du joueur en ce moment, pour les objectifs déjà remplis quand ils commencent.
export type Standing = {
	-- Lieux où se trouve le joueur en ce moment.
	places: { [string]: boolean }?,
	-- Matériaux possédés, et PNJ à qui le joueur vient de parler (remise).
	materials: { [string]: number }?,
	talkingTo: string?,
}

-- Exemplaires possédés d'un matériau, toutes raretés confondues (une remise prend d'abord le plus commun).
function QuestFlow.countMaterial(materials: { [string]: number }, item: string): number
	local total = 0
	for _, rarity in ItemStats.rarityOrder do
		total += materials[ItemStats.materialKey(item, rarity)] or 0
	end
	return total
end

-- Un objectif « aller à » dont on est déjà sur place : renvoie l'évènement à rejouer, sinon nil. Sans cela,
-- un joueur déjà dans la ville attendue devrait en sortir et y revenir.
function QuestFlow.standingEvent(objective: any, standing: Standing): (string?, any)
	if
		objective ~= nil
		and objective.type == "reach"
		and standing.places ~= nil
		and standing.places[objective.target] == true
	then
		return "reach", { target = objective.target }
	end
	return nil, nil
end

-- Remise due à ce PNJ : le joueur lui parle et a tout ce qu'il faut. Renvoie le matériau et la quantité à
-- retirer, ou nil. Ne retire rien : le service le fait d'un coup, juste avant d'émettre `deliveryDone`.
function QuestFlow.deliveryDue(
	objective: any,
	count: number,
	standing: Standing
): { item: string, amount: number }?
	if objective == nil or objective.type ~= "deliver" or objective.item == nil then
		return nil
	end
	if standing.talkingTo == nil or standing.talkingTo ~= objective.target then
		return nil
	end
	local missing = MainQuest.required(objective) - count
	local owned = QuestFlow.countMaterial(standing.materials or {}, objective.item)
	if missing < 1 or owned < missing then
		return nil
	end
	return { item = objective.item, amount = missing }
end

-- Retire `amount` exemplaires de `item`, tout ou rien. Une pile vidée disparaît (pas de clé à zéro).
function QuestFlow.takeMaterial(
	materials: { [string]: number },
	item: string,
	amount: number
): boolean
	if amount < 1 or amount ~= math.floor(amount) then
		return false
	end
	if QuestFlow.countMaterial(materials, item) < amount then
		return false
	end
	local left = amount
	for _, rarity in ItemStats.rarityOrder do
		local key = ItemStats.materialKey(item, rarity)
		local taken = math.min(left, materials[key] or 0)
		if taken > 0 then
			left -= taken
			if materials[key] == taken then
				(materials :: any)[key] = nil
			else
				materials[key] -= taken
			end
		end
	end
	return true
end

-- Passe le tutoriel : « step » passe l'étape en cours (refusé tant que le bouton n'est pas proposé),
-- « tutorial » arrête tout le tutoriel. Aucune récompense : passer n'est jamais rentable.
-- Renvoie (accepté, raison, message).
function QuestFlow.skip(plan: any, choice: any): (boolean, string?, string?)
	if typeof(choice) ~= "string" or table.find(SKIP_CHOICES, choice) == nil then
		return false, "invalid_choice", nil
	end
	local wasFinished = plan:isFinished()
	if choice == "tutorial" then
		plan:skip()
		return true, nil, "Tutoriel passé. Les quêtes restent disponibles."
	end
	local ok, reason = plan:skipStep()
	if not ok then
		return false, reason or "refused", nil
	end
	if not wasFinished and plan:isFinished() then
		return true, nil, "Étape passée, sans récompense. Tutoriel terminé."
	end
	return true, nil, "Étape passée, sans récompense."
end

-- Reconstruit l'intrigue du prologue depuis le profil. `saved` vient de `profile.mainQuest` ; un
-- profil neuf (index 0) démarre à la première quête. Un état abîmé est rejeté champ par champ.
function QuestFlow.mainFromSaved(saved: any, level: any, options: Options?): MainState
	local mainData = if options ~= nil and options.mainData ~= nil
		then options.mainData
		else MainQuestData
	local safeLevel = if isInteger(level, 1, MAX_LEVEL) then level else 1
	local index = if typeof(saved) == "table" then saved.index else nil
	if typeof(index) ~= "number" or index < 1 then
		local fresh = MainQuest.newState(mainData)
		fresh.level = safeLevel
		return { current = fresh.current, index = 1, count = 0, done = {}, level = safeLevel }
	end

	local done: { [string]: boolean } = {}
	if typeof(saved.done) == "table" then
		for id, value in saved.done do
			if typeof(id) == "string" and value == true then
				done[id] = true
			end
		end
	end
	local count = if typeof(saved.count) == "number" and saved.count >= 0
		then math.floor(saved.count)
		else 0
	-- Une quête ajoutée à la chaîne depuis la sauvegarde (insertion ou prolongement) est rattrapée ici, sans rien
	-- retirer à `done` : voir MainQuest.reconcile.
	return MainQuest.reconcile({
		current = if typeof(saved.current) == "string" then saved.current else nil,
		index = math.floor(index),
		count = count,
		done = done,
		level = safeLevel,
	}, mainData)
end

-- Forme sauvegardée de l'intrigue : le niveau n'est pas stocké ici (il appartient au profil).
function QuestFlow.mainToSaved(state: MainState): {
	current: string?,
	index: number,
	count: number,
	done: { [string]: boolean },
}
	return {
		current = state.current,
		index = state.index,
		count = state.count,
		done = table.clone(state.done),
	}
end

-- Entrées du journal pour les quêtes du prologue (format de QuestJournal.new). Une quête n'est suivable
-- que si son niveau est atteint : les autres sont « locked ».
function QuestFlow.journalEntries(mainState: MainState, options: Options?): { any }
	local mainData = if options ~= nil and options.mainData ~= nil
		then options.mainData
		else MainQuestData
	local entries = {}
	for _, quest in mainData.quests do
		local entry: { [string]: any } = {
			id = quest.id,
			source = "main",
			title = quest.title,
			level = quest.level,
			status = "locked",
			xp = quest.reward.xp,
			ecus = quest.reward.ecus,
		}
		if mainState.done[quest.id] == true then
			entry.status = "done"
		elseif mainState.current == quest.id and mainState.level >= quest.level then
			entry.status = "active"
			local objective = quest.objectives[mainState.index]
			if objective ~= nil then
				entry.label = objective.label
				entry.count = mainState.count
				entry.required = MainQuest.required(objective)
			end
		end
		table.insert(entries, entry)
	end
	return entries
end

-- Vue compacte pour le client : étape du tutoriel avec son indice, objectif de quête, ligne de suivi.
function QuestFlow.view(progress: Progress, trackedLine: string?, options: Options?): View
	local plan = progress.plan
	local status = plan:status()
	local step = plan:current()
	local mainData = if options ~= nil and options.mainData ~= nil
		then options.mainData
		else MainQuestData

	local questView = nil
	local current = MainQuest.current(progress.mainQuest, mainData)
	if current ~= nil then
		questView = {
			questId = current.questId,
			title = current.title,
			index = current.index,
			total = current.total,
			label = current.objective.label,
			count = current.count,
			required = current.required,
		}
	end

	return {
		tutorial = {
			finished = plan:isFinished(),
			skipped = plan:isSkipped(),
			stage = status.stage,
			hint = status.hint,
			canSkipStep = status.canSkipStep,
			step = if step ~= nil
				then { id = step.id, title = step.title, pc = step.pc, touch = step.touch }
				else nil,
		},
		quest = questView,
		tracked = trackedLine,
	}
end

-- ---------------------------------------------------------------------------------------------
-- État complet envoyé au client : journal de quêtes, quête suivie et progression des succès.
-- Toutes les listes sont bornées et nettoyées ici, car elles viennent de la sauvegarde du joueur.
-- ---------------------------------------------------------------------------------------------

-- Nombre maximal de quêtes dans le journal transmis (le journal complet reste côté serveur).
QuestFlow.MAX_JOURNAL_ENTRIES = 50
-- Nombre maximal de lignes de progression de succès transmises en une fois.
QuestFlow.MAX_ACHIEVEMENT_ENTRIES = 300
-- Longueur maximale, en caractères, d'un titre, d'un libellé d'objectif ou d'un message.
QuestFlow.MAX_TEXT_CHARS = 80
-- Intervalle minimal entre deux envois de la progression des succès à un même joueur, en secondes.
-- Il protège le remote : un joueur qui enchaîne les actions ne fait pas partir un envoi par action.
QuestFlow.ACHIEVEMENT_PUSH_INTERVAL = 2

-- Plafond des compteurs de progression. Au-delà, la valeur est aberrante et la ligne est écartée.
local MAX_PROGRESS = 1000000
local JOURNAL_SOURCES = { "main", "side", "periodic" }
local JOURNAL_STATUSES = { "available", "active", "locked", "done" }
local JOURNAL_PERIODS = { "daily", "weekly" }

-- Tronque un texte à `maxChars` caractères, et non à `maxChars` octets : un accent ne doit jamais être
-- coupé en deux. Renvoie nil si la chaîne n'est pas de l'UTF-8 valide, ce qui évite de transmettre un
-- texte illisible au client.
local function clipText(value: any, maxChars: number): string?
	if typeof(value) ~= "string" then
		return nil
	end
	local length = utf8.len(value)
	if length == nil then
		return nil
	end
	if length <= maxChars then
		return value
	end
	-- Octet de départ du caractère qui suit la limite : tout ce qui précède tient dans la limite.
	local cut = utf8.offset(value, maxChars + 1) or (#value + 1)
	return string.sub(value, 1, cut - 1)
end

-- Ligne compacte d'une quête. Une quête sans identifiant, sans titre ou au statut inconnu est écartée.
-- Les champs facultatifs mal typés sont simplement omis : la quête reste affichable.
local function compactEntry(entry: any): { [string]: any }?
	if typeof(entry) ~= "table" then
		return nil
	end
	local fields = entry :: { [string]: any }
	local title = clipText(fields.title, QuestFlow.MAX_TEXT_CHARS)
	if not isIdentifier(fields.id) or title == nil or title == "" then
		return nil
	end
	if table.find(JOURNAL_SOURCES, fields.source) == nil then
		return nil
	end
	if table.find(JOURNAL_STATUSES, fields.status) == nil then
		return nil
	end

	local compact: { [string]: any } = {
		id = fields.id,
		source = fields.source,
		title = title,
		-- Niveau absent ou aberrant : 0, ce qui classe la quête au début sans la rendre fausse.
		level = if isInteger(fields.level, 0, MAX_LEVEL) then fields.level else 0,
		status = fields.status,
	}
	if typeof(fields.label) == "string" then
		compact.label = clipText(fields.label, QuestFlow.MAX_TEXT_CHARS)
	end
	if isInteger(fields.count, 0, MAX_PROGRESS) then
		compact.count = fields.count
	end
	if isInteger(fields.required, 1, MAX_PROGRESS) then
		compact.required = fields.required
	end
	if table.find(JOURNAL_PERIODS, fields.period) ~= nil then
		compact.period = fields.period
	end
	-- Clé de titre (le client traduit), récompense à montrer, quête prête à rendre, montée de niveau conseillée.
	if isIdentifier(fields.titleKey) then
		compact.titleKey = fields.titleKey
	end
	if isInteger(fields.xp, 0, MAX_PROGRESS) then
		compact.xp = fields.xp
	end
	if isInteger(fields.ecus, 0, MAX_PROGRESS) then
		compact.ecus = fields.ecus
	end
	if fields.ready == true then
		compact.ready = true
	end
	if fields.training == true then
		compact.training = true
	end
	return compact
end

-- Journal compact et quête suivie, prêts pour le remote QuestState. `entries` est la liste triée par
-- QuestJournal (quête suivie d'abord) : la borne garde donc toujours la quête suivie si elle existe.
-- L'identifiant suivi n'est renvoyé que s'il figure dans la liste envoyée, pour que le client ne pointe
-- jamais vers une quête absente.
function QuestFlow.compactJournal(
	entries: any,
	trackedId: any
): { journal: { any }, trackedId: string? }
	local list: { any } = {}
	if typeof(entries) == "table" then
		for _, entry in entries do
			if #list >= QuestFlow.MAX_JOURNAL_ENTRIES then
				break
			end
			local compact = compactEntry(entry)
			if compact ~= nil then
				table.insert(list, compact)
			end
		end
	end

	local tracked: string? = nil
	if isIdentifier(trackedId) then
		for _, compact in list do
			if compact.id == trackedId then
				tracked = trackedId :: string
				break
			end
		end
	end
	return { journal = list, trackedId = tracked }
end

-- Progression d'un succès, prête pour le remote AchievementProgress.
-- `current` : progression exacte. `target` : seuil du prochain palier (ou du dernier si tout est acquis).
-- `obtained` : au moins un palier franchi.
export type AchievementProgressEntry = {
	id: string,
	current: number,
	target: number,
	obtained: boolean,
}

-- Bilan de progression des succès. `rows` contient des lignes déjà calculées par le service ; cette
-- fonction ne garde que les lignes bien formées et s'arrête à MAX_ACHIEVEMENT_ENTRIES. Une ligne au seuil
-- nul ou à la progression négative est écartée, pour qu'un calcul fautif ne s'affiche pas.
function QuestFlow.compactAchievements(rows: any): { AchievementProgressEntry }
	local list: { AchievementProgressEntry } = {}
	if typeof(rows) ~= "table" then
		return list
	end
	for _, row in rows do
		if #list >= QuestFlow.MAX_ACHIEVEMENT_ENTRIES then
			break
		end
		if typeof(row) == "table" then
			local fields = row :: { [string]: any }
			if
				isIdentifier(fields.id)
				and isInteger(fields.current, 0, MAX_PROGRESS)
				and isInteger(fields.target, 1, MAX_PROGRESS)
				and typeof(fields.obtained) == "boolean"
			then
				table.insert(list, {
					id = fields.id,
					current = fields.current,
					target = fields.target,
					obtained = fields.obtained,
				})
			end
		end
	end
	return list
end

-- Vrai si un envoi est permis à l'instant `now`, sachant le dernier envoi `lastSentAt` (nil = jamais).
-- Une horloge qui recule (lastSentAt dans le futur) autorise l'envoi : on repart de `now` au lieu de
-- bloquer le joueur jusqu'au retour de l'ancienne date.
function QuestFlow.mayPush(lastSentAt: number?, now: number, minInterval: number): boolean
	if lastSentAt == nil or now < lastSentAt then
		return true
	end
	return now - lastSentAt >= minInterval
end

-- Délai, en secondes, avant le prochain envoi permis. Zéro si l'envoi est déjà permis.
function QuestFlow.pushDelay(lastSentAt: number?, now: number, minInterval: number): number
	if QuestFlow.mayPush(lastSentAt, now, minInterval) then
		return 0
	end
	return minInterval - (now - (lastSentAt :: number))
end

-- Applique `work` à chaque élément sans qu'une erreur n'interrompe les suivants : un joueur dont le traitement
-- échoue ne doit pas arrêter la boucle des autres. Chaque erreur est transmise à `onError` avec son message.
-- Renvoie le nombre d'éléments en échec.
function QuestFlow.forEachIsolated<T>(
	items: { T },
	work: (T) -> (),
	onError: ((T, string) -> ())?
): number
	local failures = 0
	for _, item in items do
		-- Le travail ne renvoie rien : l'enveloppe type son retour pour que pcall donne bien le message d'erreur.
		local ok, err = pcall(function(): any
			work(item)
			return nil
		end)
		if not ok then
			failures += 1
			if onError ~= nil then
				onError(item, tostring(err))
			end
		end
	end
	return failures
end

return QuestFlow
