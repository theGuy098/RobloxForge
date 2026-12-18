--!strict
-- Avancement de l'intrigue principale par chapitres (logique pure : aucun service Roblox).
-- Données : shared/data/StoryChapters.lua. La mécanique reprend celle du prologue (MainQuest) : chaque
-- événement fait avancer l'objectif en cours, et les changements renvoyés servent aux notifications et
-- aux récompenses, appliquées côté serveur. Une seule quête est active à la fois.
--
-- Sauvegarde compacte : « v1|quête|objectif|compteur|niveau ». Les quêtes précédant la quête courante
-- sont terminées par construction (la chaîne est linéaire et validée), donc aucune liste n'est stockée.
-- Une intrigue entière tient en quelques dizaines de caractères.

-- Chargement d'un module voisin, dans Roblox comme dans les tests Lune.
local function load(group: string, name: string): any
	if game ~= nil then
		return (require :: any)((script :: any).Parent.Parent[group][name])
	end
	return (require :: any)("../" .. group .. "/" .. name)
end

local StoryChaptersData = load("data", "StoryChapters")

-- Limites de texte et de structure, appliquées par `validate`.
local MAX_DIALOGUE_LENGTH = 160
local MAX_LABEL_LENGTH = 80
local MAX_TITLE_LENGTH = 60
local MAX_LONG_TEXT_LENGTH = 200
local MIN_QUESTS_PER_CHAPTER = 8
local MAX_QUESTS_PER_CHAPTER = 12
local MIN_SYNOPSIS_LINES = 5
local MAX_SYNOPSIS_LINES = 8
local MAX_DIALOGUE_LINES = 3
-- Écart maximal de niveau entre deux quêtes consécutives : au-delà, le joueur n'a plus de repère.
local MAX_LEVEL_GAP = 8
-- Plafond du niveau pris en compte : protège la sauvegarde contre un niveau aberrant.
local MAX_LEVEL = 9999
local SAVE_VERSION = "v1"

local OBJECTIVE_TYPES = { "talk", "reach", "kill", "gather", "craft", "deliver" }
local EVENT_TYPES = { "talk", "reach", "kill", "gather", "craft", "deliver", "level" }

export type Objective = {
	type: string,
	target: string,
	count: number?,
	item: string?,
	label: string,
}

export type Reward = {
	xp: number,
	ecus: number,
	materials: { [string]: number }?,
}

export type Quest = {
	id: string,
	chapter: string,
	title: string,
	level: number,
	prev: string?,
	giver: string,
	dialogue: { string },
	objectives: { Objective },
	reward: Reward,
	placeholder: boolean?,
}

export type Chapter = {
	id: string,
	title: string,
	regionName: string,
	zone: string,
	levelMin: number,
	levelMax: number,
	boss: string,
	synopsis: { string },
	reveal: string,
	epilogue: string,
	reward: { xp: number, ecus: number, materials: { [string]: number }?, title: string },
}

export type Data = {
	startAfter: string,
	firstId: string,
	chapters: { Chapter },
	quests: { Quest },
}

-- Événement de jeu : même format que MainQuest. `level` ne porte que `level`.
export type Event = {
	type: string,
	target: string?,
	item: string?,
	amount: number?,
	level: number?,
}

export type Change = {
	kind: string,
	questId: string?,
	chapterId: string?,
	index: number?,
	count: number?,
	required: number?,
	level: number?,
	reward: any?,
	text: string?,
}

export type Current = {
	questId: string,
	questTitle: string,
	chapterId: string,
	chapterTitle: string,
	questIndex: number,
	questTotal: number,
	index: number,
	total: number,
	objective: Objective,
	count: number,
	required: number,
}

export type ChapterStatus = {
	id: string,
	title: string,
	-- « locked » : pas encore commencé ; « active » : en cours ; « done » : terminé.
	status: string,
	done: number,
	total: number,
}

local StoryProgress = {}
StoryProgress.__index = StoryProgress

