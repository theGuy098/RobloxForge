--!strict
-- Panneau du destin : une grande roue de spécialisations. Chaque branche monte avec l'usage
-- (chasser, explorer, forger, porter une arme ou une armure...) et donne un bonus qui grandit par niveau.
-- `angle` (degrés, 0 = haut) et `ring` (1 = intérieur, 2 = extérieur) placent la branche sur la roue.

export type Track = {
	id: string,
	group: string, -- "activite" ou "equipement"
	angle: number,
	ring: number,
	bonus: string, -- degats | defense | xp | ecus
	category: string?, -- branche réservée à une catégorie d'arme (bonus seulement avec cette arme)
	perLevel: number, -- fraction gagnée par niveau (0.004 = +0,4 %)
}

local DestinyData = {
	maxLevel = 30,
	-- XP de branche nécessaire pour passer du niveau n au suivant : base * n ^ exponent.
	xpBase = 24,
	xpExponent = 1.6,
	-- Plafond total d'un type de bonus (toutes branches cumulées).
	bonusCap = 0.5,
	bonusKinds = { "degats", "defense", "xp", "ecus" },
	tracks = {
		{
			id = "chasse",
			group = "activite",
			angle = 0,
			ring = 2,
			bonus = "degats",
			perLevel = 0.004,
		},
		{
			id = "exploration",
			group = "activite",
			angle = 72,
			ring = 2,
			bonus = "xp",
			perLevel = 0.004,
		},
		{
			id = "forge",
			group = "activite",
			angle = 144,
			ring = 2,
			bonus = "ecus",
			perLevel = 0.004,
		},
		{
			id = "artisanat",
			group = "activite",
			angle = 216,
			ring = 2,
			bonus = "xp",
			perLevel = 0.003,
		},
		{
			id = "villageois",
			group = "activite",
			angle = 288,
			ring = 2,
			bonus = "ecus",
			perLevel = 0.005,
		},
		{
			id = "arme",
			group = "equipement",
			angle = 0,
			ring = 1,
			bonus = "degats",
			perLevel = 0.005,
		},
		{
			id = "casque",
			group = "equipement",
			angle = 90,
			ring = 1,
			bonus = "defense",
			perLevel = 0.002,
		},
		{
			id = "plastron",
			group = "equipement",
			angle = 180,
			ring = 1,
			bonus = "defense",
			perLevel = 0.003,
		},
		{
			id = "bottes",
			group = "equipement",
			angle = 270,
			ring = 1,
			bonus = "defense",
			perLevel = 0.002,
		},
		-- Maîtrise par type d'arme (anneau extérieur) : monte avec les monstres tués avec cette arme.
		{
			id = "maitrise_epees",
			group = "arme",
			angle = 0,
			ring = 3,
			bonus = "degats",
			perLevel = 0.006,
			category = "epees",
		},
		{
			id = "maitrise_dagues",
			group = "arme",
			angle = 30,
			ring = 3,
			bonus = "degats",
			perLevel = 0.006,
			category = "dagues",
		},
		{
			id = "maitrise_lances",
			group = "arme",
			angle = 60,
			ring = 3,
			bonus = "degats",
			perLevel = 0.006,
			category = "lances",
		},
		{
			id = "maitrise_haches",
			group = "arme",
			angle = 90,
			ring = 3,
			bonus = "degats",
			perLevel = 0.006,
			category = "haches",
		},
		{
			id = "maitrise_masses",
			group = "arme",
			angle = 120,
			ring = 3,
			bonus = "degats",
			perLevel = 0.006,
			category = "masses",
		},
		{
			id = "maitrise_fleaux",
			group = "arme",
			angle = 150,
			ring = 3,
			bonus = "degats",
			perLevel = 0.006,
			category = "fleaux",
		},
		{
			id = "maitrise_arcs",
			group = "arme",
			angle = 180,
			ring = 3,
			bonus = "degats",
			perLevel = 0.006,
			category = "arcs",
		},
		{
			id = "maitrise_arbaletes",
			group = "arme",
			angle = 210,
			ring = 3,
			bonus = "degats",
			perLevel = 0.006,
			category = "arbaletes",
		},
		{
			id = "maitrise_batons_feu",
			group = "arme",
			angle = 240,
			ring = 3,
			bonus = "degats",
			perLevel = 0.006,
			category = "batons_feu",
		},
		{
			id = "maitrise_batons_givre",
			group = "arme",
			angle = 270,
			ring = 3,
			bonus = "degats",
			perLevel = 0.006,
			category = "batons_givre",
		},
		{
			id = "maitrise_batons_lumiere",
			group = "arme",
			angle = 300,
			ring = 3,
			bonus = "degats",
			perLevel = 0.006,
			category = "batons_lumiere",
		},
		{
			id = "maitrise_batons_damnes",
			group = "arme",
			angle = 330,
			ring = 3,
			bonus = "degats",
			perLevel = 0.006,
			category = "batons_damnes",
		},
	} :: { Track },
	-- XP de branche gagnée par action.
	gains = {
		kill = 3, -- chasse, et arme + pièces portées (à chaque monstre)
		chest = 12, -- exploration
		discover = 25, -- exploration
		craft = 8, -- artisanat
		forge = 10, -- forge
		quest = 20, -- villageois
	},
}

return DestinyData
