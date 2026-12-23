--!strict
-- Poses du morphotype Serpentiforme (murènes, lamproies, serpents) : un corps en chaîne Tete, S1 à S7.
-- Sans API Roblox : testable avec Lune. Contrat : src/shared/data/monstres/types.lua (PoseModule).
-- Repère : avant = -Z, haut = +Y, gauche = -X. Positions en fraction de la hauteur, angles en radians.
-- « marche » et « course » reçoivent t en cycles (1 = une ondulation complète) ; les autres reçoivent t en secondes.
-- La chaîne part de la tête : Tete est le parent de S1, S1 de S2, etc. Un angle donné à une articulation fait donc
-- tourner tout ce qui la suit. Chaque articulation reçoit les trois angles, déphasés : un segment debout (cou dressé)
-- se balance en roulis (rz) et en tangage (rx), un segment couché (queue, lamproie) en lacet (ry).
-- Une murène sort d'un bassin de pierre (S6) : le modèle marque cette articulation « Ancre » (attribut du Motor6D) et
-- ModelAnimator la remet à sa place de repos ; seul le haut du corps bouge. Ce module n'a rien à en savoir.
-- Le M1 suit le découpage d'Amorphe et de Flottant : préparation P, coup à P + 0,12, fin à P + 0,62.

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

local Serpentiforme = {}

local PI = math.pi
local TAU = 2 * math.pi

local ARTICULATIONS = { "Tete", "S1", "S2", "S3", "S4", "S5", "S6", "S7" }
-- Part de l'ondulation portée par chaque articulation : la tête et le cou ondulent le plus, la base du corps le moins.
local POIDS = { 1.0, 0.9, 0.8, 0.7, 0.55, 0.4, 0.4, 0.6 }
local DEPHASAGE = 0.85 -- retard de phase d'une articulation à la suivante (radians) : l'onde descend vers la queue
local AMPLITUDE_MAX = 1.4

-- Angle maximal d'une articulation (radians) selon l'animation, avant le poids et l'amplitude de l'espèce.
local ONDE_REPOS = 0.09
local ONDE_MARCHE = 0.22
local ONDE_COURSE = 0.3
local PERIODE_REPOS = 2.8 -- secondes par ondulation
local PERIODE_BALANCE = 4.2 -- balancement lent du cou
local FOULEE_MARCHE = 0.8 -- studs par cycle = FOULEE × hauteur
local FOULEE_COURSE = 1.3
local DUREE_REACTION = 0.35
local DUREE_MORT = 1.2
local DUREE_M1_PREP = 0.3
local DUREE_M1_FRAPPE = 0.12
local DUREE_M1_RETOUR = 0.5
local DUREE_CHARGE_PREP = 0.5
local DUREE_CONE_PREP = 0.4

-- Mort : l'angle de lacet de chaque articulation vaut ENROULEMENT, le corps se referme en spirale (8 × 0,5 = 4 rad).
local ENROULEMENT = 0.5

