--!strict
-- Modèle d'affichage des quêtes, des succès et de la récompense quotidienne. Logique pure : chaque
-- fonction reçoit l'état déjà reçu du serveur et renvoie des listes triées, groupées et formatées, prêtes
-- à être affichées. Aucun service Roblox ici, et aucune donnée n'est inventée : un état absent ou
-- invalide donne une vue vide ou nil, jamais une valeur devinée.
--
-- Les définitions de succès (AchievementData) et la fonction de nom des matériaux sont injectées par
-- l'appelant, pour que ce module reste testable sous Lune.

-- Chargement d'un module voisin, dans Roblox comme dans les tests Lune (même motif que RewardFlow).
local function load(group: string, name: string): any
	if game ~= nil then
		return (require :: any)((script :: any).Parent.Parent[group][name])
	end
	return (require :: any)("../" .. group .. "/" .. name)
end

local QuestJournal = load("logic", "QuestJournal")

-- Enregistrement d'une quête (même forme que QuestJournal.Entry).
export type Entry = {
	id: string,
	source: string,
	title: string,
	level: number,
	status: string,
	label: string?,
	count: number?,
	required: number?,
	period: string?,
	lastReset: number?,
}

export type JournalRow = {
	id: string,
	title: string,
	sourceLabel: string,
	statusLabel: string,
	status: string,
	-- Ligne d'objectif (« Parler à Mara (1/2) ») ; chaîne vide si aucun objectif n'est affiché.
	objective: string,
	-- Avancement de 0 à 100 quand il est mesurable, nil sinon (rien à afficher en barre).
	percent: number?,
	tracked: boolean,
	-- Une quête verrouillée ou terminée ne se suit pas : le bouton « Suivre » ne doit pas apparaître.
	trackable: boolean,
}

export type JournalSection = {
	status: string,
	title: string,
	rows: { JournalRow },
}

export type JournalView = {
	sections: { JournalSection },
	total: number,
	-- Vrai quand aucune quête n'est à afficher : l'écran montre alors l'état vide.
	empty: boolean,
	-- Vrai quand les enregistrements reçus sont incohérents : l'écran signale « journal indisponible ».
	invalid: boolean,
}

export type TutorialView = {
	visible: boolean,
	stepTitle: string?,
	hint: string?,
	canSkipStep: boolean,
}

export type AchievementRow = {
	id: string,
	name: string,
	description: string,
	-- Libellé du dernier palier franchi, ou « Aucun palier » ; le palier s'affiche en texte, pas en couleur seule.
	tierLabel: string,
	tiersUnlocked: number,
	tierCount: number,
	completed: boolean,
	nextTarget: number?,
	-- Avancement de 0 à 100 vers le dernier palier, quand la progression exacte est connue.
	percent: number?,
	progressText: string,
}

export type AchievementSection = {
	category: string,
	label: string,
	total: number,
	unlocked: number,
	rows: { AchievementRow },
}

export type AchievementsView = {
	sections: { AchievementSection },
	total: number,
	unlocked: number,
	completed: number,
	-- Succès cachés non commencés, comptés mais non listés.
	hiddenRemaining: number,
}

-- Définition minimale d'un succès (forme de AchievementData.achievements).
export type AchievementDefinition = {
	id: string,
	category: string,
	name: string,
	description: string,
	hidden: boolean,
	tiers: { { target: number, tier: string, ecus: number } },
}

-- Entrée d'avancement des succès. `highestTier` : nom du dernier palier reçu du serveur (AchievementUnlocked).
-- `current` : progression exacte, si le serveur la transmet un jour ; absente sinon.
export type AchievementInput = {
	highestTier: { [string]: string }?,
	current: { [string]: number }?,
}

export type DailyRewardView = {
	canClaim: boolean,
	streakText: string,
	countdownText: string?,
	ecus: number,
	-- Lignes de récompense prêtes à afficher, dans l'ordre : écus puis matériaux.
	rewardLines: { string },
}

local QuestViewModel = {}

