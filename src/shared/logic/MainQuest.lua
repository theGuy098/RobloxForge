--!strict
-- Intrigue principale : progression pure dans le prologue (voir shared/data/MainQuestData.lua).
-- `advance` ne modifie jamais l'état reçu : il renvoie un nouvel état et la liste des changements,
-- que la couche serveur applique (récompenses, sauvegarde, affichage). Aucun service Roblox ici.

-- Chargement d'un module voisin, dans Roblox comme dans les tests Lune.
local function load(group: string, name: string): any
	if game ~= nil then
		return (require :: any)((script :: any).Parent.Parent[group][name])
	end
	return (require :: any)("../" .. group .. "/" .. name)
end

local MainQuestData = load("data", "MainQuestData")

export type Objective = {
	type: string,
	target: string,
	count: number?,
	item: string?,
	label: string,
}

export type Quest = {
	id: string,
	title: string,
	level: number,
	prev: string?,
	giver: string,
	dialogue: { string },
	objectives: { Objective },
	reward: { xp: number, ecus: number, materials: { [string]: number }? },
	placeholder: boolean?,
}

export type Data = {
	quests: { Quest },
	firstId: string,
}

export type State = {
	-- Quête en cours ; nil quand le prologue est terminé.
	current: string?,
	-- Objectif en cours (position dans la quête) et sa progression.
	index: number,
	count: number,
	-- Quêtes terminées : identifiant -> vrai.
	done: { [string]: boolean },
	-- Niveau du joueur, communiqué par l'événement « level ».
	level: number,
}

-- Événement de jeu. `level` ne porte que `level` ; les autres portent une cible et une quantité.
export type Event = {
	type: string,
	target: string?,
	-- Espèce et région d'un monstre abattu : un objectif « kill » peut viser l'une ou l'autre.
	species: string?,
	region: string?,
	item: string?,
	amount: number?,
	level: number?,
}

export type Change = {
	kind: string,
	questId: string?,
	index: number?,
	count: number?,
	required: number?,
	reward: { xp: number, ecus: number, materials: { [string]: number }? }?,
	level: number?,
}

export type Current = {
	questId: string,
	title: string,
	index: number,
	total: number,
	objective: Objective,
	count: number,
	required: number,
}

local OBJECTIVE_TYPES = { "talk", "reach", "kill", "gather", "craft", "deliver" }
local EVENT_TYPES = { "talk", "reach", "kill", "gather", "craft", "deliver", "level" }

local MainQuest = {}

-- Nombre d'occurrences attendues pour un objectif (1 par défaut).
function MainQuest.required(objective: Objective): number
	return objective.count or 1
end

-- Quête d'identifiant donné, nil si elle n'existe pas dans les données.
function MainQuest.find(id: string, data: Data?): Quest?
	for _, quest in (data or MainQuestData).quests do
		if quest.id == id then
			return quest
		end
	end
	return nil
end

-- État initial : première quête du prologue, premier objectif, niveau 1.
function MainQuest.newState(data: Data?): State
	local source = data or MainQuestData
	return {
		current = source.firstId,
		index = 1,
		count = 0,
		done = {},
		level = 1,
	}
end

function MainQuest.isDone(state: State, questId: string): boolean
	return state.done[questId] == true
end

-- Objectif en cours, pour le journal. nil quand le prologue est terminé.
function MainQuest.current(state: State, data: Data?): Current?
	if state.current == nil then
		return nil
	end
	local quest = MainQuest.find(state.current, data)
	if quest == nil then
		return nil
	end
	local objective = quest.objectives[state.index]
	if objective == nil then
		return nil
	end
	return {
		questId = quest.id,
		title = quest.title,
		index = state.index,
		total = #quest.objectives,
		objective = objective,
		count = state.count,
		required = MainQuest.required(objective),
	}
end

-- Vrai si l'événement fait avancer cet objectif.
local function matches(objective: Objective, event: Event): boolean
	if objective.type ~= event.type then
		return false
	end
	if objective.type == "kill" then
		return objective.target == event.target
			or objective.target == event.species
			or objective.target == event.region
	end
	if event.target ~= objective.target then
		return false
	end
	if objective.type == "deliver" then
		return event.item == objective.item
	end
	return true
end

-- Copie superficielle suffisante : `done` est la seule table modifiable de l'état.
local function copyState(state: State): State
	return {
		current = state.current,
		index = state.index,
		count = state.count,
		done = table.clone(state.done),
		level = state.level,
	}
end

