--!strict
-- Allures de la monture et pose du cavalier. Calcul pur, sans API Roblox : MontureAffichage l'applique
-- aux Motor6D, tools/montures/planche_cavalier la dessine.
-- La monture reprend les poses « Quadrupede » du bestiaire (x, y, z en fraction de la hauteur) ; le cavalier
-- est un R15 (rotations en radians, y en studs). Avant -Z ; rx positif avance un membre et cabre un buste.

local Poses = require("../monstres/Poses")
local Rigs = require("../../data/montures/RigsMontures")

export type Transform =
	{ x: number?, y: number?, z: number?, rx: number?, ry: number?, rz: number? }
export type Pose = { [string]: Transform }
export type Allure = "arret" | "pas" | "trot" | "galop" | "saut"

-- Ce que l'animation garde d'une image à l'autre.
export type Etat = {
	allure: Allure,
	avant: Allure,
	melange: number, -- 0 : encore `avant`, 1 : tout à `allure`
	cycles: number, -- foulées cumulées : les sabots suivent la distance parcourue
	horloge: number,
	appui: number, -- secondes depuis la réception d'un saut (amorti)
}

local Allures = {}

local TAU = 2 * math.pi

-- Seuils (studs/s). La marge évite de papillonner entre deux allures.
Allures.SEUIL_ARRET = 0.6
Allures.SEUIL_TROT = 11
Allures.SEUIL_GALOP = 21
Allures.MARGE = 1.2
Allures.FONDU = 0.25

-- Monture modélisée utilisée pour les montures qui ne le sont pas encore, à l'échelle indiquée.
Allures.REMPLACEMENTS = {
	etalon_de_mareval = { rig = "jument_des_plaines", echelle = 1.08 },
	chameau_des_dunes = { rig = "mule_de_bat", echelle = 1.2 },
	loup_des_futaies = { rig = "jument_des_plaines", echelle = 0.75 },
	bete_des_neiges = { rig = "mule_de_bat", echelle = 1.25 },
	lezard_de_brasillon = { rig = "jument_des_plaines", echelle = 0.85 },
	buffle_des_tourbieres = { rig = "mule_de_bat", echelle = 1.15 },
} :: { [string]: { rig: string, echelle: number } }

-- Squelette et échelle d'une monture. Identifiant inconnu : la jument.
function Allures.rigDe(id: string): (Rigs.Rig, number)
	local propre = Rigs[id]
	if propre ~= nil then
		return propre, 1
	end
	local r = Allures.REMPLACEMENTS[id]
	if r ~= nil then
		return Rigs[r.rig], r.echelle
	end
	return Rigs.jument_des_plaines, 1
end

function Allures.choisir(courante: Allure, vitesse: number, enLAir: boolean): Allure
	if enLAir then
		return "saut"
	end
	local v = vitesse
	if v < Allures.SEUIL_ARRET then
		return "arret"
	end
	local m = Allures.MARGE
	local trot = Allures.SEUIL_TROT + (if courante == "trot" or courante == "galop" then -m else m)
	local galop = Allures.SEUIL_GALOP + (if courante == "galop" then -m else m)
	if v >= galop then
		return "galop"
	elseif v >= trot then
		return "trot"
	end
	return "pas"
end

-- Studs parcourus par foulée : la course d'un sabot posé, calculée sur la vraie longueur de patte, pour
-- qu'il ne glisse pas.
function Allures.foulee(allure: Allure, id: string): number
	local rig, echelle = Allures.rigDe(id)
	-- Hauteur du pivot de la hanche : Bassin puis HancheArG.
	local patte = 0
	for _, a in rig.articulations do
		if a.nom == "Bassin" or a.nom == "HancheArG" then
			patte += a.c0[2]
		end
	end
	-- Mêmes balancement et appui que MARCHE et TROT de poses/Quadrupede.
	local angle, appui = math.rad(32), 0.4
	if allure == "pas" then
		angle, appui = math.rad(22), 0.65
	end
	return 2 * patte * echelle * math.sin(angle) / appui
