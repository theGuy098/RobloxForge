--!strict
-- Équilibrage du combat : dégâts (en « coups de base »), portées, recharges et fenêtres.
-- Aucune valeur de dégâts n'est écrite ailleurs. Un coup de base = ProgressionService.damageOf.
-- Le combo complet d'une catégorie inflige, à durée égale, autant que l'ancienne attaque simple.

export type Shape = {
	kind: string, -- "Cone", "Box" (ligne), "Sphere" (zone), "Target" (projectile), "Area" (zone visée)
	range: number?,
	angle: number?,
	width: number?,
	radius: number?,
	offset: number?, -- décalage vers l'avant
}

type Category = { weights: { number }, steps: { Shape }, knockback: { number } }

-- Poids relatifs des coups de combo et forme de leur hitbox.
local categories: { [string]: Category } = {
	epees = {
		weights = { 1, 1, 1.2, 2 },
		steps = {
			{ kind = "Cone", range = 6.5, angle = 110 },
			{ kind = "Cone", range = 6.5, angle = 110 },
			{ kind = "Cone", range = 7, angle = 220 },
			{ kind = "Sphere", radius = 7.5 },
		},
		knockback = { 0, 0, 0, 6 },
	},
	dagues = {
		weights = { 1, 1, 1.3, 1.2, 2 },
		steps = {
			{ kind = "Cone", range = 4.5, angle = 90 },
			{ kind = "Cone", range = 4.5, angle = 90 },
			{ kind = "Box", range = 5.5, width = 2.5 },
			{ kind = "Sphere", radius = 5 },
			{ kind = "Cone", range = 5.5, angle = 100 },
		},
		knockback = { 0, 0, 0, 0, 2 },
	},
	lances = {
		weights = { 1, 1, 1.1, 1.9 },
		steps = {
			{ kind = "Box", range = 8.5, width = 2.5 },
			{ kind = "Box", range = 8.5, width = 2.5 },
			{ kind = "Cone", range = 7.5, angle = 140 },
			{ kind = "Box", range = 11, width = 3 },
		},
		knockback = { 0, 0, 1, 5 },
	},
	haches = {
		weights = { 1, 1.15, 2 },
		steps = {
			{ kind = "Cone", range = 6, angle = 130 },
			{ kind = "Cone", range = 6, angle = 170 },
			{ kind = "Box", range = 10, width = 4 },
		},
		knockback = { 0, 1, 4 },
	},
	masses = {
		weights = { 1, 1.1, 2.2 },
		steps = {
			{ kind = "Cone", range = 6, angle = 150 },
			{ kind = "Cone", range = 6, angle = 140 },
			{ kind = "Sphere", radius = 8, offset = 3 },
		},
		knockback = { 2, 3, 6 },
	},
	fleaux = {
		weights = { 1, 1.05, 1.3, 1.8 },
		steps = {
			{ kind = "Cone", range = 8, angle = 120 },
			{ kind = "Cone", range = 7.5, angle = 100 },
			{ kind = "Cone", range = 7, angle = 120 },
			{ kind = "Sphere", radius = 8 },
		},
		knockback = { 0, 0, 0, 5 },
	},
	arcs = {
		weights = { 1, 0.95, 0.95, 2 },
		steps = {
			{ kind = "Target", range = 45 },
			{ kind = "Target", range = 45 },
			{ kind = "Target", range = 45 },
			{ kind = "Box", range = 50, width = 3 },
		},
		knockback = { 0, 0, 0, 3 },
	},
	arbaletes = {
		weights = { 1, 1, 1.1, 2.1 },
		steps = {
			{ kind = "Target", range = 45 },
			{ kind = "Target", range = 45 },
			{ kind = "Target", range = 45 },
			{ kind = "Target", range = 45 },
		},
		knockback = { 0, 0, 0, 8 },
	},
	batons_feu = {
		weights = { 1, 1, 1.1, 2 },
		steps = {
			{ kind = "Target", range = 34 },
			{ kind = "Target", range = 34 },
			{ kind = "Target", range = 34 },
			{ kind = "Area", range = 34, radius = 7 },
		},
		knockback = { 0, 0, 0, 3 },
	},
	batons_givre = {
		weights = { 1, 1, 1.1, 2 },
		steps = {
			{ kind = "Target", range = 34 },
			{ kind = "Target", range = 34 },
			{ kind = "Target", range = 34 },
			{ kind = "Area", range = 34, radius = 8 },
		},
		knockback = { 0, 0, 0, 0 },
	},
	batons_lumiere = {
		weights = { 1, 1, 1.1, 2 },
		steps = {
			{ kind = "Target", range = 36 },
			{ kind = "Target", range = 36 },
			{ kind = "Target", range = 36 },
			{ kind = "Area", range = 36, radius = 6 },
		},
		knockback = { 0, 0, 0, 0 },
	},
	batons_damnes = {
		weights = { 1, 1, 1.1, 2 },
		steps = {
			{ kind = "Target", range = 32 },
			{ kind = "Target", range = 32 },
			{ kind = "Target", range = 32 },
			{ kind = "Area", range = 32, radius = 7.5 },
		},
		knockback = { 0, 0, 0, 0 },
	},
}

