--!strict
-- Poses des morphotypes à deux jambes (Bipede, BipedeBestial, Massif) : membres articulés.
-- Le mouvement du corps entier (rebond, élan, écrasement, allures) vient de Generique ; ce module y ajoute
-- les mouvements des articulations de squelettes.lua : Bassin, Poitrine, Cou, Tete, Machoire,
-- Epaule/Coude/Main (ou Poing pour Massif) et Hanche/Genou/Pied, côtés G et D.
-- Sans API Roblox : testable avec Lune. Contrat : src/shared/data/monstres/types.lua (PoseModule).
-- Repère : avant = -Z, haut = +Y, gauche = -X. rx positif : un membre qui pend se porte vers l'avant ;
-- une tête dressée se renverse vers l'arrière (rx négatif : penche vers l'avant). rz positif écarte vers +X.
-- Une articulation absente du squelette (Machoire en Bipede, Main en Massif) est simplement ignorée.
-- Marche et course : t en cycles. Les autres : t en secondes, comme Generique.

local Generique = require("./Generique")

export type Transform =
	{ x: number?, y: number?, z: number?, rx: number?, ry: number?, rz: number? }
export type Pose = { [string]: Transform }
export type Echelle = { x: number, y: number, z: number }
export type PoseParams = {
	amplitude: number,
	posture: number,
	phase: number,
	duree: number?,
	style: string?,
	allure: string?,
	variante: string?,
}
type AnimName = string

local Bipede = {}

local PI = math.pi
local TAU = 2 * math.pi

local DUREE_DEFAUT: { [string]: number } = {
	m1 = 0.5,
	charge_prepare = 0.6,
	cone_prepare = 0.5,
	cone_frappe = 0.35,
}
local PERIODE_CHARGE = 0.5
local COTES = { "G", "D" }
-- Le côté gauche est à -X : écarter un bras du corps demande rz négatif à gauche, positif à droite.
local SIGNE: { [string]: number } = { G = -1, D = 1 }

local function lisse(k: number): number
	local c = math.clamp(k, 0, 1)
	return c * c * (3 - 2 * c)
end

local function amplitude(p: PoseParams): number
	return math.clamp(p.amplitude, 0.3, 2)
end

local function ajoute(pose: Pose, nom: string, d: Transform)
	local t = pose[nom]
	if t == nil then
		pose[nom] = d
		return
	end
	for _, champ in { "x", "y", "z", "rx", "ry", "rz" } do
		local v = (d :: any)[champ]
		if v ~= nil then
			(t :: any)[champ] = ((t :: any)[champ] or 0) + v
		end
	end
end

-- Pose un membre sur les deux noms de main possibles (Main pour les bipèdes, Poing pour Massif).
local function main(pose: Pose, cote: string, d: Transform)
	ajoute(pose, "Main" .. cote, d)
	ajoute(pose, "Poing" .. cote, d)
end

local function bras(
	pose: Pose,
	cote: string,
	epaule: Transform?,
	coude: Transform?,
	poignet: Transform?
)
	if epaule then
		ajoute(pose, "Epaule" .. cote, epaule)
	end
	if coude then
		ajoute(pose, "Coude" .. cote, coude)
	end
	if poignet then
		main(pose, cote, poignet)
	end
end

local function jambe(
	pose: Pose,
	cote: string,
	hanche: Transform?,
	genou: Transform?,
	pied: Transform?
)
	if hanche then
		ajoute(pose, "Hanche" .. cote, hanche)
	end
	if genou then
		ajoute(pose, "Genou" .. cote, genou)
	end
	if pied then
		ajoute(pose, "Pied" .. cote, pied)
	end
end

