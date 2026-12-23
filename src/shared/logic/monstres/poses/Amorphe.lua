--!strict
-- Poses du morphotype Amorphe (slimes, gelées) : bonds avec écrasement et étirement.
-- Sans API Roblox : testable avec Lune. Contrat : src/shared/data/monstres/types.lua (PoseModule).
-- Repère : avant = -Z, haut = +Y. Positions en fraction de la hauteur, angles en radians.
-- « marche » et « course » reçoivent t en cycles (1 = un bond) ; les autres reçoivent t en secondes.
-- L'Amorphe n'a qu'une articulation, « Corps ». Echelle met le corps entier à l'échelle autour de
-- Racine (au sol) : l'écrasement et l'étirement ne décollent pas la base.
-- Pas de pseudopodes articulés : les gestes passent par l'inclinaison, la translation et l'échelle
-- asymétrique du corps entier (étirer en Z pour un membre tendu vers l'avant, etc.).
-- Sans style, allure ni variante (ou avec « standard », « balayage », une valeur inconnue) : le
-- comportement d'origine est conservé à l'identique.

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
-- Inclinaison en l'air du bond : le museau monte au décollage, plonge à la réception (rad, environ 6 degrés).
local INCLINAISON_BOND = 0.1
local PERIODE_ROULADE = 0.8 -- secondes par tour de roulade ; la rotation n'est pas ramenée à 0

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

-- Retour au repos d'une gelée qui rebondit : de 0 à 1 en k de 0 à 1, avec un dépassement (jusqu'à ~1,36 vers k = 0,4) puis
-- un second pli plus faible, éteint à k = 1 (le facteur (1 - k)² l'annule et sa pente aussi).
local REBOND_FREQUENCE = 1.25 -- oscillations pendant le retour
local function ressort(k: number): number
	local u = clamp(k, 0, 1)
	return 1 - (1 - u) ^ 2 * math.cos(TAU * REBOND_FREQUENCE * u)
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
	local air = clamp((p - 0.34) / 0.48, 0, 1)
	local inclinaison = INCLINAISON_BOND * amp * math.sin(TAU * air)
	return { Corps = { y = saut, rx = inclinaison } }, etireur(courbe(ETAT_BOND, p), amp, post)
end

-- Écart par rapport au repos : décalages des articulations (x, y, z, rx, ry, rz), multipliés par
-- l'amplitude, et étirements relatifs de l'échelle (ex, ey, ez : 0.2 = corps 20 % plus grand).
type Delta = {
	x: number?,
	y: number?,
	z: number?,
	rx: number?,
	ry: number?,
	rz: number?,
	ex: number?,
	ey: number?,
	ez: number?,
}
type Cle = { u: number, d: Delta } -- u : fraction de la préparation (0 à 1, croissant)
type GesteM1 = { cles: { Cle }, coup: Delta } -- coup : pose au moment de l'impact (fin de la frappe)

local REPOS: Delta = {}

-- Gestes du M1 par « style ». Chacun part du repos, prend ses clés pendant la préparation, porte
-- le coup à prep + 0,12 s puis revient au repos à prep + 0,42 s, comme le geste d'origine :
-- Poses.decoupeM1 reste juste. Les valeurs sont calées pour qu'aucune image ne saute de plus de 0,1.
local GESTES_M1: { [string]: GesteM1 } = {
	griffes = {
		cles = {
			{ u = 0.35, d = { ry = 0.2, rz = 0.1, ex = 0.1, ey = 0.05 } }, -- patte gauche armée, torse tourné
			{ u = 0.7, d = { ry = -0.2, rz = -0.1, ex = 0.1, ey = 0.05 } }, -- patte droite armée
			{ u = 1, d = { z = -0.04, ey = 0.1, ex = 0.1, ez = 0.1 } },
		},
		coup = { rx = -0.1, ry = -0.2, rz = -0.1, z = -0.1, ex = 0.2, ey = -0.3, ez = 0.2 },
	},
	morsure = {
		cles = {
			{ u = 0.6, d = { rx = 0.15, z = 0.08, ex = -0.1, ey = 0.15 } }, -- recul de la tête
			{ u = 1, d = { rx = 0.2, z = 0.1, ey = 0.2, ez = -0.05 } }, -- cou bandé, gueule ouverte
		},
		coup = { rx = -0.25, z = -0.2, ex = -0.1, ey = -0.1, ez = 0.3 }, -- détente vers l'avant
	},
	ecrasement = {
		cles = {
			{ u = 0.6, d = { y = 0.04, ex = -0.1, ey = 0.2, ez = -0.1 } }, -- montée au-dessus
			{ u = 1, d = { y = 0.08, ex = -0.15, ey = 0.3, ez = -0.15 } },
		},
		coup = { y = 0, ex = 0.35, ey = -0.3, ez = 0.35 }, -- frappe verticale, affaissement
	},
	coup_poing = {
		cles = {
			{ u = 0.5, d = { ry = -0.25, x = -0.03, ex = 0.1, ey = -0.05 } }, -- épaule armée
			{ u = 1, d = { ry = -0.3, x = -0.05, ex = 0.12, ez = -0.05 } }, -- poids reculé
		},
		coup = { ry = 0.25, x = 0.04, z = -0.12, ex = -0.05, ey = -0.1, ez = 0.2 }, -- jab droit
	},
	coup_queue = {
		cles = {
			{ u = 0.4, d = { rz = 0.2, ry = 0.2, ex = -0.1 } }, -- enroulement
			{ u = 1, d = { rz = 0.3, ry = 0.3, ex = -0.15, ez = -0.05 } },
		},
		coup = { rz = -0.25, ry = -0.25, x = 0.05, ex = 0.15, ez = 0.05 }, -- fouet latéral
	},
	corne = {
		cles = {
			{ u = 0.6, d = { rx = -0.25, z = 0.03, ey = -0.1, ez = 0.1 } }, -- tête baissée
			{ u = 1, d = { rx = -0.3, z = 0.04, ey = -0.12, ez = 0.12 } },
		},
		coup = { rx = 0.3, y = 0.05, ey = 0.2, ez = -0.1 }, -- relevé vif
	},
	piqure = {
		cles = {
			{ u = 0.6, d = { z = 0.12, ex = 0.1, ez = -0.1 } }, -- aiguillon armé en arrière
			{ u = 1, d = { z = 0.15, ex = 0.12, ez = -0.15 } },
		},
		coup = { z = -0.22, rx = -0.05, ex = -0.2, ey = -0.05, ez = 0.35 }, -- estoc
	},
	bec = {
		cles = {
			{ u = 0.3, d = { rx = -0.25, ey = -0.1 } }, -- premier plongeon
			{ u = 0.55, d = { rx = 0.05, ey = 0.05 } },
			{ u = 0.8, d = { rx = -0.25, ey = -0.1 } }, -- second plongeon
			{ u = 1, d = { rx = -0.05, ey = -0.05 } },
		},
		coup = { rx = -0.4, z = -0.05, ey = -0.15, ez = 0.15 }, -- coup de bec
	},
	lame = {
		cles = {
			{ u = 0.5, d = { ry = 0.2, rz = 0.2, ex = -0.1, ey = 0.25 } }, -- lame levée
			{ u = 1, d = { ry = 0.25, rz = 0.25, z = 0.05, ey = 0.3 } }, -- fente armée
		},
		coup = { ry = -0.25, rz = -0.25, z = -0.2, ey = -0.2, ez = 0.2 }, -- tranchant en diagonale
	},
	pince = {
		cles = {
			{ u = 0.6, d = { ex = 0.35, ey = -0.05, ez = -0.12 } }, -- pinces ouvertes
			{ u = 1, d = { ex = 0.35, ey = -0.05, ez = -0.15 } },
		},
		coup = { ex = -0.2, ey = 0.05, ez = 0.1 }, -- fermeture sèche
	},
	tentacule = {
		cles = {
			{ u = 0.3, d = { rz = 0.15, x = 0.05, ez = 0.05 } }, -- lanière sinueuse
			{ u = 0.6, d = { rz = -0.15, x = -0.05 } },
			{ u = 0.85, d = { rz = 0.08, x = 0.03 } },
			{ u = 1, d = { rz = 0 } },
		},
		coup = { rz = -0.25, z = -0.15, ex = -0.15, ez = 0.3 }, -- fouet
	},
	crachat = {
		cles = {
			{ u = 0.6, d = { ex = 0.2, ey = 0.1, ez = 0.2 } }, -- corps gonflé
			{ u = 1, d = { ex = 0.3, ey = 0.15, ez = 0.3 } },
		},
		coup = { rx = -0.15, z = -0.15, ex = -0.1, ey = -0.15, ez = -0.25 }, -- tête projetée
	},
}

-- Allures de déplacement (marche et course). `hauteur` multiplie le saut ; `expo` déforme le temps
-- du cycle (> 1 : montée lente, < 1 : impulsion vive) en gardant 0 et 1 ; le reste est une
-- oscillation périodique en p, donc la boucle se referme.
type Allure = {
	hauteur: number,
	expo: number?,
	tangage: number?, -- rx, en radians × amplitude
	roulis: number?, -- rz
	lateral: number?, -- x
	biais: number?, -- rz constant : penché d'un côté
	ey: number?, -- posture plus basse (négatif) ou haute
	ondul: number?, -- ondulation de la largeur
	affaisse: number?, -- écrasement à chaque appui (fin du cycle)
	boite: number?, -- asymétrie gauche/droite de l'échelle
	tremble: number?, -- micro-vibrations
}

-- « standard » n'a pas d'entrée : il garde le bond d'origine.
local ALLURES: { [string]: Allure } = {
	lourd = {
		hauteur = 0.6,
		expo = 1.5,
		roulis = 0.04,
		lateral = 0.01,
		ey = -0.03,
		affaisse = 0.12,
	},
	trot = { hauteur = 0.8, tangage = 0.02, roulis = 0.05, lateral = 0.01 },
	rampant = {
		hauteur = 0.3,
		tangage = -0.04,
		roulis = 0.02,
		lateral = 0.03,
		ey = -0.25,
		ondul = 0.06,
	},
	bondissant = { hauteur = 1.6, tangage = 0.06, ey = 0.05, affaisse = 0.05 },
	glissant = { hauteur = 0.15, roulis = 0.06, lateral = 0.04, ey = -0.05, ondul = 0.05 },
	furtif = { hauteur = 0.5, expo = 1.3, tangage = 0.01, ey = -0.2, affaisse = 0.03 },
	boiteux = { hauteur = 0.75, roulis = 0.04, biais = 0.05, boite = 0.08 },
	tremblant = { hauteur = 0.7, tremble = 0.012 },
}

-- Déplacement d'une allure : le bond d'origine, déformé selon l'allure. Sans allure connue, c'est le bond.
local function pasAllure(
	p: number,
	hauteur: number,
	amp: number,
	post: number,
	nom: string?
): (Pose, Echelle)
	local cfg = if nom then ALLURES[nom] else nil
	if cfg == nil then
		return bond(p, hauteur, amp, post)
	end
	local pose, echelle = bond(p ^ (cfg.expo or 1), hauteur * cfg.hauteur, amp, post)
	local corps = pose.Corps
	local s = math.sin(TAU * p)
	local s2 = math.sin(TAU * 2 * p)
	local j1 = math.sin(TAU * 7 * p + 1.3)
	local j2 = math.sin(TAU * 11 * p)
	local appui = math.sin(PI * clamp((p - 0.75) / 0.2, 0, 1))
	local tremble = cfg.tremble or 0
	echelle.y *= 1 + amp * ((cfg.ey or 0) - (cfg.affaisse or 0) * appui + 1.5 * tremble * j2)
	echelle.x *= 1 + amp * ((cfg.ondul or 0) * s2 + (cfg.boite or 0) * s)
	echelle.z *= 1 - amp * (cfg.ondul or 0) * s2
	corps.rx = (corps.rx or 0) + amp * (cfg.tangage or 0) * s
	corps.rz = (corps.rz or 0) + amp * ((cfg.roulis or 0) * s + (cfg.biais or 0) + tremble * j1)
	corps.x = (corps.x or 0) + amp * ((cfg.lateral or 0) * s + 0.5 * tremble * j2)
	return pose, echelle
end

-- Écart entre deux instants : mélange linéaire de deux Delta.
local function melange(a: Delta, b: Delta, k: number): Delta
	return {
		x = lerp(a.x or 0, b.x or 0, k),
		y = lerp(a.y or 0, b.y or 0, k),
		z = lerp(a.z or 0, b.z or 0, k),
		rx = lerp(a.rx or 0, b.rx or 0, k),
		ry = lerp(a.ry or 0, b.ry or 0, k),
		rz = lerp(a.rz or 0, b.rz or 0, k),
		ex = lerp(a.ex or 0, b.ex or 0, k),
		ey = lerp(a.ey or 0, b.ey or 0, k),
		ez = lerp(a.ez or 0, b.ez or 0, k),
	}
end

-- Pose et échelle d'un Delta, à l'amplitude donnée, autour du repos du corps (posture comprise).
local function rendu(d: Delta, amp: number, post: number): (Pose, Echelle)
	local echelle = etireur(0, amp, post)
	echelle.x *= 1 + amp * (d.ex or 0)
	echelle.y *= 1 + amp * (d.ey or 0)
	echelle.z *= 1 + amp * (d.ez or 0)
	local corps: Transform = {
		x = amp * (d.x or 0),
		y = amp * (d.y or 0),
		z = amp * (d.z or 0),
		rx = amp * (d.rx or 0),
		ry = amp * (d.ry or 0),
		rz = amp * (d.rz or 0),
	}
	return { Corps = corps }, echelle
end

-- Geste du M1 d'un style : repos → clés (préparation) → coup (frappe, 0,12 s) → repos (0,3 s).
local function m1Geste(t: number, params: PoseParams, geste: GesteM1): (Pose, Echelle)
	local amp = amplitude(params)
	local post = posture(params)
	local prep = duree(params, DUREE_M1_PREP)
	local coup = prep + DUREE_M1_FRAPPE
	local fin = coup + DUREE_M1_RETOUR
	local temps: { number } = { 0 }
	local deltas: { Delta } = { REPOS }
	for _, cle in geste.cles do
		table.insert(temps, cle.u * prep)
		table.insert(deltas, cle.d)
	end
	table.insert(temps, coup)
	table.insert(deltas, geste.coup)
	table.insert(temps, fin)
	table.insert(deltas, REPOS)
	for i = 1, #temps - 1 do
		if t <= temps[i + 1] then
			local u = (t - temps[i]) / (temps[i + 1] - temps[i])
			-- Dernier tronçon (retour au repos) : la gelée dépasse le repos et rebondit au lieu de s'y poser.
			local k = if i == #temps - 1 then ressort(u) else lisse(u)
			return rendu(melange(deltas[i], deltas[i + 1], k), amp, post)
		end
	end
	return rendu(REPOS, amp, post)
end

-- Compétences du cône par variante : `P` = fin de la préparation, `Q` = frappe. `tourne` : un tour
-- complet du corps pendant la frappe. `vibre` : vibration du corps pendant la frappe.
type Variante = { P: Delta, Q: Delta?, tourne: boolean?, vibre: number? }

local CONES: { [string]: Variante } = {
	souffle = {
		P = { rx = 0.15, ex = 0.12, ey = 0.12, ez = 0.12 },
		Q = { rx = -0.08, z = -0.12, ey = 0.05 },
	},
	jet = {
		P = { z = 0.12, rx = 0.1, ey = -0.05 },
		Q = { z = -0.18, rx = -0.15, ey = -0.05, ez = 0.2 },
	},
	cri = { P = { rx = 0.25, ey = 0.1 }, Q = { rx = -0.2, ey = -0.05 }, vibre = 0.02 },
	onde = { P = { ey = 0.35, ex = -0.1, ez = -0.1 }, Q = { ey = -0.5, ex = 0.35, ez = 0.35 } },
	attrape = { P = { rx = -0.15, ez = 0.15, ex = -0.1 }, Q = { rx = -0.25, ry = 0.25, ex = 0.1 } },
	tourbillon = { P = { ey = -0.1, ex = 0.1 }, tourne = true },
	rayon = { P = { rx = -0.1, ez = 0.1 }, Q = { rx = -0.1, ez = 0.25, ex = -0.15 } },
}

local function coneVariante(
	anim: string,
	t: number,
	params: PoseParams,
	v: Variante
): (Pose, Echelle)
	local amp = amplitude(params)
	local post = posture(params)
	if anim == "cone_prepare" then
		return rendu(melange(REPOS, v.P, lisse(t / duree(params, DUREE_CONE_PREP))), amp, post)
	end
	local frappe = duree(params, DUREE_CONE_FRAPPE)
	if v.tourne then
		local pose, echelle = rendu(v.P, amp, post)
		pose.Corps.ry = TAU * clamp(t / frappe, 0, 1)
		return pose, echelle
	end
	local d = melange(v.P, v.Q or REPOS, lisse(t / frappe))
	if v.vibre then
		d.rz = (d.rz or 0) + v.vibre * math.sin(TAU * 12 * t)
	end
	return rendu(d, amp, post)
end

-- Charge par variante. Renvoie nil si la variante n'a pas de forme propre (ruée, inconnue) : le
-- comportement d'origine s'applique. Chaque forme part de la pose de fin de sa préparation.
local function chargeVariante(anim: string, t: number, params: PoseParams): (Pose?, Echelle?)
	local nom = params.variante
	if nom == nil then
		return nil, nil
	end
	local amp = amplitude(params)
	local post = posture(params)
	if anim == "charge_prepare" and nom == "plongeon" then
		-- Montée : le corps se dresse vers l'avant, en s'accroupissant comme la préparation d'origine.
		local e = lisse(t / duree(params, DUREE_CHARGE_PREP))
		return { Corps = { rx = 0.3 * amp * e } }, etireur(-e, amp, post)
	elseif anim == "charge" then
		if nom == "bond" then
			-- Bonds plus hauts, avec une vraie phase aérienne.
			local pose, echelle =
				bond(fraction(t / PERIODE_CHARGE + PHASE_CHARGE), HAUTEUR_CHARGE * 1.8, amp, post)
			pose.Corps.rx = -0.12 * amp
			return pose, echelle
		elseif nom == "roulade" then
			-- Le corps roule : tangage continu, un tour toutes les PERIODE_ROULADE secondes.
			local pose, echelle =
				bond(fraction(t / PERIODE_CHARGE + PHASE_CHARGE), HAUTEUR_CHARGE, amp, post)
			pose.Corps.rx = -0.12 * amp + TAU * t / PERIODE_ROULADE
			return pose, echelle
		elseif nom == "plongeon" then
			-- Piqué au milieu de chaque bond, remontée à la fin.
			local pose, echelle =
				bond(fraction(t / PERIODE_CHARGE + PHASE_CHARGE), HAUTEUR_CHARGE, amp, post)
			pose.Corps.rx = 0.3 * amp * math.cos(TAU * fraction(t / PERIODE_CHARGE))
			return pose, echelle
		end
	elseif anim == "charge_fin" and nom == "plongeon" then
		-- Le piqué s'achève au sol, nez bas, puis le corps se redresse.
		local e = lisse(t / duree(params, DUREE_CHARGE_FIN))
		return { Corps = { rx = -0.3 * amp * (1 - e) } }, etireur(-(1 - e), amp, post)
	end
	return nil, nil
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
	return pasAllure(
		fraction(t + params.phase),
		HAUTEUR_MARCHE,
		amplitude(params),
		posture(params),
		params.allure
	)
end

local function course(t: number, params: PoseParams): (Pose, Echelle)
	return pasAllure(
		fraction(t + params.phase),
		HAUTEUR_COURSE,
		amplitude(params),
		posture(params),
		params.allure
	)
end

-- Coup reçu : la gelée s'écrase d'un coup (hauteur ×0,72, largeur ×1,2 à l'impact), s'étire en rebondissant, puis
-- tremble une dernière fois. Le fondu court d'entrée (Performance.fonduBref) fait le reste du ressenti.
local REACTION_ECRASEMENT = 0.28
local REACTION_ELARGISSEMENT = 0.2
local REACTION_OSCILLATIONS = 1.75

local function reaction(t: number, params: PoseParams): (Pose, Echelle)
	local amp = amplitude(params)
	local k = clamp(t / DUREE_REACTION, 0, 1)
	local env = math.sin(PI * k)
	local ressortCoup = (1 - k) ^ 2 * math.cos(TAU * REACTION_OSCILLATIONS * k)
	local echelle = etireur(0, amp, posture(params))
	echelle.y *= 1 - REACTION_ECRASEMENT * amp * ressortCoup
	echelle.x *= 1 + REACTION_ELARGISSEMENT * amp * ressortCoup
	echelle.z *= 1 + REACTION_ELARGISSEMENT * amp * ressortCoup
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
	local geste = if params.style then GESTES_M1[params.style] else nil
	if geste then
		return m1Geste(t, params, geste)
	end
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
		local e = ressort((t - prep - DUREE_M1_FRAPPE) / DUREE_M1_RETOUR)
		local echelle = etireur(0, amp, post)
		echelle.y *= lerp(1 - 0.4 * amp, 1, e)
		echelle.x *= lerp(1 + 0.25 * amp, 1, e)
		echelle.z *= lerp(1 + 0.25 * amp, 1, e)
		return { Corps = { z = -0.12 * amp * (1 - e) } }, echelle
	end
end

-- Se aplatit (hauteur ×0,7, largeur ×1,2) et se penche vers l'avant, en tenant la pose.
local function chargePrepare(t: number, params: PoseParams): (Pose, Echelle)
	local pose, echelle = chargeVariante("charge_prepare", t, params)
	if pose and echelle then
		return pose, echelle
	end
	local amp = amplitude(params)
	local e = lisse(t / duree(params, DUREE_CHARGE_PREP))
	return { Corps = { rx = -0.12 * amp * e } }, etireur(-e, amp, posture(params))
end

-- Bonds rapides : le départ reprend la pose écrasée de charge_prepare.
local function charge(t: number, params: PoseParams): (Pose, Echelle)
	local pose, echelle = chargeVariante("charge", t, params)
	if pose and echelle then
		return pose, echelle
	end
	local amp = amplitude(params)
	local p = fraction(t / PERIODE_CHARGE + PHASE_CHARGE)
	local bondPose, bondEchelle = bond(p, HAUTEUR_CHARGE, amp, posture(params))
	bondPose.Corps.rx = -0.12 * amp
	return bondPose, bondEchelle
end

-- Freine en dérapant : repart de la pose de charge et revient au repos.
local function chargeFin(t: number, params: PoseParams): (Pose, Echelle)
	local pose, echelle = chargeVariante("charge_fin", t, params)
	if pose and echelle then
		return pose, echelle
	end
	local amp = amplitude(params)
	local e = lisse(t / duree(params, DUREE_CHARGE_FIN))
	return { Corps = { rx = -0.12 * amp * (1 - e) } }, etireur(-(1 - e), amp, posture(params))
end

-- Se gonfle et se tord vers l'arrière, avant le balayage.
local function conePrepare(t: number, params: PoseParams): (Pose, Echelle)
	local v = if params.variante then CONES[params.variante] else nil
	if v then
		return coneVariante("cone_prepare", t, params, v)
	end
	local amp = amplitude(params)
	local e = lisse(t / duree(params, DUREE_CONE_PREP))
	return { Corps = { ry = 0.5 * amp * e, rx = 0.12 * amp * e } },
		etireur(-0.5 * e, amp, posture(params))
end

-- Balayage : le corps tourne du côté opposé à la préparation (+0,5 vers -0,5 rad).
local function coneFrappe(t: number, params: PoseParams): (Pose, Echelle)
	local v = if params.variante then CONES[params.variante] else nil
	if v then
		return coneVariante("cone_frappe", t, params, v)
	end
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