-- Fait progresser le prologue avec un événement. Renvoie (nouvel état, changements).
-- Un objectif ne progresse que si le niveau du joueur atteint celui de la quête.
function MainQuest.advance(state: State, event: Event, data: Data?): (State, { Change })
	local nextState = copyState(state)
	local changes: { Change } = {}
	if typeof(event) ~= "table" or not table.find(EVENT_TYPES, event.type) then
		return nextState, changes
	end

	if event.type == "level" then
		local level = event.level
		if typeof(level) == "number" and level > nextState.level then
			nextState.level = math.floor(level)
			table.insert(changes, { kind = "levelUp", level = nextState.level })
		end
		return nextState, changes
	end

	local source = data or MainQuestData
	local quest = if nextState.current ~= nil
		then MainQuest.find(nextState.current, source)
		else nil
	if quest == nil then
		return nextState, changes
	end
	local objective = quest.objectives[nextState.index]
	if objective == nil or not matches(objective, event) then
		return nextState, changes
	end
	if nextState.level < quest.level then
		table.insert(changes, { kind = "locked", questId = quest.id, level = quest.level })
		return nextState, changes
	end

	local amount = if event.amount ~= nil then event.amount else 1
	if typeof(amount) ~= "number" or amount < 1 or amount ~= math.floor(amount) then
		return nextState, changes
	end
	local required = MainQuest.required(objective)
	nextState.count = math.min(nextState.count + amount, required)
	table.insert(changes, {
		kind = "progress",
		questId = quest.id,
		index = nextState.index,
		count = nextState.count,
		required = required,
	})
	if nextState.count < required then
		return nextState, changes
	end

	table.insert(changes, { kind = "objectiveDone", questId = quest.id, index = nextState.index })
	nextState.index += 1
	nextState.count = 0
	if nextState.index <= #quest.objectives then
		return nextState, changes
	end

	-- Dernier objectif accompli : la quête est terminée et la suivante commence.
	nextState.done[quest.id] = true
	table.insert(changes, { kind = "questDone", questId = quest.id, reward = quest.reward })
	local successor = nil
	for _, candidate in source.quests do
		if candidate.prev == quest.id then
			successor = candidate
			break
		end
	end
	if successor ~= nil then
		nextState.current = successor.id
		nextState.index = 1
		table.insert(changes, { kind = "questStarted", questId = successor.id })
	else
		nextState.current = nil
		nextState.index = 1
		table.insert(changes, { kind = "chapterDone" })
	end
	return nextState, changes
end

-- Remet d'aplomb un état enregistré quand la chaîne a gagné des quêtes depuis la dernière connexion.
-- Une quête insérée au milieu de la chaîne (ou ajoutée à sa fin) ne doit ni être sautée en silence ni faire
-- perdre quoi que ce soit : `done` n'est jamais modifié, et aucune quête déjà finie n'est refaite.
--   1. Joueur à l'entrée d'une quête (premier objectif, aucun compteur) dont une quête précédente n'est pas
--      faite : il revient à la première quête manquante.
--   2. Joueur qui avait fini toute la chaîne (`current` vide) alors qu'elle s'est prolongée : il reprend à la
--      suite de sa dernière quête faite. Les quêtes insérées avant elle restent à l'état « non faites ».
-- Un joueur en cours de quête (objectif avancé ou compteur entamé) n'est jamais déplacé. Renvoie un nouvel état.
function MainQuest.reconcile(state: State, data: Data?): State
	local source = data or MainQuestData
	local result = copyState(state)
	local byId: { [string]: Quest } = {}
	local following: { [string]: Quest } = {}
	for _, quest in source.quests do
		byId[quest.id] = quest
		if quest.prev ~= nil then
			following[quest.prev] = quest
		end
	end

	if result.current ~= nil then
		local quest = byId[result.current]
		if quest ~= nil and result.index == 1 and result.count == 0 then
			local guard = 0
			while
				quest.prev ~= nil
				and result.done[quest.prev] ~= true
				and byId[quest.prev] ~= nil
				and guard <= #source.quests
			do
				quest = byId[quest.prev] :: Quest
				guard += 1
			end
			result.current = quest.id
		end
		return result
	end

	-- Chaîne terminée : dernière quête faite, dans l'ordre de la chaîne.
	local last: Quest? = nil
	local cursor: Quest? = byId[source.firstId]
	local guard = 0
	while cursor ~= nil and guard <= #source.quests do
		if result.done[cursor.id] == true then
			last = cursor
		end
		cursor = following[cursor.id]
		guard += 1
	end
	if last ~= nil then
		local successor = following[last.id]
		if successor ~= nil and result.done[successor.id] ~= true then
			result.current = successor.id
			result.index = 1
			result.count = 0
		end
	end
	return result
end

