--!strict
-- Coffres de ville (PD §16.1 : « un coffre par ville, ce qu'on laisse au port reste au port »). Données seulement.
-- Positions : data/carte/CarteNoms (la carte affichée) ; rayons : RegionMap (mêmes identifiants).

local CarteNoms = require("./carte/CarteNoms")
local RegionMap = require("./RegionMap")

export type Town = { id: string, x: number, z: number, radius: number }

local radius: { [string]: number } = {}
for _, town in RegionMap.towns do
	radius[town.id] = town.radius
end

local towns: { Town } = {}
for _, town in CarteNoms.villes do
	table.insert(towns, { id = town.id, x = town.x, z = town.z, radius = radius[town.id] or 500 })
end

return {
	towns = towns,
	-- Emplacements d'un coffre : une pile de `stackMax` objets identiques, ou un équipement. [À VALIDER]
	-- Jamais au-dessus des bornes du profil (DataSchema.LIMITS.townItems et townStacks).
	slots = 40,
	stackMax = 99,
	-- Étiquette (CollectionService) d'une pièce du décor qui ouvre le coffre.
	tag = "CoffreVille",
}
