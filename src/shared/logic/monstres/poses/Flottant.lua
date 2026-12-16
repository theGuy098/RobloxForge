--!strict
-- Poses du morphotype Flottant (esprits, yeux flottants, feux follets) : ondulation lente, jamais de saut.
-- Sans API Roblox : testable avec Lune. Contrat : src/shared/data/monstres/types.lua (PoseModule).
-- Repère : avant = -Z, haut = +Y, gauche = -X. Positions en fraction de la hauteur, angles en radians.
-- « marche » et « course » reçoivent t en cycles (1 = une ondulation) ; les autres reçoivent t en secondes.
-- Articulations (squelettes.lua) : Corps, Tete, BrasG, BrasD. Pas de pattes.

export type Transform =
	{ x: number?, y: number?, z: number?, rx: number?, ry: number?, rz: number? }
export type Pose = { [string]: Transform }
export type PoseParams = { amplitude: number, posture: number, phase: number, duree: number? }

local Flottant = {}

local PI = math.pi
local TAU = 2 * math.pi

-- Valeurs de départ, à régler.
local AMPLITUDE_MAX = 1.2
local HAUTEUR_FLOTTE = 0.12 -- hauteur de repos au-dessus du sol, fraction de la hauteur
local POSTURE_HAUTEUR = 0.04 -- gain de hauteur par unité de posture
-- Demi-amplitude de l'ondulation : 0,08 × 3 studs (taille de référence) = 0,24 stud, soit 0,48 stud
-- crête à crête, dans la plage 0,3 à 0,6 stud sur 2 s.
local OND = 0.08
local PERIODE_OND = 2 -- secondes
local FOULEE_MARCHE = 0.6 -- studs par cycle = FOULEE_MARCHE × hauteur
local FOULEE_COURSE = 1.0
local DUREE_CHARGE_PREP = 0.5
local DUREE_CHARGE_FIN = 0.6
local DUREE_REACTION = 0.35
local DUREE_MORT = 1.0
local DUREE_M1_PREP = 0.3 -- préparation du M1 : durée en données si elle est donnée
local DUREE_M1_FRAPPE = 0.12
local DUREE_M1_RETOUR = 0.5 -- le bras revient lentement : 2,3 rad en 0,3 s donnerait un claquement
local DUREE_CONE_PREP = 0.4
local DUREE_CONE_FRAPPE = 0.45 -- balayage du bras : plus court, il claque (pente > 0,1 par 0,01 s)
local PERIODE_CHARGE = 0.5 -- secondes par battement pendant la charge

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

local function amplitude(params: PoseParams): number
	return clamp(params.amplitude, 0, AMPLITUDE_MAX)
end

local function posture(params: PoseParams): number
	return clamp(params.posture, -1, 1)
end

local function duree(params: PoseParams, defaut: number): number
	return math.max(params.duree or defaut, 1e-3)
end

-- Hauteur de repos : plus haute quand la posture est positive.
local function socle(post: number): number
	return HAUTEUR_FLOTTE + POSTURE_HAUTEUR * post
end

-- Les quatre articulations sont toujours renvoyées, même quand une animation n'en bouge qu'une.
local function pose(corps: Transform, tete: Transform, brasG: Transform, brasD: Transform): Pose
	return { Corps = corps, Tete = tete, BrasG = brasG, BrasD = brasD }
end

-- Repos : flottement lent (ondulation sur 2 s), légère rotation, bras qui flottent en opposition.
local function repos(t: number, params: PoseParams): Pose
	local amp = amplitude(params)
	local tt = t + params.phase * PERIODE_OND
	local onde = math.sin(TAU * tt / PERIODE_OND)
	local rotation = 0.1 * amp * math.sin(TAU * tt / 4)
	return pose(
		{ y = socle(posture(params)) + OND * amp * onde, ry = rotation },
		{ ry = -0.5 * rotation, rx = 0.03 * amp * math.sin(TAU * tt / 2 + 0.6) },
		{ rx = 0.12 * amp * math.sin(TAU * tt / 2 + PI), rz = -0.15 },
		{ rx = 0.12 * amp * math.sin(TAU * tt / 2 + PI + 0.4), rz = 0.15 }
	)