end

local function ajoute(pose: Pose, nom: string, t: Transform)
	local a: any = pose[nom]
	if a == nil then
		a = {}
		pose[nom] = a
	end
	for cle, valeur in t :: any do
		a[cle] = (a[cle] or 0) + valeur
	end
end

local function quadrupede(anim: string, t: number, allure: string?): Pose
	local params =
		Poses.params("Quadrupede", { amplitude = 1, posture = 0, allure = allure } :: any, 0)
	return (Poses.compute("Quadrupede", anim, t, params)) :: any
end

-- Saut : montée (antérieurs repliés, postérieurs qui poussent), puis réception antérieurs tendus.
-- `k` : 1 en pleine montée, -1 en pleine descente.
local function saut(k: number): Pose
	local h = math.clamp((k + 1) / 2, 0, 1)
	local function m(montee: number, descente: number): number
		return descente + (montee - descente) * h
	end
	local pose: Pose = {
		Racine = { rx = m(0.2, -0.16), y = 0.02 },
		Cou = { rx = m(-0.25, 0.1) },
		Tete = { rx = m(0.1, -0.05) },
		Queue1 = { rx = m(-0.2, -0.5) },
		Queue2 = { rx = m(-0.1, -0.3) },
	}
	for _, cote in { "G", "D" } do
		pose["EpauleAv" .. cote] = { rx = m(0.85, 0.5) }
		pose["CoudeAv" .. cote] = { rx = m(-1.6, -0.15) }
		pose["PatteAv" .. cote] = { rx = m(-0.4, 0) }
		pose["HancheAr" .. cote] = { rx = m(-0.65, 0.35) }
		pose["GenouAr" .. cote] = { rx = m(0.1, -0.9) }
		pose["PatteAr" .. cote] = { rx = m(0.2, 0.5) }
	end
	return pose
end

-- Pose de la monture pour une allure. `cycles` : foulées cumulées ; `horloge` : secondes.
function Allures.monture(allure: Allure, cycles: number, horloge: number, elan: number): Pose
	if allure == "pas" then
		return quadrupede("marche", cycles % 1, nil)
	elseif allure == "trot" then
		return quadrupede("course", cycles % 1, nil)
	elseif allure == "galop" then
		return quadrupede("course", cycles % 1, "fuite")
	elseif allure == "saut" then
		return saut(elan)
	end
	return quadrupede("repos", horloge, nil)
end

-- Assiette du cavalier : buste (négatif = penché en avant), lever au-dessus de la selle (studs), mains
-- avancées sur l'encolure (studs). Les jambes et les bras sont calculés vers les étriers et les rênes.
type Assiette = { buste: number, lever: number, avance: number }

local function assiette(allure: Allure, cycles: number, horloge: number, elan: number): Assiette
	local w = TAU * (cycles % 1)
	local a: Assiette = { buste = -0.06, lever = 0, avance = 0 }
	if allure == "arret" then
		a.buste += 0.02 * math.sin(horloge * 1.9)
	elseif allure == "pas" then
		a.buste += 0.035 * math.sin(2 * w)
		a.lever = 0.04 * math.abs(math.sin(w))
		a.avance = 0.08 * math.sin(2 * w)
	elseif allure == "trot" then
		-- Trot enlevé : une levée par foulée.
		local haut = math.max(0, math.sin(w))
		a.lever = 0.22 * haut
		a.buste = -0.18 - 0.08 * haut
	elseif allure == "galop" then
		-- En équilibre sur les étriers, penché sur l'encolure.
		a.lever = 0.18 + 0.06 * math.sin(w)
		a.buste = -0.5 - 0.1 * math.sin(w - 0.6)
		a.avance = 0.3 + 0.15 * math.sin(w)
	else
		local h = math.clamp((elan + 1) / 2, 0, 1)
		a.lever = 0.22
		a.buste = -0.15 - 0.4 * h
		a.avance = 0.1 + 0.25 * h
	end
	return a
