--!strict
-- Réglages du comportement des monstres. Distances en studs, durées en secondes.
-- La logique est dans shared/logic/MonsterAI.lua. Les attaques (cadences, préparations, portées)
-- sont réglées à part, dans shared/data/monstres/equilibrage.lua.

local MonsterAIData = {
	-- Une seule boucle serveur ; seuls les monstres proches d'un joueur sont simulés.
	tickSeconds = 0.1,
	activeRadius = 130,

	-- Jusqu'à ce niveau, un monstre (hors boss) n'attaque que si on le frappe.
	peacefulMaxLevel = 3,

	-- Zones sûres : marge autour du rayon des villes, et cercle autour des points d'apparition.
	citySafeMargin = 10,
	spawnSafeRadius = 45,

	wanderRadius = 14,
	wanderPauseMin = 1.5,
	wanderPauseMax = 5,
	returnTimeout = 15, -- au-delà, le monstre est replacé chez lui

	-- Écart vertical maximal (au-delà de la demi-hauteur du monstre) pour toucher un joueur.
	heightReach = 8,

	normal = {
		wanderSpeed = 4,
		chaseSpeed = 12, -- un joueur court à 16 : la fuite reste possible
		returnSpeed = 14,
		detectRadius = 28,
		loseRadius = 60,
		leashRadius = 80, -- distance maximale au point d'apparition
		-- reach, dodgeSlack et windupSeconds ne servent qu'aux effets du client (VfxController).
		reach = 4,
		dodgeSlack = 1.5,
		windupSeconds = 0.8,
		damageScale = 1,
	},
	boss = {
		wanderSpeed = 2.5,
		chaseSpeed = 8,
		returnSpeed = 12,
		detectRadius = 40,
		loseRadius = 80,
		leashRadius = 110,
		reach = 6,
		dodgeSlack = 1.5,
		windupSeconds = 1.4,
		damageScale = 1.4,
	},

	-- Dégâts en fraction des PV maximum du joueur, à niveau égal et facteur d'espèce 1.
	damage = {
		baseFraction = 0.07,
		perLevelGap = 0.05,
		minGapMultiplier = 0.25,
		maxGapMultiplier = 2.5,
		maxFraction = 0.6, -- jamais de mort en un seul coup
	},

	-- Facteur de dégâts des monstres des camps (les autres viennent du bestiaire).
	campDamageFactor = {
		monster_gelatin = 0.7,
		monster_crab = 0.9,
		monster_wolf = 1.1,
	},
}

return MonsterAIData