-- Foulée : jambes en opposition, bras opposés aux jambes, torsion du buste.
local function foulee(pose: Pose, c: number, a: number, course: boolean)
	local phi = TAU * c
	local amp = math.clamp(a, 0.6, 1.4)
	local sw = (if course then 0.95 else 0.5) * amp
	local ar = (if course then 1.1 else 0.5) * amp
	local flexion = if course then 1.5 else 0.75
	local coude = if course then 1.15 else 0.3
	for i, cote in COTES do
		local sg = if i == 1 then 1 else -1
		local s = math.sin(phi) * sg
		local lev = math.max(0, math.cos(phi) * sg) -- la jambe passe de l'arrière à l'avant : elle se plie
		jambe(
			pose,
			cote,
			{ rx = sw * s },
			{ rx = -flexion * lev },
			{ rx = 0.35 * flexion * lev - 0.2 * sw * s }
		)
		bras(
			pose,
			cote,
			{ rx = -ar * s },
			{ rx = coude * (0.6 + 0.4 * math.max(0, -s)) },
			{ rx = 0.1 }
		)
	end
	ajoute(pose, "Bassin", { ry = 0.1 * amp * math.sin(phi) * (if course then 1.4 else 1) })
	ajoute(pose, "Poitrine", {
		ry = -0.14 * amp * math.sin(phi) * (if course then 1.4 else 1),
		rx = if course then -0.1 else 0,
	})
	ajoute(pose, "Tete", { ry = 0.05 * amp * math.sin(phi) })
end

local function repos(pose: Pose, t: number, a: number)
	local r = math.sin(TAU * t / 3.5)
	ajoute(pose, "Poitrine", { rx = 0.025 * a * r })
	ajoute(pose, "Tete", { rx = -0.02 * a * r, ry = 0.06 * a * math.sin(TAU * t / 7) })
	for _, cote in COTES do
		bras(pose, cote, { rx = 0.04 * a * r, rz = 0.06 * SIGNE[cote] }, { rx = 0.12 }, nil)
	end
end

local function reaction(pose: Pose, t: number, a: number)
	local k = math.sin(PI * math.clamp(t / 0.35, 0, 1))
	ajoute(pose, "Poitrine", { rx = 0.35 * a * k })
	ajoute(pose, "Cou", { rx = 0.15 * a * k })
	ajoute(pose, "Tete", { rx = 0.25 * a * k })
	for _, cote in COTES do
		bras(pose, cote, { rx = 0.45 * a * k, rz = 0.25 * SIGNE[cote] * k }, { rx = 0.3 * k }, nil)
	end
end

local function etourdi(pose: Pose, t: number, a: number)
	local w = math.sin(TAU * t * 1.2)
	ajoute(pose, "Tete", { rz = 0.35 * a * w, rx = 0.15 })
	ajoute(pose, "Poitrine", { rz = 0.08 * a * w })
	for i, cote in COTES do
		bras(
			pose,
			cote,
			{ rx = 0.15 * w * (if i == 1 then 1 else -1), rz = 0.14 * SIGNE[cote] },
			{ rx = 0.3 },
			nil
		)
	end
end

local function mort(pose: Pose, t: number, _a: number)
	local k = lisse(t / 0.9)
	ajoute(pose, "Poitrine", { rx = 0.5 * k })
	ajoute(pose, "Tete", { rx = 0.45 * k, rz = 0.2 * k })
	for _, cote in COTES do
		bras(pose, cote, { rx = -0.2 * k, rz = 0.7 * SIGNE[cote] * k }, { rx = 0.4 * k }, nil)
		jambe(pose, cote, { rx = 0.7 * k }, { rx = -1.1 * k }, { rx = 0.4 * k })
	end
end

-- Phases du m1 (comme Generique : préparation 0-0,4 d, frappe 0,4-0,65 d, retour 0,65-1 d).
local function phases(t: number, d: number): (number, number)
	local w = lisse(t / (0.4 * d))
	local s = lisse((t - 0.4 * d) / (0.25 * d))
	local r = lisse((t - 0.65 * d) / (0.35 * d))
	return w * (1 - s), s * (1 - r)
end