end

-- Le bassin s'enfonce un peu dans la selle creuse : les genoux restent pliés.
local ASSISE_CREUSE = -0.2

-- Pose du tronc du cavalier. « Root.y » est l'écart à la selle (studs) : la hauteur de la selle
-- elle-même est ajoutée par l'affichage. « Mains.z » : avancée des mains sur les rênes.
function Allures.cavalier(allure: Allure, cycles: number, horloge: number, elan: number): Pose
	local a = assiette(allure, cycles, horloge, elan)
	return {
		Root = { y = ASSISE_CREUSE + a.lever, rx = a.buste * 0.4 },
		Waist = { rx = a.buste * 0.6 },
		Neck = { rx = -a.buste * 0.75 },
		Mains = { z = -a.avance },
	}
end

export type Point = { number }
-- Orientation d'un segment : ses axes droite, haut, arrière, dans le repère de la monture.
export type Base = { droite: Point, haut: Point, arriere: Point }

-- Relevés pour les modèles dont le rig.json n'a pas encore de bloc `harnais` (repère du jeu, côté droit).
local RELEVES: { [string]: { etrier: Point, mors: Point } } = {
	jument_des_plaines = { etrier = { 0.95, 2.1, -0.44 }, mors = { 0.235, 5.206, -3.462 } },
	mule_de_bat = { etrier = { 0.95, 1.95, -0.46 }, mors = { 0.265, 4.456, -2.993 } },
	cerf_des_sylves = { etrier = { 0.95, 2.4, -0.412 }, mors = { 0.185, 5.934, -2.806 } },
}

-- Points du harnais d'une monture, repère du jeu, côté droit (x positif), à son échelle.
-- `pied` : dessous de la botte ; `main` : prise des rênes ; `mors` : anneau du mors.
function Allures.harnais(id: string): (Point, Point, Point)
	local rig, e = Allures.rigDe(id)
	local remplacee = Allures.REMPLACEMENTS[id]
	local modele = if Rigs[id] ~= nil
		then id
		elseif remplacee ~= nil then remplacee.rig
		else "jument_des_plaines"
	local h = rig.harnais or RELEVES[modele]
	local pied: Point, mors: Point
	if h ~= nil then
		pied = { h.etrier[1] * e, h.etrier[2] * e, h.etrier[3] * e }
		mors = { h.mors[1] * e, h.mors[2] * e, h.mors[3] * e }
	else
		-- Modèle sans relevé : jambes pendantes, rênes devant le garrot.
		pied = { 0.95 * e, (rig.assise[2] - 2.3) * e, (rig.assise[3] - 0.5) * e }
		mors = { 0.25 * e, (rig.assise[2] + 0.7) * e, (rig.assise[3] - 3.4) * e }
	end
	local main = { 0.65, rig.assise[2] * e + 0.55, rig.assise[3] * e - 1.2 }
	return pied, main, mors
end

local function moins(a: Point, b: Point): Point
	return { a[1] - b[1], a[2] - b[2], a[3] - b[3] }
end

local function plus(a: Point, b: Point, k: number): Point
	return { a[1] + b[1] * k, a[2] + b[2] * k, a[3] + b[3] * k }
end

local function point(a: Point, b: Point): number
	return a[1] * b[1] + a[2] * b[2] + a[3] * b[3]
end

local function unite(a: Point): Point
	local n = math.max(1e-6, math.sqrt(point(a, a)))
	return { a[1] / n, a[2] / n, a[3] / n }
end

local function croix(a: Point, b: Point): Point
	return {
		a[2] * b[3] - a[3] * b[2],
		a[3] * b[1] - a[1] * b[3],
		a[1] * b[2] - a[2] * b[1],
	}
end

local function base(direction: Point, charniere: Point): Base
	local haut = { -direction[1], -direction[2], -direction[3] }
	local droite = unite(plus(charniere, haut, -point(charniere, haut)))
	return { droite = droite, haut = haut, arriere = croix(droite, haut) }
