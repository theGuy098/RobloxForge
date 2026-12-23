--!strict
-- Fabrique les conversations de l'histoire au format de DialogueTree, dans la langue du joueur. Une scène
-- s'écrit comme une pièce de théâtre : une liste de répliques, dites dans l'ordre, avec des réponses quand le
-- joueur a son mot à dire. Logique pure ; les scènes sont fournies par l'appelant (code serveur).
--
-- Réplique : { who?, fr, en, id?, when?, next?, on?, choices? }
--   `when` : conditions lues à l'ouverture ; non remplies, la réplique est sautée ;
--   `next` : identifiant de la réplique suivante, ou faux pour finir ; par défaut, celle d'après ;
--   `on` : effets à l'arrivée sur la réplique ;
--   `choices` : { { fr, en, next?, when?, effects? } }. Sans réponse écrite, un simple « … » fait avancer.

-- Chargement d'un module voisin, dans Roblox comme dans les tests Lune.
local function load(group: string, name: string): any
	if game ~= nil then
		return (require :: any)((script :: any).Parent.Parent[group][name])
	end
	return (require :: any)("../" .. group .. "/" .. name)
end

local DialogueTree = load("logic", "DialogueTree")

export type Choice = {
	fr: string,
	en: string,
	next: any?,
	when: { string }?,
	effects: { any }?,
}
export type Line = {
	fr: string,
	en: string,
	id: string?,
	who: string?,
	when: { string }?,
	next: any?,
	on: { any }?,
	choices: { Choice }?,
}
export type Scene = {
	id: string,
	-- Voix par défaut de la scène (clé de la table des noms).
	who: string,
	lines: { Line },
}
export type Names = { [string]: { fr: string, en: string } }

-- Liste lue sans risque : une liste absente se lit comme une liste vide.
local function each<T>(list: { T }?): { T }
	return list or {}
end

local StoryDialogue = {}

-- Réponse qui fait simplement avancer le récit.
StoryDialogue.CONTINUE = "…"
local EXIT = { fr = "Au revoir.", en = "Goodbye." }

local function pick(text: any, language: string): string
	return if language == "en" then text.en else text.fr
end

local function idOf(line: Line, index: number): string
	return line.id or ("l" .. index)
end

-- Première réplique jouable à partir de `index`, ou nil si la scène est finie.
local function playable(scene: Scene, index: number, context: any): string?
	for i = index, #scene.lines do
		if DialogueTree.met(scene.lines[i].when, context) then
			return idOf(scene.lines[i], i)
		end
	end
	return nil
end

-- Où mène `next` écrit à la réplique `index` : rien = réplique suivante, faux = fin, texte = saut.
local function target(scene: Scene, index: number, jump: any, context: any): string?
	if jump == false then
		return nil
	elseif type(jump) == "string" then
		for i, line in scene.lines do
			if idOf(line, i) == jump then
				return playable(scene, i, context)
			end
		end
		return jump
	end
	return playable(scene, index + 1, context)
end

-- Arbre de la scène pour ce joueur. `npcId` : à qui (ou à quoi) l'on parle. nil si rien n'est à dire.
function StoryDialogue.build(
	scene: Scene,
	npcId: string,
	names: Names,
	language: string,
	context: any
): any?
	local start = playable(scene, 1, context)
	if start == nil then
		return nil
	end
	local nodes: { [string]: any } = {}
	for index, line in scene.lines do
		if not DialogueTree.met(line.when, context) then
			continue
		end
		local choices: { any } = {}
		for _, choice in each(line.choices) do
			table.insert(choices, {
				text = pick(choice, language),
				next = target(scene, index, choice.next, context),
				requires = choice.when,
				effects = choice.effects,
			})
		end
		if #choices == 0 then
			choices[1] = {
				text = StoryDialogue.CONTINUE,
				next = target(scene, index, line.next, context),
			}
		end
		local id = idOf(line, index)
		nodes[id] = {
			id = id,
			speaker = pick(names[line.who or scene.who] or EXIT, language),
			text = pick(line, language),
			choices = choices,
			onEnter = line.on,
		}
	end
	return {
		id = scene.id,
		npcId = npcId,
		start = start,
		nodes = nodes,
		exitText = pick(EXIT, language),
		exitByWindow = true,
	}
end

-- Défauts d'une scène, dans les deux langues. `contexts` : situations à essayer (choix différents) ; une
-- réplique doit être atteinte dans au moins une d'elles, et chaque situation doit donner un arbre jouable.
function StoryDialogue.validate(scene: Scene, names: Names, contexts: { any }): { string }
	local problems: { string } = {}
	local seen: { [string]: boolean } = {}
	local ids: { [string]: boolean } = {}
	for index, line in scene.lines do
		local id = idOf(line, index)
		if ids[id] then
			table.insert(problems, `{scene.id} : réplique en double {id}`)
		end
		ids[id] = true
		if names[line.who or scene.who] == nil then
			table.insert(problems, `{scene.id}/{id} : voix inconnue`)
		end
	end
	for _, context in contexts do
		for _, language in { "fr", "en" } do
			local tree = StoryDialogue.build(scene, scene.id, names, language, context)
			if tree == nil then
				continue
			end
			for _, problem in DialogueTree.validate(tree) do
				-- Une branche fermée par un choix différent n'est pas une faute : elle est comptée plus bas.
				if string.find(problem, "inaccessible", 1, true) == nil then
					table.insert(problems, `{scene.id} ({language}) : {problem}`)
				end
			end
			local queue: { string } = { tree.start }
			local queued: { [string]: boolean } = { [tree.start] = true }
			while #queue > 0 do
				local id = table.remove(queue) :: string
				if tree.nodes[id] == nil then
					continue
				end
				seen[id .. "|" .. language] = true
				for _, choice in tree.nodes[id].choices do
					local following = choice.next
					if following ~= nil and not queued[following] then
						queued[following] = true
						table.insert(queue, following)
					end
				end
			end
		end
	end
	for id in ids do
		if not seen[id .. "|fr"] then
			table.insert(problems, `{scene.id}/{id} : jamais dite`)
		end
	end
	return problems
end

return StoryDialogue
