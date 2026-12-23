--!strict
-- Poses du morphotype Flottant (esprits, yeux flottants, feux follets) : ondulation lente, sans pattes.
-- Sans API Roblox : testable avec Lune. Contrat : src/shared/data/monstres/types.lua (PoseModule).
-- Repère : avant = -Z, haut = +Y, gauche = -X. Positions en fraction de la hauteur, angles en radians.
-- « marche » et « course » reçoivent t en cycles (1 = une ondulation) ; les autres reçoivent t en secondes.
-- Articulations (squelettes.lua) : Corps, Tete, BrasG, BrasD. Pas de pattes.
-- Champs optionnels de PoseParams : `style` (M1), `allure` (marche, course), `variante` (cône, charge).
-- Absent ou inconnu : le comportement de base, inchangé. Les bonds (allure bondissant, variante bond)
-- sont des impulsions flottantes : le corps se soulève, sans contact prolongé avec le sol.

export type Transform =
	{ x: number?, y: number?, z: number?, rx: number?, ry: number?, rz: number? }
export type Pose = { [string]: Transform }
export type PoseParams = {
	amplitude: number,
	posture: number,
	phase: number,
	duree: number?,
	style: string?,
	allure: string?,
	variante: string?,
}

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
-- Variantes. Pentes limitées : aucun saut de plus de 0,1 entre deux images espacées de 0,01 s.
local PERIODE_BOND = 0.6 -- secondes par bond (phase aérienne au milieu)
local PERIODE_ROULADE = 0.8 -- secondes par tour
local DUREE_PLONGEON = 0.5 -- secondes entre la montée et le piqué
local DUREE_TOURBILLON = 1.2 -- secondes pour un tour complet
local FREQ_CRI = 12 -- Hz, vibration du cri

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

-- Allures (marche et course) : seules les allures connues remplacent marche() et course().
local ALLURES: { [string]: boolean } = {
	trot = true,
	lourd = true,
	rampant = true,
	bondissant = true,
	glissant = true,
	furtif = true,
	boiteux = true,
	tremblant = true,
}