end

-- Membre à deux os (longueurs `a`, `b`) partant de `depart` vers `cible` ; le genou ou le coude part du
-- côté `pole`. `sens` : -1 pour une jambe (pied replié en arrière), 1 pour un bras. Renvoie l'orientation
-- des deux segments et le point atteint (le membre tendu si la cible est trop loin).
function Allures.membre(
	depart: Point,
	cible: Point,
	a: number,
	b: number,
	pole: Point,
	sens: number
): (Base, Base, Point)
	local d = moins(cible, depart)
	local vers = unite(d)
	local l = math.clamp(math.sqrt(point(d, d)), math.abs(a - b) + 0.01, (a + b) * 0.999)
	local x = (a * a - b * b + l * l) / (2 * l)
	local h = math.sqrt(math.max(0, a * a - x * x))
	local cote = unite(plus(pole, vers, -point(pole, vers)))
	local milieu = plus(plus(depart, vers, x), cote, h)
	local bout = plus(depart, vers, l)
	local u = unite(moins(milieu, depart))
	local v = unite(moins(bout, milieu))
	local charniere = unite(croix(u, v))
	charniere = { charniere[1] * sens, charniere[2] * sens, charniere[3] * sens }
	return base(u, charniere), base(v, charniere), bout
end

-- Mélange deux poses (k = 0 : a, k = 1 : b).
function Allures.melanger(a: Pose, b: Pose, k: number): Pose
	local sortie: Pose = {}
	local function verser(source: Pose, poids: number)
		for nom, t in source do
			for cle, valeur in t :: any do
				ajoute(sortie, nom, { [cle] = valeur * poids } :: any)
			end
		end
	end
	verser(a, 1 - k)
	verser(b, k)
	return sortie
end

function Allures.nouveau(): Etat
	return { allure = "arret", avant = "arret", melange = 1, cycles = 0, horloge = 0, appui = 1 }
end

-- Avance d'un pas et renvoie (pose de la monture, pose du cavalier). `vitesse` horizontale et
-- `vitesseY` en studs/s, mesurées sur le personnage.
function Allures.avancer(
	etat: Etat,
	id: string,
	dt: number,
	vitesse: number,
	vitesseY: number,
	enLAir: boolean
): (Pose, Pose)
	local nouvelle: Allure = Allures.choisir(etat.allure, vitesse, enLAir)
	if nouvelle ~= etat.allure then
		if etat.allure == "saut" then
			etat.appui = 0
		end
		etat.avant, etat.allure, etat.melange = etat.allure, nouvelle, 0
	end
	etat.melange = math.min(1, etat.melange + dt / Allures.FONDU)
	etat.horloge += dt
	etat.appui += dt
	if etat.allure ~= "arret" and etat.allure ~= "saut" then
		etat.cycles += vitesse * dt / Allures.foulee(etat.allure, id)
	end
	local elan = math.clamp(vitesseY / 30, -1, 1)
	local function les(allure: Allure): (Pose, Pose)
		return Allures.monture(allure, etat.cycles, etat.horloge, elan),
			Allures.cavalier(allure, etat.cycles, etat.horloge, elan)
	end
	local monture, cavalier = les(etat.allure)
	if etat.melange < 1 then
		local m0, c0 = les(etat.avant)
		local k = etat.melange * etat.melange * (3 - 2 * etat.melange)
		monture = Allures.melanger(m0, monture, k)
		cavalier = Allures.melanger(c0, cavalier, k)
	end
	-- Amorti de réception : le corps s'enfonce puis remonte.
	if etat.appui < 0.25 then
		local creux = math.sin(math.pi * etat.appui / 0.25)
		ajoute(monture, "Bassin", { y = -0.035 * creux })
		ajoute(cavalier, "Root", { y = -0.15 * creux })
	end
	return monture, cavalier
end

return Allures
