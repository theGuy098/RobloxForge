--!strict
-- Les quatre grands chantiers du plan (PD §17.5). Aucune logique ici. Les quantités sont des premiers
-- réglages, pensés pour toute la communauté : à ajuster après mesure.

export type Need = {
	key: string,
	-- "materials" et "consumables" : objets pris au sac ; "travail" et "transport" : prouvés par le serveur.
	source: string,
	-- Début d'identifiant des objets acceptés (sources d'objets seulement).
	prefixes: { string }?,
	target: number,
	-- Points de plaque par unité.
	points: number,
}
export type Chantier = {
	id: string,
	x: number,
	z: number,
	-- Fermé tant que l'histoire ne l'a pas ouvert (voir ChantierService, deps.isOpen).
	lockedByStory: boolean,
	needs: { Need },
}

local ChantierData = {}

-- Fraction à partir de laquelle chaque palier visible apparaît ; le dernier exige tout.
ChantierData.TIERS = { 0.25, 0.6 }
ChantierData.FINAL_TIER = 3
ChantierData.MAX_PER_GIFT = 500
-- Distance au chantier pour donner, travailler ou livrer.
ChantierData.REACH = 60
ChantierData.WORK_UNITS = 1
-- Transport : une unité par tranche de 1 000 studs entre la ville de départ et le chantier.
ChantierData.STUDS_PER_TRANSPORT_UNIT = 1000
-- Au plus une liste de ce nombre de noms « les plus généreux » sur la plaque.
ChantierData.PLAQUE_TOP = 20

local function goods(
	key: string,
	source: string,
	prefixes: { string },
	target: number,
	points: number
): Need
	return { key = key, source = source, prefixes = prefixes, target = target, points = points }
end

local function effort(key: string, target: number, points: number): Need
	return { key = key, source = key, target = target, points = points }
end

local WOOD = { "bois_", "planche_" }
local STONE = { "pierre_" }
local METAL = { "metal_", "minerai_" }
local MEALS = { "plat_" }

ChantierData.list = {
	{
		id = "pas_des_roseaux",
		x = 900,
		z = 11300,
		lockedByStory = false,
		needs = {
			goods("pierre", "materials", STONE, 30000, 1),
			goods("bois", "materials", WOOD, 40000, 1),
			effort("travail", 30000, 2),
			effort("transport", 8000, 2),
			goods("repas", "consumables", MEALS, 5000, 3),
		},
	},
	{
		id = "pont_du_couchant",
		x = -18030,
		z = 8480,
		lockedByStory = false,
		needs = {
			goods("pierre", "materials", STONE, 60000, 1),
			goods("metal", "materials", METAL, 20000, 2),
			effort("travail", 45000, 2),
			effort("transport", 20000, 2),
			goods("repas", "consumables", MEALS, 8000, 3),
		},
	},
	{
		id = "canal_des_deux_eaux",
		x = -3200,
		z = 19000,
		lockedByStory = false,
		needs = {
			goods("pierre", "materials", STONE, 80000, 1),
			goods("bois", "materials", WOOD, 40000, 1),
			effort("travail", 80000, 2),
			effort("transport", 20000, 2),
			goods("repas", "consumables", MEALS, 12000, 3),
		},
	},
	{
		id = "cloche_du_val_d_aube",
		x = -250,
		z = 7150,
		lockedByStory = true,
		needs = {
			goods("metal", "materials", METAL, 100000, 2),
			effort("travail", 20000, 2),
			goods("repas", "consumables", MEALS, 5000, 3),
		},
	},
} :: { Chantier }

return ChantierData
