--!strict
-- Reliques de l'endgame et paliers « new game plus » : données uniquement, aucune logique.
-- Une relique occupe l'emplacement de son type (un seul par type) et exige un palier de cycle minimal.
-- Les effets sont bornés (montant entre 0 et maxEffectAmount) et deux reliques ne partagent jamais
-- le même couple (type d'effet, montant), pour que chaque relique apporte un choix distinct.

local RelicData = {
	-- Drapeau de l'endgame : reste à false tant que le profil (champ `relics`) et l'interface ne sont pas branchés.
	endgameEnabled = false,

	-- Emplacements d'équipement : un relique par type, donc quatre reliques équipables au maximum.
	slots = { "combat", "exploration", "artisanat", "fortune" },

	-- Types d'effets reconnus. Un effet ne peut viser qu'un de ces types.
	effectKinds = {
		"xpMonstre", -- bonus d'XP sur les monstres
		"butin", -- chance de butin supplémentaire
		"recolte", -- rendement de récolte
		"artisanat", -- vitesse ou qualité de fabrication
		"ecus", -- Écus trouvés
		"critique", -- chance de coup critique
		"pv", -- points de vie maximum
		"endurance", -- résistance à la fatigue
		"remise", -- remise chez les marchands
		"soin", -- puissance des soins
	},

	-- Plafond d'un effet de relique : au-delà, l'équilibrage n'est plus contrôlé.
	maxEffectAmount = 0.25,

	-- Paliers « new game plus ». Le cycle 0 est la partie standard ; chaque cycle augmente
	-- les monstres et les récompenses, dans des bornes pour éviter qu'un cycle rende le jeu injouable.
	cycle = {
		maxCycle = 5,
		monsterStep = 0.2, -- +20 % de PV et d'XP monstres par cycle
		monsterCap = 2.0, -- jamais plus du double au cycle maximal
		rewardStep = 0.15, -- +15 % de récompenses par cycle
		rewardCap = 1.75, -- jamais plus de 75 % de récompenses en plus
	},

	-- Liste des reliques : id stable (ne jamais le renommer, il est sauvegardé), nom affiché via nameKey.
	relics = {
		-- Combat
		{
			id = "braise",
			nameKey = "relique.braise",
			slot = "combat",
			requiredCycle = 1,
			effect = { kind = "critique", amount = 0.05 },
		},
		{
			id = "garde_ferreuse",
			nameKey = "relique.garde_ferreuse",
			slot = "combat",
			requiredCycle = 1,
			effect = { kind = "pv", amount = 0.10 },
		},
		{
			id = "lame_du_veilleur",
			nameKey = "relique.lame_du_veilleur",
			slot = "combat",
			requiredCycle = 2,
			effect = { kind = "critique", amount = 0.08 },
		},
		{
			id = "chant_de_guerre",
			nameKey = "relique.chant_de_guerre",
			slot = "combat",
			requiredCycle = 3,
			effect = { kind = "xpMonstre", amount = 0.10 },
		},
		{
			id = "cendre_vive",
			nameKey = "relique.cendre_vive",
			slot = "combat",
			requiredCycle = 4,
			effect = { kind = "pv", amount = 0.15 },
		},
		{
			id = "sceau_du_triomphe",
			nameKey = "relique.sceau_du_triomphe",
			slot = "combat",
			requiredCycle = 5,
			effect = { kind = "xpMonstre", amount = 0.20 },
		},

		-- Exploration
		{
			id = "boussole_fendue",
			nameKey = "relique.boussole_fendue",
			slot = "exploration",
			requiredCycle = 1,
			effect = { kind = "recolte", amount = 0.05 },
		},
		{
			id = "pas_du_marcheur",
			nameKey = "relique.pas_du_marcheur",
			slot = "exploration",
			requiredCycle = 1,
			effect = { kind = "endurance", amount = 0.10 },
		},
		{
			id = "rameau_guide",
			nameKey = "relique.rameau_guide",
			slot = "exploration",
			requiredCycle = 2,
			effect = { kind = "recolte", amount = 0.10 },
		},
		{
			id = "voile_de_brume",
			nameKey = "relique.voile_de_brume",
			slot = "exploration",
			requiredCycle = 3,
			effect = { kind = "endurance", amount = 0.15 },
		},
		{
			id = "carte_sans_fin",
			nameKey = "relique.carte_sans_fin",
			slot = "exploration",
			requiredCycle = 4,
			effect = { kind = "butin", amount = 0.10 },
		},
		{
			id = "horizon_ouvert",
			nameKey = "relique.horizon_ouvert",
			slot = "exploration",
			requiredCycle = 5,
			effect = { kind = "butin", amount = 0.20 },
		},

		-- Artisanat
		{
			id = "marteau_patient",
			nameKey = "relique.marteau_patient",
			slot = "artisanat",
			requiredCycle = 1,
			effect = { kind = "artisanat", amount = 0.05 },
		},
		{
			id = "creuset_doux",
			nameKey = "relique.creuset_doux",
			slot = "artisanat",
			requiredCycle = 2,
			effect = { kind = "artisanat", amount = 0.10 },
		},
		{
			id = "etabli_ancien",
			nameKey = "relique.etabli_ancien",
			slot = "artisanat",
			requiredCycle = 2,
			effect = { kind = "remise", amount = 0.05 },
		},
		{
			id = "main_de_maitre",
			nameKey = "relique.main_de_maitre",
			slot = "artisanat",
			requiredCycle = 3,
			effect = { kind = "artisanat", amount = 0.15 },
		},
		{
			id = "grimoire_frugal",
			nameKey = "relique.grimoire_frugal",
			slot = "artisanat",
			requiredCycle = 4,
			effect = { kind = "remise", amount = 0.10 },
		},
		{
			id = "foyer_eternel",
			nameKey = "relique.foyer_eternel",
			slot = "artisanat",
			requiredCycle = 5,
			effect = { kind = "soin", amount = 0.20 },
		},

		-- Fortune
		{
			id = "piece_du_passeur",
			nameKey = "relique.piece_du_passeur",
			slot = "fortune",
			requiredCycle = 1,
			effect = { kind = "ecus", amount = 0.05 },
		},
		{
			id = "bourse_profonde",
			nameKey = "relique.bourse_profonde",
			slot = "fortune",
			requiredCycle = 2,
			effect = { kind = "ecus", amount = 0.10 },
		},
		{
			id = "trefle_fane",
			nameKey = "relique.trefle_fane",
			slot = "fortune",
			requiredCycle = 3,
			effect = { kind = "butin", amount = 0.05 },
		},
		{
			id = "couronne_marchande",
			nameKey = "relique.couronne_marchande",
			slot = "fortune",
			requiredCycle = 3,
			effect = { kind = "remise", amount = 0.20 },
		},
		{
			id = "coffre_des_mille_pas",
			nameKey = "relique.coffre_des_mille_pas",
			slot = "fortune",
			requiredCycle = 4,
			effect = { kind = "ecus", amount = 0.20 },
		},
		{
			id = "sceau_de_chance",
			nameKey = "relique.sceau_de_chance",
			slot = "fortune",
			requiredCycle = 5,
			effect = { kind = "critique", amount = 0.12 },
		},
	},
}

return RelicData
