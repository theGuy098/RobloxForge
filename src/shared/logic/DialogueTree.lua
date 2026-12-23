--!strict
-- Arbres de dialogue à embranchements (logique pure, aucune API Roblox).
-- Un arbre est une table de nœuds : chaque nœud porte la réplique d'un PNJ et ses réponses. Une réponse
-- peut exiger des conditions (niveau, quête, réputation, objet, drapeau) et déclencher des effets.
-- Ce module ne fait qu'évaluer : les effets sont renvoyés sous forme de données, et c'est le serveur qui
-- les applique (XP, objets, quêtes, boutiques). Aucun état reçu n'est modifié : chaque action rend un nouvel
-- état. L'horloge et le contexte joueur sont fournis par l'appelant.

-- Chargement d'un module voisin, dans Roblox comme dans les tests Lune.
local function load(group: string, name: string): any
	if game ~= nil then
		return (require :: any)((script :: any).Parent.Parent[group][name])
	end
	return (require :: any)("../" .. group .. "/" .. name)
end

local Reputation = load("logic", "Reputation")
local ReputationData = load("data", "ReputationData")

export type Context = {
	level: number?,
	-- Quête -> état : "none", "active" ou "done".
	quests: { [string]: string }?,
	-- Ville -> points de réputation.
	reputation: { [string]: number }?,
	-- Identifiant d'objet -> quantité possédée.
	items: { [string]: number }?,
	-- Vrai si le joueur a déjà une classe active.
	hasClass: boolean?,
	-- Drapeau -> valeur texte (choix de l'histoire), ou vrai quand il est simplement posé.
	flags: { [string]: any }?,
}

-- Effet déclaratif. Seuls les champs de sa forme (voir EFFECT_FIELDS) sont lus.
export type Effect = {
	kind: string,
	amount: number?,
	item: string?,
	count: number?,
	flag: string?,
	-- Valeur du drapeau (setFlag) ; DialogueTree.FLAG_SET si absente. La première valeur écrite est définitive.
	value: string?,
	city: string?,
	quest: string?,
	npc: string?,
	class: string?,
	-- Gains qui partagent la même marque : un seul d'entre eux est accordé (ex. un livre au choix).
	claim: string?,
}

export type Choice = {
	text: string,
	next: string?,
	requires: { string }?,
	effects: { Effect }?,
	-- Sortie « plus tard » : quitter ainsi n'accomplit pas l'objectif d'histoire attaché à la scène.
	later: boolean?,
}

export type Node = {
	id: string,
	speaker: string,
	text: string,
	choices: { Choice },
	onEnter: { Effect }?,
}

-- Départ conditionnel : le premier dont les conditions passent remplace `start`.
export type Opening = { requires: { string }, node: string }

export type Tree = {
	npcId: string,
	start: string,
	openings: { Opening }?,
	-- Identifiant de scène (base des identifiants de gain) ; npcId si absent.
	id: string?,
	-- Vrai si les textes sont des clés de Strings, à traduire à l'affichage.
	keyed: boolean?,
	nodes: { [string]: Node },
}

export type State = {
	tree: Tree,
	nodeId: string,
	ended: boolean,
}

-- Réponse proposée au joueur. `index` renvoie à la position dans node.choices ; 0 désigne la sortie de secours.
export type Option = {
	index: number,
	text: string,
	exit: boolean,
}

export type Condition = {
	-- "level", "quest", "reputation", "hasItem" ou "flag".
	kind: string,
	-- Identifiant visé : quête, ville, objet ou drapeau ; vide pour "level".
	key: string,
	-- Seuil (niveau, quantité), état de quête, rang visé, ou vrai pour un drapeau.
	value: any,
	-- Condition inversée (préfixe « ! »).
	negated: boolean?,
}

local DialogueTree = {}

-- Liste lue sans risque : une liste absente se lit comme une liste vide.
local function items<T>(list: { T }?): { T }
	return list or {}
end

-- Un écran de téléphone ne lit pas davantage : au-delà, le texte est rejeté par validate.
DialogueTree.MAX_TEXT = 160
DialogueTree.MAX_CHOICES = 5
-- Sortie de secours : proposée à chaque fois qu'aucune réponse de sortie n'est accessible, pour qu'un
-- joueur qui ne remplit aucune condition puisse toujours quitter la conversation.
DialogueTree.FALLBACK_EXIT = "Au revoir."
DialogueTree.QUEST_STATES = { none = true, active = true, done = true }

-- Champs obligatoires de chaque effet. Un effet inconnu est refusé par validate.
local EFFECT_FIELDS: { [string]: { string } } = {
	giveXp = { "amount" },
	giveItem = { "item", "count" },
	setFlag = { "flag" },
	reputation = { "city", "amount" },
	startQuest = { "quest" },
	openShop = { "npc" },
	takeItem = { "item", "count" },
	giveBook = { "class" },
}

-- Valeur d'un drapeau posé sans valeur précise.
DialogueTree.FLAG_SET = "oui"

local function isWhole(value: any): boolean
	return type(value) == "number"
		and value == value
		and value ~= math.huge
		and value ~= -math.huge
		and math.floor(value) == value
end

-- Rang de réputation par identifiant (ordre du plus bas au plus haut), ou nil si inconnu.
local function rankIndex(rankId: string): number?
	for index, rank in ReputationData.ranks do
		if rank.id == rankId then
			return index
		end
	end
	return nil
end

-- Lit une condition écrite en texte. Renvoie la condition, ou nil et le motif du refus.
-- Un « ! » devant n'importe quelle condition l'inverse : « !flag:dormeur=tue ».
function DialogueTree.parse(text: string): (Condition?, string?)
	local inner = string.match(text, "^!([^!].*)$")
	if inner ~= nil then
		local condition, reason = DialogueTree.parse(inner)
		if condition == nil then
			return nil, reason
		end
		condition.negated = true
		return condition, nil
	end
	local level = string.match(text, "^level>=(%d+)$")
	if level ~= nil then
		return { kind = "level", key = "", value = tonumber(level) }, nil
	end
	local questId, questState = string.match(text, "^quest:([%w_]+)=([%w_]+)$")
	if questId ~= nil and questState ~= nil then
		if not DialogueTree.QUEST_STATES[questState] then
			return nil, "état de quête inconnu : " .. questState
		end
		return { kind = "quest", key = questId, value = questState }, nil
	end
	local city, rank = string.match(text, "^reputation:([%w_]+)>=([%w_]+)$")
	if city ~= nil and rank ~= nil then
		if rankIndex(rank) == nil then
			return nil, "rang de réputation inconnu : " .. rank
		end
		return { kind = "reputation", key = city, value = rank }, nil
	end
	-- Forme avec quantité d'abord : « hasItem:x>=3 » ne doit pas être lue comme un identifiant « x>=3 ».
	local itemWithCount, count = string.match(text, "^hasItem:([%w_]+)>=(%d+)$")
	if itemWithCount ~= nil then
		return { kind = "hasItem", key = itemWithCount, value = tonumber(count) }, nil
	end
	local item = string.match(text, "^hasItem:([%w_]+)$")
	if item ~= nil then
		return { kind = "hasItem", key = item, value = 1 }, nil
	end
	local flag = string.match(text, "^flag:([%w_]+)$")
	if flag ~= nil then
		return { kind = "flag", key = flag, value = true }, nil
	end
	local named, value = string.match(text, "^flag:([%w_]+)=([%w_]+)$")
	if named ~= nil then
		return { kind = "flag", key = named, value = value }, nil
	end
	if text == "hasClass" then
		return { kind = "hasClass", key = "", value = true }, nil
	end
	return nil, "condition illisible : " .. text
end

-- Vrai si la condition est remplie par le contexte. Une condition illisible n'est jamais remplie.
local function holds(condition: Condition, context: Context): boolean
	if condition.kind == "level" then
		return (context.level or 0) >= condition.value
	elseif condition.kind == "quest" then
		local quests = context.quests or {}
		return (quests[condition.key] or "none") == condition.value
	elseif condition.kind == "reputation" then
		local points = (context.reputation or {})[condition.key] or 0
		local current = rankIndex(Reputation.rank(ReputationData, points).id) or 1
		return current >= (rankIndex(condition.value) or math.huge)
	elseif condition.kind == "hasItem" then
		return ((context.items or {})[condition.key] or 0) >= condition.value
	elseif condition.kind == "flag" then
		local held = (context.flags or {})[condition.key]
		if condition.value == true then
			return held ~= nil and held ~= false
		end
		return held == condition.value
	elseif condition.kind == "hasClass" then
		return context.hasClass == true
	end
	return false
end

local function requirementsMet(requires: { string }?, context: Context): boolean
	for _, text in items(requires) do
		local condition = DialogueTree.parse(text)
		if condition == nil or holds(condition, context) == (condition.negated == true) then
			return false
		end
	end
	return true
end

-- Vrai si toutes les conditions passent. Sert aussi aux embranchements de l'histoire (StoryFlow).
function DialogueTree.meets(requires: { string }?, context: Context): boolean
	return requirementsMet(requires, context)
end

local function copyEffects(list: { Effect }?, out: { Effect }): { Effect }
	for _, effect in items(list) do
		table.insert(out, effect)
	end
	return out
end

local function endState(state: State): State
	return { tree = state.tree, nodeId = state.nodeId, ended = true }
end

-- Réponses accessibles dans le nœud. Une sortie est toujours proposée : si aucune réponse de sortie ne
-- passe les conditions, la sortie de secours (index 0) est ajoutée.
function DialogueTree.available(node: Node, context: Context): { Option }
	local options: { Option } = {}
	local hasExit = false
	for index, choice in node.choices do
		if requirementsMet(choice.requires, context) then
			local exit = choice.next == nil
			hasExit = hasExit or exit
			table.insert(options, { index = index, text = choice.text, exit = exit })
		end
	end
	if not hasExit then
		table.insert(options, { index = 0, text = DialogueTree.FALLBACK_EXIT, exit = true })
	end
	return options
end

-- Démarre la conversation au nœud de départ, ou au premier départ conditionnel dont les conditions passent.
-- Renvoie l'état et les effets de l'entrée dans ce nœud.
function DialogueTree.start(tree: Tree, context: Context?): (State, { Effect })
	local nodeId = tree.start
	for _, opening in items(tree.openings) do
		if tree.nodes[opening.node] ~= nil and requirementsMet(opening.requires, context or {}) then
			nodeId = opening.node
			break
		end
	end
	local state: State = { tree = tree, nodeId = nodeId, ended = false }
	local startNode = tree.nodes[nodeId]
	return state, copyEffects(startNode and startNode.onEnter, {})
end

-- Choisit la réponse d'index `index` (position dans node.choices, ou 0 pour la sortie de secours).
-- Renvoie le nouvel état, les effets à appliquer, et un motif quand le choix est refusé (état inchangé).
function DialogueTree.choose(
	state: State,
	index: number,
	context: Context
): (State, { Effect }, string?)
	if state.ended then
		return state, {}, "ended"
	end
	local node = state.tree.nodes[state.nodeId]
	if node == nil then
		return state, {}, "node_missing"
	end
	local accepted = false
	for _, option in DialogueTree.available(node, context) do
		if option.index == index then
			accepted = true
			break
		end
	end
	if not accepted then
		return state, {}, "choice_unavailable"
	end
	if index == 0 then
		return endState(state), {}, nil
	end

	local choice = node.choices[index]
	local effects = copyEffects(choice.effects, {})
	if choice.next == nil then
		return endState(state), effects, nil
	end
	local nextNode = state.tree.nodes[choice.next]
	if nextNode == nil then
		return state, {}, "node_missing"
	end
	-- Les effets d'entrée du nouveau nœud suivent ceux de la réponse, dans l'ordre de lecture.
	copyEffects(nextNode.onEnter, effects)
	return { tree = state.tree, nodeId = choice.next, ended = false }, effects, nil
end

-- Vue du nœud courant pour l'interface : qui parle, ce qu'il dit, et les réponses proposées.
function DialogueTree.view(
	state: State,
	context: Context
): { speaker: string, text: string, options: { Option } }
	local node = state.tree.nodes[state.nodeId]
	if state.ended or node == nil then
		return { speaker = "", text = "", options = {} }
	end
	return {
		speaker = node.speaker,
		text = node.text,
		options = DialogueTree.available(node, context),
	}
end

local function checkEffect(effect: any, where: string, report: (string) -> ())
	if type(effect) ~= "table" then
		report(where .. " : effet mal formé")
		return
	end
	local fields = EFFECT_FIELDS[effect.kind]
	if fields == nil then
		report(where .. " : effet inconnu « " .. tostring(effect.kind) .. " »")
		return
	end
	for _, field in fields do
		local value = effect[field]
		if value == nil then
			report(where .. " : champ « " .. field .. " » absent de l'effet " .. effect.kind)
		elseif field == "amount" or field == "count" then
			if not isWhole(value) then
				report(where .. " : « " .. field .. " » doit être un entier")
			elseif field == "count" and value <= 0 then
				report(where .. " : « count » doit être positif")
			elseif field == "amount" and effect.kind == "giveXp" and value <= 0 then
				report(where .. " : un gain d'XP doit être positif")
			elseif field == "amount" and effect.kind == "reputation" and value == 0 then
				report(where .. " : une variation de réputation ne peut pas être nulle")
			end
		elseif type(value) ~= "string" or value == "" then
			report(where .. " : « " .. field .. " » doit être un texte non vide")
		end
	end
	for _, field in { "value", "claim" } do
		local value = effect[field]
		if value ~= nil and (type(value) ~= "string" or string.match(value, "^[%w_]+$") == nil) then
			report(where .. " : « " .. field .. " » doit être un identifiant")
		end
	end
end

-- Liste les défauts de l'arbre, triés. Une liste vide signifie que l'arbre est jouable.
-- Contrôles : nœud de départ, identifiants, longueur des textes, nombre de réponses, cibles, conditions,
-- effets, nœuds inaccessibles, et cycles sans sortie (un joueur ne doit jamais tourner en rond sans fin).
function DialogueTree.validate(tree: Tree): { string }
	local problems: { string } = {}
	local function report(message: string)
		table.insert(problems, message)
	end

	if type(tree.npcId) ~= "string" or tree.npcId == "" then
		report("identifiant de PNJ absent")
	end
	if tree.nodes[tree.start] == nil then
		report("nœud de départ absent : " .. tostring(tree.start))
		table.sort(problems)
		return problems
	end

	for key, node in tree.nodes do
		local where = "nœud " .. key
		if node.id ~= key then
			report(where .. " : identifiant interne « " .. tostring(node.id) .. " » incohérent")
		end
		if type(node.speaker) ~= "string" or node.speaker == "" then
			report(where .. " : locuteur absent")
		end
		local length = utf8.len(node.text)
		if length == nil or length == 0 then
			report(where .. " : texte vide ou invalide")
		elseif length > DialogueTree.MAX_TEXT then
			report(
				where
					.. " : texte de "
					.. length
					.. " caractères (maximum "
					.. DialogueTree.MAX_TEXT
					.. ")"
			)
		end
		if #node.choices > DialogueTree.MAX_CHOICES then
			report(
				where
					.. " : "
					.. #node.choices
					.. " réponses (maximum "
					.. DialogueTree.MAX_CHOICES
					.. ")"
			)
		end
		for index, choice in node.choices do
			local choiceWhere = where .. ", réponse " .. index
			if type(choice.text) ~= "string" or choice.text == "" then
				report(choiceWhere .. " : texte vide")
			end
			if choice.next ~= nil and tree.nodes[choice.next] == nil then
				report(choiceWhere .. " : cible absente « " .. choice.next .. " »")
			end
			for _, text in items(choice.requires) do
				local _, reason = DialogueTree.parse(text)
				if reason ~= nil then
					report(choiceWhere .. " : " .. reason)
				end
			end
			for _, effect in items(choice.effects) do
				checkEffect(effect, choiceWhere, report)
			end
		end
		for _, effect in items(node.onEnter) do
			checkEffect(effect, where .. ", à l'entrée", report)
		end
	end

	-- Accessibilité : parcours en avant depuis le départ, sans tenir compte des conditions.
	local reached: { [string]: boolean } = { [tree.start] = true }
	local queue = { tree.start }
	for _, opening in items(tree.openings) do
		if tree.nodes[opening.node] == nil then
			report("départ conditionnel absent : " .. tostring(opening.node))
		elseif not reached[opening.node] then
			reached[opening.node] = true
			table.insert(queue, opening.node)
		end
		for _, text in opening.requires do
			local _, reason = DialogueTree.parse(text)
			if reason ~= nil then
				report("départ conditionnel « " .. opening.node .. " » : " .. reason)
			end
		end
	end
	while #queue > 0 do
		local id = table.remove(queue) :: string
		for _, choice in tree.nodes[id].choices do
			local target = choice.next
			if target ~= nil and tree.nodes[target] ~= nil and not reached[target] then
				reached[target] = true
				table.insert(queue, target)
			end
		end
	end
	for key in tree.nodes do
		if not reached[key] then
			report("nœud inaccessible : " .. key)
		end
	end

	-- Sortie : un nœud peut conclure s'il finit la conversation ou mène à un nœud qui peut la conclure.
	local canExit: { [string]: boolean } = {}
	for key, node in tree.nodes do
		if #node.choices == 0 then
			canExit[key] = true
		end
		for _, choice in node.choices do
			if choice.next == nil then
				canExit[key] = true
			end
		end
	end
	local changed = true
	while changed do
		changed = false
		for key, node in tree.nodes do
			if not canExit[key] then
				for _, choice in node.choices do
					if choice.next ~= nil and canExit[choice.next] then
						canExit[key] = true
						changed = true
						break
					end
				end
			end
		end
	end
	for key in tree.nodes do
		if reached[key] and not canExit[key] then
			report("cycle sans sortie autour du nœud " .. key)
		end
	end

	table.sort(problems)
	return problems
end

return DialogueTree
