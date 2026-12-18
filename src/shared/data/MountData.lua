--!strict
-- Données des montures (chevaux, loup, cerf, créatures de zone). Aucune logique ici :
-- la règle de vitesse et d'endurance est dans shared/logic/Mounts.lua.
--
-- Vitesses : une monture galope à `speedMultiplier` fois la marche. Son plafond est exposé sous
-- `maxSpeedStudsPerSecond` pour que le détecteur d'AntiCheat sache ce qu'un galop légitime produit.

export type Mount = {
	id: string,
	name: string,
	-- Entre 1,5 et 2,4 fois la marche (16 studs/s).
	speedMultiplier: number,
	-- WALK_SPEED × speedMultiplier : vitesse de galop sans pénalité de terrain.
	maxSpeedStudsPerSecond: number,
	-- Secondes de galop disponibles à pleine endurance.
	enduranceSeconds: number,
	-- Secondes de galop regagnées par seconde de repos.
	rechargePerSecond: number,
	-- 0 = la monture subit toute la pénalité du terrain, 1 = elle n'en subit aucune.
	terrainResistance: number,
	-- Comment on obtient la monture (texte affiché au joueur) : quête, achat, butin ou capture.
	source: string,
	-- Prix en écus ; 0 si la monture ne s'achète pas.
	price: number,
}

local MountData = {}

-- Vitesse de marche de MovementController.lua (WALK_SPEED).
MountData.WALK_SPEED = 16

-- Durée de l'invocation : une attaque qui touche le joueur pendant ce temps l'annule.
MountData.summonSeconds = 2

-- Multiplicateur de vitesse par type de terrain (1 = plat). Marais et neige ralentissent le plus.
MountData.terrainFactors = {
	road = 1,
	grass = 1,
	sand = 0.85,
	rock = 0.9,
	snow = 0.7,
	marsh = 0.6,
}

MountData.list = {
	{
		id = "mule_de_bat",
		name = "Mule de bât",
		speedMultiplier = 1.5,
		maxSpeedStudsPerSecond = 24,
		enduranceSeconds = 60,
		rechargePerSecond = 2,
		terrainResistance = 0.5,
		source = "Quête : Premiers pas sur la route",
		price = 0,
	},
	{
		id = "jument_des_plaines",
		name = "Jument des plaines",
		speedMultiplier = 1.8,
		maxSpeedStudsPerSecond = 28.8,
		enduranceSeconds = 45,
		rechargePerSecond = 2.5,
		terrainResistance = 0.3,
		source = "Achat : écurie de Grèves de Mareval",
		price = 1200,
	},
	{
		id = "etalon_de_mareval",
		name = "Étalon de Mareval",
		speedMultiplier = 2,
		maxSpeedStudsPerSecond = 32,
		enduranceSeconds = 40,
		rechargePerSecond = 2.5,
		terrainResistance = 0.2,
		source = "Quête : Dresseur des rives",
		price = 0,
	},
	{
		id = "chameau_des_dunes",
		name = "Chameau des dunes",
		speedMultiplier = 1.6,
		maxSpeedStudsPerSecond = 25.6,
		enduranceSeconds = 70,
		rechargePerSecond = 2,
		terrainResistance = 0.7,
		source = "Achat : caravansérail des Dunes de verre",
		price = 900,
	},
	{
		id = "loup_des_futaies",
		name = "Loup des futaies",
		speedMultiplier = 2.2,
		maxSpeedStudsPerSecond = 35.2,
		enduranceSeconds = 30,
		rechargePerSecond = 4,
		terrainResistance = 0.4,
		source = "Butin : alpha de la Sylve grise (rare)",
		price = 0,
	},
	{
		id = "cerf_des_sylves",
		name = "Cerf des sylves",
		speedMultiplier = 2,
		maxSpeedStudsPerSecond = 32,
		enduranceSeconds = 35,
		rechargePerSecond = 3,
		terrainResistance = 0.5,
		source = "Quête : Chant du cerf",
		price = 0,
	},
	{
		id = "bete_des_neiges",
		name = "Bête des neiges",
		speedMultiplier = 2.1,
		maxSpeedStudsPerSecond = 33.6,
		enduranceSeconds = 30,
		rechargePerSecond = 3,
		terrainResistance = 0.5,
		source = "Butin : Crêtes gelées",
		price = 0,
	},
	{
		id = "lezard_de_brasillon",
		name = "Lézard de Brasillon",
		speedMultiplier = 2.4,
		maxSpeedStudsPerSecond = 38.4,
		enduranceSeconds = 25,
		rechargePerSecond = 3,
		terrainResistance = 0.2,
		source = "Capture : créature de Coulées de Brasillon",
		price = 0,
	},
	{
		id = "buffle_des_tourbieres",
		name = "Buffle des tourbières",
		speedMultiplier = 1.5,
		maxSpeedStudsPerSecond = 24,
		enduranceSeconds = 80,
		rechargePerSecond = 1.5,
		terrainResistance = 0.9,
		source = "Achat : relais des Tourbières noires",
		price = 800,
	},
}

return MountData