-- Allure « lourd » (golems, colosses) : lent puis lourd. Le coup tombe toujours à 0,65 d (calage de Poses.decoupeM1) mais
-- la préparation monte jusqu'à 0,5 d et tient, la frappe n'accélère qu'à la fin (s²), l'impact reste tenu jusqu'à 0,8 d et
-- le retour est lent : le poids se lit dans l'arrêt net de l'impact et la lenteur du relevé.
local LOURD_PREPARATION = 0.5 -- fin de la montée, en part de la durée
local LOURD_FRAPPE = 0.15 -- durée de la frappe
local LOURD_TENUE = 0.8 -- début du retour (impact tenu avant)
local LOURD_ENFONCEMENT = 0.03 -- Racine descend à l'impact, en part de la hauteur
local LOURD_PENCHE = 0.3 -- le buste plonge vers l'avant au coup (rad)
local LOURD_RECUL = 0.22 -- annonce : le buste se renverse en arrière (rad)
local LOURD_RECUL_PAS = 0.05 -- annonce : le colosse recule d'un pas, en part de la hauteur
local LOURD_FENTE = 0.09 -- le coup porte tout le corps vers l'avant, en part de la hauteur
local LOURD_REACTION = 0.55 -- un colosse encaisse : le coup reçu le déplace moins

local function phasesLourd(t: number, d: number): (number, number)
	local w = lisse(t / (LOURD_PREPARATION * d))
	local u = math.clamp((t - LOURD_PREPARATION * d) / (LOURD_FRAPPE * d), 0, 1)
	local r = lisse((t - LOURD_TENUE * d) / ((1 - LOURD_TENUE) * d))
	return w * (1 - u * u), u * u * (1 - r)
end

-- Bras, buste, tête du M1 pour un élan et une frappe donnés (0 à 1). `premier` : premier coup de griffes (bras gauche).
-- Séparé des instants pour que poses/VivantBipede garde les mêmes gestes avec ses propres temps.
local function gesteM1(
	pose: Pose,
	a: number,
	style: string,
	elan: number,
	frappe: number,
	premier: number
)
	if style == "morsure" or style == "bec" or style == "corne" or style == "crachat" then
		local bas = if style == "corne" then 0.9 else 0.5
		ajoute(pose, "Cou", { rx = a * (0.3 * elan - bas * frappe) })
		ajoute(pose, "Tete", { rx = a * (0.25 * elan - 0.35 * frappe) })
		ajoute(
			pose,
			"Machoire",
			{ rx = -a * (0.2 * elan + (if style == "bec" then 0.2 else 0.8) * frappe) }
		)
		for _, cote in COTES do
			bras(pose, cote, { rx = a * (-0.3 * elan + 0.3 * frappe) }, { rx = 0.4 }, nil)
		end
	elseif style == "ecrasement" then
		for _, cote in COTES do
			bras(pose, cote, {
				rx = a * (2.6 * elan - 2.4 * frappe + 0.2 * frappe),
				rz = 0.25 * SIGNE[cote] * elan,
			}, { rx = a * (0.3 * elan) }, nil)
		end
		ajoute(pose, "Poitrine", { rx = a * (0.2 * elan - 0.4 * frappe) })
	elseif style == "griffes" then
		bras(
			pose,
			"G",
			{ rx = a * (1.1 * premier), rz = a * -0.7 * premier },
			{ rx = 0.5 * premier },
			nil
		)
		bras(
			pose,
			"D",
			{ rx = a * (-0.7 * elan + 1.4 * frappe), rz = a * (0.5 * elan - 0.7 * frappe) },
			{ rx = 0.4 * frappe },
			nil
		)
		ajoute(pose, "Poitrine", { ry = a * (0.3 * premier - 0.35 * frappe) })
	elseif style == "lame" then
		bras(pose, "D", {
			rx = a * (2.4 * elan - 1.9 * frappe + 0.2 * frappe),
			rz = a * (0.3 * elan - 0.5 * frappe),
		}, { rx = a * 0.4 * (elan + frappe) }, nil)
		bras(pose, "G", { rx = a * 0.4 * elan }, { rx = 0.6 * elan }, nil)
		ajoute(pose, "Poitrine", { ry = a * (-0.4 * elan + 0.5 * frappe) })
	elseif style == "pince" or style == "tentacule" then
		for _, cote in COTES do
			bras(
				pose,
				cote,
				{ rx = a * (0.6 * elan + 0.9 * frappe), rz = -0.3 * SIGNE[cote] * frappe },
				{ rx = a * 0.3 * (1 - frappe) },
				nil
			)
		end
	elseif style == "coup_queue" or style == "piqure" then
		ajoute(pose, "Bassin", { ry = a * (-0.5 * elan + 0.7 * frappe) })
		ajoute(pose, "Poitrine", { ry = a * (0.3 * elan - 0.4 * frappe) })
		bras(pose, "D", { rx = a * (-0.8 * elan + 0.9 * frappe) }, { rx = 0.4 }, nil)
	else -- coup_poing, et tout style inconnu
		bras(
			pose,
			"D",
			{ rx = a * (-1.0 * elan + 1.55 * frappe) },
			{ rx = a * (1.2 * elan - 1.1 * frappe) },
			nil
		)
		bras(pose, "G", { rx = a * (0.5 * elan - 0.2 * frappe) }, { rx = 0.8 * elan }, nil)
		ajoute(pose, "Poitrine", { ry = a * (0.35 * elan - 0.45 * frappe) })
		ajoute(pose, "Bassin", { ry = a * (-0.15 * elan + 0.2 * frappe) })
	end
