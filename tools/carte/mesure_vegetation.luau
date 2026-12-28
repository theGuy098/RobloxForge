-- Mesure du semis du continent sur la vraie carte : objets et triangles montrés à un joueur (rayon 768), avec et sans
-- plafond, pour le point le plus chargé de chaque biome.   lune run tools/carte/mesure_vegetation.luau [points par biome]
local process = require("@lune/process")
local Semis = require("../../src/shared/logic/SemisContinent")
local Data = require("../../src/shared/data/VegetationContinentData")
local CarteRelief = require("../../src/shared/logic/CarteRelief")
local Carte = require("../../src/shared/data/carte")

local COULOIRS = require("../../src/shared/data/carte/Couloirs")
local TERRAIN = { -- TerrainContinentData.sculptees
	{ x0 = -4900, x1 = 1748, z0 = 1652, z1 = 9152 },
	{ x0 = -29696, x1 = -25600, z0 = -1024, z1 = 2944 },
}
local rects = table.clone(TERRAIN)
for _, r in Carte.calmes do
	table.insert(rects, r)
end
local PAR_BIOME = tonumber(process.args[1]) or 6

local lecteur = CarteRelief.new(Carte)
local semis = Semis.new(Data, lecteur, { rects = rects, couloirs = COULOIRS })
local anneaux = Semis.anneaux(Data.cote, Data.rayon)

local points = {}
for x = -31000, 31000, 1500 do
	for z = -31000, 31000, 1500 do
		local h, niveau = lecteur.sample(x, z)
		local b = lecteur.biome(x, z)
		if b and not niveau and h > 2 and not semis.exclu(x, z) then
			points[b] = points[b] or {}
			table.insert(points[b], { x = x, z = z })
		end
	end
end

local cache = {}
local temps, calcules = 0, 0
local function plantes(i, k)
	local cle = `{i},{k}`
	if not cache[cle] then
		local t = os.clock()
		cache[cle] = semis.morceau(i, k)
		temps += os.clock() - t
		calcules += 1
	end
	return cache[cle]
end

local noms = {}
for b in points do
	table.insert(noms, b)
end
table.sort(noms)
local pireO, pireT, pireBrutO, pireBrutT = 0, 0, 0, 0
local libre = table.clone(Data)
libre.plafondObjets, libre.plafondTriangles = math.huge, math.huge
for _, b in noms do
	local liste = points[b]
	local pas = math.max(#liste // PAR_BIOME, 1)
	local o, t, bo, bt = 0, 0, 0, 0
	for n = 1, #liste, pas do
		local p = liste[n]
		local choisies, tris = Semis.choisir(Data, anneaux, p.x, p.z, plantes)
		local brut, btris = Semis.choisir(libre, anneaux, p.x, p.z, plantes)
		o, t = math.max(o, #choisies), math.max(t, tris)
		bo, bt = math.max(bo, #brut), math.max(bt, btris)
	end
	print(
		string.format(
			"%-24s plafonné %5d objets %7d tris | sans plafond %5d objets %8d tris",
			b,
			o,
			t,
			bo,
			bt
		)
	)
	pireO, pireT = math.max(pireO, o), math.max(pireT, t)
	pireBrutO, pireBrutT = math.max(pireBrutO, bo), math.max(pireBrutT, bt)
end
print(
	string.format(
		"PIRE : plafonné %d objets %d tris ; sans plafond %d objets %d tris",
		pireO,
		pireT,
		pireBrutO,
		pireBrutT
	)
)
print(
	string.format(
		"calcul d'un morceau (Lune) : %.2f ms en moyenne sur %d",
		temps / calcules * 1000,
		calcules
	)
)
