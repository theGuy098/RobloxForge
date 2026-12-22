--!strict
-- Drops des créatures (logique pure) : les matériaux uniques d'une espèce, et les taux du tirage générique
-- des monstres ordinaires (matériau de silhouette et essence). La table vient de data/MaterialDrops.
--
-- Quantité moyenne par monstre ordinaire : environ 0,64 matériau unique + 0,11 de silhouette + 0,03
-- d'essence = 0,77, contre 0,725 auparavant (niveaux 1 à 125). D'où les taux génériques abaissés
-- (ils valaient 0,45 et 0,05) et le facteur 0,70 appliqué aux chances du contenu par le générateur.

local CreatureLoot = {}

-- Chance d'un matériau de silhouette (1 ou 2 exemplaires) et d'une essence (1 exemplaire).
CreatureLoot.GENERIC_CHANCE = 0.07
CreatureLoot.ESSENCE_CHANCE = 0.025

-- Les matériaux de silhouette s'arrêtent au niveau 7 : au-delà de cette tranche de monstre (ceil(niveau / 25)),
-- le tirage garde la fourchette de la tranche 5 au lieu de ne plus rien donner.
CreatureLoot.GENERIC_MAX_TIER = 5

-- Vrai si un matériau de silhouette de `materialLevel` peut tomber sur un monstre de tranche `tier`.
function CreatureLoot.genericFits(materialLevel: number, tier: number): boolean
	local top = math.min(tier, CreatureLoot.GENERIC_MAX_TIER) * 2
	return materialLevel <= top and materialLevel >= top - 3
end

-- Une ligne : { matériau, chance, min, max }.
export type Drop = { any }
export type Table = { [string]: { Drop } }

-- Tire chaque drop de l'espèce, indépendamment. `rng` renvoie un nombre de [0, 1[. Espèce inconnue : rien.
function CreatureLoot.roll(
	bySpecies: Table,
	speciesId: string,
	rng: () -> number
): { { id: string, count: number } }
	local out = {}
	local drops = bySpecies[speciesId]
	if drops == nil then
		return out
	end
	for _, drop in drops do
		local id, chance, low, high =
			drop[1] :: string, drop[2] :: number, drop[3] :: number, drop[4] :: number
		if rng() < chance then
			local count = low + math.floor(rng() * (high - low + 1))
			table.insert(out, { id = id, count = math.min(count, high) })
		end
	end
	return out
end

-- Nombre moyen d'unités données par une mise à mort de cette espèce.
function CreatureLoot.expectedUnits(bySpecies: Table, speciesId: string): number
	local total = 0
	local drops: { Drop } = bySpecies[speciesId] or {}
	for _, drop in drops do
		total += (drop[2] :: number) * ((drop[3] :: number) + (drop[4] :: number)) / 2
	end
	return total
end

return CreatureLoot
