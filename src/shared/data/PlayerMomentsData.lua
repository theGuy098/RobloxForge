--!strict
-- Moments forts du joueur : montée de niveau, coup critique, soin, téléportation, quête terminée,
-- butin rare. Données pures (aucune API Roblox). Chaque moment est une courte suite d'émissions de
-- particules (combat/FxParticles) autour du personnage, sobre et lisible, sous 1,5 s. La logique
-- (détection, plan, réduction de mouvement) vit dans logic/PlayerMoments.lua et le contrôleur
-- (controllers/PlayerMomentsController.lua) ne fait que poser les effets.
--
-- Les textures sont celles de FxParticles : moteur tant que data/VfxTextures.lua n'a pas
-- d'identifiants, textures dessinées ensuite (ring_soft, glow_soft, flare_star6, impact_burst_b
-- sont réservées à ces moments : `VfxTextures.uses.moment`).

export type Rgb = { number }

-- Une émission. `kind` : sorte de FxParticles. `motion` : vrai pour ce que « réduire les mouvements »
-- retire (flux montant, éclats nombreux) ; le reste est gardé, plus faible.
export type Step = {
	kind: string,
	delay: number, -- s après le début du moment
	count: number, -- particules (1 pour un anneau ou un éclat)
	size: number, -- diamètre en studs
	life: number, -- s
	height: number, -- studs au-dessus du sol sous les pieds
	opacity: number?, -- 0 à 1
	rise: number?, -- vitesse de montée en studs/s (particules qui montent)
	box: { number }?, -- volume d'émission (x, y, z) en studs
	stream: number?, -- si présent : durée en s d'une émission continue (count = débit par seconde)
	accent: boolean?, -- couleur d'accent (plus claire) au lieu de la couleur du moment
	motion: boolean?,
}

export type Moment = {
	duration: number, -- s, durée totale annoncée (dernière particule comprise)
	cooldown: number, -- s minimum entre deux déclenchements du même moment
	color: Rgb,
	accent: Rgb,
	text: string?, -- clé de texte : "level" ou "quest" (voir PlayerMoments.textKey)
	steps: { Step },
}

local PlayerMomentsData = {}

-- Aucun moment ne dépasse cette durée (cahier des charges : moins de 1,5 seconde).
PlayerMomentsData.MAX_DURATION = 1.4
-- Sous « réduire les mouvements » : part du nombre de particules gardée, et de l'opacité.
PlayerMomentsData.CALM_COUNT = 0.4
PlayerMomentsData.CALM_OPACITY = 0.6
-- Texte flottant : hauteur de départ au-dessus du torse et montée, en studs.
PlayerMomentsData.TEXT_HEIGHT = 3.4
PlayerMomentsData.TEXT_RISE = 1.4
-- Détection (client seulement).
PlayerMomentsData.HEAL_MIN_FRACTION = 0.06 -- gain de vie minimal, en part du maximum
PlayerMomentsData.TELEPORT_JUMP = 40 -- studs parcourus en une image : un saut, pas une course
PlayerMomentsData.QUEST_DONE_PREFIX = "Quête terminée"

