--!strict
-- Matière du sol en un point, d'après le biome, la pente et la distance à l'eau. Logique pure : les noms
-- sont ceux d'Enum.Material. Sert au script tools/monde_gen/40_zone_terrain.luau, puis à TerrainService.

export type Soil = {
	ground: string, -- sol courant
	patch: string, -- taches qui cassent l'uni
	cliff: string, -- parois
	bank: string, -- rives et lits
}

local CLIFF = 1.05 -- pente à partir de laquelle la roche affleure (46 degrés)
local STEEP = 0.85 -- pente où la terre commence à percer
local BANK_WIDTH = 9 -- largeur moyenne d'une rive (studs)
local PATCH = 0.5 -- seuil des nuances d'herbe
local BARE = 0.33 -- seuil des plaques de terre ou de pierre : quelques pour cent de la surface
local MELT = 0.55 -- part du grain dans le seuil : plus elle est forte, plus le bord d'une nuance est fondu
local STRETCH = 15 -- pas de l'étirement des plaques dans le sens de la pente (studs)
local SOFT_GROUND = { Grass = true, LeafyGrass = true, Snow = true, Sand = true }

local function soil(ground: string, patch: string, cliff: string, bank: string): Soil
	return { ground = ground, patch = patch, cliff = cliff, bank = bank }
end

local MEADOW = soil("Grass", "LeafyGrass", "Rock", "Mud")

local SOILS: { [string]: Soil } = {
	prairie_vallonnee = MEADOW,
	bocage_agricole = MEADOW,
	vallee_fluviale = MEADOW,
	foret_feuillus = soil("LeafyGrass", "Ground", "Rock", "Mud"),
	foret_coniferes = soil("LeafyGrass", "Ground", "Slate", "Mud"),
	marais_tempere = soil("Mud", "LeafyGrass", "Rock", "Mud"),
	lande_bruyere = soil("Grass", "Ground", "Rock", "Ground"),
	falaises_calcaires = soil("Grass", "Limestone", "Limestone", "Sand"),
	taiga = soil("Snow", "Ground", "Slate", "Ground"),
	toundra = soil("Snow", "Ground", "Rock", "Ground"),
	glacier = soil("Glacier", "Snow", "Ice", "Ice"),
	hauts_pics_enneiges = soil("Snow", "Rock", "Rock", "Rock"),
	foret_givree = soil("Snow", "Ice", "Glacier", "Ice"),
	fjords = soil("Snow", "Slate", "Rock", "Slate"),
	desert_dunes = soil("Sand", "Sand", "Sandstone", "Sand"),
	desert_rocheux = soil("Sand", "Sandstone", "Sandstone", "Sand"),
	canyons_mesas = soil("Sandstone", "Sand", "Sandstone", "Sand"),
	savane = soil("Grass", "Ground", "Sandstone", "Sand"),
	steppe = soil("Grass", "Ground", "Sandstone", "Ground"),
	oasis = soil("Grass", "Sand", "Sandstone", "Sand"),
	salines = soil("Salt", "Sand", "Sandstone", "Salt"),
	jungle = soil("LeafyGrass", "Mud", "Rock", "Mud"),
	mangrove = soil("Mud", "LeafyGrass", "Rock", "Mud"),
	foret_bambous = soil("LeafyGrass", "Ground", "Rock", "Mud"),
	archipel_tropical = soil("Sand", "Grass", "Rock", "Sand"),
	foret_nuages = soil("LeafyGrass", "Mud", "Rock", "Mud"),
	volcan_actif = soil("Basalt", "CrackedLava", "Basalt", "Basalt"),
	plaine_cendres = soil("Ground", "Slate", "Basalt", "Basalt"),
	champs_geothermiques = soil("Limestone", "Sandstone", "Basalt", "Limestone"),
	plateau_foudroye = soil("Slate", "Basalt", "Basalt", "Slate"),
	foret_petrifiee = soil("Ground", "Slate", "Basalt", "Slate"),
	cote_rocheuse = soil("Grass", "Rock", "Rock", "Sand"),
	plages_dunes_cotieres = soil("Sand", "Grass", "Rock", "Sand"),
	recifs = soil("Sand", "Limestone", "Rock", "Sand"),
	lacs_altitude = soil("Grass", "Rock", "Rock", "Slate"),
	foret_champignons = soil("Mud", "LeafyGrass", "Slate", "Mud"),
	bois_feerique = soil("LeafyGrass", "Grass", "Slate", "Mud"),
	terres_corrompues = soil("Slate", "Ground", "Basalt", "Basalt"),
	champ_bataille_ancien = soil("Ground", "Grass", "Slate", "Mud"),
}

