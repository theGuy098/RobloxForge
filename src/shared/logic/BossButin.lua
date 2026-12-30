--!strict
-- Butin d'un boss : les nombres que LootService tire et que la page Boss affiche. Une seule source : changer un
-- nombre ici change le tirage et l'affichage ensemble.

local BossButin = {}

-- Chaque boss mort tire jusqu'à TRIES pièces d'équipement, chacune de son côté : la première à EQUIP_CHANCE, chaque
-- suivante à la chance d'avant multipliée par EQUIP_DECAY.
BossButin.TRIES = 3
BossButin.EQUIP_CHANCE = 0.45
BossButin.EQUIP_DECAY = 0.4

-- Chance de chaque tirage d'équipement, dans l'ordre.
function BossButin.equipmentChances(): { number }
	local list: { number } = {}
	local chance = BossButin.EQUIP_CHANCE
	for index = 1, BossButin.TRIES do
		list[index] = chance
		chance *= BossButin.EQUIP_DECAY
	end
	return list
end

export type Row = { id: string, chance: number, min: number, max: number }

-- Matériaux d'un boss du bestiaire : ceux de sa fiche (`species.loot`) puis ses matériaux uniques
-- (MaterialDrops.bySpecies, lignes { id, chance, min, max }). Les deux sont tirés à chaque mort.
function BossButin.drops(species: any, unique: { { any } }?): { Row }
	local rows: { Row } = {}
	for _, drop in species.loot or {} do
		table.insert(
			rows,
			{ id = drop.material, chance = drop.chance, min = drop.min, max = drop.max }
		)
	end
	local extra: { { any } } = unique or {}
	for _, drop in extra do
		table.insert(rows, { id = drop[1], chance = drop[2], min = drop[3], max = drop[4] })
	end
	return rows
end

return BossButin
