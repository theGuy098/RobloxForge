--!strict
-- Moteur d'histoire : fait avancer un livre de quêtes (chapitres, étapes, objectifs, choix). Logique pure : le
-- livre est passé par l'appelant et n'existe que côté serveur ; rien ici ne dit ce que l'histoire raconte.
--
-- Une quête est une suite d'ÉTAPES ; les objectifs d'une même étape se font dans l'ordre qu'on veut. Un objectif
-- peut dépendre d'un choix (`when`) : non concerné, il compte comme fait. La quête suivante peut aussi dépendre
-- d'un choix (`next`). Aucune fonction ne modifie l'état reçu.
--
-- Sauvegarde, dans `storyFlags` (profil v11) : « q » (quête en cours, « - » si le livre est fini), « q_pas »
-- (étape) et « q_compte » (« 1,0,3 »). Les quêtes finies vont dans `mainQuest.done`, sans toucher au reste de
-- `mainQuest` : l'ancienne intrigue, archivée, garde sa place.

-- Chargement d'un module voisin, dans Roblox comme dans les tests Lune.
local function load(group: string, name: string): any
	if game ~= nil then
		return (require :: any)((script :: any).Parent.Parent[group][name])
	end
	return (require :: any)("../" .. group .. "/" .. name)
end

local DialogueTree = load("logic", "DialogueTree")

