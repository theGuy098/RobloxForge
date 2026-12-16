--!strict
-- Poses génériques pour les monstres pas encore articulés (bipèdes, insectes, araignées, crabes,
-- serpents, golems). Tout le mouvement est porté par « Racine » ; aucune secousse.
-- Pur calcul, sans API Roblox : testable avec Lune.
-- Unités : x, y, z en fraction de la hauteur ; angles en radians ; avant = -Z, haut = +Y.
-- rx positif lève l'avant (recul) ; rx négatif penche vers l'avant ; rz = roulis ; ry = lacet.
-- Marche et course : t en cycles (un cycle = une foulée complète). Les autres : t en secondes.

type Transform = { x: number?, y: number?, z: number?, rx: number?, ry: number?, rz: number? }
type Pose = { [string]: Transform }
type Echelle = { x: number, y: number, z: number }
type PoseParams = { amplitude: number, posture: number, phase: number, duree: number? }
type AnimName =
	"repos"
	| "marche"
	| "course"
	| "reaction"
	| "etourdi"
	| "mort"
	| "m1"
	| "charge_prepare"
	| "charge"
	| "charge_fin"
	| "cone_prepare"
	| "cone_frappe"

local Generique = {}

local TAU = math.pi * 2
local PI = math.pi

-- La charge est une boucle de cette durée (secondes) ; son foulee est donné pour une période.
local PERIODE_CHARGE = 0.5

local DUREE_DEFAUT: { [string]: number } = {
	m1 = 0.5,
	charge_prepare = 0.6,
	cone_prepare = 0.5,
	cone_frappe = 0.35,
}

-- Distance parcourue par cycle, en multiple de la hauteur (charge : par période de 0,5 s).
local FOULEE: { [string]: number } = {
	marche = 1.5,
	course = 2.6,
	charge = 1.3,
}

local function tanh(x: number): number
	local e = math.exp(2 * x)
	return (e - 1) / (e + 1)
end

-- Entrée et sortie douces : 0 et 1 aux bornes, dérivée nulle à chaque extrémité.
local function lisse(k: number): number
	local c = math.clamp(k, 0, 1)
	return c * c * (3 - 2 * c)
end

local function amplitude(p: PoseParams): number
	return math.clamp(p.amplitude, 0.3, 2)
end

-- Lourdeur : 0 = mouvement léger, 1 = mouvement lourd. Amplitude faible et posture basse la rendent lourde.
local function lourdeur(p: PoseParams): number
	local post = math.clamp(p.posture, 0.5, 1.5)
	return math.clamp(0.5 + 0.6 * (1 - amplitude(p)) + 0.8 * (1 - post), 0, 1)
end

-- Transfert de poids : oscillation entre -1 et 1. Plus k est grand, plus l'appui s'attarde
-- aux extrêmes (rythme lourd). tanh est lisse : pas de cassure.
local function forme(x: number, k: number): number
	return tanh(k * math.sin(x)) / tanh(k)
end

-- Marche : transfert de poids latéral, roulis, petit lacet, léger enfoncement à chaque pas.
-- Enfoncement borné à 0,054 de la hauteur (amplitude plafonnée à 1,5).
local function marche(c: number, p: PoseParams): Pose
	local a = amplitude(p)
	local l = lourdeur(p)
	local phi = TAU * p.phase
	local s = forme(TAU * c + phi, 1 + 2 * l)
	local bob = 0.018 * math.min(a, 1.5) * (1 + l)
	return {
		Racine = {
			x = 0.015 * a * s,
			y = -0.5 * bob * (1 - math.cos(2 * TAU * c + phi)),
			rz = 0.06 * a * s,
			ry = 0.035 * a * math.cos(TAU * c + phi),
		},
	}
end

-- Course : corps penché (penche, négatif = avant bas), foulées plus marquées, lourdeur moindre.
local function course(c: number, p: PoseParams, penche: number): Pose
	local a = amplitude(p)
	local l = 0.5 * lourdeur(p)
	local phi = TAU * p.phase
	local s = forme(TAU * c + phi, 1 + 2 * l)
	local bob = 0.03 * math.min(a, 1.5) * (1 + l)
	return {
		Racine = {
			x = 0.02 * a * s,
			y = -0.5 * bob * (1 - math.cos(2 * TAU * c + phi)),
			rx = penche * a + 0.03 * a * math.cos(2 * TAU * c + phi),
			rz = 0.09 * a * s,
			ry = 0.05 * a * math.cos(TAU * c + phi),
		},
	}
end

-- Repos : respiration lente (3,2 s), regard qui balaie (5 s).
local function repos(t: number, p: PoseParams): Pose
	local a = amplitude(p)
	local phi = TAU * p.phase
	local souffle = math.sin(TAU * t / 3.2 + phi)
	return {
		Racine = {
			y = 0.006 * a * (1 + souffle),
			rz = 0.02 * a * math.sin(TAU * t / 3.2 + phi + 1),
			ry = 0.06 * a * math.sin(TAU * t / 5 + phi),
		},
	}