end

local function m1(pose: Pose, t: number, a: number, d: number, style: string?, lourd: boolean?)
	local elan, frappe
	if lourd then
		elan, frappe = phasesLourd(t, d)
		-- Corps entier : recul et buste renversé à l'annonce, puis fente vers l'avant (-Z) et buste plongé au coup.
		ajoute(pose, "Racine", {
			y = -LOURD_ENFONCEMENT * frappe,
			z = LOURD_RECUL_PAS * a * elan - LOURD_FENTE * a * frappe,
		})
		ajoute(pose, "Poitrine", { rx = a * (LOURD_RECUL * elan - LOURD_PENCHE * frappe) })
	else
		elan, frappe = phases(t, d)
	end
	local premier = math.sin(PI * math.clamp((t - 0.2 * d) / (0.25 * d), 0, 1))
	gesteM1(pose, a, style or "coup_poing", elan, frappe, premier)
	-- Appui des jambes : fente légère à la frappe.
	jambe(pose, "G", { rx = a * 0.25 * frappe }, { rx = -0.3 * frappe }, nil)
	jambe(pose, "D", { rx = a * -0.2 * frappe }, { rx = -0.1 * frappe }, nil)
end

local function chargePrepare(pose: Pose, t: number, a: number, d: number)
	local k = lisse(t / d)
	for _, cote in COTES do
		bras(pose, cote, { rx = a * -0.9 * k, rz = 0.15 * SIGNE[cote] * k }, { rx = 0.5 * k }, nil)
		jambe(pose, cote, { rx = 0.35 * k }, { rx = -0.7 * k }, { rx = 0.3 * k })
	end
	ajoute(pose, "Poitrine", { rx = -0.15 * k })
	ajoute(pose, "Tete", { rx = 0.1 * k })
end

local function chargeFin(pose: Pose, t: number, a: number)
	local k = lisse(t / 0.6)
	for _, cote in COTES do
		bras(pose, cote, { rx = a * 0.8 * k }, { rx = 0.3 * k }, nil)
		jambe(pose, cote, { rx = 0.4 * k }, { rx = -0.5 * k }, { rx = 0.15 * k })
	end
	ajoute(pose, "Poitrine", { rx = 0.15 * k })
end

local function conePrepare(pose: Pose, t: number, a: number, d: number, variante: string?)
	local k = lisse(t / d)
	if variante == "souffle" or variante == "cri" or variante == "jet" then
		ajoute(pose, "Cou", { rx = 0.3 * a * k })
		ajoute(pose, "Tete", { rx = 0.4 * a * k })
		ajoute(pose, "Poitrine", { rx = 0.12 * a * k })
		ajoute(pose, "Machoire", { rx = -0.4 * k })
		for _, cote in COTES do
			bras(pose, cote, { rz = 0.5 * SIGNE[cote] * k, rx = -0.2 * k }, { rx = 0.5 * k }, nil)
		end
		return
	end
	for _, cote in COTES do
		bras(pose, cote, { rz = 1.2 * a * SIGNE[cote] * k, rx = -0.3 * k }, { rx = 0.4 * k }, nil)
	end
	ajoute(pose, "Tete", { rx = 0.2 * k })
	ajoute(pose, "Poitrine", { rx = 0.1 * k })