PlayerMomentsData.moments = {
	-- Or : anneau au sol qui s'ouvre, flux de lumière qui monte, scintillements à hauteur de tête.
	levelUp = {
		duration = 1.35,
		cooldown = 2,
		color = { 255, 205, 90 },
		accent = { 255, 246, 205 },
		text = "level",
		steps = {
			{
				kind = "groundRing",
				delay = 0,
				count = 1,
				size = 9,
				life = 0.85,
				height = 0.2,
				opacity = 0.85,
			},
			{
				kind = "ring",
				delay = 0.08,
				count = 1,
				size = 5,
				life = 0.6,
				height = 3,
				opacity = 0.7,
				accent = true,
			},
			{
				kind = "mote",
				delay = 0.05,
				count = 16,
				size = 0.7,
				life = 0.7,
				height = 0.3,
				rise = 7,
				box = { 4, 0.2, 4 },
				stream = 0.5,
				motion = true,
			},
			{
				kind = "glint",
				delay = 0.3,
				count = 6,
				size = 0.9,
				life = 0.55,
				height = 5.5,
				box = { 2.4, 1, 2.4 },
				accent = true,
				motion = true,
			},
		},
	},
	-- Blanc doré : un éclat net et une gerbe courte à l'endroit du coup.
	critical = {
		duration = 0.5,
		cooldown = 0.12,
		color = { 255, 226, 140 },
		accent = { 255, 255, 255 },
		steps = {
			{
				kind = "flash",
				delay = 0,
				count = 1,
				size = 3.2,
				life = 0.18,
				height = 0,
				opacity = 0.9,
				accent = true,
			},
			{
				kind = "glint",
				delay = 0.02,
				count = 5,
				size = 0.8,
				life = 0.35,
				height = 0,
				box = { 1.4, 1.4, 1.4 },
				motion = true,
			},
		},
	},
	-- Vert tendre : un disque doux au sol et quelques points qui montent le long du corps.
	heal = {
		duration = 1.1,
		cooldown = 1.2,
		color = { 120, 232, 150 },
		accent = { 214, 255, 224 },
		steps = {
			{
				kind = "groundRing",
				delay = 0,
				count = 1,
				size = 5,
				life = 0.7,
				height = 0.2,
				opacity = 0.6,
			},
			{
				kind = "mote",
				delay = 0.05,
				count = 10,
				size = 0.55,
				life = 0.65,
				height = 0.4,
				rise = 4,
				box = { 2.2, 0.4, 2.2 },
				stream = 0.4,
				motion = true,
			},
		},
	},
	-- Violet clair : un éclat et un anneau au sol à l'arrivée, quelques scintillements.
	teleport = {
		duration = 0.9,
		cooldown = 1,
		color = { 178, 150, 255 },
		accent = { 236, 228, 255 },
		steps = {
			{
				kind = "flash",
				delay = 0,
				count = 1,
				size = 5.5,
				life = 0.3,
				height = 3,
				opacity = 0.8,
				accent = true,
			},
			{
				kind = "groundRing",
				delay = 0.05,
				count = 1,
				size = 7,
				life = 0.6,
				height = 0.2,
				opacity = 0.7,
			},
			{
				kind = "glint",
				delay = 0.1,
				count = 7,
				size = 0.9,
				life = 0.5,
				height = 3,
				box = { 2.6, 3, 2.6 },
				motion = true,
			},
		},
	},
	-- Bleu clair : un anneau et quelques éclats, avec la mention « Quête terminée ».
	questDone = {
		duration = 1.25,
		cooldown = 3,
		color = { 140, 205, 255 },
		accent = { 232, 246, 255 },
		text = "quest",
		steps = {
			{
				kind = "groundRing",
				delay = 0,
				count = 1,
				size = 7,
				life = 0.8,
				height = 0.2,
				opacity = 0.75,
			},
			{
				kind = "glint",
				delay = 0.2,
				count = 5,
				size = 0.85,
				life = 0.55,
				height = 5,
				box = { 2, 1, 2 },
				accent = true,
				motion = true,
			},
		},
	},
	-- Butin rare : la couleur dépend de la rareté (voir `rarity`), l'effet reste le même.
	rareLoot = {
		duration = 1.0,
		cooldown = 1.5,
		color = { 190, 120, 255 },
		accent = { 246, 232, 255 },
		steps = {
			{
				kind = "ring",
				delay = 0,
				count = 1,
				size = 4,
				life = 0.5,
				height = 3,
				opacity = 0.7,
				accent = true,
			},
			{
				kind = "glint",
				delay = 0.05,
				count = 6,
				size = 0.8,
				life = 0.5,
				height = 3,
				box = { 2.2, 2.4, 2.2 },
				motion = true,
			},
		},
	},
} :: { [string]: Moment }

-- Couleur du butin rare selon la rareté ; légendaire : plus de scintillements.
PlayerMomentsData.rarity = {
	epique = { rank = 1, color = { 190, 120, 255 }, accent = { 246, 232, 255 }, extra = 0 },
	legendaire = { rank = 2, color = { 255, 168, 60 }, accent = { 255, 240, 200 }, extra = 4 },
} :: { [string]: { rank: number, color: Rgb, accent: Rgb, extra: number } }

return PlayerMomentsData
