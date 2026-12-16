--!strict
-- Marche et repos des PNJ (données), utilisés par shared/logic/npc/Marche.lua.
--
-- Angles en degrés : flexion positive vers l'avant (genou : la jambe part en arrière), cheville
-- positive pointe relevée, lacet positif vers la droite, roulis positif côté droit plus bas,
-- inclinaison positive vers l'avant. Hauteurs et distances en studs.

export type Range = { number }
export type Key = { time: number, ease: string, pose: { [string]: number } }

local NpcMarcheData = {}

-- Les huit poses du cycle : seules les quatre du pas gauche sont écrites, le pas droit est leur
-- miroir. `time` : fraction du cycle (en secondes à la cadence de référence de 1 s). `ease` :
-- arrivée sur la pose ("sine" : Sine InOut ; "quad" : Quad Out, vers le contact). `torsoYaw` est
-- la rotation du buste par rapport au bassin.
NpcMarcheData.keys = {
	{
		-- Contact gauche : talon devant, pointe arrière au sol.
		time = 0,
		ease = "quad",
		pose = {
			hipL = 25,
			kneeL = 5,
			ankleL = 10,
			hipR = -15,
			kneeR = 10,
			ankleR = -15,
			pelvisYaw = 5,
			torsoYaw = -4,
			pelvisRoll = 0,
			height = 0,
			shoulderR = 20,
			elbowR = 20,
			shoulderL = -15,
			elbowL = 10,
		},
	},
	{
		-- Descente : le genou d'appui amortit, le pied droit quitte le sol par la pointe.
		-- Hanche d'appui choisie pour que le pied, à plat, ne glisse pas entre les poses.
		time = 0.12,
		ease = "sine",
		pose = {
			hipL = 20,
			kneeL = 15,
			ankleL = -5,
			hipR = -6,
			kneeR = 35,
			ankleR = 0,
			pelvisYaw = 3,
			torsoYaw = -2.4,
			pelvisRoll = 3,
			height = -0.12,
			shoulderR = 10.5,
			elbowR = 16,
			shoulderL = -7.5,
			elbowL = 9,
		},
	},
	{
		-- Passage : jambe d'appui verticale, jambe libre fléchie, bras qui se croisent.
		time = 0.25,
		ease = "sine",
		pose = {
			hipL = 5,
			kneeL = 8,
			ankleL = 3,
			hipR = 10,
			kneeR = 35,
			ankleR = 20,
			pelvisYaw = 0,
			torsoYaw = 0,
			pelvisRoll = 0,
			height = 0,
			shoulderR = 0,
			elbowR = 8,
			shoulderL = 0,
			elbowL = 8,
		},
	},
	{
		-- Montée : la jambe gauche pousse, le talon décolle, la jambe droite s'allonge.
		time = 0.38,
		ease = "sine",
		pose = {
			hipL = -7,
			kneeL = 5,
			ankleL = -8,
			hipR = 22,
			kneeR = 15,
			ankleR = 8,
			pelvisYaw = -2.5,
			torsoYaw = 2,
			pelvisRoll = 0,
			height = 0.08,
			shoulderR = -8,
			elbowR = 9,
			shoulderL = 10,
			elbowL = 15,
		},
	},
} :: { Key }

-- Durée d'un cycle (deux pas) à la vitesse de référence. La vitesse de référence n'est pas
-- écrite : elle vaut 2 × pas / durée, le pas étant mesuré sur le squelette avec les angles
-- ci-dessus (environ 3,4 studs/s), pour qu'aucun pied ne glisse.
NpcMarcheData.cycleSeconds = 1
-- Squelette de référence, si celui du PNJ ne peut pas être mesuré.
NpcMarcheData.rig = { thigh = 1.15, shin = 1.17, hipHalf = 0.235 }
-- Mains détendues et bras légèrement écartés du corps.
NpcMarcheData.wrist = 8
NpcMarcheData.armOut = 1.5
-- Part de la rotation du buste que la tête annule.
NpcMarcheData.headCounter = 0.5

-- Variations propres à chaque PNJ (tirées de son identifiant).
NpcMarcheData.variation = {
	speed = { 0.9, 1.1 },
	arms = { 0.7, 1.2 },
	lean = { -3, 6 },
	breathPeriod = { 3, 4 },
}

-- Repos : respiration lente et poids sur une jambe, l'autre légèrement fléchie.
NpcMarcheData.rest = {
	breath = 1.5,
	pelvisRoll = 2.5,
	side = 0.05,
	freeHip = 4,
	freeKnee = 8,
	elbow = 6,
	armSway = 1.5,
	headTurn = 25,
	headNod = 2.5,
}

-- Fondu repos <-> marche (s), rotation du corps (degrés/s) : au plus, et en ronde.
NpcMarcheData.fadeSeconds = 0.2
NpcMarcheData.maxTurnRate = 180
NpcMarcheData.roundTurnRate = 150

-- Rondes : part des PNJ de chaque rôle qui marchent, éloignement maximal de leur poste (studs),
-- pauses (s). Les donneurs et les marchands restent à portée de dialogue. Les lieux de départ
-- n'ont pas de rues connues : personne n'y marche.
NpcMarcheData.rounds = {
	share = { habitant = 0.75, donneur = 0.45, marchand = 0.35, passeur = 0 } :: { [string]: number },
	reach = { habitant = 10, donneur = 4, marchand = 4, passeur = 0 } :: { [string]: number },
	minLeg = 2.5,
	pause = { 2.5, 7 },
	attempts = 20,
	-- Distance gardée avec le poste des autres et avec leurs rondes : personne ne se traverse.
	clearance = 2.6,
}

-- Obstacles des rues. `frontage` : saillie des devantures devant les façades (ShopfrontData).
-- `decor` reproduit la pose des mâts et réverbères de server/services/CityDecor.
NpcMarcheData.obstacles = {
	frontage = 4.7,
	postClearance = 1.5,
	decor = {
		lampX = 16,
		lampStart = 24,
		lampSpacing = 56,
		cornerFactor = 0.55,
		cornerMin = 18,
		cornerMax = 30,
		cornerInset = 5,
	},
}

-- Quand on lui parle, le PNJ s'arrête et se tourne : il reprend sa ronde une fois le joueur parti
-- (`release` studs, après `minHold` s) ou au bout de `maxHold` s, le temps de se retourner.
NpcMarcheData.talk = {
	release = 16,
	minHold = 3,
	maxHold = 40,
	resumeDelay = 1.2,
}

-- Le serveur ne replace ses PNJ que près des joueurs (invite de dialogue, boutique).
NpcMarcheData.server = { syncRadius = 30, interval = 0.25 }

-- Client : animation des plus proches, déplacement seul (plus rare) au-delà.
NpcMarcheData.client = {
	animationRange = 70,
	maxAnimated = 24,
	moveRange = 180,
	farInterval = 0.2,
	refresh = 0.5,
}

return NpcMarcheData
