--!strict
-- Matière du sol en un point, d'après le biome, la pente et la distance à l'eau. Logique pure : les noms
-- sont ceux d'Enum.Material. Sert au script tools/monde_gen/40_zone_terrain.luau, puis à TerrainService.

export type Soil = {
	ground: string, -- sol courant
	patch: string, -- taches qui cassent l'uni
	cliff: string, -- parois
	bank: string, -- rives et lits
}

local CLIFF = 0.95 -- pente à partir de laquelle tout est paroi
local STEEP = 0.65 -- pente où la terre commence à percer
local BANK_WIDTH = 9 -- largeur moyenne d'une rive (studs)
local PATCH = 0.2 -- seuil du bruit des taches : environ un quart de la surface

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

-- `shore` : distance à la rive, négative dans l'eau. `wet` : au fond de la mer, sans rive connue.
function CarteSols.pick(
	biome: string?,
	x: number,
	z: number,
	slope: number,
	shore: number,
	wet: boolean
): string
	local kind = CarteSols.of(biome)
	local rough = math.noise(x / 21, z / 21, 71.3)
	if wet or shore < BANK_WIDTH + 14 * rough then
		return kind.bank
	end
	local steep = slope + 0.35 * rough
	if steep > CLIFF then
		return kind.cliff
	elseif steep > STEEP then
		return "Ground"
	end
	return if math.noise(x / 74, z / 74, 83.9) + 0.4 * rough > PATCH
		then kind.patch
		else kind.ground
end

return CarteSols