local SECTION_ORDER = { "active", "available", "locked", "done" }
local SECTION_TITLES: { [string]: string } = {
	active = "En cours",
	available = "Disponibles",
	locked = "Verrouillées",
	done = "Terminées",
}
local SOURCE_LABELS: { [string]: string } = {
	main = "Intrigue",
	side = "Secondaire",
	periodic = "Périodique",
}
local STATUS_LABELS: { [string]: string } = {
	active = "En cours",
	available = "Disponible",
	locked = "Verrouillée",
	done = "Terminée",
}
local CATEGORY_LABELS: { [string]: string } = {
	combat = "Combat",
	exploration = "Exploration",
	artisanat = "Artisanat",
	recolte = "Récolte",
	social = "Social",
	histoire = "Histoire",
	collection = "Collection",
}
local TIER_LABELS: { [string]: string } = {
	bronze = "Bronze",
	argent = "Argent",
	["or"] = "Or",
}

-- Nombre fini et positif ou nul : refuse NaN, l'infini et les valeurs négatives.
local function isNonNegative(value: any): boolean
	return type(value) == "number" and value == value and value >= 0 and value < math.huge
end

local function isWholeNumber(value: any): boolean
	return isNonNegative(value) and math.floor(value :: number) == value
end

-- Pourcentage borné à 0..100, arrondi à l'entier le plus proche.
local function toPercent(ratio: number): number
	return math.floor(math.clamp(ratio, 0, 1) * 100 + 0.5)
end

-- Avancement d'une quête : terminée = 100 %, sinon compteur sur l'objectif requis quand il existe.
local function entryPercent(entry: Entry): number?
	if entry.status == "done" then
		return 100
	end
	local required = entry.required
	if required == nil or required <= 0 then
		return nil
	end
	return toPercent((entry.count or 0) / required)
end