StoryProgress.OBJECTIVE_TYPES = OBJECTIVE_TYPES
StoryProgress.MAX_LEVEL_GAP = MAX_LEVEL_GAP
StoryProgress.MAX_DIALOGUE_LENGTH = MAX_DIALOGUE_LENGTH
StoryProgress.MAX_LABEL_LENGTH = MAX_LABEL_LENGTH
StoryProgress.MAX_LONG_TEXT_LENGTH = MAX_LONG_TEXT_LENGTH

-- Nombre d'occurrences attendues pour un objectif (1 par défaut).
local function requiredOf(objective: Objective): number
	return objective.count or 1
end

local function dataOrDefault(chapters: Data?): Data
	return chapters or StoryChaptersData
end

local function chapterOf(data: Data, chapterId: string): Chapter?
	for _, chapter in data.chapters do
		if chapter.id == chapterId then
			return chapter
		end
	end
	return nil
end

-- Vrai si l'événement fait avancer cet objectif. Une remise exige aussi le bon objet.
local function matches(objective: Objective, event: Event): boolean
	if objective.type ~= event.type or event.target ~= objective.target then
		return false
	end
	if objective.type == "deliver" then
		return event.item == objective.item
	end
	return true
end

-- Relit une sauvegarde. nil si elle est absente, mal formée ou incohérente avec les données.
local function restore(data: Data, saved: string): any?
	local version, quest, objective, count, level =
		string.match(saved, "^(v%d+)|(%d+)|(%d+)|(%d+)|(%d+)$")
	if version ~= SAVE_VERSION then
		return nil
	end
	local questIndex, objectiveIndex = tonumber(quest), tonumber(objective)
	local progress, levelValue = tonumber(count), tonumber(level)
	if questIndex == nil or objectiveIndex == nil or progress == nil or levelValue == nil then
		return nil
	end
	if levelValue < 1 or levelValue > MAX_LEVEL then
		return nil
	end
	local total = #data.quests
	if questIndex < 1 or questIndex > total + 1 then
		return nil
	end
	if questIndex > total then
		-- Intrigue terminée : plus aucun objectif ni progression.
		if objectiveIndex ~= 1 or progress ~= 0 then
			return nil
		end
	else
		local objectives = data.quests[questIndex].objectives
		if objectiveIndex < 1 or objectiveIndex > #objectives then
			return nil
		end
		if progress < 0 or progress >= requiredOf(objectives[objectiveIndex]) then
			return nil
		end
	end
	return {
		data = data,
		quest = questIndex,
		objective = objectiveIndex,
		count = progress,
		level = levelValue,
	}
end

-- Crée l'avancement. `chapters` par défaut : StoryChapters. `saved` : résultat de `serialize`, ou nil
-- pour une nouvelle partie. Une sauvegarde invalide repart du début plutôt que de planter.
function StoryProgress.new(chapters: Data?, saved: string?): any
	local data = dataOrDefault(chapters)
	local progress: any = nil
	if typeof(saved) == "string" then
		progress = restore(data, saved)
	end
	if progress == nil then
		progress = { data = data, quest = 1, objective = 1, count = 0, level = 1 }
	end
	return setmetatable(progress, StoryProgress)
end

-- Vrai quand toutes les quêtes de l'intrigue sont terminées.
function StoryProgress.isFinished(self: any): boolean
	return self.quest > #self.data.quests
end

-- Objectif en cours, pour le journal. nil quand l'intrigue est terminée.
function StoryProgress.currentObjective(self: any): Current?
	if StoryProgress.isFinished(self) then
		return nil
	end
	local quest = self.data.quests[self.quest]
	local objective = quest.objectives[self.objective]
	if objective == nil then
		return nil
	end
	local chapter = chapterOf(self.data, quest.chapter)
	return {
		questId = quest.id,
		questTitle = quest.title,
		chapterId = quest.chapter,
		chapterTitle = if chapter ~= nil then chapter.title else "",
		questIndex = self.quest,
		questTotal = #self.data.quests,
		index = self.objective,
		total = #quest.objectives,
		objective = objective,
		count = self.count,
		required = requiredOf(objective),
	}
end