export type Text = { fr: string, en: string }
export type Item = { item: string, count: number }
-- Une façon de contribuer à un petit chantier : donner (début d'identifiant des objets) ou travailler.
export type Way = {
	id: string,
	label: Text,
	units: number,
	prefixes: { string }?,
	count: number?,
	hold: number?,
}
export type Objective = {
	type: string,
	-- Ce qui est visé : PNJ, repère, espèce, objet, donjon, drapeau de choix... `targets` : plusieurs réponses justes.
	target: string?,
	targets: { string }?,
	count: number?,
	label: Text,
	-- Conditions de dialogue ; non remplies = objectif sans objet, donc fait.
	when: { string }?,
	-- Repère où aller. Avec `gesture`, l'objectif se fait par un geste à cet endroit.
	mark: string?,
	gesture: Text?,
	hold: number?,
	gives: { Item }?,
	takes: { Item }?,
	ways: { Way }?,
	-- Conversation ou scène filmée qui porte l'objectif.
	scene: string?,
	film: string?,
	-- PNJ qui propose un choix, trajet d'une escorte.
	npc: string?,
	route: string?,
}
export type Reward = {
	xp: number,
	ecus: number?,
	effects: { any }?,
}
export type Quest = {
	id: string,
	chapter: string,
	title: Text,
	summary: Text,
	level: number,
	giver: string?,
	-- Guidage : « fleche » (première heure) ou « zone » (PD §18.2).
	guide: string?,
	steps: { { Objective } },
	reward: Reward,
	next: any?,
}
export type Phase = { key: string, value: string, when: { string } }
export type Book = {
	first: string,
	quests: { Quest },
	byId: { [string]: Quest },
	phases: { Phase },
}
export type State = {
	quest: string?,
	step: number,
	counts: { number },
	done: { [string]: boolean },
}
export type Event = {
	type: string,
	target: string?,
	-- Autres noms de la même cible (zone de chasse d'une espèce, famille d'un objet).
	also: { string }?,
	amount: number?,
	level: number?,
}
export type Change = {
	kind: string,
	quest: string,
	step: number?,
	index: number?,
	count: number?,
	required: number?,
	reward: Reward?,
}

local StoryFlow = {}

StoryFlow.TYPES = {
	talk = true,
	reach = true,
	kill = true,
	gather = true,
	craft = true,
	deliver = true,
	escort = true,
	choice = true,
	interact = true,
	clue = true,
	dungeon = true,
	project = true,
	level = true,
} :: { [string]: boolean }

-- Liste lue sans risque : une liste absente se lit comme une liste vide.
local function each<T>(list: { T }?): { T }
	return list or {}
end

-- Bornes de structure et de texte, vérifiées par `validate`.
StoryFlow.MAX_STEPS = 9
StoryFlow.MAX_OBJECTIVES = 6
StoryFlow.MAX_COUNT = 999
StoryFlow.MAX_LABEL = 80
StoryFlow.MAX_TITLE = 60
StoryFlow.MAX_SUMMARY = 160
local MAX_AMOUNT = 1000

-- Clés de sauvegarde dans `storyFlags`.
local KEY_QUEST, KEY_STEP, KEY_COUNTS = "q", "q_pas", "q_compte"
local FINISHED = "-"

function StoryFlow.book(first: string, quests: { Quest }, phases: { Phase }?): Book
	local byId: { [string]: Quest } = {}
	for _, quest in quests do
		byId[quest.id] = quest
	end
	return { first = first, quests = quests, byId = byId, phases = phases or {} }
end

function StoryFlow.required(objective: Objective): number
	return objective.count or 1
end

-- Quête qui suit `quest`, selon les choix faits. nil : le livre s'arrête là.
function StoryFlow.nextOf(quest: Quest, context: any): string?
	local following = quest.next
	if type(following) == "string" then
		return following
	elseif type(following) == "table" then
		for _, branch in following :: { any } do
			if DialogueTree.met(branch.when, context) then
				return branch.quest
			end
		end
	end
	return nil
end

local function blank(quest: Quest?, step: number): { number }
	local counts: { number } = {}
	local objectives = if quest ~= nil then quest.steps[step] else nil
	for i = 1, if objectives ~= nil then #objectives else 0 do
		counts[i] = 0
	end
	return counts
end

local function copy(state: State): State
	return {
		quest = state.quest,
		step = state.step,
		counts = table.clone(state.counts),
		done = table.clone(state.done),
	}
end

local function complete(objective: Objective, count: number, context: any): boolean
	if not DialogueTree.met(objective.when, context) then
		return true
	end
	return count >= StoryFlow.required(objective)
end

-- Objectifs qui se remplissent tout seuls : niveau atteint, choix déjà fait.
local function refresh(objective: Objective, count: number, context: any): number
	if objective.type == "level" then
		return math.clamp(context.level or 0, count, StoryFlow.required(objective))
	elseif objective.type == "choice" then
		local value = (context.flags or {})[objective.target or ""]
		if type(value) == "string" and value ~= "" then
			return 1
		end
	end
	return count
end

-- Passe les étapes et les quêtes terminées, jusqu'à la première chose qui reste à faire.
local function settle(book: Book, state: State, context: any, changes: { Change })
	-- Garde-fou : jamais plus de tours que d'étapes dans tout le livre.
	for _ = 1, #book.quests * StoryFlow.MAX_STEPS do
		local quest = if state.quest ~= nil then book.byId[state.quest] else nil
		if quest == nil then
			return
		end
		local objectives = quest.steps[state.step]
		for index, objective in objectives do
			local before = state.counts[index] or 0
			state.counts[index] = refresh(objective, before, context)
			if before < StoryFlow.required(objective) and state.counts[index] > before then
				table.insert(changes, {
					kind = if state.counts[index] >= StoryFlow.required(objective)
						then "objectiveDone"
						else "progress",
					quest = quest.id,
					step = state.step,
					index = index,
					count = state.counts[index],
					required = StoryFlow.required(objective),
				})
			end
		end
		for index, objective in objectives do
			if not complete(objective, state.counts[index] or 0, context) then
				return
			end
		end
		if state.step < #quest.steps then
			state.step += 1
			state.counts = blank(quest, state.step)
			table.insert(changes, { kind = "stepStarted", quest = quest.id, step = state.step })
			continue
		end
		state.done[quest.id] = true
		table.insert(changes, { kind = "questDone", quest = quest.id, reward = quest.reward })
		local following = StoryFlow.nextOf(quest, context)
		state.step = 1
		if following == nil or book.byId[following] == nil then
			state.quest = nil
			state.counts = {}
			table.insert(changes, { kind = "bookDone", quest = quest.id })
			return
		end
		state.quest = following
		state.counts = blank(book.byId[following], 1)
		table.insert(changes, { kind = "questStarted", quest = following })
	end
end

function StoryFlow.newState(book: Book): State
	return { quest = book.first, step = 1, counts = blank(book.byId[book.first], 1), done = {} }
end

-- Relit l'avancement dans le profil. Tout ce qui est abîmé revient au début de l'étape ou de la quête, jamais
-- plus loin que là où le joueur était. Un livre qui a reçu une suite depuis la dernière visite reprend à la suite.
function StoryFlow.load(book: Book, data: any, context: any): State
	local flags = (if type(data) == "table" then data.storyFlags else nil) or {}
	local main = (if type(data) == "table" then data.mainQuest else nil) or {}
	local done: { [string]: boolean } = {}
	for id in book.byId do
		if type(main.done) == "table" and main.done[id] == true then
			done[id] = true
		end
	end
	local saved = flags[KEY_QUEST]
	if saved == FINISHED or (saved ~= nil and book.byId[saved] == nil) then
		-- Dernière quête faite en suivant le fil depuis le début, puis sa suite si elle existe maintenant.
		local id: string? = book.first
		for _ = 1, #book.quests do
			if id == nil or not done[id] then
				break
			end
			id = StoryFlow.nextOf(book.byId[id], context)
		end
		if id ~= nil and book.byId[id] == nil then
			id = nil
		end
		return {
			quest = id,
			step = 1,
			counts = blank(if id ~= nil then book.byId[id] else nil, 1),
			done = done,
		}
	end
	local quest = if saved ~= nil then book.byId[saved] else nil
	if quest == nil then
		local fresh = StoryFlow.newState(book)
		fresh.done = done
		return fresh
	end
	local step = tonumber(flags[KEY_STEP]) or 1
	if quest.steps[step] == nil then
		step = 1
	end
	local counts = blank(quest, step)
	local parts = string.split(flags[KEY_COUNTS] or "", ",")
	for index, objective in quest.steps[step] do
		local value = tonumber(parts[index])
		if value ~= nil and value == math.floor(value) then
			counts[index] = math.clamp(value, 0, StoryFlow.required(objective))
		end
	end
	return { quest = quest.id, step = step, counts = counts, done = done }
end

-- Écrit l'avancement dans le profil. `mainQuest.current` (ancienne intrigue) n'est pas touché.
function StoryFlow.save(state: State, data: any)
	local flags = table.clone(data.storyFlags or {})
	flags[KEY_QUEST] = state.quest or FINISHED
	flags[KEY_STEP] = tostring(state.step)
	local parts: { string } = {}
	for index, count in state.counts do
		parts[index] = tostring(count)
	end
	flags[KEY_COUNTS] = table.concat(parts, ",")
	data.storyFlags = flags
	local main = data.mainQuest or { index = 0, count = 0, done = {} }
	main.done = main.done or {}
	for id in state.done do
		main.done[id] = true
	end
	data.mainQuest = main
end

local function names(event: Event): { [string]: boolean }
	local set: { [string]: boolean } = {}
	if event.target ~= nil then
		set[event.target] = true
	end
	for _, name in each(event.also) do
		set[name] = true
	end
	return set
end

local function aims(objective: Objective, set: { [string]: boolean }): boolean
	if objective.target ~= nil and set[objective.target] then
		return true
	end
	for _, target in each(objective.targets) do
		if set[target] then
			return true
		end
	end
	return false
end

-- Premier objectif encore à faire de ce type qui vise cette cible. nil si le fait ne concerne pas l'étape.
function StoryFlow.wanted(
	book: Book,
	state: State,
	context: any,
	kind: string,
	event: Event
): (number?, Objective?)
	local quest = if state.quest ~= nil then book.byId[state.quest] else nil
	if quest == nil then
		return nil, nil
	end
	local set = names(event)
	for index, objective in quest.steps[state.step] do
		if
			objective.type == kind
			and not complete(objective, state.counts[index] or 0, context)
			and aims(objective, set)
		then
			return index, objective
		end
	end
	return nil, nil
end

-- Fait avancer l'histoire avec un fait de jeu. Renvoie (nouvel état, changements) ; aucun changement = le fait ne
-- comptait pas. « level » et « refresh » ne portent pas de cible : ils relisent seulement le contexte.
function StoryFlow.advance(
	book: Book,
	state: State,
	event: Event,
	context: any
): (State, { Change })
	local following = copy(state)
	local changes: { Change } = {}
	if event.type == "level" or event.type == "refresh" then
		settle(book, following, context, changes)
		return following, changes
	end
	local amount = event.amount or 1
	if
		not StoryFlow.TYPES[event.type]
		or type(amount) ~= "number"
		or amount ~= math.floor(amount)
		or amount < 1
		or amount > MAX_AMOUNT
	then
		return following, changes
	end
	local index, objective = StoryFlow.wanted(book, state, context, event.type, event)
	if index == nil or objective == nil then
		return following, changes
	end
	local required = StoryFlow.required(objective)
	following.counts[index] = math.min((following.counts[index] or 0) + amount, required)
	table.insert(changes, {
		kind = if following.counts[index] >= required then "objectiveDone" else "progress",
		quest = following.quest :: string,
		step = following.step,
		index = index,
		count = following.counts[index],
		required = required,
	})
	settle(book, following, context, changes)
	return following, changes
end

-- Objectif que ce geste, à ce repère, peut faire avancer (`way` : façon d'aider un petit chantier).
function StoryFlow.gesture(
	book: Book,
	state: State,
	context: any,
	mark: string,
	wayId: string?
): (Objective?, Way?)
	local quest = if state.quest ~= nil then book.byId[state.quest] else nil
	if quest == nil then
		return nil, nil
	end
	for index, objective in quest.steps[state.step] do
		if
			objective.mark ~= mark
			or complete(objective, state.counts[index] or 0, context)
			or (objective.gesture == nil and objective.ways == nil)
		then
			continue
		end
		if objective.ways == nil then
			return objective, nil
		end
		for _, way in objective.ways do
			if way.id == wayId then
				return objective, way
			end
		end
	end
	return nil, nil
end

-- Fait de jeu produit quand ce geste réussit.
function StoryFlow.eventOf(objective: Objective, way: Way?): Event
	local given = if objective.gives ~= nil then objective.gives[1] else nil
	return {
		type = objective.type,
		target = objective.target or (objective.targets or {})[1],
		amount = if way ~= nil
			then way.units
			elseif objective.type == "gather" and given ~= nil then given.count
			else 1,
	}
end

function StoryFlow.text(text: Text, language: string): string
	return if language == "en" then text.en else text.fr
end

-- Objectifs de l'étape en cours, pour l'écran. Un indice (`clue`) ne donne jamais son repère : le client reçoit
-- seulement la chaleur de la marque.
function StoryFlow.objectives(
	book: Book,
	state: State,
	context: any,
	language: string
): { { [string]: any } }
	local quest = if state.quest ~= nil then book.byId[state.quest] else nil
	local list: { { [string]: any } } = {}
	if quest == nil then
		return list
	end
	for index, objective in quest.steps[state.step] do
		if not DialogueTree.met(objective.when, context) then
			continue
		end
		local count = state.counts[index] or 0
		local line: { [string]: any } = {
			type = objective.type,
			label = StoryFlow.text(objective.label, language),
			count = count,
			required = StoryFlow.required(objective),
			done = complete(objective, count, context),
		}
		if objective.type ~= "clue" and not line.done then
			line.mark = objective.mark
				or (if objective.type == "reach" then objective.target else nil)
			line.npc = objective.npc
				or (
					if objective.type == "talk" or objective.type == "deliver"
						then objective.target
						else nil
				)
			line.gesture = if objective.gesture ~= nil
				then StoryFlow.text(objective.gesture, language)
				else nil
			line.hold = objective.hold
			if objective.ways ~= nil then
				line.ways = {}
				for _, way in objective.ways do
					table.insert(line.ways, {
						id = way.id,
						label = StoryFlow.text(way.label, language),
						hold = way.hold,
					})
				end
			end
		end
		table.insert(list, line)
	end
	return list
end

-- Premier objectif encore à faire (celui que montrent la ligne de suivi et le marqueur).
function StoryFlow.current(book: Book, state: State, context: any): (Objective?, number)
	local quest = if state.quest ~= nil then book.byId[state.quest] else nil
	if quest ~= nil then
		for index, objective in quest.steps[state.step] do
			if not complete(objective, state.counts[index] or 0, context) then
				return objective, state.counts[index] or 0
			end
		end
	end
	return nil, 0
end

-- Lignes du journal, au format de QuestJournal : quêtes faites et quête en cours. Les quêtes à venir n'y sont
-- JAMAIS, même verrouillées : leur titre raconterait la suite.
function StoryFlow.journalEntries(book: Book, state: State, context: any, language: string): { any }
	local entries: { any } = {}
	for _, quest in book.quests do
		if state.done[quest.id] or state.quest == quest.id then
			local entry: { [string]: any } = {
				id = quest.id,
				source = "main",
				title = StoryFlow.text(quest.title, language),
				level = quest.level,
				status = if state.quest == quest.id then "active" else "done",
				xp = quest.reward.xp,
				ecus = quest.reward.ecus or 0,
			}
			if state.quest == quest.id then
				local objective, count = StoryFlow.current(book, state, context)
				if objective ~= nil then
					entry.label = StoryFlow.text(objective.label, language)
					entry.count = count
					entry.required = StoryFlow.required(objective)
				end
			end
			table.insert(entries, entry)
		end
	end
	return entries
end

-- Ce que le monde montre à ce joueur seulement (PD §24.3) : pour chaque clé, la première valeur dont les
-- conditions sont remplies. Rien n'est dit des autres valeurs possibles.
function StoryFlow.phases(book: Book, context: any): { [string]: string }
	local result: { [string]: string } = {}
	for _, phase in book.phases do
		if result[phase.key] == nil and DialogueTree.met(phase.when, context) then
			result[phase.key] = phase.value
		end
	end
	return result
end

local function checkText(text: any, max: number, where: string, report: (string) -> ())
	if type(text) ~= "table" then
		report(where .. " : texte absent")
		return
	end
	for _, language in { "fr", "en" } do
		local length = if type(text[language]) == "string" then utf8.len(text[language]) else nil
		if length == nil or length == 0 or length > max then
			report(`{where} : texte {language} absent, vide ou de plus de {max} caractères`)
		end
	end
end

-- Défauts du livre, triés. `known(groupe, id)` (facultatif) dit si un repère, une scène, un film, un PNJ, un
-- objet ou un trajet existe.
function StoryFlow.validate(
	book: Book,
	known: ((group: string, id: string) -> boolean)?
): { string }
	local problems: { string } = {}
	local function report(message: string)
		table.insert(problems, message)
	end
	local function check(group: string, id: string?, where: string)
		if id ~= nil and known ~= nil and not known(group, id) then
			report(`{where} : {group} inconnu « {id} »`)
		end
	end
	local function checkWhen(when: { string }?, where: string)
		for _, text in each(when) do
			local _, reason = DialogueTree.parse(text)
			if reason ~= nil then
				report(where .. " : " .. reason)
			end
		end
	end
	if book.byId[book.first] == nil then
		report("première quête absente")
	end
	local reached: { [string]: boolean } = { [book.first] = true }
	for _, quest in book.quests do
		if book.byId[quest.id] ~= quest then
			report(quest.id .. " : identifiant en double")
		end
		checkText(quest.title, StoryFlow.MAX_TITLE, quest.id .. " titre", report)
		checkText(quest.summary, StoryFlow.MAX_SUMMARY, quest.id .. " résumé", report)
		if #quest.steps < 1 or #quest.steps > StoryFlow.MAX_STEPS then
			report(quest.id .. " : nombre d'étapes")
		end
		if quest.reward.xp < 0 or (quest.reward.ecus or 0) < 0 then
			report(quest.id .. " : récompense négative")
		end
		local branches: { any } = if type(quest.next) == "string"
			then { { quest = quest.next } }
			else quest.next or {}
		for i, branch in branches do
			reached[branch.quest] = true
			checkWhen(branch.when, quest.id .. " suite")
			if i == #branches and branch.when ~= nil and #branch.when > 0 then
				report(quest.id .. " : la dernière suite doit être sans condition")
			end
			if book.byId[branch.quest] == nil then
				report(`{quest.id} : suite inconnue « {branch.quest} »`)
			end
		end
		for step, objectives in quest.steps do
			if #objectives < 1 or #objectives > StoryFlow.MAX_OBJECTIVES then
				report(`{quest.id} étape {step} : nombre d'objectifs`)
			end
			for index, objective in objectives do
				local where = `{quest.id} étape {step}.{index}`
				local count = StoryFlow.required(objective)
				if not StoryFlow.TYPES[objective.type] then
					report(where .. " : type inconnu " .. tostring(objective.type))
				end
				if count ~= math.floor(count) or count < 1 or count > StoryFlow.MAX_COUNT then
					report(where .. " : quantité")
				end
				if
					objective.type ~= "level"
					and objective.target == nil
					and #(objective.targets or {}) == 0
				then
					report(where .. " : sans cible")
				end
				if objective.type == "choice" and objective.scene == nil then
					report(where .. " : choix sans conversation")
				end
				if objective.type == "clue" and objective.scene == nil then
					report(where .. " : indice sans récit")
				end
				if objective.gesture ~= nil then
					checkText(objective.gesture, 40, where .. " geste", report)
					if objective.mark == nil then
						report(where .. " : geste sans repère")
					end
				end
				checkText(objective.label, StoryFlow.MAX_LABEL, where, report)
				checkWhen(objective.when, where)
				check("repère", objective.mark, where)
				check("scène", objective.scene, where)
				check("film", objective.film, where)
				check("pnj", objective.npc, where)
				check("trajet", objective.route, where)
				if objective.type == "talk" or objective.type == "deliver" then
					check("pnj", objective.target, where)
				elseif objective.type == "reach" then
					check("repère", objective.target, where)
				end
				for _, list in { each(objective.gives), each(objective.takes) } do
					for _, entry in list do
						check("objet", entry.item, where)
					end
				end
				for _, way in each(objective.ways) do
					checkText(way.label, 40, where .. " façon " .. way.id, report)
					if way.prefixes == nil and way.hold == nil then
						report(where .. " : façon gratuite " .. way.id)
					end
				end
			end
		end
	end
	for _, quest in book.quests do
		if not reached[quest.id] then
			report(quest.id .. " : jamais atteinte")
		end
	end
	for _, phase in book.phases do
		checkWhen(phase.when, "décor " .. phase.key)
	end
	table.sort(problems)
	return problems
end

return StoryFlow
