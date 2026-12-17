--!strict
-- Poses génériques pour les monstres pas encore articulés (bipèdes, insectes, araignées, crabes,
-- serpents, golems). Tout le mouvement est porté par « Racine » ; aucune secousse.
-- Pur calcul, sans API Roblox : testable avec Lune.
-- Unités : x, y, z en fraction de la hauteur ; angles en radians ; avant = -Z, haut = +Y.
-- rx positif lève l'avant (recul) ; rx négatif penche vers l'avant ; rz = roulis ; ry = lacet.
-- Marche et course : t en cycles (un cycle = une foulée complète). Les autres : t en secondes.
-- Les champs optionnels style, allure et variante modulent le geste du m1, le déplacement et les
-- compétences. Sans champ (ou valeur inconnue), le comportement est celui d'origine.

type Transform = { x: number?, y: number?, z: number?, rx: number?, ry: number?, rz: number? }
type Pose = { [string]: Transform }
type Echelle = { x: number, y: number, z: number }
type PoseParams = {
	amplitude: number,
	posture: number,
	phase: number,
	duree: number?,
	style: string?,
	allure: string?,
	variante: string?,
}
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

-- Multiplicateurs d'une allure. Identité : 1 pour les facteurs, 0 pour les ajouts.
type Allure = {
	amp: number, -- amplitude des pas
	bob: number, -- rebond vertical à chaque pas
	bas: number, -- abaissement constant du corps
	lat: number, -- balancement latéral
	roulis: number, -- roulis des pas
	lacet: number, -- lacet des pas
	tangage: number, -- tangage constant (négatif : avant bas)
	incl: number, -- inclinaison constante (roulis)
	asym: number, -- différence entre pas gauche et droit, 0 à 1
	rebond: number, -- impulsions verticales (phase aérienne)
	ondule: number, -- ondulation douce du corps
	trem: number, -- micro-vibrations
}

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

-- Allures : chaque clé donne un Allure complet ; les champs absents valent l'identité.
local function completer(t: { [string]: number }): Allure
	return {
		amp = t.amp or 1,
		bob = t.bob or 1,
		bas = t.bas or 0,
		lat = t.lat or 1,
		roulis = t.roulis or 1,
		lacet = t.lacet or 1,
		tangage = t.tangage or 0,
		incl = t.incl or 0,
		asym = t.asym or 0,
		rebond = t.rebond or 0,
		ondule = t.ondule or 0,
		trem = t.trem or 0,
	}
end

local IDENTITE: Allure = completer({})

local ALLURES: { [string]: Allure } = {
	standard = IDENTITE,
	-- Pas réguliers, diagonale légère : moins d'ampleur, rebond net.
	trot = completer({ amp = 0.75, bob = 1.4, roulis = 0.6, lacet = 0.5, lat = 0.8 }),
	-- Pas écrasés : balancement large, affaissement marqué à chaque appui.
	lourd = completer({ amp = 0.8, bob = 1.6, bas = -0.03, roulis = 1.3, lacet = 0.8, lat = 0.6 }),
	-- Corps bas, ondulant de part et d'autre.
	rampant = completer({
		amp = 0.6,
		bob = 0.5,
		bas = -0.09,
		ondule = 0.08,
		roulis = 0.6,
		lacet = 0.8,
		lat = 1.3,
	}),
	-- Impulsions verticales : le corps quitte le sol à chaque pas.
	bondissant = completer({ amp = 0.8, bob = 0, rebond = 0.1, tangage = 0.06, lat = 0.6 }),
	-- Presque pas de pas : corps qui glisse, inclinaison et ondulation douces.
	glissant = completer({
		amp = 0.5,
		bob = 0.1,
		incl = 0.06,
		ondule = 0.04,
		lacet = 0.6,
		lat = 0.5,
	}),
	-- Corps bas, pas courts et précis.
	furtif = completer({ amp = 0.55, bob = 0.5, bas = -0.06, roulis = 0.4, lacet = 0.3, lat = 0.7 }),
	-- Un côté plus court : pas alternés et inclinaison constante.
	boiteux = completer({ asym = 0.6, incl = 0.04, roulis = 1.2, lat = 1.2 }),
	-- Micro-vibrations (harmoniques entières : la boucle se raccorde).
	tremblant = completer({ trem = 0.012 }),
}

local function allureDe(nom: string?): Allure
	if nom == nil then
		return IDENTITE
	end
	return ALLURES[nom] or IDENTITE
end

