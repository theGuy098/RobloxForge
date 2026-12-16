--!strict
-- Valeurs de départ et règles de cohérence d'un profil joueur.
-- Les règles de stats viennent de ProgressionData (source unique, pas de doublon).

-- `script` n'existe pas hors Roblox : les tests Lune chargent le module voisin par chemin relatif.
local ProgressionData = if script ~= nil
	then require(script.Parent.ProgressionData)
	else (require :: any)("./ProgressionData")
local ClassData = if script ~= nil
	then require(script.Parent.ClassData)
	else (require :: any)("./ClassData")

local classIds: { string } = {}
for _, def in ClassData.classes do
	table.insert(classIds, def.id)
end

export type PlayerDefaults = {
	startingLevel: number,
	pointsPerLevel: number,
	maxStatShare: number,
	statNames: { string },
	startingEcus: number,
	startingCategory: string,
	classIds: { string },
	startingStatPoints: number,
}

local PlayerDefaults: PlayerDefaults = {
	startingLevel = 1,
	pointsPerLevel = ProgressionData.stats.pointsPerLevel,
	maxStatShare = ProgressionData.stats.maxShare,
	statNames = ProgressionData.stats.names,
	startingEcus = 0,
	startingCategory = "cendre",
	classIds = classIds,
	startingStatPoints = ProgressionData.stats.startingPointsPerStat,
}

return PlayerDefaults