end

-- Glisse d'un cycle à l'autre : une ondulation par cycle, sans saut.
local function marche(t: number, params: PoseParams): Pose
	local amp = amplitude(params)
	local p = fraction(t + params.phase)
	local w = math.sin(TAU * p)
	local rotation = 0.06 * amp * w
	return pose(
		{ y = socle(posture(params)) + OND * amp * w, ry = rotation, rx = -0.04 * amp },
		{ ry = -0.5 * rotation },
		{ rx = 0.15 * amp * math.sin(TAU * p + PI), rz = -0.15 },
		{ rx = 0.15 * amp * w, rz = 0.15 }
	)
end

-- Ondulation plus ample, corps penché vers l'avant, bras rejetés en arrière.
local function course(t: number, params: PoseParams): Pose
	local amp = amplitude(params)
	local p = fraction(t + params.phase)
	local w = math.sin(TAU * p)
	return pose(
		{ y = socle(posture(params)) + 1.2 * OND * amp * w, ry = 0.1 * amp * w, rx = -0.12 * amp },
		{ ry = -0.05 * amp * w, rx = -0.05 * amp },
		{ rx = -0.3 * amp + 0.2 * amp * math.sin(TAU * p + PI), rz = -0.2 },
		{ rx = -0.3 * amp + 0.2 * amp * w, rz = 0.2 }
	)
end

-- Recul : le corps se redresse en arrière et les bras s'écartent, puis tout revient au repos.
local function reaction(t: number, params: PoseParams): Pose
	local amp = amplitude(params)
	local env = math.sin(PI * clamp(t / DUREE_REACTION, 0, 1))
	return pose({
		y = socle(posture(params)) + 0.03 * amp * env,
		rx = 0.15 * amp * env,
		z = 0.03 * amp * env,
	}, { rx = 0.1 * amp * env }, { rz = -0.15 - 0.3 * amp * env }, { rz = 0.15 + 0.3 * amp * env })
end

-- Oscillation molle : balancement latéral, bras sans force.
local function etourdi(t: number, params: PoseParams): Pose
	local amp = amplitude(params)
	local tt = t + params.phase * PERIODE_OND
	local wob = math.sin(TAU * 0.9 * tt)
	return pose(
		{
			y = socle(posture(params)) + 0.03 * amp * math.sin(TAU * 1.5 * tt),
			rz = 0.12 * amp * wob,
			ry = 0.08 * amp * math.sin(TAU * 0.45 * tt),
		},
		{ rz = -0.05 * amp * wob },
		{ rx = 0.25 * amp * math.sin(TAU * 0.9 * tt + 1), rz = -0.15 },
		{ rx = 0.25 * amp * math.sin(TAU * 0.9 * tt + 2.2), rz = 0.15 }
	)
end

-- Descend au sol et s'effondre vers l'avant, bras qui tombent.
local function mort(t: number, params: PoseParams): Pose
	local e = lisse(t / DUREE_MORT)
	local base = socle(posture(params))
	return pose(
		{ y = base * (1 - e), rx = -0.9 * e },
		{ rx = -0.4 * e },
		{ rx = 0.6 * e, rz = -0.15 - 0.5 * e },
		{ rx = 0.6 * e, rz = 0.15 + 0.5 * e }
	)
end

-- Lève le bras droit, le lance vers l'avant : l'orbe part de la main à l'impact.
local function m1(t: number, params: PoseParams): Pose
	local amp = amplitude(params)
	local base = socle(posture(params))
	local prep = duree(params, DUREE_M1_PREP)
	if t < prep then
		local e = lisse(t / prep)
		return pose(
			{ y = base, rx = 0.06 * amp * e },
			{},
			{ rz = -0.15 },
			{ rx = 1.3 * amp * e, rz = 0.15 + 0.2 * e }
		)
	elseif t < prep + DUREE_M1_FRAPPE then
		local e = lisse((t - prep) / DUREE_M1_FRAPPE)
		return pose(
			{ y = base, rx = lerp(0.06, -0.06, e) * amp },
			{},
			{ rz = -0.15 },
			{ rx = lerp(1.3, 1.9, e) * amp, rz = lerp(0.35, 0.15, e) }
		)
	else
		local e = lisse((t - prep - DUREE_M1_FRAPPE) / DUREE_M1_RETOUR)
		return pose(
			{ y = base, rx = lerp(-0.06, 0, e) * amp },
			{},
			{ rz = -0.15 },
			{ rx = lerp(1.9, 0, e) * amp, rz = 0.15 }
		)
	end
