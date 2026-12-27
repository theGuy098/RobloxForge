--!strict
-- Atelier d'écriture du récit. Les chapitres s'écrivent avec le français et l'anglais côte à côte
-- (`{ fr = "...", en = "..." }`) ; ce module en tire les arbres de dialogue (dont les textes deviennent des
-- clés) et les deux tables de textes. Une langue ne peut donc pas oublier une phrase de l'autre.

export type Text = { fr: string, en: string }

-- Réponse : { fr = , en = , next = , requires = , effects = , later = }.
-- Réplique : { who = , fr = , en = , effects = , choices = { ... } }. Sans `choices`, une seule sortie :
-- « Continuer », ou `next` si la réplique en a un.
export type Effect = {
	kind: string,
	flag: string?,
	value: string?,
	item: string?,
	count: number?,
	amount: number?,
	city: string?,
	class: string?,
	claim: string?,
}
export type Choice = {
	fr: string,
	en: string,
	next: string?,
	requires: { string }?,
	effects: { Effect }?,
	later: boolean?,
}
export type Line = {
	who: string?,
	fr: string,
	en: string,
	next: string?,
	effects: { Effect }?,
	choices: { Choice }?,
}
export type Scene = {
	-- Personnage ou point du monde auquel la scène est attachée.
	at: string,
	-- Personnage qui parle par défaut (clé de Gens.noms).
	who: string,
	openings: { { requires: { string }, node: string } }?,
	start: string?,
	lines: { [string]: Line },
}

-- Quête telle qu'on l'écrit : `title` et `label` valent { "français", "anglais" }.
export type Step = {
	type: string,
	target: string,
	label: { string }?,
	also: { string }?,
	kind: string?,
	item: string?,
	count: number?,
	scene: string?,
	at: string?,
	path: { string }?,
	when: { string }?,
	-- Domaine attendu et son remplaçant : voir StoryFlow.Objective et server/histoire/Attentes.
	lien: string?,
	standIn: any?,
	note: string?,
}
export type Quest = {
	id: string,
	title: { string },
	level: number,
	when: { string }?,
	objectives: { Step },
	reward: { xp: number, ecus: number, materials: any?, consumables: any? },
}

export type Texts = { fr: { [string]: string }, en: { [string]: string } }

local Ecriture = {}

Ecriture.PREFIX = "hist_"
local CONTINUE = "hist_continuer"

function Ecriture.newTexts(): Texts
	return { fr = {}, en = {} }
end

-- Enregistre un texte sous sa clé et renvoie la clé.
function Ecriture.put(texts: Texts, key: string, fr: string, en: string): string
	local full = Ecriture.PREFIX .. key
	assert(texts.fr[full] == nil, "texte en double : " .. full)
	texts.fr[full] = fr
	texts.en[full] = en
	return full
end

-- Arbre de dialogue d'une scène (format de DialogueTree), textes remplacés par leurs clés.
function Ecriture.tree(id: string, scene: Scene, texts: Texts): any
	local nodes: { [string]: any } = {}
	for name, line in scene.lines do
		local base = id .. "_" .. name
		local choices = {}
		for index, choice in line.choices or {} :: { Choice } do
			table.insert(choices, {
				text = Ecriture.put(texts, base .. "_" .. index, choice.fr, choice.en),
				next = choice.next,
				requires = choice.requires,
				effects = choice.effects,
				later = choice.later,
			})
		end
		if #choices == 0 then
			choices[1] = { text = CONTINUE, next = line.next }
		end
		nodes[name] = {
			id = name,
			speaker = Ecriture.PREFIX .. "nom_" .. (line.who or scene.who),
			text = Ecriture.put(texts, base, line.fr, line.en),
			choices = choices,
			onEnter = line.effects,
		}
	end
	return {
		id = id,
		npcId = scene.at,
		start = scene.start or "a",
		openings = scene.openings,
		keyed = true,
		nodes = nodes,
	}
end

return Ecriture
