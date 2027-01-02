--!strict
-- Salle des Chroniques (drapeau `chroniques`) : les hauts faits notés pour toujours. Aucun titre de chapitre ni nom
-- d'histoire ici : seulement des numéros.

export type Fait =
	{ id: string, kind: "chapitre" | "niveau" | "aide", value: number, quest: string? }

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

return {
	faits = faits,
	domain = "chroniques",
	checkSeconds = 60,
}