end

-- Se ramasse, penché vers l'avant, bras ramenés en arrière.
local function chargePrepare(t: number, params: PoseParams): Pose
	local amp = amplitude(params)
	local e = lisse(t / duree(params, DUREE_CHARGE_PREP))
	return pose(
		{ y = socle(posture(params)) - 0.04 * amp * e, rx = -0.15 * amp * e },
		{ rx = -0.1 * amp * e },
		{ rx = -0.6 * amp * e, rz = -0.15 },
		{ rx = -0.6 * amp * e, rz = 0.15 }
	)
end

-- Glisse vers l'avant, battement léger ; part de la pose de charge_prepare.
local function charge(t: number, params: PoseParams): Pose
	local amp = amplitude(params)
	local w = math.sin(TAU * t / PERIODE_CHARGE)
	local base = socle(posture(params))
	return pose(
		{ y = base - 0.04 * amp + 0.03 * amp * w, rx = -0.15 * amp },
		{ rx = -0.1 * amp },
		{ rx = -0.6 * amp + 0.1 * amp * w, rz = -0.15 },
		{ rx = -0.6 * amp + 0.1 * amp * w, rz = 0.15 }
	)
end

-- Freine : revient de la pose de charge au repos.
local function chargeFin(t: number, params: PoseParams): Pose
	local amp = amplitude(params)
	local r = 1 - lisse(t / duree(params, DUREE_CHARGE_FIN))
	local base = socle(posture(params))
	return pose(
		{ y = base - 0.04 * amp * r, rx = -0.15 * amp * r },
		{ rx = -0.1 * amp * r },
		{ rx = -0.6 * amp * r, rz = -0.15 },
		{ rx = -0.6 * amp * r, rz = 0.15 }
	)
end

-- Le bras droit recule et le corps se tord dans le sens opposé.
local function conePrepare(t: number, params: PoseParams): Pose
	local amp = amplitude(params)
	local e = lisse(t / duree(params, DUREE_CONE_PREP))
	return pose(
		{ y = socle(posture(params)), ry = 0.5 * amp * e, rx = 0.12 * amp * e },
		{ ry = -0.25 * amp * e },
		{ rz = -0.15 },
		{ rx = -1.0 * amp * e, rz = 0.15 + 0.3 * amp * e }
	)
end

-- Balayage du bras droit, de l'arrière vers l'avant, avec la torsion du corps.
local function coneFrappe(t: number, params: PoseParams): Pose
	local amp = amplitude(params)
	local e = lisse(t / duree(params, DUREE_CONE_FRAPPE))
	return pose(
		{ y = socle(posture(params)), ry = amp * (0.5 - 1.0 * e), rx = amp * (0.12 - 0.22 * e) },
		{ ry = -0.25 * amp },
		{ rz = -0.15 },
		{ rx = amp * (-1.0 + 1.9 * e), rz = 0.15 + amp * (0.3 - 0.9 * e) }
	)
end

local ANIMATIONS: { [string]: (number, PoseParams) -> Pose } = {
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

-- Flottant ne renvoie pas d'échelle : le corps garde sa taille, seule la pose bouge.
function Flottant.sample(anim: string, t: number, params: PoseParams): Pose
	local animation = ANIMATIONS[anim]
	if animation == nil then
		error("animation inconnue pour Flottant : " .. anim, 2)
	end
	return animation(t, params)
end

-- Longueur parcourue par cycle (studs). Seules la marche et la course se déplacent par cycles.
function Flottant.foulee(anim: string, hauteur: number): number
	if anim == "marche" then
		return FOULEE_MARCHE * hauteur
	elseif anim == "course" then
		return FOULEE_COURSE * hauteur
	end
	return 0
end

return Flottant
