--!strict
-- Poses du morphotype Volant (document « PNJ et monstres », §6.2).
-- Pur calcul, sans API Roblox : testable avec Lune.
-- Unités : x, y, z en fraction de la hauteur ; angles en radians ; avant = -Z, haut = +Y.
-- rz positif lève l'aile droite (+X) et baisse la gauche (-X).
-- Marche : un battement par cycle. Course et charge : deux battements par cycle, corps penché vers l'avant.
-- Le mouvement du corps est écrit à la fois sur « Corps » et sur « Racine » (les modèles pas encore
-- articulés n'ont que Racine) : le moteur n'en applique qu'un selon le modèle.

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

local Volant = {}

local TAU = math.pi * 2
local PI = math.pi

-- La charge est une boucle de cette durée (en secondes) ; son foulee est donné pour une période.
local PERIODE_CHARGE = 0.5

-- Durées par défaut des préparations et frappes, si params.duree est absent.
local DUREE_DEFAUT: { [string]: number } = {
	m1 = 0.5,
	charge_prepare = 0.5,
	cone_prepare = 0.5,
	cone_frappe = 0.4,
}

-- La pointe de l'aile suit l'aile avec ce retard, en fraction de battement.
local RETARD_POINTE = 0.12

-- Distance parcourue par cycle, en multiple de la hauteur (charge : par période de 0,5 s).
local FOULEE: { [string]: number } = {
	marche = 1.2,
	course = 2.0,
	charge = 1.6,
}

local function fraction(x: number): number
	return x - math.floor(x)
end

-- Entrée et sortie douces : 0 et 1 aux bornes, dérivée nulle à chaque extrémité.
local function lisse(k: number): number
	local c = math.clamp(k, 0, 1)
	return c * c * (3 - 2 * c)
end

local function amplitude(p: PoseParams): number
	return math.clamp(p.amplitude, 0.3, 2)
end

-- Posture au-dessus de 1 : vol un peu plus haut. Posture basse : vol plus bas.
local function base(p: PoseParams): number
	return 0.03 * (math.clamp(p.posture, 0.5, 1.5) - 1)
end

-- Élévation d'une aile sur un battement (u de 0 à 1) : +1 haute, -1 basse.
-- Descente rapide (35 % du battement), remontée lente (65 %). Continue et périodique en u.
local function battement(u: number): number
	if u < 0.35 then
		return math.cos(PI * u / 0.35)
	end
	return -math.cos(PI * (u - 0.35) / 0.65)
end

-- Portance : pic à u = 0,35, fin de la descente. Le corps monte alors. Entre 0 et 1.
local function portance(u: number): number
	return 0.5 * (1 + math.cos(TAU * (u - 0.35)))
end

-- Ailes : f = élévation de l'aile, g = élévation de la pointe. Repère : rz positif lève la droite.
local function ailes(pose: Pose, f: number, g: number, a: number)
	pose.AileG = { rz = -f * 0.85 * a }
	pose.AileD = { rz = f * 0.85 * a }
	pose.BoutAileG = { rz = -g * 0.5 * a }
	pose.BoutAileD = { rz = g * 0.5 * a }
end

-- Corps entier : même transformée sur Corps et sur Racine.
local function corps(pose: Pose, tr: Transform)
	pose.Racine = tr
	pose.Corps = tr
end

-- Vol en battements : `battements` par cycle, `penche` = inclinaison vers l'avant (négative = avant bas).
local function vol(c: number, p: PoseParams, battements: number, penche: number): Pose
	local a = amplitude(p)
	local u = fraction(battements * c + p.phase)
	local pose: Pose = {}
	corps(pose, { y = base(p) + 0.03 * a * portance(u), rx = penche * a })
	ailes(pose, battement(u), battement(fraction(u - RETARD_POINTE)), a)
	pose.Tete = { rx = -0.5 * penche * a }
	return pose
end

local function repos(t: number, p: PoseParams): Pose
	local a = amplitude(p)
	local phi = TAU * p.phase
	local pose: Pose = {}
	local souffle = 0.5 + 0.5 * math.sin(TAU * t / 3 + phi)
	corps(pose, { y = base(p) + 0.012 * a * souffle })
	local frisson = 0.15 * math.sin(TAU * t / 2 + phi)
	ailes(pose, frisson, frisson, a)
	pose.Tete = { ry = 0.12 * a * math.sin(TAU * t / 4.5 + phi) }
	return pose
end

-- Coup reçu : recul léger de 0,4 s, ailes qui battent faiblement puis se calment.
local function reaction(t: number, p: PoseParams): Pose
	local a = amplitude(p)
	local k = math.clamp(t / 0.4, 0, 1)
	local pose: Pose = {}
	corps(pose, { y = base(p), rx = 0.16 * a * math.sin(PI * k) })
	ailes(pose, 0.6 * math.sin(TAU * 2.5 * t) * (1 - k), 0, a)
	return pose
end

-- Étourdi : boucle de 1,2 s, corps qui vacille, ailes qui pendent.
local function etourdi(t: number, p: PoseParams): Pose
	local a = amplitude(p)
	local phi = TAU * p.phase
	local vacille = math.sin(TAU * t / 1.2 + phi)
	local pose: Pose = {}
	corps(pose, { y = base(p), rz = 0.14 * a * vacille })
	local pend = 0.5 * a + 0.1 * vacille
	pose.AileG = { rz = pend }
	pose.AileD = { rz = -pend }
	pose.Tete = { rz = -0.1 * a * vacille }
	return pose
end

-- Mort : chute sur le côté, ailes repliées, puis enfoncement léger. Tient la pose finale.
local function mort(t: number, p: PoseParams): Pose
	local k = lisse(t / 0.9)
	local s = lisse((t - 0.9) / 1.5)
	local pose: Pose = {}
	corps(pose, { y = base(p) - 0.05 * s, rz = 1.35 * k })
	pose.AileG = { rz = 1.2 * k }
	pose.AileD = { rz = -1.2 * k }
	pose.BoutAileG = { rz = 0.6 * k }
	pose.BoutAileD = { rz = -0.6 * k }
	return pose
end

-- Coup de serre : préparation (ailes levées, corps qui recule), frappe (piqué vers l'avant), retour.
local function m1(t: number, p: PoseParams): Pose
	local a = amplitude(p)
	local d = p.duree or DUREE_DEFAUT.m1
	local w = lisse(t / (0.4 * d))
	local s = lisse((t - 0.4 * d) / (0.25 * d))
	local r = lisse((t - 0.65 * d) / (0.35 * d))
	local armee = w * (1 - s)
	local frappe = s * (1 - r)
	local pose: Pose = {}
	corps(pose, {
		y = base(p) + 0.05 * a * armee - 0.06 * a * frappe,
		rx = 0.14 * a * armee - 0.24 * a * frappe,
		z = 0.02 * a * armee - 0.12 * a * frappe,
	})
	local f = armee - frappe
	ailes(pose, f, f, a)
	local serre = 0.3 * a * armee - 0.5 * a * frappe
	pose.SerreG = { rx = serre }
	pose.SerreD = { rx = serre }
	return pose
end

-- Préparation de charge : le corps s'abaisse, la tête descend, ailes à demi ouvertes.
local function chargePrepare(t: number, p: PoseParams): Pose
	local a = amplitude(p)
	local k = lisse(t / (p.duree or DUREE_DEFAUT.charge_prepare))
	local pose: Pose = {}
	corps(pose, { y = base(p) - 0.03 * a * k, rx = -0.1 * a * k })
	pose.Tete = { rx = -0.35 * a * k }
	ailes(pose, 0.5 * k, 0.5 * k, a)
	return pose
end

-- Freinage après charge : le corps se cabre, les ailes s'ouvrent pour freiner (0,6 s).
local function chargeFin(t: number, p: PoseParams): Pose
	local a = amplitude(p)
	local k = lisse(t / 0.6)
	local pose: Pose = {}
	corps(pose, { y = base(p) + 0.02 * a * k, rx = 0.12 * a * k })
	ailes(pose, k, k, a)
	pose.Tete = { rx = 0.1 * a * k }
	return pose
end

-- Préparation du cône : le corps se tord dans un sens, la tête le compense en partie.
local function conePrepare(t: number, p: PoseParams): Pose
	local a = amplitude(p)
	local k = lisse(t / (p.duree or DUREE_DEFAUT.cone_prepare))
	local pose: Pose = {}
	corps(pose, { y = base(p), ry = -0.45 * a * k })
	pose.Tete = { ry = 0.3 * a * k }
	ailes(pose, -0.3 * k, -0.3 * k, a)
	return pose
end

-- Frappe du cône : balayage du corps et des ailes, de la préparation vers le côté opposé.
local function coneFrappe(t: number, p: PoseParams): Pose
	local a = amplitude(p)
	local u = lisse(t / (p.duree or DUREE_DEFAUT.cone_frappe))
	local pose: Pose = {}
	corps(pose, { y = base(p), ry = a * (-0.45 * (1 - u) + 0.7 * u) })
	pose.Tete = { ry = a * (0.3 * (1 - u) - 0.4 * u) }
	local balayage = -0.3 * (1 - u) - 0.7 * u
	ailes(pose, balayage, balayage, a)
	return pose
end

local SAMPLERS: { [string]: (number, PoseParams) -> Pose } = {
	repos = repos,
	marche = function(t: number, p: PoseParams): Pose
		return vol(t, p, 1, 0)
	end,
	course = function(t: number, p: PoseParams): Pose
		return vol(t, p, 2, -0.22)
	end,
	reaction = reaction,
	etourdi = etourdi,
	mort = mort,
	m1 = m1,
	charge_prepare = chargePrepare,
	charge = function(t: number, p: PoseParams): Pose
		return vol(t / PERIODE_CHARGE, p, 2, -0.32)
	end,
	charge_fin = chargeFin,
	cone_prepare = conePrepare,
	cone_frappe = coneFrappe,
}

function Volant.sample(anim: AnimName, t: number, params: PoseParams): (Pose, Echelle?)
	return SAMPLERS[anim](t, params)
end

function Volant.foulee(anim: AnimName, hauteur: number): number
	return (FOULEE[anim] or 0) * hauteur
end

return Volant