-- Vérifie la cohérence des données : identifiants, chaînage sans cycle, niveaux croissants,
-- objectifs complets. `catalog` (facultatif) : { npcs, places, zones, bosses, materials } en ensembles de
-- chaînes ; quand il est fourni, chaque identifiant référencé doit y figurer.
-- Renvoie la liste des erreurs, vide si les données sont correctes.
function MainQuest.validate(data: Data?, catalog: any?): { string }
	local source = data or MainQuestData
	local errors: { string } = {}
	local byId: { [string]: Quest } = {}
	local successors: { [string]: string } = {}

	local function known(group: string, id: string): boolean
		if catalog == nil then
			return true
		end
		return catalog[group] ~= nil and catalog[group][id] == true
	end

	for _, quest in source.quests do
		local label = "quête " .. tostring(quest.id)
		if typeof(quest.id) ~= "string" or quest.id == "" then
			table.insert(errors, "quête sans identifiant")
			continue
		end
		if byId[quest.id] ~= nil then
			table.insert(errors, label .. " : identifiant en double")
		end
		byId[quest.id] = quest

		if typeof(quest.title) ~= "string" or quest.title == "" then
			table.insert(errors, label .. " : titre vide")
		end
		if
			typeof(quest.level) ~= "number"
			or quest.level < 1
			or quest.level ~= math.floor(quest.level)
		then
			table.insert(errors, label .. " : niveau invalide")
		end
		if not known("npcs", quest.giver) then
			table.insert(
				errors,
				label .. " : donneur inconnu « " .. tostring(quest.giver) .. " »"
			)
		end

		local lines = quest.dialogue
		if #lines < 1 or #lines > 3 then
			table.insert(errors, label .. " : entre 1 et 3 répliques attendues")
		end
		for _, line in lines do
			if typeof(line) ~= "string" or line == "" or (utf8.len(line) or 0) > 200 then
				table.insert(errors, label .. " : réplique vide ou trop longue")
			end
		end

		if #quest.objectives == 0 then
			table.insert(errors, label .. " : aucun objectif")
		end
		for i, objective in quest.objectives do
			local where = label .. ", objectif " .. i
			if not table.find(OBJECTIVE_TYPES, objective.type) then
				table.insert(
					errors,
					where .. " : type inconnu « " .. tostring(objective.type) .. " »"
				)
				continue
			end
			if typeof(objective.target) ~= "string" or objective.target == "" then
				table.insert(errors, where .. " : cible manquante")
				continue
			end
			if
				objective.count ~= nil
				and (objective.count < 1 or objective.count ~= math.floor(objective.count))
			then
				table.insert(errors, where .. " : quantité invalide")
			end
			if objective.type == "deliver" then
				if typeof(objective.item) ~= "string" or objective.item == "" then
					table.insert(errors, where .. " : objet à remettre manquant")
				elseif not known("materials", objective.item) then
					table.insert(errors, where .. " : objet inconnu « " .. objective.item .. " »")
				end
			elseif objective.item ~= nil then
				table.insert(errors, where .. " : objet seulement permis pour une remise")
			end
			if
				typeof(objective.label) ~= "string"
				or objective.label == ""
				or (utf8.len(objective.label) or 0) > 80
			then
				table.insert(errors, where .. " : libellé vide ou trop long")
			end

			local targetGroup = if objective.type == "talk" or objective.type == "deliver"
				then "npcs"
				elseif objective.type == "reach" then "places"
				elseif objective.type == "kill" then "zones"
				else "materials"
			-- Un objectif d'abattage vise une zone, ou un boss précis (fin d'acte) du catalogue `bosses`.
			if
				not known(targetGroup, objective.target)
				and not (objective.type == "kill" and known("bosses", objective.target))
			then
				table.insert(errors, where .. " : cible inconnue « " .. objective.target .. " »")
			end
		end

		for id, amount in quest.reward.materials or {} do
			if amount < 1 or not known("materials", id) then
				table.insert(
					errors,
					label .. " : récompense en matériau invalide « " .. id .. " »"
				)
			end
		end
		if quest.reward.xp < 0 or quest.reward.ecus < 0 then
			table.insert(errors, label .. " : récompense négative")
		end
	end

	-- Chaînage : chaque précédent existe, n'a qu'une suite, et le niveau progresse.
	for _, quest in source.quests do
		if quest.prev == nil then
			continue
		end
		local previous = byId[quest.prev]
		if previous == nil then
			table.insert(
				errors,
				"quête " .. quest.id .. " : précédent inconnu « " .. quest.prev .. " »"
			)
			continue
		end
		if successors[quest.prev] ~= nil then
			table.insert(errors, "quête " .. quest.prev .. " : plusieurs suites (embranchement)")
		end
		successors[quest.prev] = quest.id
		if quest.level <= previous.level then
			table.insert(
				errors,
				"quête " .. quest.id .. " : niveau non croissant après " .. quest.prev
			)
		end
	end

	local roots = 0
	for _, quest in source.quests do
		if quest.prev == nil then
			roots += 1
		end
	end
	if roots ~= 1 or byId[source.firstId] == nil or byId[source.firstId].prev ~= nil then
		table.insert(errors, "il doit y avoir une seule quête de départ, égale à firstId")
	end

	-- Parcours depuis la première quête : toutes les quêtes doivent être atteintes sans cycle.
	local visited = 0
	local cursor: string? = source.firstId
	local seen: { [string]: boolean } = {}
	while cursor ~= nil and not seen[cursor] do
		seen[cursor] = true
		visited += 1
		cursor = successors[cursor]
	end
	if visited ~= #source.quests then
		table.insert(
			errors,
			"chaîne incomplète ou cyclique : "
				.. visited
				.. " quête(s) atteinte(s) sur "
				.. #source.quests
		)
	end

	return errors
end

MainQuest.OBJECTIVE_TYPES = OBJECTIVE_TYPES

return MainQuest