local Balance = {
	combo = {
		resetAfter = 0.8, -- retour au coup 1
		cancelAt = 0.6, -- fenêtre d'annulation : derniers 40 % du coup
		tolerance = 0.1, -- marge serveur pour la latence (s)
	},
	dodge = { cooldown = 1.2, invulnerable = 0.3, speed = 70, duration = 0.2, maxDistance = 16 },
	guard = { reduction = 0.65, parryWindow = 0.2, parryStun = 1.2, walkSpeed = 9 },
	attackWalkSpeed = 10, -- vitesse pendant un coup
	-- Arrêt sur impact (s), §8.3 et §16 : finisher plus long, valeurs propres aux épées et masses.
	hitstop = { hit = 0.055, finisher = 0.09, finishers = { epees = 0.08, masses = 0.1 } :: any },
	-- Fondus (s) : entrée dans une action, retour en garde, durée d'une posture de compétence.
	blend = { enter = 0.09, leaveMin = 0.12, leaveMax = 0.26, guardPose = 0.5 },
	speed = { min = 0.9, max = 1.1 }, -- multiplicateur de vitesse par arme
	scale = { min = 0.85, max = 1.15 }, -- échelle des effets par arme
	-- Déplacement maximal accepté pendant une action (anti-triche), marge comprise.
	rootMotionMargin = 8,
	-- Hors combat depuis `after` secondes : l'arme passe dans le dos (`delay` : quand la main y arrive).
	sheathe = { after = 12, delay = 0.22 },
	-- Réaction affichée selon la part de vie perdue d'un coup.
	reaction = { light = 0.005, heavy = 0.12, knockback = 0.25 },
	-- cancelAt : marqueur d'annulation des briques de capacité, plus tardif que celui du combo.
	skill = { cooldown = 9, total = 3.2, cancelAt = 0.85 },
	ultimate = { cooldown = 40, total = 9 },
	critical = { chance = 0.12, multiplier = 1.5 },
	projectileSpeed = { arrow = 170, bolt = 210, magic = 110 },
	aimAssist = 1.5, -- marge autour de la silhouette du monstre sous le viseur (studs)
	rangedBonus = 1.15, -- dégâts des attaques normales à distance
	surpriseMultiplier = 2, -- tir à distance sur un monstre qui n'a pas engagé le combat

	-- Statut posé par le finisher, par catégorie d'arme (drapeau `statuts`). Les dégâts en pourcentage
	-- de StatusData portent sur une vie de référence de `referenceHits` coups de base.
	statuses = {
		referenceHits = 12,
		categories = {
			batons_feu = "brulure",
			batons_givre = "gel",
			batons_damnes = "poison",
			dagues = "saignement",
			haches = "saignement",
		} :: { [string]: string },
	},

	categories = categories,

	-- Forme des impacts de brique selon leur genre ; `radius`, `range`… peuvent être fournis par
	-- les paramètres de la brique.
	bricks = {
		dash = { kind = "Box", width = 5, behind = true },
		slam = { kind = "Sphere", radius = 8, offset = 2 },
		spin = { kind = "Sphere", radius = 7 },
		flurry = { kind = "Cone", range = 7, angle = 110 },
		wave = { kind = "Box", range = 20, width = 5 },
		heavy = { kind = "Sphere", radius = 8 },
		rise = { kind = "Cone", range = 7, angle = 120 },
		line = { kind = "Box", range = 12, width = 3.5 },
		shot = { kind = "Target", range = 45 },
		pierce = { kind = "Box", range = 50, width = 3 },
		rain = { kind = "Area", range = 45, radius = 9 },
		fan = { kind = "Cone", range = 34, angle = 40 },
		spinShot = { kind = "Sphere", radius = 16 },
		groundShot = { kind = "Area", range = 36, radius = 7 },
		bolt = { kind = "Target", range = 36 },
		tick = { kind = "Area", range = 36, radius = 7 },
		nova = { kind = "Sphere", radius = 9 },
		meteor = { kind = "Area", range = 36, radius = 8 },
		beam = { kind = "Box", range = 30, width = 3 },
		summon = { kind = "Area", range = 36, radius = 8 },
	} :: { [string]: any },
}

return Balance