local CarteSols = {}

function CarteSols.of(biome: string?): Soil
	return (biome and SOILS[biome]) or MEADOW
end

-- Grain d'un voxel à l'autre : il effiloche les bords, car deux matières ne se mélangent pas dans une case.
local function grain(x: number, z: number): number
	return math.noise(x * 0.293 + 0.5, z * 0.271 + 0.5, 97.1)
end

-- Plaques étirées dans le sens de la pente : moyenne d'un bruit le long de la ligne de descente.
local function streak(x: number, z: number, dx: number, dz: number): number
	local length = math.sqrt(dx * dx + dz * dz)
	local ux, uz = STRETCH, 0 -- à plat, une direction en vaut une autre
	if length > 0.03 then
		ux, uz = dx / length * STRETCH, dz / length * STRETCH
	end
	local sum = 0
	for k = -2, 2 do
		sum += math.noise((x + ux * k) / 34, (z + uz * k) / 34, 83.9)
	end
	return sum / 5
end

-- Bas-côté compris : pavés usés au milieu d'une route principale, deux ornières et de l'herbe au centre
-- d'une route secondaire. nil hors de la route.
local function road(way: string, axis: number, half: number, x: number, z: number): string?
	local rough = grain(x, z)
	local wear = math.noise(x / 31, z / 31, 61.7)
	if axis > half + 1 + 5 * rough + 3 * wear then
		return nil
	elseif way == "principale" then
		return if axis < half * 0.62 + 2.5 * rough and wear + 0.5 * rough < 0.3
			then "Cobblestone"
			else "Ground"
	elseif way == "secondaire" and axis < 2 and wear > -0.25 then
		return "Grass"
	end
	return "Ground"
end

-- (dx, dz) : pente du terrain selon x et z. `shore` : distance à la rive, négative dans l'eau.
-- `wet` : sous l'eau. `axis`, `half`, `way` : route la plus proche, telle que rendue par CarteRelief.sample.
function CarteSols.pick(
	biome: string?,
	x: number,
	z: number,
	dx: number,
	dz: number,
	shore: number,
	wet: boolean,
	axis: number?,
	half: number?,
	way: string?
): string
	local kind = CarteSols.of(biome)
	local rough = math.noise(x / 21, z / 21, 71.3)
	if wet then
		return kind.bank
	end
	local paved = if way then road(way, axis or 0, half or 0, x, z) else nil
	if paved then
		return paved
	elseif shore < BANK_WIDTH + 14 * rough then
		return kind.bank
	end
	local steep = math.sqrt(dx * dx + dz * dz) + 0.2 * rough + 0.1 * grain(x, z)
	if steep > CLIFF then
		return kind.cliff
	elseif steep > STEEP then
		return if SOFT_GROUND[kind.ground] then "Ground" else kind.ground
	elseif kind.patch == "LeafyGrass" or kind.patch == "Grass" then
		-- Le bord se dissout case par case : deux verts bien séparés feraient un camouflage.
		local shade = math.noise(x / 74, z / 74, 83.9) + 0.4 * rough + MELT * grain(x, z)
		return if shade > PATCH then kind.patch else kind.ground
	end
	return if streak(x, z, dx, dz) + 0.3 * grain(x, z) > BARE then kind.patch else kind.ground
end

-- Case peinte du terrain (SolidMaterialIndex) pour une matière de `pick` ; nil : garder la matière d'origine.
-- `sols` : SolsData, passé en argument car ce module est aussi copié seul par 40_zone_terrain.luau.
-- `onRoad` : la terre d'un chemin n'est pas celle d'un talus ou d'un sous-bois.
function CarteSols.slot(sols: any, region: string, material: string, onRoad: boolean): number?
	local paint = sols.regions[region]
	if not paint then
		return nil
	end
	local key = if onRoad and material == "Ground" then paint.route else paint[material]
	return if key then sols.cases[key].numero else nil
end

return CarteSols