-- État de chaque chapitre, dans l'ordre : « done », « active » ou « locked ».
function StoryProgress.chapterStatus(self: any): { ChapterStatus }
	local result: { ChapterStatus } = {}
	local current = self.data.quests[self.quest]
	for _, chapter in self.data.chapters do
		local total, done = 0, 0
		for index, quest in self.data.quests do
			if quest.chapter == chapter.id then
				total += 1
				if index < self.quest then
					done += 1
				end
			end
		end
		local status = "locked"
		if done == total then
			status = "done"
		elseif done > 0 or (current ~= nil and current.chapter == chapter.id) then
			status = "active"
		end
		table.insert(result, {
			id = chapter.id,
			title = chapter.title,
			status = status,
			done = done,
			total = total,
		})
	end
	return result
end

-- Fait progresser l'intrigue avec un événement, et renvoie la liste des changements.
-- Un objectif ne progresse que si le niveau du joueur atteint celui de la quête.
function StoryProgress.advance(self: any, event: any): { Change }
	local changes: { Change } = {}
	if typeof(event) ~= "table" or not table.find(EVENT_TYPES, event.type) then
		return changes
	end

	if event.type == "level" then
		local level = event.level
		if typeof(level) == "number" and level == level then
			local floored = math.min(math.floor(level), MAX_LEVEL)
			if floored > self.level then
				self.level = floored
				table.insert(changes, { kind = "levelUp", level = floored })
			end
		end
		return changes
	end

	if StoryProgress.isFinished(self) then
		return changes
	end
	local quest = self.data.quests[self.quest]
	local objective = quest.objectives[self.objective]
	if objective == nil or not matches(objective, event) then
		return changes
	end
	if self.level < quest.level then
		table.insert(changes, { kind = "locked", questId = quest.id, level = quest.level })
		return changes
	end

	local amount = if event.amount ~= nil then event.amount else 1
	if typeof(amount) ~= "number" or amount < 1 or amount ~= math.floor(amount) then
		return changes
	end
	local required = requiredOf(objective)
	self.count = math.min(self.count + amount, required)
	table.insert(changes, {
		kind = "progress",
		questId = quest.id,
		index = self.objective,
		count = self.count,
		required = required,
	})
	if self.count < required then
		return changes
	end

	table.insert(changes, { kind = "objectiveDone", questId = quest.id, index = self.objective })
	self.objective += 1
	self.count = 0
	if self.objective <= #quest.objectives then
		return changes
	end

	-- Dernier objectif accompli : la quête est terminée.
	table.insert(changes, { kind = "questDone", questId = quest.id, reward = quest.reward })
	self.quest += 1
	self.objective = 1
	local nextQuest = self.data.quests[self.quest]
	if nextQuest == nil or nextQuest.chapter ~= quest.chapter then
		local chapter = chapterOf(self.data, quest.chapter)
		if chapter ~= nil then
			table.insert(
				changes,
				{ kind = "chapterDone", chapterId = chapter.id, reward = chapter.reward }
			)
		end
	end
	if nextQuest == nil then
		local last = chapterOf(self.data, quest.chapter)
		local epilogue = if last ~= nil then last.epilogue else ""
		table.insert(changes, { kind = "storyDone", text = epilogue })
	else
		table.insert(changes, { kind = "questStarted", questId = nextQuest.id })
	end
	return changes
end

-- Sérialise tout l'avancement en une chaîne compacte (quelques dizaines de caractères).
-- Le numéro de quête est sa position dans `quests` : insérer une quête avant une autre décale les
-- sauvegardes déjà écrites. Toute insertion doit donc être accompagnée d'une migration de version.
function StoryProgress.serialize(self: any): string
	return string.format(
		"%s|%d|%d|%d|%d",
		SAVE_VERSION,
		self.quest,
		self.objective,
		self.count,
		self.level
	)
end

-- Longueur d'un texte en caractères (et non en octets), ou très grande si l'UTF-8 est invalide.
local function lengthOf(text: string): number
	return utf8.len(text) or math.huge
end

