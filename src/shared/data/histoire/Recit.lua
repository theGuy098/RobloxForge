--!strict
-- Les chapitres écrits, assemblés : quêtes dans l'ordre, scènes (arbres de dialogue), points du monde,
-- personnages, et les deux tables de textes (`textes.fr`, `textes.en`), lues aussi par le client.
-- Rien ne s'écrit ici : ajouter une quête se fait dans Prologue.lua ou Chapitre1.lua. La suite à écrire et le
-- catalogue des choix restent côté serveur (server/histoire), et le serveur joue server/histoire/RecitComplet.

-- Chargement d'un module voisin, dans Roblox comme dans les tests Lune.
local function load(name: string): any
	if game ~= nil then
		return (require :: any)((script :: any).Parent[name])
	end
	return (require :: any)("./" .. name)
end

local Ecriture = load("Ecriture")
local Gens = load("Gens")
local Lieux = load("Lieux")

local texts = Ecriture.newTexts()

local Recit = {
	chapters = {} :: { any },
	quests = {} :: { any },
	byId = {} :: { [string]: any },
	order = {} :: { [string]: number },
	scenes = {} :: { [string]: any },
	points = Lieux.points,
	reperes = Lieux.reperes,
	people = Gens.gens,
	-- Nombre de secrets de la quête c0_09.
	secrets = 6,
	textes = texts,
}

for key, name in Gens.noms do
	Ecriture.put(texts, "nom_" .. key, name[1], name[2])
end
for _, person in Gens.gens do
	Ecriture.put(texts, "salut_" .. person.id, person.hello.fr, person.hello.en)
end
for id, point in Lieux.points do
	Ecriture.put(texts, "lieu_" .. id, point.fr, point.en)
end
for id, verb in Lieux.gestes do
	Ecriture.put(texts, "geste_" .. id, verb[1], verb[2])
end

local function add(quest: any)
	table.insert(Recit.quests, quest)
	Recit.byId[quest.id] = quest
	Recit.order[quest.id] = #Recit.quests
end

-- Chapitres écrits.
for _, module in { load("Prologue"), load("Chapitre1") } do
	local chapter = module.chapter
	table.insert(Recit.chapters, {
		id = chapter.id,
		title = Ecriture.put(texts, chapter.id, chapter.title[1], chapter.title[2]),
	})
	for id, scene in module.scenes do
		Recit.scenes[id] = Ecriture.tree(id, scene, texts)
	end
	for _, source in module.quests do
		local quest = table.clone(source)
		quest.chapter = chapter.id
		quest.title = Ecriture.put(texts, quest.id, source.title[1], source.title[2])
		quest.objectives = {}
		for index, objective in source.objectives do
			local copy = table.clone(objective)
			copy.label = Ecriture.put(
				texts,
				quest.id .. "_o" .. index,
				objective.label[1],
				objective.label[2]
			)
			table.insert(quest.objectives, copy)
		end
		add(quest)
	end
end

return Recit