-- Quêtes du journal, groupées par statut et triées (la quête suivie d'abord, voir QuestJournal).
-- Les enregistrements incohérents donnent une vue marquée `invalid`, sans jamais lever d'erreur.
function QuestViewModel.journal(entries: { Entry }?, trackedId: string?): JournalView
	local list = if type(entries) == "table" then entries else {}
	local okNew, journal = pcall(QuestJournal.new, list, { tracked = trackedId })
	if not okNew then
		return { sections = {}, total = 0, empty = true, invalid = true }
	end

	local tracked = journal:tracked()
	local trackedKey = if tracked ~= nil then tracked.id else nil

	local groups: { [string]: { JournalRow } } = {}
	local total = 0
	for _, entry in journal:entries() do
		local row: JournalRow = {
			id = entry.id,
			title = entry.title,
			sourceLabel = SOURCE_LABELS[entry.source] or entry.source,
			statusLabel = STATUS_LABELS[entry.status] or entry.status,
			status = entry.status,
			objective = QuestJournal.objectiveLine(entry.label, entry.count, entry.required),
			percent = entryPercent(entry),
			tracked = entry.id == trackedKey,
			trackable = entry.status == "available" or entry.status == "active",
		}
		-- Une quête verrouillée affiche son niveau requis à la place de son objectif.
		if entry.status == "locked" then
			row.statusLabel = `Niveau {math.floor(entry.level)} requis`
		end
		local group = groups[entry.status]
		if group == nil then
			group = {}
			groups[entry.status] = group
		end
		table.insert(group, row)
		total += 1
	end
	local sections: { JournalSection } = {}
	for _, status in SECTION_ORDER do
		local rows = groups[status]
		if rows ~= nil then
			table.insert(sections, { status = status, title = SECTION_TITLES[status], rows = rows })
		end
	end

	return { sections = sections, total = total, empty = total == 0, invalid = false }
end

-- Liste d'enregistrements à partir de l'état reçu. Le serveur peut fournir `journal` (liste complète) ;
-- à défaut, seule la quête principale en cours est connue et forme un enregistrement « active ».
function QuestViewModel.entriesFromState(state: any): { Entry }
	if type(state) ~= "table" then
		return {}
	end
	if type(state.journal) == "table" then
		return state.journal
	end
	local quest = state.quest
	if type(quest) ~= "table" or type(quest.questId) ~= "string" or quest.questId == "" then
		return {}
	end
	local count = if isNonNegative(quest.count) then quest.count else 0
	local required = if isWholeNumber(quest.required) and quest.required >= 1
		then quest.required
		else 1
	return {
		{
			id = quest.questId,
			source = "main",
			title = if type(quest.title) == "string" then quest.title else quest.questId,
			-- Niveau non transmis : l'index de la quête sert d'ordre, il reste dans la même intrigue.
			level = if isWholeNumber(quest.index) then quest.index else 0,
			status = "active",
			label = if type(quest.label) == "string" then quest.label else nil,
			count = count,
			required = required,
		},
	}
end

-- Étape du tutoriel à afficher. Invisible une fois le tutoriel terminé ou passé.
function QuestViewModel.tutorial(state: any): TutorialView
	local hidden = { visible = false, canSkipStep = false }
	if type(state) ~= "table" or type(state.tutorial) ~= "table" then
		return hidden
	end
	local tutorial = state.tutorial
	if tutorial.finished == true or tutorial.skipped == true then
		return hidden
	end
	local step = tutorial.step
	local stepTitle = if type(step) == "table" and type(step.title) == "string"
		then step.title
		else nil
	local hint = if type(tutorial.hint) == "string" and tutorial.hint ~= ""
		then tutorial.hint
		else nil
	return {
		visible = stepTitle ~= nil or hint ~= nil,
		stepTitle = stepTitle,
		hint = hint,
		canSkipStep = tutorial.canSkipStep == true,
	}
end

-- Nombre de paliers dont la cible est atteinte pour une progression donnée (paliers triés par cible).
local function tiersReached(def: AchievementDefinition, value: number): number
	local reached = 0
	for _, tier in def.tiers do
		if value >= tier.target then
			reached += 1
		end
	end
	return reached
end

-- Rang (1-based) du palier nommé dans la définition ; 0 si le nom est inconnu ou absent.
local function tierRank(def: AchievementDefinition, name: string?): number
	if name == nil then
		return 0
	end
	for index, tier in def.tiers do
		if tier.tier == name then
			return index
		end
	end
	return 0
end

local function achievementRow(
	def: AchievementDefinition,
	input: AchievementInput
): (AchievementRow, boolean)
	local tierCount = #def.tiers
	local highest = if input.highestTier ~= nil then input.highestTier[def.id] else nil
	local fromTier = tierRank(def, highest)
	local current = if input.current ~= nil then input.current[def.id] else nil
	local exact = isNonNegative(current)

	-- Le palier reçu et la progression exacte peuvent se compléter : on garde le plus avancé.
	local tiersUnlocked = fromTier
	if exact then
		tiersUnlocked = math.max(fromTier, tiersReached(def, current :: number))
	end

	local lastTarget = def.tiers[tierCount].target
	local nextTier = def.tiers[tiersUnlocked + 1]
	local percent: number? = nil
	if exact and lastTarget > 0 then
		percent = toPercent((current :: number) / lastTarget)
	end
	local tierLabel = "Aucun palier"
	if tiersUnlocked > 0 then
		tierLabel = TIER_LABELS[def.tiers[tiersUnlocked].tier] or def.tiers[tiersUnlocked].tier
	end
	local progressText = if exact
		then `{math.floor(current :: number)} / {lastTarget}`
		else `Palier {tiersUnlocked} sur {tierCount}`

	local row: AchievementRow = {
		id = def.id,
		name = def.name,
		description = def.description,
		tierLabel = tierLabel,
		tiersUnlocked = tiersUnlocked,
		tierCount = tierCount,
		completed = tiersUnlocked == tierCount,
		nextTarget = if nextTier ~= nil then nextTier.target else nil,
		percent = percent,
		progressText = progressText,
	}
	return row, tiersUnlocked > 0
end

-- Succès groupés par catégorie. Un succès caché non commencé n'est pas listé (seul son compte reste).
function QuestViewModel.achievements(
	definitions: { AchievementDefinition }?,
	input: AchievementInput?
): AchievementsView
	local defs: { AchievementDefinition } = if type(definitions) == "table" then definitions else {}
	local safeInput: AchievementInput = if type(input) == "table" then input else {}

	local sectionsByCategory: { [string]: AchievementSection } = {}
	local categoryOrder: { string } = {}
	local unlocked = 0
	local completed = 0
	local hiddenRemaining = 0
	local total = 0

	for _, def in defs do
		local section = sectionsByCategory[def.category]
		if section == nil then
			section = {
				category = def.category,
				label = CATEGORY_LABELS[def.category] or def.category,
				total = 0,
				unlocked = 0,
				rows = {},
			}
			sectionsByCategory[def.category] = section
			table.insert(categoryOrder, def.category)
		end

		local row, started = achievementRow(def, safeInput)
		total += 1
		section.total += 1
		if started then
			unlocked += 1
			section.unlocked += 1
		end
		if row.completed then
			completed += 1
		end
		if def.hidden and not started then
			hiddenRemaining += 1
		else
			table.insert(section.rows, row)
		end
	end

	local sections: { AchievementSection } = {}
	for _, category in categoryOrder do
		table.insert(sections, sectionsByCategory[category])
	end

	return {
		sections = sections,
		total = total,
		unlocked = unlocked,
		completed = completed,
		hiddenRemaining = hiddenRemaining,
	}
end

-- Durée restante formatée : « 5 h 12 min », « 42 min » ou « moins d'une minute ».
function QuestViewModel.formatDuration(seconds: number): string
	local safe = if isNonNegative(seconds) then math.floor(seconds) else 0
	if safe < 60 then
		return "moins d'une minute"
	end
	local hours = math.floor(safe / 3600)
	local minutes = math.floor((safe % 3600) / 60)
	if hours > 0 then
		return `{hours} h {minutes} min`
	end
	return `{minutes} min`
end

-- Vue de la récompense quotidienne telle que le serveur l'a envoyée. `nameOf` donne le nom affiché d'un
-- matériau (défaut : l'identifiant). Renvoie nil si l'état reçu n'a pas la forme attendue.
function QuestViewModel.daily(state: any, nameOf: ((string) -> string)?): DailyRewardView?
	if type(state) ~= "table" or type(state.claimable) ~= "boolean" then
		return nil
	end
	if not isNonNegative(state.streak) or not isNonNegative(state.secondsUntilNext) then
		return nil
	end
	local streak = math.floor(state.streak)
	local reward = state.reward
	local hasReward = type(reward) == "table" and isNonNegative(reward.ecus)

	local lines: { string } = {}
	local ecus = 0
	if hasReward then
		ecus = math.floor(reward.ecus)
		table.insert(lines, `+{ecus} écus`)
		local materials = if type(reward.materials) == "table" then reward.materials else {}
		local ids = {}
		for id in materials do
			if type(id) == "string" then
				table.insert(ids, id)
			end
		end
		table.sort(ids)
		for _, id in ids do
			local count = materials[id]
			if isWholeNumber(count) and count > 0 then
				local label = id
				if nameOf ~= nil then
					local ok, named = pcall(nameOf, id)
					if ok and type(named) == "string" and named ~= "" then
						label = named
					end
				end
				table.insert(lines, `+{math.floor(count)} {label}`)
			end
		end
	end

	local canClaim = state.claimable == true and hasReward
	return {
		canClaim = canClaim,
		streakText = if streak == 1 then "Série : 1 jour" else `Série : {streak} jours`,
		countdownText = if state.claimable
			then nil
			else `Prochaine récompense dans {QuestViewModel.formatDuration(
				state.secondsUntilNext
			)}`,
		ecus = ecus,
		rewardLines = lines,
	}
end

return QuestViewModel