-- Annonce en S : tangage de chaque articulation, en alternance (la tête se cabre, le cou plonge, puis remonte...).
-- Somme faible : le bas du corps ne bascule pas. Chaque valeur reste sous 0,3 pour que la fente (une demi-amplitude de
-- l'autre côté en 0,12 s) garde une pente sous 0,1 par 0,01 s.
local RECUL = { 0.26, -0.28, 0.26, -0.22, 0.16, -0.1, 0, 0 }
-- Fente : la tête part en avant et plonge, le S se détend.
local FENTE = { -0.26, 0.06, -0.12, -0.08, -0.05, 0, 0, 0 }
local FENTE_AVANCE = 0.1 -- translation de la tête (donc de la chaîne) vers l'avant, fraction de la hauteur
local RECUL_ARRIERE = 0.04 -- recul de la tête pendant l'annonce

local function clamp(v: number, lo: number, hi: number): number
	return math.max(lo, math.min(hi, v))
end

local function lerp(a: number, b: number, e: number): number
	return a + (b - a) * e
end

-- Fondu en cosinus de 0 à 1 : continu, pente nulle aux extrémités.
local function lisse(u: number): number
	return 0.5 - 0.5 * math.cos(PI * clamp(u, 0, 1))
end

local function amplitude(params: PoseParams): number
	return clamp(params.amplitude, 0, AMPLITUDE_MAX)
end

local function duree(params: PoseParams, defaut: number): number
	return math.max(params.duree or defaut, 1e-3)
end

local function vide(): Pose
	local p: Pose = {}
	for _, nom in ARTICULATIONS do
		p[nom] = {}
	end
	return p
end

-- Onde qui descend la chaîne : `phase` en radians pour la tête, `a` l'angle maximal par articulation.
local function onde(phase: number, a: number): Pose
	local p = vide()
	for i, nom in ARTICULATIONS do
		local w = POIDS[i] * a
		local phi = phase - (i - 1) * DEPHASAGE
		p[nom] = {
			ry = w * math.sin(phi),
			rz = 0.8 * w * math.sin(phi + 1.2),
			rx = 0.6 * w * math.sin(phi + 2.4),
		}
	end
	return p
end

-- Ajoute `k × valeurs[i]` au tangage de chaque articulation.
local function ajouteTangage(p: Pose, valeurs: { number }, k: number)
	for i, nom in ARTICULATIONS do
		local tr = p[nom]
		tr.rx = (tr.rx or 0) + valeurs[i] * k
	end
end

local function repos(t: number, params: PoseParams): Pose
	local a = ONDE_REPOS * amplitude(params)
	local phase = TAU * (t / PERIODE_REPOS + params.phase)
	local p = onde(phase, a)
	-- Cou dressé : la tête et le haut du cou se balancent lentement d'un côté à l'autre.
	local balance = math.sin(TAU * (t / PERIODE_BALANCE + params.phase))
	local tete, s1 = p.Tete, p.S1
	tete.rz = (tete.rz or 0) + 0.05 * amplitude(params) * balance
	s1.rz = (s1.rz or 0) - 0.04 * amplitude(params) * balance
	return p
end

local function marche(t: number, params: PoseParams): Pose
	return onde(TAU * (t + params.phase), ONDE_MARCHE * amplitude(params))
end

local function course(t: number, params: PoseParams): Pose
	local p = onde(TAU * (t + params.phase), ONDE_COURSE * amplitude(params))
	-- La tête se baisse dans la course.
	local tete = p.Tete
	tete.rx = (tete.rx or 0) - 0.12 * amplitude(params)
	return p
end

-- Recul : la tête part en arrière, le corps se tord en S, puis tout revient.
local function reaction(t: number, params: PoseParams): Pose
	local amp = amplitude(params)
	local env = math.sin(PI * clamp(t / DUREE_REACTION, 0, 1))
	local p = repos(0, params)
	ajouteTangage(p, RECUL, 0.8 * amp * env)
	local tete = p.Tete
	tete.z = (tete.z or 0) + RECUL_ARRIERE * amp * env
	return p
end

-- Oscillation molle : la tête ballote, le corps ondule lentement.
local function etourdi(t: number, params: PoseParams): Pose
	local amp = amplitude(params)
	local p = onde(TAU * (t * 0.5 + params.phase), 0.16 * amp)
	local wob = math.sin(TAU * 0.9 * t)
	local tete = p.Tete
	tete.rz = (tete.rz or 0) + 0.14 * amp * wob
	tete.rx = (tete.rx or 0) + 0.1 * amp
	return p
end

-- S'enroule au sol : la tête retombe, chaque articulation tourne en lacet, le corps se referme en spirale.
local function mort(t: number, _params: PoseParams): Pose
	local e = lisse(t / DUREE_MORT)
	local p = vide()
	for i, nom in ARTICULATIONS do
		p[nom] = { ry = ENROULEMENT * e, rx = if i == 1 then -0.35 * e else 0.05 * e }
	end
	return p
end

-- Geste du M1 (t en secondes, préparation P) : recul en S pendant P, fente en 0,12 s, retour sur 0,5 s.
local function m1(t: number, params: PoseParams): Pose
	local amp = amplitude(params)
	local P = duree(params, DUREE_M1_PREP)
	local p = repos(0, params)
	local tete = p.Tete
	if t < P then
		local e = lisse(t / P)
		ajouteTangage(p, RECUL, amp * e)
		tete.z = RECUL_ARRIERE * amp * e
	elseif t < P + DUREE_M1_FRAPPE then
		local e = lisse((t - P) / DUREE_M1_FRAPPE)
		for i, nom in ARTICULATIONS do
			local tr = p[nom]
			tr.rx = (tr.rx or 0) + lerp(RECUL[i], FENTE[i], e) * amp
		end
		tete.z = lerp(RECUL_ARRIERE, -FENTE_AVANCE, e) * amp
	else
		local e = lisse((t - P - DUREE_M1_FRAPPE) / DUREE_M1_RETOUR)
		ajouteTangage(p, FENTE, amp * (1 - e))
		tete.z = -FENTE_AVANCE * amp * (1 - e)
	end
	return p
end

-- Chargement : le corps se ramasse en S, la tête reste haute.
local function chargePrepare(t: number, params: PoseParams): Pose
	local amp = amplitude(params)
	local e = lisse(t / duree(params, DUREE_CHARGE_PREP))
	local p = repos(0, params)
	ajouteTangage(p, RECUL, amp * e)
	local tete = p.Tete
	tete.z = RECUL_ARRIERE * amp * e
	return p
end

-- Glisse en avant : onde rapide et ample, tête basse.
local function charge(t: number, params: PoseParams): Pose
	local amp = amplitude(params)
	local p = onde(TAU * (2 * t + params.phase), ONDE_COURSE * amp)
	local tete = p.Tete
	tete.rx = (tete.rx or 0) - 0.2 * amp
	tete.z = -FENTE_AVANCE * 0.5 * amp
	return p
end

-- Fin de charge : la tête se relève, le corps se détend (part de la pose de charge).
local function chargeFin(t: number, params: PoseParams): Pose
	local amp = amplitude(params)
	local e = 1 - lisse(t / 0.6)
	local p = repos(t, params)
	local tete = p.Tete
	tete.rx = (tete.rx or 0) - 0.2 * amp * e
	tete.z = -FENTE_AVANCE * 0.5 * amp * e
	return p
end

-- Cône : la tête se dresse, le cou se cabre ; puis le balayage de tout le corps.
local function conePrepare(t: number, params: PoseParams): Pose
	local amp = amplitude(params)
	local e = lisse(t / duree(params, DUREE_CONE_PREP))
	local p = repos(0, params)
	ajouteTangage(p, RECUL, amp * e)
	return p
end

local function coneFrappe(t: number, params: PoseParams): Pose
	local amp = amplitude(params)
	local e = lisse(t / 0.45)
	local p = onde(TAU * (t * 1.5 + params.phase), ONDE_MARCHE * amp)
	ajouteTangage(p, FENTE, amp * (1 - e))
	return p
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

-- Serpentiforme ne renvoie pas d'échelle : le corps garde sa taille, seule la pose bouge.
function Serpentiforme.sample(anim: string, t: number, params: PoseParams): Pose
	local animation = ANIMATIONS[anim]
	if animation == nil then
		error("animation inconnue pour Serpentiforme : " .. anim, 2)
	end
	return animation(t, params)
end

-- Longueur parcourue par cycle (studs). Seules la marche et la course se déplacent par cycles.
function Serpentiforme.foulee(anim: string, hauteur: number): number
	if anim == "marche" then
		return FOULEE_MARCHE * hauteur
	elseif anim == "course" then
		return FOULEE_COURSE * hauteur
	end
	return 0
end

return Serpentiforme
