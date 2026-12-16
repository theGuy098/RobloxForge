--!strict
-- Poses du morphotype Amorphe (slimes, gelées) : bonds avec écrasement et étirement.
-- Sans API Roblox : testable avec Lune. Contrat : src/shared/data/monstres/types.lua (PoseModule).
-- Repère : avant = -Z, haut = +Y. Positions en fraction de la hauteur, angles en radians.
-- « marche » et « course » reçoivent t en cycles (1 = un bond) ; les autres reçoivent t en secondes.
-- L'Amorphe n'a qu'une articulation, « Corps ». Echelle met le corps entier à l'échelle autour de
-- Racine (au sol) : l'écrasement et l'étirement ne décollent pas la base.

export type Transform =
	{ x: number?, y: number?, z: number?, rx: number?, ry: number?, rz: number? }
export type Pose = { [string]: Transform }
export type Echelle = { x: number, y: number, z: number }
export type PoseParams = { amplitude: number, posture: number, phase: number, duree: number? }

local Amorphe = {}

local PI = math.pi
local TAU = 2 * math.pi

-- Valeurs de départ, à régler.
local AMPLITUDE_MAX = 1.2
local HAUTEUR_MARCHE = 0.12 -- saut du bond, en fraction de la hauteur
local HAUTEUR_COURSE = 0.22
local HAUTEUR_CHARGE = 0.2
local PERIODE_CHARGE = 0.9 -- secondes par bond de charge ; plus court, l'écrasement claque
local PHASE_CHARGE = 0.2 -- le bond de charge part écrasé, comme la fin de charge_prepare
local FOULEE_MARCHE = 0.9 -- studs par bond = FOULEE_MARCHE × hauteur
local FOULEE_COURSE = 1.5
local DUREE_CHARGE_PREP = 0.5
local DUREE_CHARGE_FIN = 0.6
local DUREE_REACTION = 0.35
local DUREE_MORT = 0.9
local DUREE_M1_PREP = 0.25 -- préparation du M1 : durée en données si elle est donnée
local DUREE_M1_FRAPPE = 0.12
local DUREE_M1_RETOUR = 0.3
local DUREE_CONE_PREP = 0.4
local DUREE_CONE_FRAPPE = 0.35