-- Vérifie un objectif. `known(groupe, id)` dit si l'identifiant existe dans le jeu.
local function checkObjective(
	objective: any,
	label: string,
	placeholder: boolean,
	known: (string, string) -> boolean,
	fail: (string) -> ()
)
	if typeof(objective) ~= "table" then
		fail(label .. " : objectif invalide")
		return
	end
	if not table.find(OBJECTIVE_TYPES, objective.type) then
		fail(label .. " : type inconnu « " .. tostring(objective.type) .. " »")
		return
	end
	if typeof(objective.target) ~= "string" or objective.target == "" then
		fail(label .. " : cible manquante")
		return
	end
	local count = objective.count
	if count ~= nil and (typeof(count) ~= "number" or count < 1 or count ~= math.floor(count)) then
		fail(label .. " : quantité invalide")
	end
	if objective.type == "deliver" then
		if typeof(objective.item) ~= "string" or objective.item == "" then
			fail(label .. " : objet à remettre manquant")
		end
	elseif objective.item ~= nil then
		fail(label .. " : objet seulement permis pour une remise")
	end
	if
		typeof(objective.label) ~= "string"
		or objective.label == ""
		or lengthOf(objective.label) > MAX_LABEL_LENGTH
	then
		fail(label .. " : libellé vide ou trop long")
	end
	if placeholder then
		-- Lieu ou PNJ à créer dans le monde : son identifiant n'existe pas encore.
		return
	end

	local group
	if objective.type == "talk" or objective.type == "deliver" then
		group = "npcs"
	elseif objective.type == "reach" then
		group = "places"
	elseif objective.type == "kill" then
		-- Une zone compte les créatures abattues ; un boss compte le boss lui-même.
		if not known("zones", objective.target) and not known("bosses", objective.target) then
			fail(label .. " : cible inconnue « " .. objective.target .. " »")
		end
	else
		group = "materials"
	end
	if group ~= nil and not known(group, objective.target) then
		fail(label .. " : cible inconnue « " .. objective.target .. " »")
	end
	if objective.type == "deliver" and typeof(objective.item) == "string" then
		if not known("materials", objective.item) then
			fail(label .. " : objet inconnu « " .. objective.item .. " »")
		end
	end
end