end

local function coneFrappe(pose: Pose, t: number, a: number, d: number, variante: string?)
	local u = math.clamp(t / d, 0, 1)
	local s = lisse(u)
	local retour = lisse((u - 0.6) / 0.4)
	if variante == "souffle" or variante == "cri" or variante == "jet" then
		ajoute(pose, "Cou", { rx = a * (0.3 * (1 - s) - 0.4 * s) })
		ajoute(pose, "Tete", { rx = a * (0.4 * (1 - s) - 0.3 * s) })
		ajoute(pose, "Machoire", { rx = -0.8 * math.sin(PI * math.clamp(u, 0, 1)) - 0.3 })
		for _, cote in COTES do
			bras(pose, cote, { rz = 0.5 * SIGNE[cote] * (1 - s), rx = 0.3 * s }, { rx = 0.4 }, nil)
		end
	elseif variante == "attrape" or variante == "rayon" then
		for _, cote in COTES do
			bras(
				pose,
				cote,
				{ rx = a * 1.4 * s * (1 - 0.7 * retour), rz = -0.15 * SIGNE[cote] * s },
				{ rx = 0.1 },
				nil
			)
		end
		ajoute(pose, "Poitrine", { rx = -0.2 * s })
	elseif variante == "onde" then
		for _, cote in COTES do
			bras(
				pose,
				cote,
				{ rx = a * 2.5 * s * (1 - retour), rz = 0.4 * SIGNE[cote] * s },
				{ rx = 0.2 },
				nil
			)
		end
	else -- balayage des deux bras, de l'extérieur vers l'avant
		for _, cote in COTES do
			bras(pose, cote, {
				rz = 1.2 * a * SIGNE[cote] * (1 - s),
				rx = a * (-0.3 + 1.7 * s) * (1 - 0.6 * retour),
			}, { rx = 0.2 }, nil)
		end
		ajoute(pose, "Poitrine", { ry = a * (-0.3 * (1 - s) + 0.3 * s) })
	end
end

Bipede.gesteM1 = gesteM1

function Bipede.sample(anim: AnimName, t: number, params: PoseParams): (Pose, Echelle?)
	local pose, echelle = (Generique :: any).sample(anim, t, params)
	local a = math.clamp(amplitude(params), 0.6, 1.3) -- au-delà, les membres feraient des tours
	local d = params.duree or DUREE_DEFAUT[anim] or 1
	if anim == "marche" then
		foulee(pose, t + params.phase, a, false)
	elseif anim == "course" then
		foulee(pose, t + params.phase, a, true)
	elseif anim == "repos" then
		repos(pose, t, a)
	elseif anim == "reaction" then
		reaction(pose, t, if params.allure == "lourd" then a * LOURD_REACTION else a)
	elseif anim == "etourdi" then
		etourdi(pose, t, a)
	elseif anim == "mort" then
		mort(pose, t, a)
	elseif anim == "m1" then
		m1(pose, t, a, d, params.style, params.allure == "lourd")
	elseif anim == "charge_prepare" then
		chargePrepare(pose, t, a, d)
	elseif anim == "charge" then
		foulee(pose, t / PERIODE_CHARGE, a * 1.15, true)
		for _, cote in COTES do
			bras(pose, cote, { rx = -0.6 * a }, nil, nil)
		end
	elseif anim == "charge_fin" then
		chargeFin(pose, t, a)
	elseif anim == "cone_prepare" then
		conePrepare(pose, t, a, d, params.variante)
	elseif anim == "cone_frappe" then
		coneFrappe(pose, t, a, d, params.variante)
	end
	return pose, echelle
end

function Bipede.foulee(anim: AnimName, hauteur: number): number
	return (Generique :: any).foulee(anim, hauteur)
end

return Bipede
