--!strict
-- Camps supplémentaires du monde local (3072 x 3072) : une espèce du bestiaire par camp, des zones de départ
-- (zone_rives niveaux 1 à 30, zone_champs_de_sel niveaux 21 à 50). Données seules : le script
-- tools/monde_gen/20_camps_supplementaires.luau choisit les positions et pose les camps, le test
-- tests/CampsSupplementaires.spec.lua vérifie la cohérence avec le bestiaire et le catalogue.
-- Format des attributs posés (identique à tools/monde_gen/03_vegetation.lua) : Level, Count, Radius, NameKey.
-- NameKey = "monster_" .. species : le serveur doit le connaître (WorldData.monsters, WorldService.CAMP_VFX, Strings).

export type Camp = {
	species: string, -- identifiant du bestiaire (aussi celui du gabarit ReplicatedStorage.MonsterVisuals)
	zone: string, -- zone du bestiaire où vit l'espèce
	level: number, -- niveau du camp : dans [minLevel, maxLevel] de la zone
	count: number, -- monstres par camp
	radius: number, -- rayon du camp, studs
	distance: number, -- distance visée depuis Anse-aux-Mouettes, studs : le niveau croît avec elle
	boss: boolean?, -- un seul monstre, variante agrandie
}

local CampsSupplementaires = {}

-- Villes et relais à éviter (x, z, rayon), comme TOWNS de 03_vegetation.lua, plus Anse comme point de départ.
CampsSupplementaires.ANSE = { x = 0, z = 250 }

-- Marge minimale (studs) entre le bord d'un camp et le bord d'une ville, d'un camp existant ou de la route.
CampsSupplementaires.MARGE = 60
-- Distance minimale (studs) entre deux camps supplémentaires, centre à centre.
CampsSupplementaires.ENTRE_CAMPS = 220

-- Ordre = niveaux croissants = distances croissantes. Les niveaux des camps existants : 1 (230 de distance),
-- 5 (520), 12 (740).
CampsSupplementaires.camps = {
	{
		species = "rat_des_cales",
		zone = "zone_rives",
		level = 3,
		count = 6,
		radius = 35,
		distance = 380,
	},
	{
		species = "mouette_charognarde",
		zone = "zone_rives",
		level = 8,
		count = 6,
		radius = 40,
		distance = 620,
	},
	{
		species = "naufrage_errant",
		zone = "zone_rives",
		level = 14,
		count = 5,
		radius = 40,
		distance = 800,
	},
	{
		species = "mulot_meunier",
		zone = "zone_champs_de_sel",
		level = 21,
		count = 7,
		radius = 38,
		distance = 950,
	},
	{
		species = "heron_de_sel",
		zone = "zone_champs_de_sel",
		level = 23,
		count = 5,
		radius = 40,
		distance = 1050,
	},
	{
		species = "epouvantail_cendre",
		zone = "zone_champs_de_sel",
		level = 25,
		count = 5,
		radius = 40,
		distance = 1150,
	},
	{
		species = "vieux_crabe_roi",
		zone = "zone_rives",
		level = 30,
		count = 1,
		radius = 30,
		distance = 1250,
		boss = true,
	},
} :: { Camp }

return CampsSupplementaires
