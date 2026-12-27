--!strict
-- Les chapitres écrits, assemblés : quêtes dans l'ordre, scènes (arbres de dialogue), points du monde,
-- personnages, et les deux tables de textes (`textes.fr`, `textes.en`), lues aussi par le client.
-- Rien ne s'écrit ici : ajouter une quête se fait dans Prologue.lua ou Chapitre1.lua. La suite à écrire et le
-- catalogue des choix restent côté serveur (server/histoire), et le serveur joue server/histoire/RecitComplet.
-- Un chapitre peut manquer : la place n'envoie que ceux que les joueurs peuvent jouer (voir `facultatif`).

-- Chargement d'un module voisin, dans Roblox comme dans les tests Lune.
local function load(name: string): any
	if game ~= nil then
		return (require :: any)((script :: any).Parent[name])
	end
	return (require :: any)("./" .. name)
end

-- Chapitre qui n'est pas encore envoyé aux joueurs : nil s'il est absent du dossier. L'outil d'envoi
-- (tools/demarrage/manifeste.luau) suit `load`, pas cette fonction : pour envoyer un chapitre de plus, l'écrire
-- avec `load`. `Recit.build` permet aux tests de jouer les deux cas.
local function facultatif(name: string): any
	if game ~= nil then
		local module = (script :: any).Parent:FindFirstChild(name)
		return if module ~= nil then (require :: any)(module) else nil
	end
	return (require :: any)("./" .. name)
end

local Ecriture = load("Ecriture")
local Gens = load("Gens")
local Lieux = load("Lieux")

local function build(modules: { any }): any
	local texts = Ecriture.newTexts()
	local Recit = {
		chapters = {} :: { any },
		quests = {} :: { any },
		byId = {} :: { [string]: any },
		order = {} :: { [string]: number },
		scenes = {} :: { [string]: any },
		points = table.clone(Lieux.points),
		reperes = table.clone(Lieux.reperes),
		people = table.clone(Gens.gens),
		-- Personnages de la carte que le récit fait parler (Gens.postes).
		postes = table.clone(Gens.postes),
		-- Nombre de secrets de la quête c0_09.
		secrets = 6,
		textes = texts,
	}

	local names = table.clone(Gens.noms)
	for _, module in modules do
		for key, name in module.noms or {} do
			names[key] = name
		end
		for id, point in module.points or {} do
			Recit.points[id] = point
		end
		for id, spot in module.reperes or {} do
			Recit.reperes[id] = spot
		end
		for id, poste in module.postes or {} do
			Recit.postes[id] = poste
		end
		for _, person in module.gens or {} do
			table.insert(Recit.people, person)
		end
	end
	for key, name in names do
		Ecriture.put(texts, "nom_" .. key, name[1], name[2])
	end
	for _, person in Recit.people do
		Ecriture.put(texts, "salut_" .. person.id, person.hello.fr, person.hello.en)
	end
	for id, point in Recit.points do
		Ecriture.put(texts, "lieu_" .. id, point.fr, point.en)
	end
	for id, verb in Lieux.gestes do
		Ecriture.put(texts, "geste_" .. id, verb[1], verb[2])
	end

	for _, module in modules do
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
			table.insert(Recit.quests, quest)
			Recit.byId[quest.id] = quest
			Recit.order[quest.id] = #Recit.quests
		end
	end
	return Recit
end

local chapters = { load("Prologue") }
local chapitre1 = facultatif("Chapitre1")
if chapitre1 ~= nil then
	table.insert(chapters, chapitre1)
end

local Recit = build(chapters)
Recit.build = build

return Recit