-- Marche : transfert de poids latéral, roulis, petit lacet, léger enfoncement à chaque pas.
-- Enfoncement borné à 0,054 de la hauteur (amplitude plafonnée à 1,5).
local function marcheCorps(c: number, p: PoseParams, m: Allure): Transform
	local a = amplitude(p) * m.amp
	local l = lourdeur(p)
	local phi = TAU * p.phase
	local s = forme(TAU * c + phi, 1 + 2 * l)
	local bob = 0.018 * math.min(a, 1.5) * (1 + l) * m.bob
	local appui = 1 + m.asym * math.cos(TAU * c + phi)
	local creux = 1 - math.cos(2 * TAU * c + phi)
	return {
		x = 0.015 * a * s * m.lat,
		y = -0.5 * bob * creux * appui + m.bas + m.rebond * (math.abs(math.sin(PI * c + phi)) - 1),
		rx = m.tangage + m.trem * math.sin(TAU * 12 * c + phi),
		rz = 0.06 * a * s * m.roulis + m.incl + m.ondule * math.sin(TAU * c + phi),
		ry = 0.035 * a * math.cos(TAU * c + phi) * m.lacet,
	}
end

local function marche(c: number, p: PoseParams): Pose
	return { Racine = marcheCorps(c, p, allureDe(p.allure)) }
end

-- Course : corps penché (penche, négatif = avant bas), foulées plus marquées, lourdeur moindre.
local function courseCorps(c: number, p: PoseParams, penche: number, m: Allure): Transform
	local a = amplitude(p) * m.amp
	local l = 0.5 * lourdeur(p)
	local phi = TAU * p.phase
	local s = forme(TAU * c + phi, 1 + 2 * l)
	local bob = 0.03 * math.min(a, 1.5) * (1 + l) * m.bob
	local appui = 1 + m.asym * math.cos(TAU * c + phi)
	local creux = 1 - math.cos(2 * TAU * c + phi)
	return {
		x = 0.02 * a * s * m.lat,
		y = -0.5 * bob * creux * appui + m.bas + m.rebond * (math.abs(math.sin(PI * c + phi)) - 1),
		rx = penche * a + 0.03 * a * math.cos(2 * TAU * c + phi) + m.tangage + m.trem * math.sin(
			TAU * 12 * c + phi
		),
		rz = 0.09 * a * s * m.roulis + m.incl + m.ondule * math.sin(TAU * c + phi),
		ry = 0.05 * a * math.cos(TAU * c + phi) * m.lacet,
	}
end

local function course(c: number, p: PoseParams): Pose
	return { Racine = courseCorps(c, p, -0.14, allureDe(p.allure)) }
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

-- Gestes du m1 par style. Chacun part du repos, atteint le coup à 0,65 d (comme le geste de base)
-- et revient au repos à d. `elanEtFrappe` donne l'armement (0 à 1, pic à 0,4 d) et la frappe
-- (0 à 1, pic à 0,65 d).
local function echelle(x: number, y: number, z: number): Echelle
	return { x = x, y = y, z = z }
end

local function elanEtFrappe(t: number, d: number): (number, number)
	local s = lisse((t - 0.4 * d) / (0.25 * d))
	local elan = lisse(t / (0.4 * d)) * (1 - s)
	local frappe = s * (1 - lisse((t - 0.65 * d) / (0.35 * d)))
	return elan, frappe
end

-- Fenêtre croissante de a à b (0 avant, 1 après), et bosse sinusoïdale entre a et b.
local function monte(t: number, a: number, b: number): number
	return lisse((t - a) / (b - a))
end

local function bosse(t: number, a: number, b: number): number
	return math.sin(PI * math.clamp((t - a) / (b - a), 0, 1))
end

-- Retour au repos, de 0,65 d à d.
local function retour(t: number, d: number): number
	return lisse((t - 0.65 * d) / (0.35 * d))
end

-- Griffes : deux coups croisés, le premier vers la droite, le second en travers à l'impact.
local function griffes(t: number, d: number, a: number): (Pose, Echelle)
	local elan, frappe = elanEtFrappe(t, d)
	local premier = bosse(t, 0.2 * d, 0.45 * d)
	return {
		Racine = {
			rx = a * (0.14 * elan - 0.24 * frappe),
			z = a * (0.02 * elan - 0.12 * frappe),
			ry = a * (0.3 * premier - 0.35 * frappe),
			rz = a * (-0.1 * premier + 0.08 * frappe),
		},
	},
		echelle(1, 1, 1)
end

