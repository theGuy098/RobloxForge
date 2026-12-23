--!strict
-- Marche et repos des PNJ (données), utilisés par shared/logic/npc/Marche.lua.
--
-- Angles en degrés : flexion positive vers l'avant (genou : la jambe part en arrière), cheville
-- positive pointe relevée, lacet positif vers la droite, roulis positif côté droit plus bas,
-- inclinaison positive vers l'avant. Hauteurs et distances en studs.

export type Range = { number }
export type Key = { time: number, ease: string, pose: { [string]: number } }

-- Chargement d'un module voisin, dans Roblox comme dans les tests Lune.
local function load(group: string, name: string): any
	if game ~= nil then
		return (require :: any)((script :: any).Parent.Parent[group][name])
	end
	return (require :: any)("../" .. group .. "/" .. name)
end
local NpcHabitantsLocaux = load("data", "NpcHabitantsLocaux")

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
	-- Habitant -> habitant dont il copie la démarche (deux gardes en patrouille : même pas, même cadence).
	sameAs = {} :: { [string]: string },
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

-- Petites rondes des PNJ des lieux de départ (sans rues connues) : points relatifs au poste, le premier étant le
-- poste lui-même. Chaque trajet a été vérifié dégagé dans Studio (ni mur, ni étal, ni eau).
NpcMarcheData.startRounds = {
	-- Aller-retour de 8 studs, sol plat (écart de hauteur < 0,7 stud), ni mur, ni étal, ni eau : relevé dans Studio
	-- par une boîte de 2,6 x 5,4 x 2,6 studs posée tous les demi-studs le long du trajet.
	anse_aux_mouettes_pecheuse = { { dx = 0, dz = 0, pause = 6 }, { dx = 8, dz = 0, pause = 5 } },
	port_de_mareval_pecheuse = { { dx = 0, dz = 0, pause = 6 }, { dx = 0, dz = 8, pause = 5 } },
	brechemoulin_depart_meuniere = { { dx = 0, dz = 0, pause = 5 }, { dx = -8, dz = 0, pause = 6 } },
	brechemoulin_depart_garde = { { dx = 0, dz = 0, pause = 4 }, { dx = 0, dz = 8, pause = 4 } },
} :: { [string]: { { dx: number, dz: number, pause: number } } }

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
	-- Plafond de PNJ animés à la fois : au plus 20 sur mobile (QualityPresets les limite en plus : 4 à 16).
	maxAnimated = 20,
	moveRange = 180,
	farInterval = 0.2,
	refresh = 0.5,
}

-- Jupe longue (attribut LongSkirt posé par NpcAssembler) : les jambes qui se balancent sortiraient du tissu rigide.
-- `swing` multiplie hanche, genou et cheville de la marche. Mesuré en Edit (tools/studio/pnj_marche_jupe.luau, cinématique
-- directe, 3 jupes des villes de départ, 8 phases), pire cas de jambes sorties de la jupe : 0,78 stud sans réduction,
-- 0,19 à 0,4, 0,12 à 0,3, 0,08 à 0,25 (sous la limite de 0,10) et 0,04 à 0,2.
-- `stride` multiplie la foulée. À 0,25 les pieds ne glisseraient pas, mais le pas irait 4 fois trop vite. Les pieds sont
-- presque cachés par le tissu : on garde une cadence naturelle (1,25 fois la normale) et on accepte ce glissement.
NpcMarcheData.longSkirt = { swing = 0.25, stride = 0.8 }

-- Réactions des habitants (client, sans effet de jeu). Distances en studs, durées en secondes.
NpcMarcheData.reactions = {
	-- Salut : le joueur passe à moins de greetRange ; il faut qu'il se soit éloigné de greetRearm pour être resalué.
	greetRange = 6,
	greetRearm = 12,
	greetSeconds = 2.2,
	greetCooldown = 40,
	-- Pas de côté : le joueur à moins de bumpRange (un corps fait 2,6 studs de large), au plus sidestepMax de recul
	-- (moins que la marge libre autour des postes, contrôlée par pnj_controle), à sidestepSpeed studs par seconde.
	bumpRange = 1.8,
	sidestepMax = 0.9,
	sidestepSpeed = 3,
	-- Combat : le PNJ regarde le joueur qui se bat jusqu'à combatRange, pendant combatWindow après le dernier coup.
	combatRange = 32,
	combatWindow = 4,
}

-- Rondes et démarches partagées des habitants du monde local (NpcHabitantsLocaux).
for _, list in NpcHabitantsLocaux.places do
	for _, habitant in list do
		if habitant.round ~= nil then
			NpcMarcheData.startRounds[habitant.id] = habitant.round
		end
		if habitant.sameAs ~= nil then
			NpcMarcheData.variation.sameAs[habitant.id] = habitant.sameAs
		end
	end
end

return NpcMarcheData