-- Un bond, en p de 0 à 1 (un cycle). s : -1 = écrasé (avant le saut, à la réception), +1 = étiré
-- (en l'air). Le saut suit la même horloge. Chaque courbe revient à sa valeur de départ en p = 1.
-- Les transitions durent au moins 0,08 cycle : la pente reste assez douce pour qu'aucune image ne saute.
local ETAT_BOND: { { number } } = {
	{ 0, 0 },
	{ 0.2, -1 }, -- avant le bond : hauteur ×0,7, largeur ×1,2
	{ 0.34, 1 }, -- décollage
	{ 0.66, 1 }, -- en l'air : hauteur ×1,2
	{ 0.82, -1 }, -- réception écrasée
	{ 0.9, -0.4 }, -- petit rebond
	{ 1, 0 },
}
local SAUT_BOND: { { number } } = {
	{ 0, 0 },
	{ 0.34, 0 },
	{ 0.58, 1 }, -- point le plus haut, au milieu du temps en l'air
	{ 0.82, 0 },
	{ 0.9, 0.25 },
	{ 1, 0 },
}

local function clamp(v: number, lo: number, hi: number): number
	return math.max(lo, math.min(hi, v))
end

local function fraction(x: number): number
	return x - math.floor(x)
end

local function lerp(a: number, b: number, e: number): number
	return a + (b - a) * e
end

-- Fondu en cosinus de 0 à 1 : continu, pente nulle aux extrémités.
local function lisse(u: number): number
	local v = clamp(u, 0, 1)
	return 0.5 - 0.5 * math.cos(PI * v)
end

-- Interpolation le long de clés (p, valeur), fondu en cosinus entre deux clés consécutives.
local function courbe(points: { { number } }, p: number): number
	for i = 1, #points - 1 do
		local a, b = points[i], points[i + 1]
		if p <= b[1] then
			local e = lisse((p - a[1]) / (b[1] - a[1]))
			return lerp(a[2], b[2], e)
		end
	end
	return points[#points][2]
end

local function amplitude(params: PoseParams): number
	return clamp(params.amplitude, 0, AMPLITUDE_MAX)
end

local function posture(params: PoseParams): number
	return clamp(params.posture, -1, 1)
end

local function duree(params: PoseParams, defaut: number): number
	return math.max(params.duree or defaut, 1e-3)
end

-- Échelle du corps pour un état de bond s, avec l'amplitude et la posture (posture > 0 : plus haut).
local function etireur(s: number, amp: number, post: number): Echelle
	local hauteur, largeur
	if s >= 0 then
		hauteur = 1 + 0.2 * s * amp
		largeur = 1 - 0.1 * s * amp
	else
		hauteur = 1 + 0.3 * s * amp
		largeur = 1 - 0.2 * s * amp
	end
	local posteHauteur = 1 + 0.05 * post
	local posteLargeur = 1 - 0.025 * post
	return {
		x = largeur * posteLargeur,
		y = hauteur * posteHauteur,
		z = largeur * posteLargeur,
	}
end

local function bond(p: number, hauteur: number, amp: number, post: number): (Pose, Echelle)
	local saut = courbe(SAUT_BOND, p) * hauteur * amp
	return { Corps = { y = saut } }, etireur(courbe(ETAT_BOND, p), amp, post)
end

local function repos(t: number, params: PoseParams): (Pose, Echelle)
	local amp = amplitude(params)
	local tt = t + params.phase * 3
	local souffle = math.sin(TAU * tt / 3)
	local tremblement = 0.6 * math.sin(TAU * 2.3 * tt) + 0.4 * math.sin(TAU * 3.7 * tt + 1.3)
	local echelle = etireur(0, amp, posture(params))
	echelle.y *= 1 + 0.02 * amp * souffle
	echelle.x *= 1 - 0.01 * amp * souffle
	echelle.z *= 1 - 0.01 * amp * souffle
	return { Corps = { x = 0.004 * amp * math.sin(TAU * 1.7 * tt), rz = 0.015 * amp * tremblement } },
		echelle
end

local function marche(t: number, params: PoseParams): (Pose, Echelle)
	return bond(fraction(t + params.phase), HAUTEUR_MARCHE, amplitude(params), posture(params))
end

local function course(t: number, params: PoseParams): (Pose, Echelle)
	return bond(fraction(t + params.phase), HAUTEUR_COURSE, amplitude(params), posture(params))
end

local function reaction(t: number, params: PoseParams): (Pose, Echelle)
	local amp = amplitude(params)
	local env = math.sin(PI * clamp(t / DUREE_REACTION, 0, 1))
	local echelle = etireur(0, amp, posture(params))
	echelle.y *= 1 - 0.1 * amp * env
	echelle.x *= 1 + 0.08 * amp * env
	echelle.z *= 1 + 0.08 * amp * env
	return { Corps = { rx = 0.12 * amp * env, z = 0.03 * amp * env } }, echelle
end

local function etourdi(t: number, params: PoseParams): (Pose, Echelle)
	local amp = amplitude(params)
	local tt = t + params.phase * 2
	local wob = math.sin(TAU * 1.2 * tt)
	local echelle = etireur(0, amp, posture(params))
	echelle.y *= 1 + 0.06 * amp * wob
	echelle.x *= 1 - 0.06 * amp * wob
	echelle.z *= 1 - 0.06 * amp * wob
	return { Corps = { rz = 0.15 * amp * math.sin(TAU * 0.6 * tt) } }, echelle
end

-- S'affaisse en flaque : hauteur ×0,25, largeur ×1,8, puis reste à plat.
local function mort(t: number, params: PoseParams): (Pose, Echelle)
	local e = lisse(t / DUREE_MORT)
	local echelle = etireur(0, amplitude(params), posture(params))
	echelle.y *= 1 - 0.75 * e
	echelle.x *= 1 + 0.8 * e
	echelle.z *= 1 + 0.8 * e
	return { Corps = {} }, echelle
end

-- Se gonfle pendant la préparation, puis s'écrase brusquement vers l'avant (-Z), puis revient.
local function m1(t: number, params: PoseParams): (Pose, Echelle)
	local amp = amplitude(params)
	local post = posture(params)
	local prep = duree(params, DUREE_M1_PREP)
	if t < prep then
		local g = lisse(t / prep)
		local echelle = etireur(0, amp, post)
		echelle.y *= 1 + 0.08 * amp * g
		echelle.x *= 1 + 0.12 * amp * g
		echelle.z *= 1 + 0.12 * amp * g
		return { Corps = {} }, echelle
	elseif t < prep + DUREE_M1_FRAPPE then
		local e = lisse((t - prep) / DUREE_M1_FRAPPE)
		local echelle = etireur(0, amp, post)
		echelle.y *= lerp(1 + 0.08 * amp, 1 - 0.4 * amp, e)
		echelle.x *= lerp(1 + 0.12 * amp, 1 + 0.25 * amp, e)
		echelle.z *= lerp(1 + 0.12 * amp, 1 + 0.25 * amp, e)
		return { Corps = { z = -0.12 * amp * e } }, echelle
	else
		local e = lisse((t - prep - DUREE_M1_FRAPPE) / DUREE_M1_RETOUR)
		local echelle = etireur(0, amp, post)
		echelle.y *= lerp(1 - 0.4 * amp, 1, e)
		echelle.x *= lerp(1 + 0.25 * amp, 1, e)
		echelle.z *= lerp(1 + 0.25 * amp, 1, e)
		return { Corps = { z = -0.12 * amp * (1 - e) } }, echelle
	end
end

-- Se aplatit (hauteur ×0,7, largeur ×1,2) et se penche vers l'avant, en tenant la pose.
local function chargePrepare(t: number, params: PoseParams): (Pose, Echelle)
	local amp = amplitude(params)
	local e = lisse(t / duree(params, DUREE_CHARGE_PREP))
	return { Corps = { rx = -0.12 * amp * e } }, etireur(-e, amp, posture(params))
end

-- Bonds rapides : le départ reprend la pose écrasée de charge_prepare.
local function charge(t: number, params: PoseParams): (Pose, Echelle)
	local amp = amplitude(params)
	local p = fraction(t / PERIODE_CHARGE + PHASE_CHARGE)
	local pose, echelle = bond(p, HAUTEUR_CHARGE, amp, posture(params))
	pose.Corps.rx = -0.12 * amp
	return pose, echelle
end

-- Freine en dérapant : repart de la pose de charge et revient au repos.
local function chargeFin(t: number, params: PoseParams): (Pose, Echelle)
	local amp = amplitude(params)
	local e = lisse(t / duree(params, DUREE_CHARGE_FIN))
	return { Corps = { rx = -0.12 * amp * (1 - e) } }, etireur(-(1 - e), amp, posture(params))
end

-- Se gonfle et se tord vers l'arrière, avant le balayage.
local function conePrepare(t: number, params: PoseParams): (Pose, Echelle)
	local amp = amplitude(params)
	local e = lisse(t / duree(params, DUREE_CONE_PREP))
	return { Corps = { ry = 0.5 * amp * e, rx = 0.12 * amp * e } },
		etireur(-0.5 * e, amp, posture(params))
end

-- Balayage : le corps tourne du côté opposé à la préparation (+0,5 vers -0,5 rad).
local function coneFrappe(t: number, params: PoseParams): (Pose, Echelle)
	local amp = amplitude(params)
	local e = lisse(t / duree(params, DUREE_CONE_FRAPPE))
	return { Corps = { ry = amp * (0.5 - 1.0 * e), rx = amp * (0.12 - 0.22 * e) } },
		etireur(-0.5 + 0.5 * e, amp, posture(params))
end

local ANIMATIONS: { [string]: (number, PoseParams) -> (Pose, Echelle) } = {
	repos = repos,
	marche = marche,
	course = course,
	reaction = reaction,
	etourdi = etourdi,
	mort = mort,
	m1 = m1,
	charge_prepare = chargePrepare,
	charge = charge,
	charge_fin = chargeFin,
	cone_prepare = conePrepare,
	cone_frappe = coneFrappe,
}

function Amorphe.sample(anim: string, t: number, params: PoseParams): (Pose, Echelle?)
	local animation = ANIMATIONS[anim]
	if animation == nil then
		error("animation inconnue pour Amorphe : " .. anim, 2)
	end
	return animation(t, params)
end

-- Longueur parcourue par cycle (studs). Seules la marche et la course se déplacent par cycles.
function Amorphe.foulee(anim: string, hauteur: number): number
	if anim == "marche" then
		return FOULEE_MARCHE * hauteur
	elseif anim == "course" then
		return FOULEE_COURSE * hauteur
	end
	return 0
end

return Amorphe