-- Morsure : recul de la tête, puis détente du cou vers l'avant (mâchoire : léger abaissement).
local function morsure(t: number, d: number, a: number): (Pose, Echelle)
	local elan = elanEtFrappe(t, d)
	local detente = monte(t, 0.45 * d, 0.65 * d) * (1 - retour(t, d))
	return {
		Racine = {
			rx = a * (0.3 * elan - 0.36 * detente),
			z = a * (0.03 * elan - 0.14 * detente),
			y = -0.02 * a * detente,
		},
	},
		echelle(1, 1, 1)
end

-- Écrasement : membres levés au-dessus, frappe verticale, corps affaissé à l'impact.
local function ecrasement(t: number, d: number, a: number): (Pose, Echelle)
	local elan, frappe = elanEtFrappe(t, d)
	return {
		Racine = {
			rx = a * (0.3 * elan - 0.1 * frappe),
			y = -0.06 * a * frappe,
		},
	},
		echelle(1 + 0.12 * frappe, 1 - 0.3 * frappe, 1 + 0.12 * frappe)
end

-- Coup de poing : jab avec rotation des épaules et transfert de poids latéral.
local function coupPoing(t: number, d: number, a: number): (Pose, Echelle)
	local elan, frappe = elanEtFrappe(t, d)
	return {
		Racine = {
			rx = a * (0.14 * elan - 0.24 * frappe),
			ry = a * (0.12 * elan - 0.3 * frappe),
			x = a * (-0.03 * elan + 0.05 * frappe),
		},
	},
		echelle(1, 1, 1)
end

-- Coup de queue : enroulement, puis fouet latéral ; le corps contre-tourne.
local function coupQueue(t: number, d: number, a: number): (Pose, Echelle)
	local elan, frappe = elanEtFrappe(t, d)
	return {
		Racine = {
			ry = a * (0.4 * elan - 0.5 * frappe),
			rz = a * (-0.1 * elan + 0.12 * frappe),
			rx = a * (0.05 * elan - 0.05 * frappe),
		},
	},
		echelle(1, 1, 1)
end

-- Corne : tête baissée pendant l'armement, puis relevé vif à l'impact.
local function corne(t: number, d: number, a: number): (Pose, Echelle)
	local elan = elanEtFrappe(t, d)
	local releve = monte(t, 0.45 * d, 0.65 * d) * (1 - retour(t, d))
	return {
		Racine = {
			rx = a * (-0.25 * elan + 0.35 * releve),
			y = -0.03 * a * elan,
		},
	},
		echelle(1, 1, 1)
end

-- Piqûre : aiguillon armé en arrière, puis estoc rapide vers l'avant.
local function piqure(t: number, d: number, a: number): (Pose, Echelle)
	local elan = elanEtFrappe(t, d)
	local estoc = monte(t, 0.35 * d, 0.65 * d) * (1 - retour(t, d))
	return {
		Racine = {
			rx = a * (0.18 * elan - 0.06 * estoc),
			z = a * (0.06 * elan - 0.14 * estoc),
		},
	},
		echelle(1, 1, 1)
end

-- Bec : deux plongées de la tête ; la seconde, plus profonde, touche à l'impact.
local function bec(t: number, d: number, a: number): (Pose, Echelle)
	local elan = elanEtFrappe(t, d)
	local coup1 = bosse(t, 0.15 * d, 0.42 * d)
	local coup2 = monte(t, 0.4 * d, 0.65 * d) * (1 - retour(t, d))
	return {
		Racine = {
			rx = a * (0.06 * elan - 0.22 * coup1 - 0.3 * coup2),
			y = -0.03 * a * coup2,
			z = -0.04 * a * coup2,
		},
	},
		echelle(1, 1, 1)
end

-- Lame : levée, puis tranchant en diagonale avec fente.
local function lame(t: number, d: number, a: number): (Pose, Echelle)
	local elan, frappe = elanEtFrappe(t, d)
	return {
		Racine = {
			rx = a * (0.2 * elan - 0.22 * frappe),
			rz = a * (0.2 * elan - 0.28 * frappe),
			ry = a * (0.1 * elan - 0.2 * frappe),
			x = 0.04 * a * frappe,
			z = a * (0.04 * elan - 0.14 * frappe),
		},
	},
		echelle(1, 1, 1)
end

-- Pince : pinces ouvertes (corps élargi), puis fermeture sèche à l'impact.
local function pince(t: number, d: number, a: number): (Pose, Echelle)
	local elan, frappe = elanEtFrappe(t, d)
	local ferme = monte(t, 0.45 * d, 0.65 * d) * (1 - retour(t, d))
	return {
		Racine = { rx = a * (0.1 * elan - 0.2 * frappe) },
	},
		echelle(1 + 0.18 * elan - 0.2 * ferme, 1 - 0.02 * ferme, 1 + 0.06 * ferme)