end

-- Étourdi : vacillement en boucle de 1,4 s.
local function etourdi(t: number, p: PoseParams): Pose
	local a = amplitude(p)
	local phi = TAU * p.phase
	return {
		Racine = {
			rz = 0.14 * a * math.sin(TAU * t / 1.4 + phi),
			ry = 0.08 * a * math.sin(TAU * t / 2.1 + phi),
		},
	}
end

-- Réaction : recul de 0,45 s, puis retour au repos.
local function reaction(t: number, p: PoseParams): Pose
	local a = amplitude(p)
	local k = math.clamp(t / 0.45, 0, 1)
	local bascule = math.sin(PI * k)
	return {
		Racine = {
			rx = 0.16 * a * bascule,
			z = 0.03 * a * bascule,
			rz = 0.05 * a * math.sin(TAU * 2 * t) * (1 - k),
		},
	}
end

-- Mort : bascule sur le côté en 0,9 s, puis s'enfonce légèrement. Tient la pose finale.
local function mort(t: number): Pose
	local k = lisse(t / 0.9)
	local s = lisse((t - 0.9) / 1.5)
	return { Racine = { rz = 1.35 * k, y = -0.04 * s } }
end

-- Élan : préparation (recul), frappe (fente vers l'avant, le corps s'écrase), retour au repos.
-- Renvoie aussi l'écrasement du corps à l'impact.
local function m1(t: number, p: PoseParams): (Pose, Echelle)
	local a = amplitude(p)
	local d = p.duree or DUREE_DEFAUT.m1
	local w = lisse(t / (0.4 * d))
	local s = lisse((t - 0.4 * d) / (0.25 * d))
	local r = lisse((t - 0.65 * d) / (0.35 * d))
	local elan = w * (1 - s)
	local frappe = s * (1 - r)
	local pose: Pose = {
		Racine = {
			rx = a * (0.14 * elan - 0.24 * frappe),
			z = a * (0.02 * elan - 0.12 * frappe),
		},
	}
	return pose, { x = 1 + 0.12 * frappe, y = 1 - 0.2 * frappe, z = 1 + 0.12 * frappe }
end

-- Préparation de charge : le corps s'abaisse, l'épaule baisse (roulis).
local function chargePrepare(t: number, p: PoseParams): Pose
	local a = amplitude(p)
	local k = lisse(t / (p.duree or DUREE_DEFAUT.charge_prepare))
	return { Racine = { y = -0.05 * a * k, rx = -0.1 * a * k, rz = 0.05 * a * k } }
end

-- Freinage après charge : le corps se cabre et glisse vers l'arrière (0,6 s).
local function chargeFin(t: number, p: PoseParams): Pose
	local a = amplitude(p)
	local k = lisse(t / 0.6)
	return { Racine = { rx = 0.18 * a * k, z = 0.03 * a * k } }
end

-- Préparation du cône : le corps se tord dans le sens opposé et se couche légèrement.
local function conePrepare(t: number, p: PoseParams): Pose
	local a = amplitude(p)
	local k = lisse(t / (p.duree or DUREE_DEFAUT.cone_prepare))
	return { Racine = { ry = -0.35 * a * k, rz = 0.06 * a * k } }
end

-- Balayage du cône : le corps tourne de la préparation vers le côté opposé.
local function coneFrappe(t: number, p: PoseParams): Pose
	local a = amplitude(p)
	local u = lisse(t / (p.duree or DUREE_DEFAUT.cone_frappe))
	local arc = math.sin(PI * u)
	return {
		Racine = {
			ry = a * (-0.35 * (1 - u) + 0.6 * u),
			x = 0.04 * a * arc,
			rz = 0.06 * a * (1 - u) + 0.02 * a * arc,
		},
	}
end

local SAMPLERS: { [string]: (number, PoseParams) -> (Pose, Echelle?) } = {
	repos = repos,
	marche = marche,
	course = function(t: number, p: PoseParams): Pose
		return course(t, p, -0.14)
	end,
	reaction = reaction,
	etourdi = etourdi,
	mort = mort,
	m1 = m1,
	charge_prepare = chargePrepare,
	charge = function(t: number, p: PoseParams): Pose
		return course(t / PERIODE_CHARGE, p, -0.24)
	end,
	charge_fin = chargeFin,
	cone_prepare = conePrepare,
	cone_frappe = coneFrappe,
}

-- marche et course reçoivent un nombre de cycles : `marche` est appelé avec t en cycles.
function Generique.sample(anim: AnimName, t: number, params: PoseParams): (Pose, Echelle?)
	return SAMPLERS[anim](t, params)
end

function Generique.foulee(anim: AnimName, hauteur: number): number
	return (FOULEE[anim] or 0) * hauteur
end

return Generique
