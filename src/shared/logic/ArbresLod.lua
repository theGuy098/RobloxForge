--!strict
-- Quel niveau de détail pour chaque arbre : proche, moyen ou loin, d'après la distance à la caméra.
-- Des plafonds bornent le coût en forêt dense : les arbres les plus près passent d'abord. Logique pure, testée.

export type Niveau = "proche" | "moyen" | "loin"
export type Arbre = { x: number, z: number, niveau: Niveau }

-- Triangles moyens mesurés sur la série : 3 600 (proche), 960 (moyen), 310 (loin).
local PROCHE = 85 -- studs
local MOYEN = 210 -- studs
local MARGE = 12 -- studs d'hystérésis, contre le clignotement à la limite
local MAX_PROCHE = 16 -- arbres très détaillés en même temps : 58 000 triangles
local MAX_MOYEN = 50 -- 48 000 triangles

local ArbresLod = {}
ArbresLod.PROCHE, ArbresLod.MOYEN = PROCHE, MOYEN
ArbresLod.MAX_PROCHE, ArbresLod.MAX_MOYEN = MAX_PROCHE, MAX_MOYEN

-- Niveau voulu par la seule distance. `echelle` vient du palier de qualité (0,5 à 1).
function ArbresLod.niveau(distance: number, actuel: Niveau, echelle: number): Niveau
	local proche = PROCHE * echelle + (if actuel == "proche" then MARGE else 0)
	local moyen = MOYEN * echelle + (if actuel ~= "loin" then MARGE else 0)
	if distance < proche then
		return "proche"
	elseif distance < moyen then
		return "moyen"
	end
	return "loin"
end

-- Liste des changements à faire, les plus proches d'abord : { { indice, niveau } }.
function ArbresLod.changements(
	arbres: { Arbre },
	x: number,
	z: number,
	echelle: number
): { { indice: number, niveau: Niveau } }
	local voulus: { { indice: number, niveau: Niveau, distance: number } } = {}
	for i, a in arbres do
		local d = math.sqrt((a.x - x) ^ 2 + (a.z - z) ^ 2)
		local n = ArbresLod.niveau(d, a.niveau, echelle)
		if n ~= "loin" or a.niveau ~= "loin" then
			table.insert(voulus, { indice = i, niveau = n :: Niveau, distance = d })
		end
	end
	table.sort(voulus, function(a, b)
		return a.distance < b.distance
	end)
	local proches, moyens = 0, 0
	local maxProche = math.max(1, math.floor(MAX_PROCHE * echelle))
	local maxMoyen = math.max(1, math.floor(MAX_MOYEN * echelle))
	local out: { { indice: number, niveau: Niveau } } = {}
	for _, v in voulus do
		local n: Niveau = v.niveau
		if n == "proche" and proches >= maxProche then
			n = "moyen"
		end
		if n == "moyen" and moyens >= maxMoyen then
			n = "loin"
		end
		if n == "proche" then
			proches += 1
		elseif n == "moyen" then
			moyens += 1
		end
		if arbres[v.indice].niveau ~= n then
			table.insert(out, { indice = v.indice, niveau = n :: Niveau })
		end
	end
	return out
end

return ArbresLod