end

-- Tentacule : lanière sinueuse qui s'enroule le long de la durée, puis fouette vers l'avant.
local function tentacule(t: number, d: number, a: number): (Pose, Echelle)
	local elan, frappe = elanEtFrappe(t, d)
	local env = math.sin(PI * math.clamp(t / d, 0, 1))
	local onde = TAU * 1.5 * t / d
	return {
		Racine = {
			ry = a * 0.3 * math.sin(onde) * env,
			rz = a * 0.12 * math.sin(onde + PI / 2) * env,
			rx = a * (0.14 * elan - 0.2 * frappe),
			z = a * (0.02 * elan - 0.1 * frappe),
		},
	},
		echelle(1, 1, 1)
end

-- Crachat : le corps gonfle, puis la tête est projetée vers l'avant.
local function crachat(t: number, d: number, a: number): (Pose, Echelle)
	local elan, frappe = elanEtFrappe(t, d)
	return {
		Racine = {
			rx = a * (0.1 * elan - 0.32 * frappe),
			z = a * (0.02 * elan - 0.14 * frappe),
		},
	},
		echelle(
			1 + 0.15 * elan - 0.05 * frappe,
			1 + 0.1 * elan - 0.1 * frappe,
			1 + 0.15 * elan - 0.05 * frappe
		)
end

local GESTES_M1: { [string]: (number, number, number) -> (Pose, Echelle) } = {
	griffes = griffes,
	morsure = morsure,
	ecrasement = ecrasement,
	coup_poing = coupPoing,
	coup_queue = coupQueue,
	corne = corne,
	piqure = piqure,
	bec = bec,
	lame = lame,
	pince = pince,
	tentacule = tentacule,
	crachat = crachat,
}

-- Élan : préparation (recul), frappe (fente vers l'avant, le corps s'écrase), retour au repos.
-- Renvoie aussi l'écrasement du corps à l'impact. Un style connu remplace ce geste.
local function m1(t: number, p: PoseParams): (Pose, Echelle)
	local a = amplitude(p)
	local d = p.duree or DUREE_DEFAUT.m1
	local geste = if p.style ~= nil then GESTES_M1[p.style] else nil
	if geste ~= nil then
		return geste(t, d, a)
	end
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
-- Variantes : bond (accroupi), roulade (corps enroulé sur le côté), plongeon (cabré).
local function chargePrepare(t: number, p: PoseParams): Pose
	local a = amplitude(p)
	local k = lisse(t / (p.duree or DUREE_DEFAUT.charge_prepare))
	local variante = p.variante
	if variante == "bond" then
		return { Racine = { y = -0.14 * a * k, rx = -0.12 * a * k } }
	elseif variante == "roulade" then
		return { Racine = { y = -0.06 * a * k, rz = 0.2 * a * k } }
	elseif variante == "plongeon" then
		return { Racine = { rx = 0.2 * a * k } }
	end
	return { Racine = { y = -0.05 * a * k, rx = -0.1 * a * k, rz = 0.05 * a * k } }
end

-- Charge : boucle de PERIODE_CHARGE. Variantes : bond (saut avec phase aérienne), roulade (tonneau
-- continu, un tour par période), plongeon (cabré puis piqué).
local function charge(t: number, p: PoseParams): Pose
	local a = amplitude(p)
	local c = t / PERIODE_CHARGE
	local r = courseCorps(c, p, -0.24, IDENTITE)
	local variante = p.variante
	if variante == "bond" then
		r.y = (r.y or 0) + 0.1 * a * math.abs(math.sin(PI * c))
	elseif variante == "roulade" then
		r.rx = (r.rx or 0) + TAU * c
	elseif variante == "plongeon" then
		r.rx = (r.rx or 0) + 0.3 * a * math.cos(TAU * c)
	end
	return { Racine = r }
end

-- Freinage après charge : le corps se cabre et glisse vers l'arrière (0,6 s).
-- Variantes : bond (rebond à la réception), roulade (roulis qui se poursuit), plongeon (cabré net).
local function chargeFin(t: number, p: PoseParams): Pose
	local a = amplitude(p)
	local k = lisse(t / 0.6)
	local variante = p.variante
	if variante == "bond" then
		return { Racine = { y = -0.1 * a * math.sin(PI * k), rx = 0.18 * a * k, z = 0.03 * a * k } }
	elseif variante == "roulade" then
		return { Racine = { rx = 0.18 * a * k, rz = 0.25 * a * k, z = 0.03 * a * k } }
	elseif variante == "plongeon" then
		return { Racine = { rx = 0.3 * a * k, z = 0.03 * a * k } }
	end
	return { Racine = { rx = 0.18 * a * k, z = 0.03 * a * k } }
