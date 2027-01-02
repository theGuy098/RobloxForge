--!strict
-- Salle des Chroniques (drapeau `chroniques`) : les hauts faits notés pour toujours. Aucun titre de chapitre ni nom
-- d'histoire écrit ici : des numéros, et les boss du bestiaire (montrés seulement à qui les a rencontrés).

local function sibling(folder: string, name: string): any
	return (require :: any)(
		if game ~= nil
			then game:GetService("ReplicatedStorage")
				:WaitForChild("Shared")
				:WaitForChild(folder)
				:WaitForChild(name)
			else `../{folder}/{name}`
	)
end
local Bestiary = sibling("data", "Bestiary")

export type Fait = {
	id: string,
	kind: "chapitre" | "niveau" | "aide" | "boss",
	value: number?,
	quest: string?,
	boss: string?,
	name: string?,
	nameKey: string?,
}

local faits: { Fait } = {}
for chapter, last in { "c1_08", "c2_08", "c3_08", "c4_08", "c5_08", "c6_08", "c7_10", "c8_12" } do
	table.insert(
		faits,
		{ id = "chapitre_" .. chapter, kind = "chapitre", value = chapter, quest = last }
	)
end
for _, level in { 50, 100, 125 } do
	table.insert(faits, { id = "niveau_" .. level, kind = "niveau", value = level })
end
table.insert(faits, { id = "aide_50", kind = "aide", value = 50 })
-- Les grands boss : ceux de la page « Boss connus » (bestiaire, et la Cave).
for _, zone in Bestiary.zones do
	for _, species in zone.bosses or {} do
		table.insert(
			faits,
			{ id = "boss_" .. species.id, kind = "boss", boss = species.id, name = species.name }
		)
	end
end
table.insert(
	faits,
	{ id = "boss_dormeur", kind = "boss", boss = "dormeur", nameKey = "donjon_cave_boss" }
)

return {
	faits = faits,
	domain = "chroniques",
	checkSeconds = 60,
	-- Classements : relus au plus toutes les cinq minutes ; un joueur ne réécrit le même qu'après dix.
	store = "Chroniques_classements_v1",
	refreshSeconds = 300,
	rewriteSeconds = 600,
	forgeMinLevel = 10,
	objectMinScore = 200,
	builders = 5,
}
