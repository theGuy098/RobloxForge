--!strict
-- Poses du morphotype Volant (document « PNJ et monstres », §6.2).
-- Pur calcul, sans API Roblox : testable avec Lune.
-- Unités : x, y, z en fraction de la hauteur ; angles en radians ; avant = -Z, haut = +Y.
-- rz positif lève l'aile droite (+X) et baisse la gauche (-X).
-- Marche : un battement par cycle. Course et charge : deux battements par cycle, corps penché vers l'avant.
-- Le mouvement du corps est écrit à la fois sur « Corps » et sur « Racine » (les modèles pas encore
-- articulés n'ont que Racine) : le moteur n'en applique qu'un selon le modèle.
-- Le squelette n'a que Corps, Tete, ailes, bouts d'ailes et serres : les gestes s'expriment avec ceux-là.
-- Allure (marche, course) : battements, amplitude, tangage et roulis (ALLURES, volPlane).
-- Style du m1 : geste propre (M1_STYLES). Variante de cône et de charge : retouche du geste de base.
-- Sans style, allure ni variante (ou avec une valeur inconnue), le rendu est celui d'origine.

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

-- Modulation d'une allure : tous les champs sont optionnels (valeur neutre par défaut).
type Allure = {
	ampl: number?, -- amplitude des ailes
	bob: number?, -- rebond vertical du corps
	bas: number?, -- corps abaissé (en fraction de a)
	tangage: number?, -- inclinaison avant ajoutée (en fraction de a)
	roulis: number?, -- roulis du corps, une fois par cycle (en fraction de a)
	penchee: number?, -- inclinaison latérale constante (en fraction de a)
	decal: number?, -- décalage de l'aile gauche sur le battement (fraction de battement)
	asym: number?, -- réduction de l'aile gauche (0 : symétrique)
	bat: number?, -- battements par battement de base (2 : voletage saccadé)
	vib: number?, -- tremblement rapide des ailes (fraction de a)
	planer: boolean?, -- vol plané : ailes presque à plat, sans battement
}

-- Geste du m1 découpé : bosses et phases calculées une fois, passées au style.
type Cadre = {
	t: number,
	d: number,
	a: number,
	base: number,
	w: number,
	r: number,
	env: number,
	A: number,
	F: number,
}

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

-- Allures de déplacement (marche et course). Une allure absente (standard, inconnue) donne le vol de base.
local ALLURES: { [string]: Allure } = {
	lourd = { ampl = 1.3, bob = 1.5, roulis = 0.05 },
	trot = { ampl = 0.85, bob = 0.8, roulis = 0.03, decal = 0.5 },
	rampant = { ampl = 0.6, bob = 0.6, bas = -0.04, tangage = 0.08, roulis = 0.07, decal = 0.25 },
	bondissant = { ampl = 1.1, bob = 2.5, tangage = -0.05, bat = 2 },
	glissant = { planer = true },
	furtif = { ampl = 0.7, bob = 0.5, bas = -0.03, tangage = 0.05 },
	boiteux = { asym = 0.5, decal = 0.25, penchee = 0.07 },
	tremblant = { vib = 0.25 },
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

-- Durée d'un geste, jamais nulle (les phases et les bosses la divisent).
local function duree(p: PoseParams, defaut: number): number
	return math.max(p.duree or defaut, 0.02)
end

-- Bosse lisse : 1 à `centre`, 0 à partir de `largeur` de part et d'autre.
local function bosse(t: number, centre: number, largeur: number): number
	return lisse(1 - math.abs(t - centre) / largeur)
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

-- Ajoute une valeur à un champ d'une articulation (la crée si besoin). Corps et Racine restent liés.
local function ajouter(pose: Pose, nom: string, champ: string, valeur: number)
	local tr: any = pose[nom] or {}
	tr[champ] = (tr[champ] or 0) + valeur
	pose[nom] = tr
	if nom == "Corps" then
		pose.Racine = tr
	end
end

-- Remet à zéro la valeur courante d'un champ d'une articulation.
local function figer(pose: Pose, nom: string, champ: string)
	local tr: any = pose[nom]
	local courant = if tr ~= nil then tr[champ] or 0 else 0
	ajouter(pose, nom, champ, -courant)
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

-- Vol d'une allure qui bat des ailes : même découpage que `vol`, modulé par les champs de l'allure.
local function volAllure(
	c: number,
	p: PoseParams,
	battements: number,
	penche: number,
	m: Allure
): Pose
	local a = amplitude(p)
	local bat = battements * (m.bat or 1)
	local u = fraction(bat * c + p.phase)
	local uG = fraction(u + (m.decal or 0))
	local aD = a * (m.ampl or 1)
	local aG = aD * (1 - (m.asym or 0))
	local tangage = (m.tangage or 0) * a
	local vib = (m.vib or 0) * a * math.sin(TAU * 6 * bat * c + TAU * p.phase)
	local pose: Pose = {}
	corps(pose, {
		y = base(p) + (m.bas or 0) * a + 0.03 * a * (m.bob or 1) * portance(u) + 0.01 * vib,
		rx = penche * a + tangage,
		rz = (m.roulis or 0) * a * math.sin(TAU * battements * c) + (m.penchee or 0) * a,
	})
	pose.AileG = { rz = -battement(uG) * 0.85 * aG + 0.35 * vib }
	pose.AileD = { rz = battement(u) * 0.85 * aD + 0.35 * vib }
	pose.BoutAileG = { rz = -battement(fraction(uG - RETARD_POINTE)) * 0.5 * aG }
	pose.BoutAileD = { rz = battement(fraction(u - RETARD_POINTE)) * 0.5 * aD }
	pose.Tete = { rx = -0.5 * (penche * a + tangage) }
	return pose
end

-- Vol plané : ailes presque à plat, ondulation lente du corps et inclinaison douce.
local function volPlane(c: number, p: PoseParams, battements: number, penche: number): Pose
	local a = amplitude(p)
	local phi = TAU * p.phase
	local onde = math.sin(TAU * battements * c + phi)
	local pose: Pose = {}
	corps(pose, {
		y = base(p) + 0.015 * a * onde,
		rx = 0.5 * penche * a,
		rz = 0.05 * a * math.sin(TAU * c + phi),
	})
	local f = 0.05 + 0.04 * onde
	ailes(pose, f, f, a)
	pose.Tete = { rx = -0.25 * penche * a }
	return pose
end

-- Déplacement (marche, course) : vol de base, ou vol de l'allure demandée.
local function deplacement(c: number, p: PoseParams, battements: number, penche: number): Pose
	local nom = p.allure
	local m = if nom ~= nil then ALLURES[nom] else nil
	if m == nil then
		return vol(c, p, battements, penche)
	elseif m.planer then
		return volPlane(c, p, battements, penche)
	end
	return volAllure(c, p, battements, penche, m)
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

-- Phases du m1 sur une durée d : w = préparation (0 à 0,4 d), s = élan puis frappe (0,4 à 0,65 d),
-- r = retour (0,65 à d). Renvoie w, s, r, bras levés (armee) et coup (frappe, maximal à 0,65 d).
local function phases(t: number, d: number): (number, number, number, number, number)
	local w = lisse(t / (0.4 * d))
	local s = lisse((t - 0.4 * d) / (0.25 * d))
	local r = lisse((t - 0.65 * d) / (0.35 * d))
	return w, s, r, w * (1 - s), s * (1 - r)
end

-- Coup de serre : préparation (ailes levées, corps qui recule), frappe (piqué vers l'avant), retour.
local function m1(t: number, p: PoseParams): Pose
	local a = amplitude(p)
	local _, _, _, armee, frappe = phases(t, duree(p, DUREE_DEFAUT.m1))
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

-- Styles du m1. Chacun part du même découpage (Cadre) : la frappe la plus forte tombe à 0,65 d,
-- et tout revient au repos à d (les termes sont nuls à t = d). N'utilise que les articulations du squelette.
local M1_STYLES: { [string]: (Cadre) -> (Pose, Echelle?) } = {
	-- Deux coups de serre croisés : la serre droite frappe, puis la gauche, torse en contre-rotation.
	griffes = function(c: Cadre): (Pose, Echelle?)
		local a, A, F, d, t = c.a, c.A, c.F, c.d, c.t
		local g1 = bosse(t, 0.4 * d, 0.3 * d)
		local g2 = bosse(t, 0.65 * d, 0.3 * d)
		local pose: Pose = {}
		corps(pose, {
			y = c.base + 0.02 * a * A,
			rx = -0.06 * a * (g1 + g2),
			rz = 0.14 * a * (g1 - g2),
		})
		ailes(pose, A - F, A - F, a)
		pose.SerreD = { rx = 0.3 * a * A - 0.5 * a * g1 }
		pose.SerreG = { rx = 0.3 * a * A - 0.5 * a * g2 }
		return pose, nil
	end,
	-- Recul de la tête, puis détente du cou vers l'avant. La mâchoire n'a pas d'articulation :
	-- l'ouverture est portée par le renversement de la tête.
	morsure = function(c: Cadre): (Pose, Echelle?)
		local a, A, F = c.a, c.A, c.F
		local pose: Pose = {}
		corps(pose, { y = c.base + 0.02 * a * A, rx = -0.05 * a * F })
		ailes(pose, 0.3 * A, 0.3 * A, a)
		pose.Tete = { rx = 0.45 * a * A - 0.75 * a * F, z = -0.2 * a * F }
		return pose, nil
	end,
	-- Ailes et serres levées au-dessus, puis frappe verticale des ailes et affaissement du corps.
	ecrasement = function(c: Cadre): (Pose, Echelle?)
		local a, A, F = c.a, c.A, c.F
		local f = 0.9 * A - F
		local pose: Pose = {}
		corps(pose, { y = c.base + 0.03 * a * A - 0.07 * a * F })
		ailes(pose, f, f, a)
		pose.SerreG = { rx = 0.3 * a * A }
		pose.SerreD = { rx = 0.3 * a * A }
		return pose, nil
	end,
	-- Jab de l'aile droite, épaules qui tournent, poids transféré vers l'avant.
	coup_poing = function(c: Cadre): (Pose, Echelle?)
		local a, A, F = c.a, c.A, c.F
		local pose: Pose = {}
		corps(pose, {
			y = c.base - 0.02 * a * F,
			z = -0.1 * a * F,
			ry = 0.1 * a * A - 0.35 * a * F,
		})
		pose.AileD = { rx = 0.3 * a * A - 0.7 * a * F, rz = 0.5 * a * A }
		pose.AileG = { rx = 0.1 * a * F, rz = -0.3 * a * A }
		pose.BoutAileD = { rz = 0.3 * a * A }
		pose.BoutAileG = { rz = -0.2 * a * A }
		return pose, nil
	end,
	-- Pas de queue : enroulement du corps (lacet), puis fouet latéral des bouts d'ailes,
	-- la tête tournant en sens inverse.
	coup_queue = function(c: Cadre): (Pose, Echelle?)
		local a, A, F = c.a, c.A, c.F
		local pose: Pose = {}
		-- Corps entier : il se cabre et recule à l'annonce (tangage, un pas en arrière), puis plonge vers l'avant en
		-- tournant sur lui-même pour que la queue fouette.
		corps(pose, {
			y = c.base + 0.04 * a * A - 0.05 * a * F,
			z = 0.05 * a * A - 0.12 * a * F,
			rx = 0.16 * a * A - 0.28 * a * F,
			ry = 0.45 * a * A - 0.6 * a * F,
		})
		ailes(pose, 0.2 * A, 0.2 * A, a)
		pose.Tete = { ry = -0.35 * a * A + 0.4 * a * F }
		pose.BoutAileD = { ry = 0.5 * a * A - 0.7 * a * F }
		pose.BoutAileG = { ry = -0.5 * a * A + 0.7 * a * F }
		return pose, nil
	end,
	-- Tête baissée, puis relevée d'un coup.
	corne = function(c: Cadre): (Pose, Echelle?)
		local a, A, F = c.a, c.A, c.F
		local pose: Pose = {}
		corps(pose, { y = c.base + 0.02 * a * A + 0.03 * a * F, rx = 0.05 * a * F })
		ailes(pose, A - F, A - F, a)
		pose.Tete = { rx = -0.6 * a * A + 0.8 * a * F }
		return pose, nil
	end,
	-- Aiguillon armé vers l'arrière (tête tirée en arrière), puis estoc rapide vers l'avant.
	piqure = function(c: Cadre): (Pose, Echelle?)
		local a, A, F, t, d = c.a, c.A, c.F, c.t, c.d
		local estoc = bosse(t, 0.65 * d, 0.25 * d)
		local pose: Pose = {}
		corps(pose, { y = c.base, z = -0.03 * a * estoc })
		ailes(pose, A - F, A - F, a)
		pose.Tete = { z = 0.08 * a * A - 0.12 * a * estoc, rx = -0.1 * a * estoc }
		return pose, nil
	end,
	-- Picorage : la tête plonge deux fois, la seconde à l'impact.
	bec = function(c: Cadre): (Pose, Echelle?)
		local a, A, t, d = c.a, c.A, c.t, c.d
		local plonge1 = bosse(t, 0.4 * d, 0.15 * d)
		local plonge2 = bosse(t, 0.65 * d, 0.15 * d)
		local pose: Pose = {}
		corps(pose, { y = c.base })
		ailes(pose, 0.2 * A, 0.2 * A, a)
		pose.Tete = { rx = -0.55 * a * (plonge1 + plonge2), z = -0.1 * a * plonge2 }
		return pose, nil
	end,
	-- Aile droite levée, puis tranchant en diagonale avec fente du corps.
	lame = function(c: Cadre): (Pose, Echelle?)
		local a, A, F = c.a, c.A, c.F
		local pose: Pose = {}
		corps(pose, { y = c.base - 0.03 * a * F, z = -0.12 * a * F, ry = -0.2 * a * F })
		pose.AileD = { rx = -0.4 * a * F, rz = 0.85 * a * A - 0.9 * a * F }
		pose.AileG = { rz = -0.3 * a * A }
		pose.BoutAileD = { rz = 0.4 * a * A - 0.4 * a * F }
		pose.BoutAileG = { rz = -0.2 * a * A }
		return pose, nil
	end,
	-- Serres ouvertes, puis fermeture sèche (la fermeture est une bosse courte à 0,65 d).
	pince = function(c: Cadre): (Pose, Echelle?)
		local a, t, d, r, w = c.a, c.t, c.d, c.r, c.w
		local clo = bosse(t, 0.65 * d, 0.12 * d)
		local ouvert = w * (1 - clo) * (1 - r)
		local pose: Pose = {}
		corps(pose, { y = c.base })
		ailes(pose, c.A - c.F, c.A - c.F, a)
		pose.SerreD = { rz = 0.5 * a * ouvert, rx = -0.4 * a * clo }
		pose.SerreG = { rz = -0.5 * a * ouvert, rx = -0.4 * a * clo }
		return pose, nil
	end,
	-- Lanière sinueuse : une onde parcourt les bouts d'ailes et le corps, enveloppe nulle au repos.
	tentacule = function(c: Cadre): (Pose, Echelle?)
		local a, F, t, d, env = c.a, c.F, c.t, c.d, c.env
		local onde = env * math.sin(TAU * 1.5 * t / d)
		local pose: Pose = {}
		corps(pose, { y = c.base, z = -0.1 * a * F, rz = 0.1 * a * onde })
		pose.Tete = { ry = -0.25 * a * onde }
		pose.BoutAileG = { rz = 0.5 * a * onde }
		pose.BoutAileD = { rz = -0.5 * a * onde }
		return pose, nil
	end,
	-- Corps gonflé (échelle), puis tête projetée vers l'avant et vers le bas.
	crachat = function(c: Cadre): (Pose, Echelle?)
		local a, A, F = c.a, c.A, c.F
		local pose: Pose = {}
		corps(pose, { y = c.base })
		ailes(pose, 0.3 * A, 0.3 * A, a)
		pose.Tete = { z = -0.2 * a * F, rx = -0.35 * a * F + 0.2 * a * A }
		local echelle: Echelle = { x = 1 + 0.08 * A, y = 1 + 0.05 * A, z = 1 + 0.08 * A }
		return pose, echelle
	end,
}

-- Variantes de cône, par-dessus le geste de base (conePrepare, coneFrappe). Renvoie une échelle si besoin.
-- « balayage » (et toute valeur inconnue) : le geste de base.
local function coneVariante(anim: string, t: number, p: PoseParams, pose: Pose): Echelle?
	local a = amplitude(p)
	local variante = p.variante
	if anim == "cone_prepare" then
		local k = lisse(t / (p.duree or DUREE_DEFAUT.cone_prepare))
		if variante == "souffle" then
			ajouter(pose, "Tete", "rx", 0.3 * a * k)
			return { x = 1 + 0.05 * k, y = 1 + 0.04 * k, z = 1 + 0.05 * k }
		elseif variante == "jet" then
			ajouter(pose, "Corps", "z", 0.08 * a * k)
		elseif variante == "cri" then
			ajouter(pose, "Tete", "rx", 0.5 * a * k)
			ajouter(pose, "Corps", "y", 0.008 * a * k * math.sin(TAU * 16 * t))
		elseif variante == "onde" then
			ajouter(pose, "Corps", "y", 0.04 * a * k)
			ailes(pose, 0.8 * k, 0.8 * k, a)
		elseif variante == "attrape" then
			ajouter(pose, "Corps", "rx", -0.15 * a * k)
			pose.SerreD = { rx = -0.4 * a * k, rz = 0.4 * a * k }
			pose.SerreG = { rx = -0.4 * a * k, rz = -0.4 * a * k }
		elseif variante == "rayon" then
			figer(pose, "Corps", "ry")
			figer(pose, "Tete", "ry")
			ajouter(pose, "Tete", "rx", -0.2 * a * k)
			pose.SerreD = { rx = -0.9 * a * k }
		end
	elseif anim == "cone_frappe" then
		local u = lisse(t / (p.duree or DUREE_DEFAUT.cone_frappe))
		if variante == "souffle" then
			ajouter(pose, "Tete", "rx", 0.3 * a * (1 - u) - 0.2 * a * u)
			ajouter(pose, "Tete", "z", -0.35 * a * u)
			return { x = 1 + 0.05 * (1 - u), y = 1 + 0.04 * (1 - u), z = 1 + 0.05 * (1 - u) }
		elseif variante == "jet" then
			ajouter(pose, "Corps", "z", 0.08 * a * (1 - u) - 0.12 * a * u)
		elseif variante == "cri" then
			ajouter(pose, "Tete", "rx", 0.5 * a * (1 - u) - 0.4 * a * u)
			ajouter(pose, "Corps", "y", 0.008 * a * math.sin(TAU * 16 * t))
		elseif variante == "onde" then
			ajouter(pose, "Corps", "y", 0.04 * a * (1 - u) - 0.08 * a * u)
			local f = 0.8 * (1 - u) - 1.0 * u
			ailes(pose, f, f, a)
		elseif variante == "attrape" then
			ajouter(pose, "Corps", "rx", -0.15 * a)
			pose.SerreD = { rx = -0.4 * a, rz = 0.4 * a * (1 - u) }
			pose.SerreG = { rx = -0.4 * a, rz = -0.4 * a * (1 - u) }
		elseif variante == "tourbillon" then
			-- Un tour complet de lacet sur la durée de la frappe.
			ajouter(
				pose,
				"Corps",
				"ry",
				TAU * math.clamp(t / (p.duree or DUREE_DEFAUT.cone_frappe), 0, 1)
			)
		elseif variante == "rayon" then
			figer(pose, "Corps", "ry")
			figer(pose, "Tete", "ry")
			ajouter(pose, "Tete", "rx", -0.2 * a)
			pose.SerreD = { rx = -0.9 * a }
		end
	end
	return nil
end

-- Variantes de charge (bond, roulade, plongeon), par-dessus le geste de base. « ruee » : le geste de base.
local function chargeVariante(anim: string, t: number, p: PoseParams, pose: Pose)
	local a = amplitude(p)
	local variante = p.variante
	if anim == "charge_prepare" then
		local k = lisse(t / (p.duree or DUREE_DEFAUT.charge_prepare))
		if variante == "bond" then
			ajouter(pose, "Corps", "y", -0.06 * a * k)
		elseif variante == "roulade" then
			ajouter(pose, "Corps", "rx", -0.2 * a * k)
		elseif variante == "plongeon" then
			ajouter(pose, "Corps", "rx", 0.35 * a * math.sin(PI * k))
		end
	elseif anim == "charge" then
		if variante == "bond" then
			-- Une impulsion par période, avec phase aérienne ; nulle aux bornes (boucle raccordée).
			local phase = fraction(t / PERIODE_CHARGE)
			ajouter(pose, "Corps", "y", 0.1 * a * math.sin(PI * phase) ^ 2)
		elseif variante == "roulade" then
			-- Tangage continu : un tour par période.
			ajouter(pose, "Corps", "rx", TAU * t / PERIODE_CHARGE)
		elseif variante == "plongeon" then
			ajouter(pose, "Corps", "rx", -0.45 * a)
			pose.AileG = { rz = -0.25 * a }
			pose.AileD = { rz = 0.25 * a }
			pose.BoutAileG = { rz = -0.1 * a }
			pose.BoutAileD = { rz = 0.1 * a }
		end
	elseif anim == "charge_fin" then
		local k = lisse(t / 0.6)
		if variante == "bond" then
			ajouter(pose, "Corps", "y", -0.05 * a * (1 - k))
		elseif variante == "roulade" then
			ajouter(pose, "Corps", "rx", TAU * 0.25 * (1 - k))
		elseif variante == "plongeon" then
			ajouter(pose, "Corps", "rx", -0.45 * a * (1 - k))
		end
	end
end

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
		return deplacement(t, p, 1, 0)
	end,
	course = function(t: number, p: PoseParams): Pose
		return deplacement(t, p, 2, -0.22)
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
	local style = params.style
	local geste = if style ~= nil then M1_STYLES[style] else nil
	if anim == "m1" and geste ~= nil then
		local d = duree(params, DUREE_DEFAUT.m1)
		local w, _, r, armee, frappe = phases(t, d)
		return geste({
			t = t,
			d = d,
			a = amplitude(params),
			base = base(params),
			w = w,
			r = r,
			env = w * (1 - r),
			A = armee,
			F = frappe,
		})
	end
	local pose = SAMPLERS[anim](t, params)
	if params.variante == nil then
		return pose
	end
	if anim == "cone_prepare" or anim == "cone_frappe" then
		return pose, coneVariante(anim, t, params, pose)
	end
	chargeVariante(anim, t, params, pose)
	return pose
end

function Volant.foulee(anim: AnimName, hauteur: number): number
	return (FOULEE[anim] or 0) * hauteur
end

return Volant
