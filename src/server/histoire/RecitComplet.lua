--!strict
-- Le récit tel que le serveur le joue : les chapitres écrits (shared/data/histoire/Recit, dont le client a besoin
-- pour les textes), puis la suite à écrire (Suite.lua).
-- SECRET D'AUTEUR : la suite et le catalogue des drapeaux dévoilent la fin. ReplicatedStorage est lisible par un
-- client modifié : ils restent ici, et rien dans shared/ ou client/ ne doit les charger.

local Recit: any
local Suite: any
local Lieux: any
local DungeonEntrees: any
if game ~= nil then
	local shared = (game :: any):GetService("ReplicatedStorage"):WaitForChild("Shared")
	Recit = (require :: any)(shared.data.histoire.Recit)
	Suite = (require :: any)((script :: any).Parent.Suite)
	Lieux = (require :: any)(shared.data.histoire.Lieux)
	DungeonEntrees = (require :: any)((script :: any).Parent.Parent.donjons.DungeonEntrees)
else
	Recit = (require :: any)("../../shared/data/histoire/Recit")
	Suite = (require :: any)("./Suite")
	Lieux = (require :: any)("../../shared/data/histoire/Lieux")
	DungeonEntrees = (require :: any)("../donjons/DungeonEntrees")
end

-- Entrée de chaque donjon : sa place définitive d'abord. StoryService choisit l'entrée provisoire, comme le donjon,
-- quand le terrain définitif manque.
for id, spots in DungeonEntrees do
	Lieux.entrees[id] = { x = spots.lieu.x, z = spots.lieu.z }
end

-- Chapitres écrits dont le client n'a peut-être pas encore le texte (voir Recit.facultatif) : l'histoire s'arrête
-- devant, et reprend là le jour où ils arrivent.
local EN_ATTENTE = { { id = "c1", first = "c1_01", level = 20 } }

local function complete(recit: any): any
	-- Copies des listes complétées : la table partagée n'est jamais modifiée.
	local whole: any = table.clone(recit)
	whole.chapters = table.clone(recit.chapters)
	whole.quests = table.clone(recit.quests)
	whole.byId = table.clone(recit.byId)
	whole.order = table.clone(recit.order)

	-- Aucun texte de la suite ne devient une clé affichable.
	local function coming(id: string, level: number, objectives: { any })
		local quest = {
			id = id,
			chapter = string.match(id, "^(c%d)"),
			level = level,
			title = "hist_suite",
			coming = true,
			objectives = objectives,
			reward = { xp = 0, ecus = 0 },
		}
		table.insert(whole.quests, quest)
		whole.byId[id] = quest
		whole.order[id] = #whole.quests
	end
	for _, chapter in EN_ATTENTE do
		if whole.byId[chapter.first] == nil then
			table.insert(whole.chapters, { id = chapter.id, title = "hist_suite", coming = true })
			coming(chapter.first, chapter.level, { { type = "talk", target = "suite" } })
		end
	end
	-- Un chapitre déjà écrit (voir Chapitre2Recit) remplace son squelette.
	local written: { [string]: boolean } = {}
	for _, chapter in recit.chapters do
		written[chapter.id] = true
	end
	for _, chapter in Suite.chapters do
		if not written[chapter.id] then
			table.insert(whole.chapters, { id = chapter.id, title = "hist_suite", coming = true })
		end
	end
	for _, source in Suite.quests do
		if recit.byId[source[1]] == nil then
			coming(source[1], source[2], source[5])
		end
	end
	return whole
end

local RecitComplet = complete(Recit)
RecitComplet.complete = complete

return RecitComplet