-- Vérifie la cohérence de l'intrigue. Renvoie la liste des erreurs, vide si tout est correct.
-- `catalog` (facultatif) : ensembles d'identifiants du jeu, { npcs, places, zones, materials, titles,
-- mainQuests } et `bosses` (boss -> zone). Sans catalogue, seule la structure est vérifiée.
-- Une quête marquée `placeholder` n'est pas vérifiée contre le catalogue : ses identifiants sont à créer.
function StoryProgress.validate(chapters: Data?, catalog: any?): { string }
	local data = dataOrDefault(chapters)
	local errors: { string } = {}
	local function fail(message: string)
		table.insert(errors, message)
	end
	local function known(group: string, id: string): boolean
		if catalog == nil then
			return true
		end
		local set = catalog[group]
		return set ~= nil and set[id] ~= nil
	end

	if typeof(data.startAfter) ~= "string" or data.startAfter == "" then
		fail("intrigue : quête de départ du prologue manquante")
	elseif not known("mainQuests", data.startAfter) then
		fail("intrigue : prologue inconnu « " .. data.startAfter .. " »")
	end

	-- Chapitres.
	local chapterById: { [string]: Chapter } = {}
	local zonesUsed: { [string]: string } = {}
	for _, chapter in data.chapters do
		local label = "chapitre " .. tostring(chapter.id)
		if typeof(chapter.id) ~= "string" or chapter.id == "" then
			fail("chapitre sans identifiant")
			continue
		end
		if chapterById[chapter.id] ~= nil then
			fail(label .. " : identifiant en double")
		end
		chapterById[chapter.id] = chapter
		if typeof(chapter.title) ~= "string" or chapter.title == "" then
			fail(label .. " : titre vide")
		elseif lengthOf(chapter.title) > MAX_TITLE_LENGTH then
			fail(label .. " : titre trop long")
		end
		if
			typeof(chapter.levelMin) ~= "number"
			or typeof(chapter.levelMax) ~= "number"
			or chapter.levelMin < 1
			or chapter.levelMax < chapter.levelMin
		then
			fail(label .. " : plage de niveaux invalide")
		end
		local lines = chapter.synopsis
		if #lines < MIN_SYNOPSIS_LINES or #lines > MAX_SYNOPSIS_LINES then
			fail(label .. " : synopsis de 5 à 8 lignes attendue")
		end
		for _, line in lines do
			if typeof(line) ~= "string" or line == "" or lengthOf(line) > MAX_LONG_TEXT_LENGTH then
				fail(label .. " : ligne de synopsis vide ou trop longue")
			end
		end
		if
			typeof(chapter.reveal) ~= "string"
			or chapter.reveal == ""
			or lengthOf(chapter.reveal) > MAX_LONG_TEXT_LENGTH
		then
			fail(label .. " : révélation vide ou trop longue")
		end
		if
			typeof(chapter.epilogue) ~= "string"
			or lengthOf(chapter.epilogue) > MAX_LONG_TEXT_LENGTH
		then
			fail(label .. " : épilogue trop long")
		end
		if not known("zones", chapter.zone) then
			fail(label .. " : zone inconnue « " .. tostring(chapter.zone) .. " »")
		elseif zonesUsed[chapter.zone] ~= nil then
			fail(label .. " : zone déjà utilisée par " .. zonesUsed[chapter.zone])
		else
			zonesUsed[chapter.zone] = chapter.id
		end
		if not known("bosses", chapter.boss) then
			fail(label .. " : boss inconnu « " .. tostring(chapter.boss) .. " »")
		elseif catalog ~= nil and catalog.bosses[chapter.boss] ~= chapter.zone then
			fail(label .. " : le boss n'est pas dans la zone du chapitre")
		end
		local reward = chapter.reward
		if
			typeof(reward.xp) ~= "number"
			or typeof(reward.ecus) ~= "number"
			or reward.xp < 0
			or reward.ecus < 0
		then
			fail(label .. " : récompense négative ou invalide")
		end
		if not known("titles", reward.title) then
			fail(label .. " : titre de récompense inconnu « " .. tostring(reward.title) .. " »")
		end
		for id, amount in (reward.materials or {}) :: { [string]: number } do
			if typeof(amount) ~= "number" or amount < 1 or not known("materials", id) then
				fail(label .. " : récompense en matériau invalide « " .. id .. " »")
			end
		end
	end

	-- Quêtes : identifiants, chapitres, niveaux, texte, objectifs et chaînage.
	local questIds: { [string]: boolean } = {}
	local questsPerChapter: { [string]: number } = {}
	local lastQuestOf: { [string]: any } = {}
	local closedChapters: { [string]: boolean } = {}
	local previousChapter: string? = nil
	local previousLevel: number? = nil
	for index, quest in data.quests do
		local label = "quête " .. tostring(quest.id)
		if typeof(quest.id) ~= "string" or string.match(quest.id, "^ch%d+_q%d+$") == nil then
			fail(
				"quête sans identifiant de la forme ch<N>_q<M> : « "
					.. tostring(quest.id)
					.. " »"
			)
			continue
		end
		if questIds[quest.id] then
			fail(label .. " : identifiant en double")
		end
		questIds[quest.id] = true

		local chapter = chapterById[quest.chapter]
		if chapter == nil then
			fail(label .. " : chapitre inconnu « " .. tostring(quest.chapter) .. " »")
		else
			if string.match(quest.id, "^(ch%d+)_q") ~= quest.chapter then
				fail(label .. " : l'identifiant ne correspond pas à son chapitre")
			end
			questsPerChapter[quest.chapter] = (questsPerChapter[quest.chapter] or 0) + 1
			lastQuestOf[quest.chapter] = quest
			if quest.chapter ~= previousChapter and closedChapters[quest.chapter] then
				fail(label .. " : les quêtes d'un chapitre doivent se suivre")
			end
			if previousChapter ~= nil and previousChapter ~= quest.chapter then
				closedChapters[previousChapter] = true
			end
		end
		previousChapter = quest.chapter

		if
			typeof(quest.title) ~= "string"
			or quest.title == ""
			or lengthOf(quest.title) > MAX_TITLE_LENGTH
		then
			fail(label .. " : titre vide ou trop long")
		end
		local level = quest.level
		if typeof(level) ~= "number" or level < 1 or level ~= math.floor(level) then
			fail(label .. " : niveau invalide")
		else
			if chapter ~= nil and (level < chapter.levelMin or level > chapter.levelMax) then
				fail(label .. " : niveau hors de la plage du chapitre")
			end
			if previousLevel ~= nil then
				if level <= previousLevel then
					fail(label .. " : niveau non croissant")
				elseif level - previousLevel > MAX_LEVEL_GAP then
					fail(label .. " : écart de niveau de plus de " .. MAX_LEVEL_GAP)
				end
			end
			previousLevel = level
		end

		local placeholder = quest.placeholder == true
		if
			not placeholder
			and typeof(quest.giver) == "string"
			and not known("npcs", quest.giver)
		then
			fail(label .. " : donneur inconnu « " .. quest.giver .. " »")
		elseif typeof(quest.giver) ~= "string" or quest.giver == "" then
			fail(label .. " : donneur manquant")
		end

		local lines = quest.dialogue
		if #lines < 1 or #lines > MAX_DIALOGUE_LINES then
			fail(label .. " : entre 1 et 3 répliques attendues")
		end
		for _, line in lines do
			if typeof(line) ~= "string" or line == "" or lengthOf(line) > MAX_DIALOGUE_LENGTH then
				fail(label .. " : réplique vide ou de plus de 160 caractères")
			end
		end

		if #quest.objectives == 0 then
			fail(label .. " : aucun objectif")
		end
		for objectiveIndex, objective in quest.objectives do
			checkObjective(
				objective,
				label .. ", objectif " .. objectiveIndex,
				placeholder,
				known,
				fail
			)
		end

		local reward = quest.reward
		if
			typeof(reward) ~= "table"
			or typeof(reward.xp) ~= "number"
			or typeof(reward.ecus) ~= "number"
			or reward.xp < 0
			or reward.ecus < 0
		then
			fail(label .. " : récompense négative ou invalide")
		else
			for id, amount in (reward.materials or {}) :: { [string]: number } do
				if typeof(amount) ~= "number" or amount < 1 or not known("materials", id) then
					fail(label .. " : récompense en matériau invalide « " .. id .. " »")
				end
			end
		end

		-- Chaînage linéaire : chaque quête pointe vers la précédente de la liste.
		local expectedPrev = if index > 1 then data.quests[index - 1].id else nil
		if quest.prev ~= expectedPrev then
			fail(label .. " : précédent attendu « " .. tostring(expectedPrev) .. " »")
		end
	end

	if #data.quests == 0 then
		fail("intrigue sans quête")
	elseif data.firstId ~= data.quests[1].id then
		fail("la première quête doit être firstId")
	end

	-- Chaque chapitre : taille de 8 à 12 quêtes, et un boss final visé par sa dernière quête.
	for _, chapter in data.chapters do
		local count = questsPerChapter[chapter.id] or 0
		if count < MIN_QUESTS_PER_CHAPTER or count > MAX_QUESTS_PER_CHAPTER then
			fail(
				"chapitre "
					.. tostring(chapter.id)
					.. " : de 8 à 12 quêtes attendues, "
					.. count
					.. " trouvée(s)"
			)
		end
		local last = lastQuestOf[chapter.id]
		if last ~= nil then
			local objectives = last.objectives
			local final = objectives[#objectives]
			if final == nil or final.type ~= "kill" or final.target ~= chapter.boss then
				fail(
					"chapitre "
						.. tostring(chapter.id)
						.. " : le boss final doit être l'objectif final de la dernière quête"
				)
			end
		end
	end

	return errors
end

return StoryProgress