end

-- Préparation du cône : le corps se tord dans le sens opposé et se couche légèrement.
-- Variantes : souffle (poitrine gonflée, tête relevée), jet (recul), cri (tête en arrière, vibration),
-- onde (montée), attrape (torse penché, bras tendu), rayon (pose tendue).
local function conePrepare(t: number, p: PoseParams): (Pose, Echelle?)
	local a = amplitude(p)
	local k = lisse(t / (p.duree or DUREE_DEFAUT.cone_prepare))
	local variante = p.variante
	if variante == "souffle" then
		return { Racine = { rx = 0.18 * a * k } }, echelle(1 + 0.1 * k, 1 + 0.12 * k, 1 + 0.1 * k)
	elseif variante == "jet" then
		return { Racine = { rx = 0.22 * a * k, z = 0.05 * a * k } }
	elseif variante == "cri" then
		local vibre = 0.012 * a * k * math.sin(TAU * t / 0.06)
		return { Racine = { rx = 0.2 * a * k + vibre, x = 0.5 * vibre } }
	elseif variante == "onde" then
		return { Racine = { rx = 0.2 * a * k } }
	elseif variante == "attrape" then
		return { Racine = { rx = -0.22 * a * k, z = -0.06 * a * k } }
	elseif variante == "rayon" then
		return { Racine = { rx = -0.12 * a * k, z = -0.04 * a * k } }
	end
	return { Racine = { ry = -0.35 * a * k, rz = 0.06 * a * k } }
end

-- Balayage du cône : le corps tourne de la préparation vers le côté opposé.
-- Variantes : souffle (projection, bouche ouverte), jet (projection), cri (vibration), onde (tassement
-- à deux membres), attrape (fermeture des bras), tourbillon (un tour complet), rayon (pose fixe).
local function coneFrappe(t: number, p: PoseParams): (Pose, Echelle?)
	local a = amplitude(p)
	local duree = p.duree or DUREE_DEFAUT.cone_frappe
	local u = lisse(t / duree)
	local variante = p.variante
	if variante == "souffle" then
		return {
			Racine = {
				rx = a * (0.18 * (1 - u) - 0.35 * u),
				z = -0.08 * a * u,
				ry = 0.25 * a * u,
			},
		},
			echelle(1 + 0.1 * (1 - u), 1 + 0.12 * (1 - u), 1 + 0.1 * (1 - u))
	elseif variante == "jet" then
		return {
			Racine = {
				rx = a * (0.22 * (1 - u) - 0.3 * u),
				z = a * (0.05 * (1 - u) - 0.1 * u),
			},
		}
	elseif variante == "cri" then
		local vibre = 0.012 * a * math.sin(TAU * t / 0.05)
		return { Racine = { rx = a * (0.2 * (1 - u) - 0.25 * u) + vibre, x = 0.5 * vibre } }
	elseif variante == "onde" then
		return {
			Racine = { rx = a * (0.2 * (1 - u) - 0.3 * u), y = -0.07 * a * u },
		},
			echelle(1 + 0.1 * u, 1 - 0.25 * u, 1 + 0.1 * u)
	elseif variante == "attrape" then
		return {
			Racine = { rx = -0.22 * a, z = -0.06 * a, rz = 0.12 * a * u },
		},
			echelle(1 - 0.15 * u, 1, 1 - 0.05 * u)
	elseif variante == "tourbillon" then
		return {
			Racine = {
				ry = -0.35 * a + TAU * math.clamp(t / duree, 0, 1),
				rz = 0.06 * a,
			},
		}
	elseif variante == "rayon" then
		return { Racine = { rx = -0.12 * a, z = -0.04 * a - 0.08 * a * u } }
	end
	return {
		Racine = {
			ry = a * (-0.35 * (1 - u) + 0.6 * u),
			x = 0.04 * a * math.sin(PI * u),
			rz = 0.06 * a * (1 - u) + 0.02 * a * math.sin(PI * u),
		},
	}
end

local SAMPLERS: { [string]: (number, PoseParams) -> (Pose, Echelle?) } = {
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

-- marche et course reçoivent un nombre de cycles : `marche` est appelé avec t en cycles.
function Generique.sample(anim: AnimName, t: number, params: PoseParams): (Pose, Echelle?)
	return SAMPLERS[anim](t, params)
end

function Generique.foulee(anim: AnimName, hauteur: number): number
	return (FOULEE[anim] or 0) * hauteur
end

return Generique