-- Déplacement selon l'allure. `course` : la course amplifie les angles de 30 %, pas la hauteur.
local function allure(nom: string, t: number, params: PoseParams, estCourse: boolean): Pose
	local a = amplitude(params)
	local g = if estCourse then 1.3 else 1
	local base = socle(posture(params))
	if nom == "trot" then
		-- Diagonale légère : deux appuis par cycle, bras gauche et droit en opposition.
		local p = fraction(2 * t + params.phase)
		local w = math.sin(TAU * p)
		return pose(
			{ y = base + 0.5 * OND * a * w, rx = -0.04 * a * g, rz = 0.04 * a * g * w },
			{ rz = -0.04 * a * g * w },
			{ rx = 0.15 * a * g * w, rz = -0.15 },
			{ rx = -0.15 * a * g * w, rz = 0.15 }
		)
	elseif nom == "lourd" then
		-- Pas écrasés : deux affaissements par cycle, aux appuis ; le corps se balance lentement.
		local p = fraction(t + params.phase)
		local w = math.sin(TAU * p)
		local appui = (1 + math.cos(2 * TAU * p)) / 2
		return pose(
			{ y = base - 0.04 * a * appui, rz = 0.1 * a * g * w, rx = -0.03 * a * g },
			{ rz = -0.05 * a * g * w },
			{ rx = 0.2 * a * g * w, rz = -0.15 },
			{ rx = -0.2 * a * g * w, rz = 0.15 }
		)
	elseif nom == "rampant" then
		-- Corps bas qui ondule de côté, bras écartés.
		local p = fraction(t + params.phase)
		local w = math.sin(TAU * p)
		return pose(
			{ y = base * 0.6 + 0.25 * OND * a * w, ry = 0.25 * a * g * w, rx = -0.12 },
			{ ry = -0.15 * a * g * w, rx = -0.1 },
			{ rx = 0.25 * a * g * math.sin(TAU * p + PI), rz = -0.3 },
			{ rx = 0.25 * a * g * w, rz = 0.3 }
		)
	elseif nom == "bondissant" then
		-- Impulsions verticales : le corps quitte le sol au milieu du cycle, puis y revient.
		local p = fraction(t + params.phase)
		local s = math.sin(PI * p)
		local h = s * s
		return pose(
			{ y = base + 0.25 * a * h, rx = -0.1 * a * g * h },
			{ rx = 0.08 * a * g * h },
			{ rx = 0.5 * a * g * h - 0.05, rz = -0.25 },
			{ rx = 0.5 * a * g * h - 0.05, rz = 0.25 }
		)
	elseif nom == "glissant" then
		-- Presque sans pas : ondulation douce et inclinaison constante.
		local p = fraction(t + params.phase)
		local w = math.sin(TAU * p)
		return pose(
			{ y = base + 0.2 * OND * a * w, x = 0.01 * a * w, ry = 0.08 * a * g * w, rz = 0.12 * a },
			{ ry = -0.04 * a * g * w },
			{ rx = 0.04 * a * w, rz = -0.15 },
			{ rx = -0.04 * a * w, rz = 0.15 }
		)
	elseif nom == "furtif" then
		-- Corps bas, pas lents et précis, tête qui reste stable.
		local p = fraction(t + params.phase)
		local w = math.sin(TAU * p)
		return pose(
			{ y = base * 0.7 + 0.3 * OND * a * w, rx = -0.1, ry = 0.05 * a * g * w },
			{ ry = -0.06 * a * g * w, rx = 0.02 },
			{ rx = 0.08 * a * g * w, rz = -0.1 },
			{ rx = -0.08 * a * g * w, rz = 0.1 }
		)
	elseif nom == "boiteux" then
		-- Un côté plus court : bras gauche réduit de moitié, corps penché de son côté.
		local p = fraction(t + params.phase)
		local w = math.sin(TAU * p)
		return pose(
			{
				y = base + 0.7 * OND * a * w,
				rz = -0.06 * a * g + 0.04 * a * g * w,
				rx = -0.03 * a * g,
			},
			{ rz = 0.03 * a * g * w },
			{ rx = 0.08 * a * g * math.sin(TAU * p + PI), rz = -0.15 },
			{ rx = 0.15 * a * g * w, rz = 0.15 }
		)
	end
	-- tremblant : micro-vibrations, quatre par cycle.
	local p = fraction(4 * t + params.phase)
	local w = math.sin(TAU * p)
	return pose(
		{
			y = base + 0.5 * OND * a * w,
			x = 0.01 * a * g * w,
			rz = 0.02 * a * g * math.sin(2 * TAU * p),
		},
		{ rx = 0.05 * a * g * w, rz = 0.04 * a * g * math.sin(2 * TAU * p) },
		{ rx = 0.06 * a * g * w, rz = -0.15 },
		{ rx = -0.06 * a * g * w, rz = 0.15 }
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

-- Images-clés : pose à un instant donné, entre deux images consécutives, fondu en cosinus.
type Cle = { t: number, p: Pose }

local CHAMPS = { "x", "y", "z", "rx", "ry", "rz" }
local ARTICULATIONS = { "Corps", "Tete", "BrasG", "BrasD" }

local function k(
	t: number,
	corps: Transform,
	tete: Transform?,
	brasG: Transform?,
	brasD: Transform?
): Cle
	return { t = t, p = pose(corps, tete or {}, brasG or {}, brasD or {}) }
end

local function melange(a: Pose, b: Pose, e: number): Pose
	local out: Pose = {}
	for _, joint in ARTICULATIONS do
		local ta: any = a[joint] or {}
		local tb: any = b[joint] or {}
		local tr: any = {}
		for _, champ in CHAMPS do
			tr[champ] = lerp(ta[champ] or 0, tb[champ] or 0, e)
		end
		out[joint] = tr
	end
	return out
end

-- Pose à l'instant t, entre les images-clés triées par temps ; avant la première et après la dernière, elles tiennent.
local function entreCles(cles: { Cle }, t: number): Pose
	local n = #cles
	if t <= cles[1].t then
		return cles[1].p
	end
	for i = 1, n - 1 do
		local a, b = cles[i], cles[i + 1]
		if t <= b.t then
			return melange(a.p, b.p, lisse((t - a.t) / math.max(b.t - a.t, 1e-6)))
		end
	end
	return cles[n].p
end

-- Gestes du M1 : mêmes instants que m1() (préparation P, coup à P + 0,12, fin à P + 0,62 ; Poses.decoupeM1 s'y fie).
-- Les angles d'un geste rapide restent sous 0,5 × amplitude sur 0,12 s, sinon la pente dépasse la limite.
local function m1Griffes(A: number, base: number, P: number): { Cle }
	return {
		k(0, { y = base }, nil, { rz = -0.15 }, { rz = 0.15 }),
		k(P * 0.5, { y = base, ry = 0.2 * A }, nil, { rx = 0.6 * A, rz = -0.15 }, { rz = 0.15 }),
		k(
			P,
			{ y = base, ry = -0.2 * A },
			nil,
			{ rx = 0.1 * A, rz = -0.15 },
			{ rx = 0.6 * A, rz = 0.15 }
		),
		k(
			P + 0.12,
			{ y = base - 0.03 * A, rx = -0.12 * A },
			nil,
			{ rz = -0.1 },
			{ rx = 0.1 * A, rz = 0.15 }
		),
		k(P + 0.27, { y = base, ry = 0.1 * A }, nil, { rz = -0.15 }, { rx = 0.3 * A, rz = 0.15 }),
		k(P + 0.62, { y = base }, nil, { rz = -0.15 }, { rz = 0.15 }),
	}
end

local function m1Morsure(A: number, base: number, P: number): { Cle }
	return {
		k(0, { y = base }, nil, { rz = -0.15 }, { rz = 0.15 }),
		k(
			P * 0.5,
			{ y = base, rx = 0.04 * A },
			{ rx = 0.2 * A, z = 0.02 * A },
			{ rz = -0.15 },
			{ rz = 0.15 }
		),
		k(
			P,
			{ y = base, rx = 0.04 * A },
			{ rx = 0.2 * A, z = 0.04 * A },
			{ rz = -0.15 },
			{ rz = 0.15 }
		),
		k(
			P + 0.12,
			{ y = base - 0.02 * A },
			{ rx = -0.3 * A, z = -0.08 * A },
			{ rz = -0.15 },
			{ rz = 0.15 }
		),
		k(P + 0.27, { y = base }, { rx = -0.1 * A, z = -0.04 * A }, { rz = -0.15 }, { rz = 0.15 }),
		k(P + 0.62, { y = base }, nil, { rz = -0.15 }, { rz = 0.15 }),
	}
end

local function m1Ecrasement(A: number, base: number, P: number): { Cle }
	return {
		k(0, { y = base }, nil, { rz = -0.15 }, { rz = 0.15 }),
		k(
			P * 0.5,
			{ y = base + 0.03 * A },
			nil,
			{ rx = 0.6 * A, rz = -0.3 },
			{ rx = 0.6 * A, rz = 0.3 }
		),
		k(P, { y = base + 0.06 * A }, nil, { rx = 1.0 * A, rz = -0.3 }, { rx = 1.0 * A, rz = 0.3 }),
		k(
			P + 0.12,
			{ y = base - 0.1 * A, rx = -0.15 * A },
			nil,
			{ rx = 0.5 * A, rz = -0.2 },
			{ rx = 0.5 * A, rz = 0.2 }
		),
		k(P + 0.27, { y = base }, nil, { rx = 0.2 * A, rz = -0.15 }, { rx = 0.2 * A, rz = 0.15 }),
		k(P + 0.62, { y = base }, nil, { rz = -0.15 }, { rz = 0.15 }),
	}
end

local function m1CoupPoing(A: number, base: number, P: number): { Cle }
	return {
		k(0, { y = base }, nil, { rz = -0.15 }, { rz = 0.15 }),
		k(
			P * 0.5,
			{ y = base, ry = -0.1 * A },
			nil,
			{ rx = 0.4 * A, rz = -0.15 },
			{ rx = -0.1 * A, rz = 0.15 }
		),
		k(
			P,
			{ y = base, ry = -0.35 * A, z = 0.01 * A },
			nil,
			{ rx = 0.4 * A, rz = -0.15 },
			{ rx = -0.3 * A, rz = 0.15 }
		),
		k(
			P + 0.12,
			{ y = base - 0.01 * A, ry = 0.1 * A, z = -0.03 * A, rx = -0.06 * A },
			nil,
			{ rx = 0.3 * A, rz = -0.15 },
			{ rx = 0.2 * A, rz = 0.15 }
		),
		k(P + 0.27, { y = base }, nil, { rz = -0.15 }, { rx = 0.05 * A, rz = 0.15 }),
		k(P + 0.62, { y = base }, nil, { rz = -0.15 }, { rz = 0.15 }),
	}
end

local function m1CoupQueue(A: number, base: number, P: number): { Cle }
	return {
		k(0, { y = base }, nil, { rz = -0.15 }, { rz = 0.15 }),
		k(
			P * 0.5,
			{ y = base, ry = -0.15 * A, rz = 0.08 * A },
			{ ry = 0.15 * A },
			{ rz = -0.15 },
			{ rz = 0.15 }
		),
		k(
			P,
			{ y = base, ry = -0.2 * A, rz = 0.1 * A },
			{ ry = 0.25 * A },
			{ rz = -0.15 },
			{ rz = 0.15 }
		),
		k(
			P + 0.12,
			{ y = base, ry = 0.3 * A, rz = -0.1 * A },
			{ ry = -0.2 * A },
			{ rz = -0.15 },
			{ rz = 0.15 }
		),
		k(P + 0.37, { y = base, ry = 0.05 * A }, { ry = -0.05 * A }, { rz = -0.15 }, { rz = 0.15 }),
		k(P + 0.62, { y = base }, nil, { rz = -0.15 }, { rz = 0.15 }),
	}
end

local function m1Corne(A: number, base: number, P: number): { Cle }
	return {
		k(0, { y = base }, nil, { rz = -0.15 }, { rz = 0.15 }),
		k(
			P * 0.5,
			{ y = base - 0.01 * A, rx = -0.05 * A },
			{ rx = -0.2 * A },
			{ rz = -0.15 },
			{ rz = 0.15 }
		),
		k(
			P,
			{ y = base - 0.02 * A, rx = -0.05 * A },
			{ rx = -0.5 * A },
			{ rz = -0.15 },
			{ rz = 0.15 }
		),
		k(
			P + 0.12,
			{ y = base + 0.04 * A, rx = 0.02 * A },
			{ rx = 0 },
			{ rz = -0.15 },
			{ rz = 0.15 }
		),
		k(P + 0.27, { y = base + 0.02 * A }, { rx = 0.3 * A }, { rz = -0.15 }, { rz = 0.15 }),
		k(P + 0.62, { y = base }, nil, { rz = -0.15 }, { rz = 0.15 }),
	}
end

local function m1Piqure(A: number, base: number, P: number): { Cle }
	return {
		k(0, { y = base }, nil, { rz = -0.15 }, { rz = 0.15 }),
		k(
			P * 0.5,
			{ y = base, rx = 0.05 * A },
			{ rx = 0.2 * A, z = 0.02 * A },
			{ rz = -0.15 },
			{ rx = -0.3 * A, rz = 0.15 }
		),
		k(
			P,
			{ y = base, rx = 0.05 * A },
			{ rx = 0.3 * A, z = 0.05 * A },
			{ rz = -0.15 },
			{ rx = -0.5 * A, rz = 0.15 }
		),
		k(
			P + 0.12,
			{ y = base - 0.02 * A, rx = -0.1 * A, z = -0.02 * A },
			{ rx = -0.15 * A, z = -0.08 * A },
			{ rz = -0.15 },
			{ rx = -0.2 * A, rz = 0.15 }
		),
		k(P + 0.27, { y = base }, { rx = 0.05 * A }, { rz = -0.15 }, { rz = 0.15 }),
		k(P + 0.62, { y = base }, nil, { rz = -0.15 }, { rz = 0.15 }),
	}
end

local function m1Bec(A: number, base: number, P: number): { Cle }
	return {
		k(0, { y = base }, nil, { rz = -0.15 }, { rz = 0.15 }),
		k(P * 0.5, { y = base, rx = -0.1 * A }, { rx = -0.4 * A }, { rz = -0.15 }, { rz = 0.15 }),
		k(P, { y = base }, { rx = 0.05 * A }, { rz = -0.15 }, { rz = 0.15 }),
		k(
			P + 0.12,
			{ y = base - 0.02 * A, rx = -0.05 * A },
			{ rx = -0.4 * A },
			{ rz = -0.15 },
			{ rz = 0.15 }
		),
		k(P + 0.27, { y = base }, { rx = 0.05 * A }, { rz = -0.15 }, { rz = 0.15 }),
		k(P + 0.62, { y = base }, nil, { rz = -0.15 }, { rz = 0.15 }),
	}
end

local function m1Lame(A: number, base: number, P: number): { Cle }
	return {
		k(0, { y = base }, nil, { rz = -0.15 }, { rz = 0.15 }),
		k(
			P * 0.5,
			{ y = base, rx = 0.05 * A },
			nil,
			{ rz = -0.15 },
			{ rx = 0.5 * A, rz = 0.3 * A }
		),
		k(P, { y = base, rx = 0.05 * A }, nil, { rz = -0.15 }, { rx = 1.0 * A, rz = 0.5 * A }),
		k(
			P + 0.12,
			{ y = base - 0.03 * A, z = -0.03 * A, rx = -0.2 * A },
			nil,
			{ rz = -0.15 },
			{ rx = 0.5 * A, rz = 0 }
		),
		k(P + 0.27, { y = base, rx = -0.05 * A }, nil, { rz = -0.15 }, { rx = 0.2 * A, rz = 0.1 }),
		k(P + 0.62, { y = base }, nil, { rz = -0.15 }, { rz = 0.15 }),
	}
end

local function m1Pince(A: number, base: number, P: number): { Cle }
	return {
		k(0, { y = base }, nil, { rz = -0.15 }, { rz = 0.15 }),
		k(
			P * 0.5,
			{ y = base },
			nil,
			{ rx = 0.1 * A, rz = -0.3 * A },
			{ rx = 0.1 * A, rz = 0.3 * A }
		),
		k(P, { y = base }, nil, { rx = 0.2 * A, rz = -0.6 * A }, { rx = 0.2 * A, rz = 0.6 * A }),
		k(P + 0.12, { y = base }, nil, { rx = 0.2 * A, rz = -0.15 }, { rx = 0.2 * A, rz = 0.15 }),
		k(P + 0.27, { y = base }, nil, { rz = -0.2 }, { rz = 0.2 }),
		k(P + 0.62, { y = base }, nil, { rz = -0.15 }, { rz = 0.15 }),
	}
end

local function m1Tentacule(A: number, base: number, P: number): { Cle }
	return {
		k(0, { y = base }, nil, { rz = -0.15 }, { rz = 0.15 }),
		k(
			P * 0.5,
			{ y = base, rz = 0.12 * A, ry = 0.15 * A },
			{ ry = -0.2 * A },
			{ rx = 0.3 * A, rz = -0.3 },
			{ rx = -0.3 * A, rz = 0.3 }
		),
		k(
			P,
			{ y = base, rz = -0.12 * A, ry = -0.15 * A },
			{ ry = 0.2 * A },
			{ rx = -0.2 * A, rz = -0.15 },
			{ rx = 0.3 * A, rz = 0.15 }
		),
		k(
			P + 0.12,
			{ y = base, rz = 0.1 * A, ry = 0.15 * A },
			{ ry = -0.25 * A },
			{ rx = 0.1 * A, rz = -0.3 },
			{ rx = 0.6 * A, rz = 0.15 }
		),
		k(
			P + 0.37,
			{ y = base, rz = -0.1 * A, ry = -0.1 * A },
			{ ry = 0.15 * A },
			{ rz = -0.15 },
			{ rx = 0.2 * A, rz = 0.15 }
		),
		k(P + 0.62, { y = base }, nil, { rz = -0.15 }, { rz = 0.15 }),
	}
end

local function m1Crachat(A: number, base: number, P: number): { Cle }
	return {
		k(0, { y = base }, nil, { rz = -0.15 }, { rz = 0.15 }),
		k(
			P * 0.5,
			{ y = base + 0.03 * A, rx = -0.03 * A },
			{ rx = 0.15 * A },
			{ rz = -0.3 * A },
			{ rz = 0.3 * A }
		),
		k(
			P,
			{ y = base + 0.06 * A, rx = -0.05 * A },
			{ rx = 0.35 * A, z = 0.02 * A },
			{ rz = -0.45 * A },
			{ rz = 0.45 * A }
		),
		k(
			P + 0.12,
			{ y = base + 0.03 * A },
			{ rx = -0.1 * A, z = -0.1 * A },
			{ rz = -0.3 * A },
			{ rz = 0.3 * A }
		),
		k(P + 0.27, { y = base }, { rx = -0.05 * A, z = -0.06 * A }, { rz = -0.15 }, { rz = 0.15 }),
		k(P + 0.62, { y = base }, nil, { rz = -0.15 }, { rz = 0.15 }),
	}
end

local M1_STYLES: { [string]: (number, number, number) -> { Cle } } = {
	griffes = m1Griffes,
	morsure = m1Morsure,
	ecrasement = m1Ecrasement,
	coup_poing = m1CoupPoing,
	coup_queue = m1CoupQueue,
	corne = m1Corne,
	piqure = m1Piqure,
	bec = m1Bec,
	lame = m1Lame,
	pince = m1Pince,
	tentacule = m1Tentacule,
	crachat = m1Crachat,
}

-- M1 selon le style de l'espèce ; sans style connu, le M1 de base.
-- Élan du corps entier, ajouté au corps de tout M1 : l'esprit se ramasse en arrière pendant l'annonce (il recule,
-- se cabre, monte un peu), puis se jette vers l'avant au coup, enfin revient au repos. Les flotteurs bougent peu
-- par nature : l'élan est dimensionné sur une amplitude d'au moins ELAN_AMPLITUDE_MIN pour que l'annonce se lise.
-- Instants alignés sur les gestes (préparation P, coup à P + 0,12, fin à P + 0,62).
local ELAN_AMPLITUDE_MIN = 0.6
local ELAN_RECUL_RX, ELAN_RECUL_Z, ELAN_RECUL_Y = 0.2, 0.05, 0.03
local ELAN_COUP_RX, ELAN_COUP_Z, ELAN_COUP_Y = -0.3, -0.14, -0.02

local function elan(t: number, A: number, P: number): Transform
	local E = clamp(A, ELAN_AMPLITUDE_MIN, AMPLITUDE_MAX)
	-- Le recul est atteint un peu avant l'impact : le corps part plus tôt que le bras, la pente reste douce.
	local creux = math.max(P - 0.08, P * 0.6)
	local rx, z, y
	if t <= 0 then
		return {}
	elseif t < creux then
		local e = lisse(t / creux)
		rx, z, y = ELAN_RECUL_RX * e, ELAN_RECUL_Z * e, ELAN_RECUL_Y * e
	elseif t < P + DUREE_M1_FRAPPE then
		local e = lisse((t - creux) / (P + DUREE_M1_FRAPPE - creux))
		rx, z, y =
			lerp(ELAN_RECUL_RX, ELAN_COUP_RX, e),
			lerp(ELAN_RECUL_Z, ELAN_COUP_Z, e),
			lerp(ELAN_RECUL_Y, ELAN_COUP_Y, e)
	else
		local e = 1 - lisse((t - P - DUREE_M1_FRAPPE) / DUREE_M1_RETOUR)
		rx, z, y = ELAN_COUP_RX * e, ELAN_COUP_Z * e, ELAN_COUP_Y * e
	end
	return { rx = rx * E, z = z * E, y = y * E }
end

local function avecElan(base: Pose, t: number, params: PoseParams): Pose
	local corps: any = base.Corps or {}
	local d = elan(t, amplitude(params), duree(params, DUREE_M1_PREP))
	local somme: Transform = {}
	for _, champ in CHAMPS do
		(somme :: any)[champ] = (corps[champ] or 0) + ((d :: any)[champ] or 0)
	end
	local out: Pose = table.clone(base)
	out.Corps = somme
	return out
end

local function m1Style(t: number, params: PoseParams): Pose
	local construit = if params.style then M1_STYLES[params.style] else nil
	local base = if construit == nil
		then m1(t, params)
		else entreCles(
			construit(amplitude(params), socle(posture(params)), duree(params, DUREE_M1_PREP)),
			t
		)
	return avecElan(base, t, params)
end

-- Chargement d'attaque : préparation ; charge ; fin de charge.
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

-- Variantes de cône. Préparation et frappe partagent le même instant de transition (fin de préparation).
local function conePrepareSouffle(t: number, params: PoseParams): Pose
	local a = amplitude(params)
	local e = lisse(t / duree(params, DUREE_CONE_PREP))
	return pose(
		{ y = socle(posture(params)) + 0.06 * a * e, rx = -0.05 * a * e },
		{ rx = 0.35 * a * e },
		{ rz = -0.15 - 0.2 * a * e },
		{ rz = 0.15 + 0.2 * a * e }
	)
end

local function coneFrappeSouffle(t: number, params: PoseParams): Pose
	local a = amplitude(params)
	local u = lisse(t / duree(params, DUREE_CONE_FRAPPE))
	return pose(
		{ y = socle(posture(params)) + 0.06 * a, rx = -0.05 * a },
		{ rx = lerp(0.35 * a, -0.45 * a, u), z = lerp(0, -0.1 * a, u) },
		{ rz = -0.15 - 0.2 * a },
		{ rz = 0.15 + 0.2 * a }
	)
end

local function conePrepareJet(t: number, params: PoseParams): Pose
	local a = amplitude(params)
	local e = lisse(t / duree(params, DUREE_CONE_PREP))
	return pose(
		{ y = socle(posture(params)), z = 0.06 * a * e, rx = 0.1 * a * e },
		{ z = 0.03 * a * e },
		{ rx = -0.3 * a * e, rz = -0.15 },
		{ rx = -0.3 * a * e, rz = 0.15 }
	)
end

local function coneFrappeJet(t: number, params: PoseParams): Pose
	local a = amplitude(params)
	local u = lisse(t / duree(params, DUREE_CONE_FRAPPE))
	return pose(
		{
			y = socle(posture(params)),
			z = lerp(0.06 * a, -0.1 * a, u),
			rx = lerp(0.1 * a, -0.15 * a, u),
		},
		{ z = lerp(0.03 * a, -0.1 * a, u) },
		{ rx = lerp(-0.3 * a, 0.4 * a, u), rz = -0.15 },
		{ rx = lerp(-0.3 * a, 0.4 * a, u), rz = 0.15 }
	)
end

local function conePrepareCri(t: number, params: PoseParams): Pose
	local a = amplitude(params)
	local e = lisse(t / duree(params, DUREE_CONE_PREP))
	return pose(
		{ y = socle(posture(params)), x = 0.012 * a * e * math.sin(TAU * FREQ_CRI * t) },
		{ rx = 0.6 * a * e },
		{ rz = -0.15 },
		{ rz = 0.15 }
	)
end

local function coneFrappeCri(t: number, params: PoseParams): Pose
	local a = amplitude(params)
	local u = lisse(t / duree(params, DUREE_CONE_FRAPPE))
	return pose(
		{ y = socle(posture(params)), x = 0.012 * a * math.sin(TAU * FREQ_CRI * t) },
		{ rx = lerp(0.6 * a, -0.4 * a, u) },
		{ rz = -0.15 },
		{ rz = 0.15 }
	)
end

local function conePrepareOnde(t: number, params: PoseParams): Pose
	local a = amplitude(params)
	local e = lisse(t / duree(params, DUREE_CONE_PREP))
	return pose(
		{ y = socle(posture(params)) + 0.1 * a * e },
		{},
		{ rx = 0.8 * a * e, rz = -0.15 },
		{ rx = 0.8 * a * e, rz = 0.15 }
	)
end

local function coneFrappeOnde(t: number, params: PoseParams): Pose
	local a = amplitude(params)
	local base = socle(posture(params))
	local u = lisse(t / duree(params, DUREE_CONE_FRAPPE))
	return pose(
		{ y = lerp(base + 0.1 * a, base - 0.08 * a, u), rx = -0.1 * a * u },
		{},
		{ rx = lerp(0.8 * a, -0.2 * a, u), rz = -0.15 - 0.2 * a * u },
		{ rx = lerp(0.8 * a, -0.2 * a, u), rz = 0.15 + 0.2 * a * u }
	)
end

local function conePrepareAttrape(t: number, params: PoseParams): Pose
	local a = amplitude(params)
	local e = lisse(t / duree(params, DUREE_CONE_PREP))
	return pose(
		{ y = socle(posture(params)), rx = -0.2 * a * e },
		{ rx = -0.15 * a * e },
		{ rx = 0.7 * a * e, rz = -0.15 - 0.3 * a * e },
		{ rx = 0.7 * a * e, rz = 0.15 + 0.3 * a * e }
	)
end

local function coneFrappeAttrape(t: number, params: PoseParams): Pose
	local a = amplitude(params)
	local u = lisse(t / duree(params, DUREE_CONE_FRAPPE))
	return pose(
		{ y = socle(posture(params)), rx = -0.2 * a },
		{ rx = -0.15 * a },
		{ rx = lerp(0.7 * a, 0.5 * a, u), rz = lerp(-0.15 - 0.3 * a, -0.1, u) },
		{ rx = lerp(0.7 * a, 0.5 * a, u), rz = lerp(0.15 + 0.3 * a, 0.1, u) }
	)
end

-- Tourbillon : la préparation de base, puis le corps tourne d'un tour complet, bras tendus.
local function coneFrappeTourbillon(t: number, params: PoseParams): Pose
	local a = amplitude(params)
	return pose(
		{ y = socle(posture(params)), ry = 0.5 * a + TAU * lisse(t / DUREE_TOURBILLON) },
		{ ry = -0.25 * a },
		{ rz = -0.15 },
		{ rx = -1.0 * a, rz = 0.15 + 0.3 * a }
	)
end

-- Rayon : le bras avant se tend vers l'avant et reste fixe.
local function conePrepareRayon(t: number, params: PoseParams): Pose
	local a = amplitude(params)
	local e = lisse(t / duree(params, DUREE_CONE_PREP))
	return pose(
		{ y = socle(posture(params)), rx = -0.1 * a * e },
		{ rx = -0.1 * a * e },
		{ rz = -0.15 },
		{ rx = 1.5 * a * e, rz = 0.15 }
	)
end

local function coneFrappeRayon(_t: number, params: PoseParams): Pose
	local a = amplitude(params)
	return pose(
		{ y = socle(posture(params)), rx = -0.1 * a },
		{ rx = -0.1 * a },
		{ rz = -0.15 },
		{ rx = 1.5 * a, rz = 0.15 }
	)
end

-- Variantes de charge : bond (saut), roulade (tour continu), plongeon (montée puis piqué).
local function chargePrepareBond(t: number, params: PoseParams): Pose
	local a = amplitude(params)
	local e = lisse(t / duree(params, DUREE_CHARGE_PREP))
	return pose(
		{ y = socle(posture(params)) - 0.04 * a * e, rx = -0.2 * a * e },
		{ rx = -0.1 * a * e },
		{ rx = -0.9 * a * e, rz = -0.15 },
		{ rx = -0.9 * a * e, rz = 0.15 }
	)
end

local function chargeBond(t: number, params: PoseParams): Pose
	local a = amplitude(params)
	local s = math.sin(PI * t / PERIODE_BOND)
	local h = s * s -- 0 au sol, 1 au sommet du bond
	return pose(
		{ y = socle(posture(params)) - 0.04 * a + 0.3 * a * h, rx = -0.2 * a * (1 - h) },
		{ rx = -0.1 * a * (1 - h) },
		{ rx = -0.9 * a + 0.8 * a * h, rz = -0.15 },
		{ rx = -0.9 * a + 0.8 * a * h, rz = 0.15 }
	)
end

local function chargeFinBond(t: number, params: PoseParams): Pose
	local a = amplitude(params)
	local r = 1 - lisse(t / duree(params, DUREE_CHARGE_FIN))
	return pose(
		{ y = socle(posture(params)) - 0.04 * a * r, rx = -0.2 * a * r },
		{ rx = -0.1 * a * r },
		{ rx = -0.9 * a * r, rz = -0.15 },
		{ rx = -0.9 * a * r, rz = 0.15 }
	)
end

local function chargeRoulade(t: number, params: PoseParams): Pose
	local a = amplitude(params)
	return pose(
		{ y = socle(posture(params)) - 0.06 * a, rx = -0.15 * a + TAU * t / PERIODE_ROULADE },
		{ rx = -0.2 },
		{ rx = -0.6 * a, rz = -0.15 },
		{ rx = -0.6 * a, rz = 0.15 }
	)
end

local function chargePreparePlongeon(t: number, params: PoseParams): Pose
	local a = amplitude(params)
	local e = lisse(t / duree(params, DUREE_CHARGE_PREP))
	return pose(
		{ y = socle(posture(params)) + 0.08 * a * e, rx = 0.35 * a * e },
		{ rx = 0.15 * a * e },
		{ rx = 0.6 * a * e, rz = -0.15 },
		{ rx = 0.6 * a * e, rz = 0.15 }
	)
end

local function chargePlongeon(t: number, params: PoseParams): Pose
	local a = amplitude(params)
	local s = lisse(t / DUREE_PLONGEON)
	return pose(
		{ y = socle(posture(params)) + 0.08 * a - 0.12 * a * s, rx = 0.35 * a - 1.25 * a * s },
		{ rx = 0.15 * a - 0.5 * a * s },
		{ rx = 0.6 * a - 1.2 * a * s, rz = -0.15 },
		{ rx = 0.6 * a - 1.2 * a * s, rz = 0.15 }
	)
end

local function chargeFinPlongeon(t: number, params: PoseParams): Pose
	local a = amplitude(params)
	local r = 1 - lisse(t / duree(params, DUREE_CHARGE_FIN))
	return pose(
		{ y = socle(posture(params)) - 0.04 * a * r, rx = -0.9 * a * r },
		{ rx = -0.3 * a * r },
		{ rx = -0.6 * a * r, rz = -0.15 },
		{ rx = -0.6 * a * r, rz = 0.15 }
	)
end

type Anim = (number, PoseParams) -> Pose

-- Variante choisie si elle est connue, sinon le comportement de base.
local function variante(defaut: Anim, choix: { [string]: Anim }): Anim
	return function(t: number, params: PoseParams): Pose
		local f = if params.variante then choix[params.variante] else nil
		if f == nil then
			return defaut(t, params)
		end
		return f(t, params)
	end
end

local function allureOuBase(defaut: Anim, estCourse: boolean): Anim
	return function(t: number, params: PoseParams): Pose
		if params.allure ~= nil and ALLURES[params.allure] then
			return allure(params.allure, t, params, estCourse)
		end
		return defaut(t, params)
	end
end

local CONE_PREPARE_VARIANTES: { [string]: Anim } = {
	souffle = conePrepareSouffle,
	jet = conePrepareJet,
	cri = conePrepareCri,
	onde = conePrepareOnde,
	attrape = conePrepareAttrape,
	rayon = conePrepareRayon,
}

local CONE_FRAPPE_VARIANTES: { [string]: Anim } = {
	souffle = coneFrappeSouffle,
	jet = coneFrappeJet,
	cri = coneFrappeCri,
	onde = coneFrappeOnde,
	attrape = coneFrappeAttrape,
	tourbillon = coneFrappeTourbillon,
	rayon = coneFrappeRayon,
}

local CHARGE_PREPARE_VARIANTES: { [string]: Anim } = {
	bond = chargePrepareBond,
	plongeon = chargePreparePlongeon,
}

local CHARGE_VARIANTES: { [string]: Anim } = {
	bond = chargeBond,
	roulade = chargeRoulade,
	plongeon = chargePlongeon,
}

local CHARGE_FIN_VARIANTES: { [string]: Anim } = {
	bond = chargeFinBond,
	plongeon = chargeFinPlongeon,
}

local ANIMATIONS: { [string]: Anim } = {
	repos = repos,
	marche = allureOuBase(marche, false),
	course = allureOuBase(course, true),
	reaction = reaction,
	etourdi = etourdi,
	mort = mort,
	m1 = m1Style,
	charge_prepare = variante(chargePrepare, CHARGE_PREPARE_VARIANTES),
	charge = variante(charge, CHARGE_VARIANTES),
	charge_fin = variante(chargeFin, CHARGE_FIN_VARIANTES),
	cone_prepare = variante(conePrepare, CONE_PREPARE_VARIANTES),
	cone_frappe = variante(coneFrappe, CONE_FRAPPE_VARIANTES),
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
