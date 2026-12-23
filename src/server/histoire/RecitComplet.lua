--!strict
-- Le récit tel que le serveur le joue : les chapitres écrits (shared/data/histoire/Recit, dont le client a besoin
-- pour les textes), puis la suite à écrire (Suite.lua).
-- SECRET D'AUTEUR : la suite et le catalogue des drapeaux dévoilent la fin. ReplicatedStorage est lisible par un
-- client modifié : ils restent ici, et rien dans shared/ ou client/ ne doit les charger.

local Recit: any
local Suite: any
if game ~= nil then
	local shared = (game :: any):GetService("ReplicatedStorage"):WaitForChild("Shared")
	Recit = (require :: any)(shared.data.histoire.Recit)
	Suite = (require :: any)((script :: any).Parent.Suite)
else
	Recit = (require :: any)("../../shared/data/histoire/Recit")
	Suite = (require :: any)("./Suite")
end

-- Copies des listes complétées : la table partagée n'est jamais modifiée.
local RecitComplet: any = table.clone(Recit)
RecitComplet.chapters = table.clone(Recit.chapters)
RecitComplet.quests = table.clone(Recit.quests)
RecitComplet.byId = table.clone(Recit.byId)
RecitComplet.order = table.clone(Recit.order)

-- Chapitres à écrire : aucun de leurs textes ne devient une clé affichable.
for _, chapter in Suite.chapters do
	table.insert(RecitComplet.chapters, { id = chapter.id, title = "hist_suite", coming = true })
end
for _, source in Suite.quests do
	local quest = {
		id = source[1],
		chapter = string.match(source[1], "^(c%d)"),
		level = source[2],
		title = "hist_suite",
		coming = true,
		objectives = source[5],
		reward = { xp = 0, ecus = 0 },
	}
	table.insert(RecitComplet.quests, quest)
	RecitComplet.byId[quest.id] = quest
	RecitComplet.order[quest.id] = #RecitComplet.quests
end

return RecitComplet
