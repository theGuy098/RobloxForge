--!strict
-- Poses du morphotype Quadrupède (document « PNJ et monstres », §6 à §9). Calcul pur, sans API Roblox.
-- Repère de types.lua : avant -Z ; rx positif lève le museau et avance un pied ; ry positif tourne
-- vers la gauche. La queue pointe vers l'arrière : pour elle, rx positif l'abaisse.
-- Champs facultatifs lus en plus de PoseParams (posés par le moteur) :
--   membre : m1.membre du catalogue (« Tete » donne un coup de tête, sinon une morsure) ;
--   angle : cone.angle en degrés, que le balayage couvre.
-- Champs de PoseParams : `style` (geste du m1), `allure` (marche et course), `variante` (cône et
-- charge). Absents ou inconnus : le comportement de base, inchangé.

local Types = require("../../../data/monstres/types")

type AnimName = Types.AnimName
type Pose = Types.Pose
type Transform = Types.Transform
type Echelle = Types.Echelle
type PoseParams = Types.PoseParams

-- Geste d'une patte : balancement, pli pendant le lever, flexion tenue, écartement latéral.
type Geste = { angle: number, pli: number, flechi: number, ecart: number }
type Gestes = { AvG: Geste, AvD: Geste, ArG: Geste, ArD: Geste }

type Corps = {
	pose: Pose,
	pattes: Gestes,
	t: number,
	duree: number,
	amplitude: number,
	posture: number,
	phase: number,
	cote: number, -- 1 ou -1, propre à l'individu
	membre: string?,
	angle: number,
	style: string?,
	allure: string?,
	roule: boolean?,
}

local Quadrupede = {}

local TAU = math.pi * 2
local PI = math.pi

-- Longueur d'une patte, en fraction de la hauteur du monstre.
local JAMBE = 0.55

-- appui : part du cycle où le pied touche le sol ; balancement : demi-angle de la patte ;
-- depart : instant du cycle où chaque pied se pose.
local MARCHE = {
	appui = 0.65,
	balancement = math.rad(22),
	pli = math.rad(40),
	depart = { ArG = 0, AvG = 0.25, ArD = 0.5, AvD = 0.75 },
}
local TROT = {
	appui = 0.4,
	balancement = math.rad(32),
	pli = math.rad(62),
	depart = { ArG = 0, AvD = 0, ArD = 0.5, AvG = 0.5 },
}
-- Même appui et même balancement que le trot : la foulée est la même, seul l'ordre change.
local GALOP = {
	appui = TROT.appui,
	balancement = TROT.balancement,
	pli = math.rad(72),
	depart = { ArG = 0, ArD = 0.12, AvG = 0.5, AvD = 0.62 },
}

-- Grands prédateurs : mouvements amples (amplitude) ou posture ramassée.
local GALOP_AMPLITUDE = 1.1
local GALOP_POSTURE = -0.08
-- Fuite au galop : cou relevé (rad) par rapport au galop du prédateur.
local FUITE_COU = 0.38

local CADENCE_CHARGE = 3 -- cycles par seconde pendant la charge

local function borne(x: number): number
	return math.clamp(x, 0, 1)
end

local function lisse(x: number): number
	local k = borne(x)
	return k * k * (3 - 2 * k)
end

local function mix(a: number, b: number, k: number): number
	return a + (b - a) * k
end

-- Courbe par points { u0, v0, u1, v1, ... }, adoucie entre deux points.
local function courbe(u: number, cles: { number }): number
	if u <= cles[1] then
		return cles[2]
	end
	for i = 3, #cles, 2 do
		if u <= cles[i] then
			local u0, v0 = cles[i - 2], cles[i - 1]
			return mix(v0, cles[i + 1], lisse((u - u0) / (cles[i] - u0)))
		end
	end
	return cles[#cles]
end

local function ajoute(pose: Pose, nom: string, d: Transform)
	local t = pose[nom]
	if t == nil then
		pose[nom] = d
		return
	end
	t.x = (t.x or 0) + (d.x or 0)
	t.y = (t.y or 0) + (d.y or 0)
	t.z = (t.z or 0) + (d.z or 0)
	t.rx = (t.rx or 0) + (d.rx or 0)
	t.ry = (t.ry or 0) + (d.ry or 0)
	t.rz = (t.rz or 0) + (d.rz or 0)
end

local function tangage(pose: Pose, nom: string): number
	local t = pose[nom]
	return if t and t.rx then t.rx else 0
end

local function repose(): Geste
	return { angle = 0, pli = 0, flechi = 0, ecart = 0 }
end

---------------------------------------------------------------------------------------------------
-- Déplacement

-- Angle d'une patte et levée (0 à 1) à l'instant du cycle. Pendant l'appui, le pied recule à
-- vitesse constante (le sinus de l'angle est linéaire) : il ne glisse pas sur le sol.
local function pas(cycle: number, depart: number, allure: typeof(MARCHE)): (number, number)
	local tau = (cycle - depart) % 1
	local s, leve = 0, 0
	if tau < allure.appui then
		s = 1 - 2 * tau / allure.appui
	else
		-- Retour en courbe d'Hermite, qui prolonge la vitesse du pied au décollage et à la pose.
		local u = (tau - allure.appui) / (1 - allure.appui)
		local m = math.max(-2, -2 * (1 - allure.appui) / allure.appui)
		local u2, u3 = u * u, u * u * u
		s = -(2 * u3 - 3 * u2 + 1) + (u3 - 2 * u2 + u) * m + (-2 * u3 + 3 * u2) + (u3 - u2) * m
		leve = math.sin(PI * u)
	end
	return math.asin(math.clamp(s * math.sin(allure.balancement), -0.95, 0.95)), leve
end

local function avancer(c: Corps, cycle: number, allure: typeof(MARCHE))
	local function patte(geste: Geste, depart: number)
		local angle, leve = pas(cycle, depart, allure)
		geste.angle = angle
		geste.pli = leve * allure.pli * c.amplitude
	end
	patte(c.pattes.ArG, allure.depart.ArG)
	patte(c.pattes.ArD, allure.depart.ArD)
	patte(c.pattes.AvG, allure.depart.AvG)
	patte(c.pattes.AvD, allure.depart.AvD)
end

local function marche(c: Corps)
	local cycle = (c.t + c.phase) % 1
	local w = TAU * cycle
	local a = c.amplitude
	local pose = c.pose
	-- Les épaules descendent à chaque appui avant, la tête fait l'inverse.
	local epaules = -0.014 * a * math.cos(2 * TAU * (cycle - 0.35))
	local flexion = 0.015 * a * math.sin(2 * w)

	-- « Racine » seule anime les modèles d'un bloc : un dandinement, sans saut.
	ajoute(pose, "Racine", {
		y = 0.008 * a * math.cos(2 * w),
		ry = 0.03 * a * math.sin(w),
		rz = 0.028 * a * math.sin(w),
	})
	ajoute(pose, "Bassin", {
		y = -0.01 * a * math.cos(2 * TAU * (cycle - MARCHE.appui / 2)),
		ry = 0.05 * a * math.sin(w),
		rz = 0.03 * a * math.sin(w),
	})
	ajoute(pose, "Colonne", { rx = flexion, ry = -0.09 * a * math.sin(w) })
	ajoute(pose, "Poitrine", {
		y = epaules,
		ry = 0.05 * a * math.sin(w + 0.7),
		rz = -0.03 * a * math.sin(w),
	})
	ajoute(pose, "Cou", { rx = -0.04 - epaules * 3.5 })
	ajoute(pose, "Tete", {
		y = -epaules * 0.6,
		rx = epaules * 2 - flexion,
		ry = -0.04 * a * math.sin(w),
	})
	ajoute(pose, "Machoire", { rx = -0.03 })
	ajoute(pose, "Queue1", { rx = 0.08, ry = 0.2 * a * math.sin(w - 1.1) })
	ajoute(pose, "Queue2", { rx = 0.05, ry = 0.3 * a * math.sin(w - 2.1) })
	avancer(c, cycle, MARCHE)
end

local function trot(c: Corps, cycle: number)
	local w = TAU * cycle
	local a = c.amplitude
	local pose = c.pose
	-- -1 au milieu de l'appui, +1 pendant la suspension.
	local v = -math.cos(2 * TAU * (cycle - TROT.appui / 2))
	ajoute(pose, "Racine", { y = 0.01 * a * v, rx = -0.03 })
	ajoute(pose, "Bassin", { y = 0.025 * a * v })
	ajoute(pose, "Colonne", { rx = 0.025 * a * math.sin(2 * w), ry = 0.03 * a * math.sin(w) })
	ajoute(pose, "Poitrine", { y = 0.01 * a * v, ry = -0.03 * a * math.sin(w) })
	ajoute(pose, "Cou", { rx = -0.2 - 0.04 * a * v })
	ajoute(pose, "Tete", { rx = 0.17 + 0.03 * a * v })
	ajoute(pose, "Machoire", { rx = -0.14 })
	ajoute(pose, "Queue1", {
		rx = -0.28 + 0.08 * a * math.sin(2 * w - 1.4),
		ry = 0.1 * a * math.sin(w - 1.2),
	})
	ajoute(pose, "Queue2", {
		rx = -0.05 + 0.15 * a * math.sin(2 * w - 2.4),
		ry = 0.14 * a * math.sin(w - 2.2),
	})
	avancer(c, cycle, TROT)
end

local function galop(c: Corps, cycle: number)
	local w = TAU * cycle
	local a = c.amplitude
	local pose = c.pose
	local v = -math.cos(2 * TAU * (cycle - GALOP.appui / 2))
	-- Le dos se détend sur la poussée arrière et se regroupe à la réception avant.
	local dos = -0.14 * a * math.sin(w - 0.4)
	ajoute(pose, "Racine", { y = 0.015 * a * v, rx = -0.03 + 0.08 * a * math.sin(w) })
	ajoute(pose, "Bassin", { y = 0.03 * a * v, rx = 0.07 * a * math.sin(w - 0.8) })
	ajoute(pose, "Colonne", { rx = dos })
	ajoute(pose, "Poitrine", { rx = 0.04 * a * math.sin(w + 0.5) })
	-- Proie en fuite : cou dressé, tête haute et regard devant (le prédateur, lui, garde la tête basse).
	local leve = if c.allure == "fuite" then FUITE_COU else 0
	ajoute(pose, "Cou", { rx = -0.22 - 0.1 * a * math.sin(w) + leve })
	ajoute(pose, "Tete", { rx = 0.18 - dos * 0.5 - leve * 0.5 })
	ajoute(pose, "Machoire", { rx = -0.2 })
	ajoute(pose, "Queue1", { rx = -0.25 + 0.2 * a * math.sin(w - 1.5) })
	ajoute(pose, "Queue2", { rx = -0.05 + 0.25 * a * math.sin(w - 2.5) })
	avancer(c, cycle, GALOP)
end

-- Vrai si la course de cette espèce est un galop (grands prédateurs, proies en fuite), faux si c'est un trot.
function Quadrupede.galope(espece: { amplitude: number, posture: number, allure: string? }): boolean
	return espece.amplitude >= GALOP_AMPLITUDE
		or espece.posture <= GALOP_POSTURE
		or espece.allure == "fuite"
end

local function course(c: Corps)
	local cycle = (c.t + c.phase) % 1
	if Quadrupede.galope(c :: any) then
		galop(c, cycle)
	else
		trot(c, cycle)
	end
end

local function charge(c: Corps)
	galop(c, (c.t * CADENCE_CHARGE + c.phase) % 1)
	-- Tête basse, prête à percuter.
	ajoute(c.pose, "Racine", { rx = -0.05 })
	ajoute(c.pose, "Cou", { rx = -0.32 })
	ajoute(c.pose, "Tete", { rx = -0.16 })
end

---------------------------------------------------------------------------------------------------
-- Allures (`allure`), ajoutées au mouvement de base. Appuis et balancements restent ceux de MARCHE
-- et TROT : la foulée de `foulee` reste juste. Seuls la levée, la hauteur, les roulis, tangages,
-- lacets, ondulations, impulsions et micro-vibrations changent.
type Allure = {
	lev: number, -- multiplicateur de la levée des pattes
	flex: number, -- flexion ajoutée à toutes les pattes : corps bas
	affaisse: number, -- creux vertical à chaque appui (quatre par cycle)
	posY: number, -- décalage vertical du bassin
	roulis: number, -- roulis (rz), suit les diagonales
	tangage: number, -- tangage (rx), en radians
	lacet: number, -- lacet (ry), en radians
	ondul: number, -- ondulation de la colonne et de la queue
	vol: number, -- impulsion verticale avec phase aérienne (pattes repliées en l'air)
	tremble: number, -- micro-vibrations
	boiteux: number, -- asymétrie : le côté gauche lève d'autant moins
}

local ALLURES: { [string]: Allure } = {
	trot = {
		lev = 1,
		flex = 0,
		affaisse = 0,
		posY = 0,
		roulis = 0.02,
		tangage = 0,
		lacet = 0.03,
		ondul = 0,
		vol = 0,
		tremble = 0,
		boiteux = 0,
	},
	lourd = {
		lev = 0.45,
		flex = 0.22,
		affaisse = 0.025,
		posY = -0.02,
		roulis = 0.03,
		tangage = 0.04,
		lacet = 0.04,
		ondul = 0,
		vol = 0,
		tremble = 0,
		boiteux = 0,
	},
	rampant = {
		lev = 0.6,
		flex = 0.45,
		affaisse = 0,
		posY = -0.04,
		roulis = 0.02,
		tangage = 0.04,
		lacet = 0.02,
		ondul = 0.12,
		vol = 0,
		tremble = 0,
		boiteux = 0,
	},
	bondissant = {
		lev = 1.3,
		flex = 0.15,
		affaisse = 0,
		posY = 0,
		roulis = 0,
		tangage = 0.05,
		lacet = 0,
		ondul = 0,
		vol = 0.1,
		tremble = 0,
		boiteux = 0,
	},
	glissant = {
		lev = 0.15,
		flex = 0.1,
		affaisse = 0,
		posY = -0.01,
		roulis = 0.05,
		tangage = 0,
		lacet = 0.04,
		ondul = 0.07,
		vol = 0,
		tremble = 0,
		boiteux = 0,
	},
	furtif = {
		lev = 0.55,
		flex = 0.25,
		affaisse = 0,
		posY = -0.03,
		roulis = 0,
		tangage = 0,
		lacet = 0.01,
		ondul = 0,
		vol = 0,
		tremble = 0,
		boiteux = 0,
	},
	boiteux = {
		lev = 1,
		flex = 0.05,
		affaisse = 0.03,
		posY = 0,
		roulis = 0.03,
		tangage = 0,
		lacet = 0.03,
		ondul = 0,
		vol = 0,
		tremble = 0,
		boiteux = 1,
	},
	-- Proie qui détale : à la marche presque rien (la fuite se joue à la course), au galop la tête reste haute.
	fuite = {
		lev = 1.1,
		flex = 0.05,
		affaisse = 0,
		posY = 0,
		roulis = 0,
		tangage = 0.02,
		lacet = 0.02,
		ondul = 0,
		vol = 0,
		tremble = 0,
		boiteux = 0,
	},
	tremblant = {
		lev = 1,
		flex = 0.05,
		affaisse = 0,
		posY = 0,
		roulis = 0,
		tangage = 0,
		lacet = 0,
		ondul = 0,
		vol = 0,
		tremble = 0.015,
		boiteux = 0,
	},
}

-- Levée des pattes d'une allure (1 : ordinaire), pour poses/VivantQuadrupede.
function Quadrupede.leveeAllure(allure: string?): number
	local m = ALLURES[allure or ""]
	return if m then m.lev else 1
end

-- Pose d'une allure par-dessus la marche ou la course de base. `cycle` : position dans le cycle.
local function appliqueAllure(c: Corps, cycle: number)
	local m = ALLURES[c.allure or ""]
	if m == nil then
		return
	end
	local w = TAU * cycle
	local pose = c.pose
	-- Phase aérienne : la moitié du cycle où le corps quitte le sol.
	local air = math.max(0, math.sin(w))
	local vib = m.tremble * math.sin(TAU * cycle * 40)
	ajoute(pose, "Racine", {
		y = m.vol * air,
		rx = m.tangage * math.sin(w),
		ry = m.lacet * math.sin(w),
		rz = m.roulis * math.sin(2 * w) + 0.04 * m.boiteux + 0.5 * vib,
	})
	ajoute(pose, "Bassin", { y = m.posY - m.affaisse * math.cos(2 * w) ^ 2 })
	ajoute(pose, "Colonne", { ry = m.ondul * math.sin(w - 0.8) })
	ajoute(pose, "Queue1", { ry = 1.5 * m.ondul * math.sin(w - 1.6) })
	ajoute(pose, "Queue2", { ry = 2 * m.ondul * math.sin(w - 2.4) })
	ajoute(pose, "Cou", { rx = 0.5 * vib })
	ajoute(pose, "Tete", { rx = vib, ry = 0.7 * vib })
	local tuck = if m.vol > 0 then 0.6 * air else 0
	for nom, geste in c.pattes :: any do
		local gauche = string.sub(nom, 3) == "G"
		local lev = if gauche then m.lev * (1 - 0.65 * m.boiteux) else m.lev
		geste.pli *= lev
		geste.flechi += m.flex + tuck
	end
end

---------------------------------------------------------------------------------------------------
-- Repos, coups reçus, mort

-- Repos d'un animal nerveux (allure « furtif » : rats, mulots) : petites rafales de reniflement, regards qui claquent
-- d'un côté puis de l'autre, queue qui fouette, frisson. Ajouté au repos de base, qui reste le même pour les autres.
local NERVEUX_RAFALE = 1.9 -- période des rafales de reniflement (s)
local NERVEUX_RENIFLE = 8 -- Hz du reniflement
local NERVEUX_REGARD = 2.7 -- période des coups d'oeil (s)
local NERVEUX_QUEUE = 1.3 -- période du fouet de queue (s)
local NERVEUX_FRISSON = 14 -- Hz du frisson du dos

local function reposNerveux(c: Corps)
	local t, a, pose = c.t, c.amplitude, c.pose
	local rafale = math.max(0, math.sin(TAU * (t / NERVEUX_RAFALE + c.phase))) ^ 3
	local flaire = math.sin(TAU * NERVEUX_RENIFLE * t) * rafale
	-- tanh(6 sin) : presque un créneau, le regard claque d'un côté à l'autre au lieu de glisser.
	local regard = math.tanh(6 * math.sin(TAU * (t / NERVEUX_REGARD + c.phase * 3)))
	local fouet = math.max(0, math.sin(TAU * (t / NERVEUX_QUEUE + c.phase * 2))) ^ 6
	ajoute(pose, "Cou", { rx = 0.07 * a * flaire, ry = 0.22 * a * regard })
	ajoute(pose, "Tete", { rx = 0.06 * a * flaire - 0.04 * a * rafale, ry = 0.3 * a * regard })
	ajoute(pose, "Machoire", { rx = -0.06 * rafale * (0.5 + 0.5 * flaire) })
	ajoute(pose, "Queue1", { ry = 0.35 * a * fouet * math.sin(TAU * 3 * t) })
	ajoute(pose, "Queue2", { ry = 0.5 * a * fouet * math.sin(TAU * 3 * t - 0.8) })
	ajoute(pose, "Racine", { rz = 0.012 * a * math.sin(TAU * NERVEUX_FRISSON * t) * rafale })
end

local function repos(c: Corps)
	local t, a, pose = c.t, c.amplitude, c.pose
	if c.allure == "furtif" then
		reposNerveux(c)
	end
	local souffle = math.sin(TAU * (t / 3.2 + c.phase))
	-- Le regard balaie et s'attarde de chaque côté.
	local regard = math.tanh(2.5 * math.sin(TAU * (t / 6.5 + c.phase))) / math.tanh(2.5)
	-- De temps en temps, la tête descend flairer le sol.
	local flaire = math.max(0, math.sin(TAU * (t / 11 + c.phase * 2))) ^ 4
	local queue = TAU * (t / 4 + c.phase)

	ajoute(pose, "Racine", { rx = 0.006 * a * souffle })
	ajoute(pose, "Bassin", { y = 0.006 * a * souffle })
	ajoute(pose, "Colonne", { rx = 0.012 * a * souffle })
	ajoute(pose, "Poitrine", { y = 0.012 * a * souffle, rx = 0.02 * a * souffle })
	ajoute(pose, "Cou", {
		rx = 0.05 * a * souffle - 0.4 * a * flaire,
		ry = 0.32 * a * regard * (1 - flaire),
	})
	ajoute(pose, "Tete", {
		rx = -0.03 * a * souffle - 0.12 * a * flaire,
		ry = 0.2 * a * regard * (1 - flaire),
		rz = 0.06 * a * math.sin(TAU * (t / 4.3 + c.phase)),
	})
	ajoute(pose, "Machoire", { rx = -0.05 - 0.04 * souffle })
	ajoute(pose, "Queue1", { rx = 0.15, ry = 0.18 * a * math.sin(queue) })
	ajoute(pose, "Queue2", { rx = 0.1, ry = 0.26 * a * math.sin(queue - 1.1) })
end

local function reaction(c: Corps)
	local k = courbe(borne(c.t / c.duree), { 0, 0, 0.25, 1, 1, 0 })
	local a, cote, pose = c.amplitude, c.cote, c.pose
	ajoute(pose, "Racine", { z = 0.08 * a * k, rx = 0.07 * a * k, ry = 0.1 * cote * k })
	ajoute(pose, "Bassin", { y = -0.03 * k })
	ajoute(pose, "Colonne", { rx = 0.08 * a * k, ry = 0.12 * cote * k })
	ajoute(pose, "Cou", { rx = 0.3 * a * k, ry = 0.2 * cote * k })
	ajoute(pose, "Tete", { rx = 0.15 * k, rz = 0.25 * a * cote * k })
	ajoute(pose, "Machoire", { rx = -0.4 * k })
	ajoute(pose, "Queue1", { rx = 0.45 * k })
	ajoute(pose, "Queue2", { rx = 0.3 * k })
	for _, patte in c.pattes :: any do
		patte.flechi = 0.35 * k
	end
end

local function etourdi(c: Corps)
	local w = TAU * (c.t / 1.7 + c.phase)
	local a, pose = c.amplitude, c.pose
	ajoute(pose, "Racine", { rx = -0.02, rz = 0.05 * a * math.sin(w) })
	ajoute(pose, "Bassin", { x = 0.02 * math.sin(w), rz = 0.05 * a * math.sin(w - 0.5) })
	ajoute(pose, "Colonne", { ry = 0.08 * a * math.sin(w), rz = 0.06 * a * math.sin(w - 0.9) })
	-- Tête lourde qui tourne.
	ajoute(pose, "Cou", {
		rx = -0.42 + 0.1 * a * math.sin(2 * w),
		ry = 0.3 * a * math.sin(w - 0.6),
	})
	ajoute(pose, "Tete", {
		rx = -0.12 + 0.12 * a * math.cos(w),
		rz = 0.22 * a * math.sin(w - 1.2),
	})
	ajoute(pose, "Machoire", { rx = -0.28 })
	ajoute(pose, "Queue1", { rx = 0.4, ry = 0.08 * math.sin(w - 1.8) })
	ajoute(pose, "Queue2", { rx = 0.2 })
	for _, patte in c.pattes :: any do
		patte.flechi = 0.3 + 0.1 * math.sin(w)
		patte.ecart = 0.14
	end
end

local function mort(c: Corps)
	local u = borne(c.t / c.duree)
	local plie = lisse(u / 0.35) -- les pattes cèdent
	local q = borne((u - 0.22) / 0.5)
	local chute = q * q * (2 - q) -- accélère comme une chute
	local rebond = 0.07 * math.sin(PI * borne((u - 0.72) / 0.28))
	local debout = plie * (1 - chute)
	local cote, pose = c.cote, c.pose

	-- Bascule sur le flanc ; le décalage garde le corps posé au sol et centré.
	ajoute(pose, "Racine", {
		x = 0.28 * cote * chute,
		y = 0.2 * chute,
		rz = cote * (1.45 * chute - rebond),
	})
	ajoute(pose, "Bassin", { y = -0.1 * debout })
	ajoute(pose, "Colonne", { rx = -0.1 * debout })
	ajoute(pose, "Cou", { rx = -0.45 * plie + 0.25 * chute, ry = 0.15 * cote * chute })
	ajoute(pose, "Tete", { rx = -0.15 * plie, rz = -0.25 * cote * chute })
	ajoute(pose, "Machoire", { rx = -0.35 * chute })
	ajoute(pose, "Queue1", { rx = 0.35 * plie, ry = 0.2 * cote * chute })
	ajoute(pose, "Queue2", { rx = 0.2 * plie })
	for nom, patte in c.pattes :: any do
		local avant = string.sub(nom, 1, 2) == "Av"
		patte.angle = (if avant then 0.45 else -0.3) * chute
		patte.flechi = 0.9 * debout + 0.25 * chute
	end
end

---------------------------------------------------------------------------------------------------
-- Attaques

-- M1 : l'impact tombe à la moitié de la durée.
local function morsure(c: Corps, u: number)
	local a, pose = c.amplitude, c.pose
	local recul = courbe(u, { 0, 0, 0.32, 1, 0.5, 0 })
	local avance = courbe(u, { 0.32, 0, 0.5, 1, 0.64, 0.9, 1, 0 })
	local gueule = courbe(u, { 0, 0, 0.3, 1, 0.42, 1, 0.5, 0 })
	local secoue = courbe(u, { 0.52, 0, 0.59, 1, 0.68, -0.8, 0.77, 0.4, 0.86, 0 })

	ajoute(pose, "Racine", {
		z = a * (0.07 * recul - 0.2 * avance),
		rx = 0.04 * recul - 0.05 * avance,
	})
	ajoute(pose, "Bassin", { y = -0.03 * recul - 0.02 * avance })
	ajoute(pose, "Colonne", { rx = a * (0.06 * recul - 0.06 * avance) })
	ajoute(pose, "Cou", { z = -0.1 * a * avance, rx = a * (0.35 * recul - 0.25 * avance) })
	ajoute(pose, "Tete", {
		rx = -0.1 * recul + 0.15 * avance,
		ry = 0.2 * a * secoue,
		rz = 0.25 * a * secoue,
	})
	ajoute(pose, "Machoire", { rx = -math.min(0.95, 0.75 * a) * gueule })
	ajoute(pose, "Queue1", { rx = -0.3 * recul - 0.2 * avance })
	c.pattes.AvG.flechi = 0.2 * recul + 0.45 * avance
	c.pattes.AvD.flechi = c.pattes.AvG.flechi
	c.pattes.AvG.angle = 0.15 * avance
	c.pattes.AvD.angle = 0.15 * avance
	c.pattes.ArG.angle = -0.18 * avance
	c.pattes.ArD.angle = -0.18 * avance
end

local function coupDeTete(c: Corps, u: number)
	local a, pose = c.amplitude, c.pose
	local arme = courbe(u, { 0, 0, 0.34, 1, 0.5, 0 })
	local frappe = courbe(u, { 0.36, 0, 0.5, 1, 0.62, 0.85, 1, 0 })

	ajoute(pose, "Racine", {
		z = a * (0.1 * arme - 0.24 * frappe),
		rx = -0.05 * arme + 0.07 * frappe,
	})
	ajoute(pose, "Bassin", { y = -0.05 * arme })
	ajoute(pose, "Colonne", { rx = a * (-0.07 * arme + 0.08 * frappe) })
	ajoute(pose, "Cou", { z = -0.06 * frappe, rx = a * (-0.65 * arme + 0.35 * frappe) })
	ajoute(pose, "Tete", { rx = a * (-0.25 * arme + 0.25 * frappe) })
	ajoute(pose, "Queue1", { rx = -0.4 * arme - 0.2 * frappe })
	for nom, patte in c.pattes :: any do
		local avant = string.sub(nom, 1, 2) == "Av"
		patte.flechi = 0.45 * arme
		patte.angle = (if avant then 0.2 else -0.22) * frappe
	end
end

-- Gestes du M1 selon `style`. Chacun garde l'impact à u = 0.5, là où Poses.decoupeM1 le place.
-- Les antérieurs AvG et AvD servent de membres (bras, griffes, pinces).

local function griffes(c: Corps, u: number)
	local a, pose, pattes = c.amplitude, c.pose, c.pattes
	local gauche = courbe(u, { 0, 0, 0.25, 1, 0.42, 0 })
	local droite = courbe(u, { 0.25, 0, 0.5, 1, 0.66, 0 })
	local torse = math.sin(TAU * u)
	ajoute(pose, "Racine", { z = -0.05 * a * (gauche + droite), ry = 0.04 * a * torse })
	ajoute(pose, "Poitrine", { ry = 0.16 * a * torse, rz = 0.03 * a * torse })
	ajoute(pose, "Cou", { rx = 0.12 * a * (gauche + droite), ry = -0.12 * a * torse })
	ajoute(pose, "Tete", { rx = -0.08 * a * droite, ry = -0.1 * a * torse })
	ajoute(pose, "Machoire", { rx = -0.2 * droite })
	pattes.AvG.angle = 0.6 * gauche
	pattes.AvG.pli = 0.25 * a * gauche
	pattes.AvG.flechi = 0.5 * gauche
	pattes.AvD.angle = 0.6 * droite
	pattes.AvD.pli = 0.25 * a * droite
	pattes.AvD.flechi = 0.5 * droite
end

-- Écrasement : les deux membres montent, puis frappent le sol ; le corps s'affaisse.
local function ecrasement(c: Corps, u: number)
	local a, pose, pattes = c.amplitude, c.pose, c.pattes
	local leve = courbe(u, { 0, 0, 0.3, 1, 0.5, 0 })
	local frappe = courbe(u, { 0.3, 0, 0.5, 1, 0.7, 0 })
	ajoute(pose, "Racine", { rx = 0.03 * frappe })
	ajoute(pose, "Bassin", { y = -0.04 * a * frappe })
	ajoute(pose, "Colonne", { rx = -0.06 * a * leve + 0.05 * a * frappe })
	ajoute(pose, "Cou", { rx = 0.2 * a * leve - 0.2 * a * frappe })
	ajoute(pose, "Tete", { rx = -0.1 * a * frappe })
	ajoute(pose, "Machoire", { rx = -0.3 * frappe })
	for _, patte in { pattes.AvG, pattes.AvD } do
		patte.pli = 1.1 * a * leve
		patte.flechi = 0.4 * leve
		patte.angle = 0.3 * frappe
	end
	pattes.ArG.flechi = 0.2 * frappe
	pattes.ArD.flechi = 0.2 * frappe
end

-- Coup de poing : jab droit, épaules qui tournent, poids qui passe sur l'avant.
local function coupPoing(c: Corps, u: number)
	local a, pose, pattes = c.amplitude, c.pose, c.pattes
	local recul = courbe(u, { 0, 0, 0.25, 1, 0.5, 0 })
	local jab = courbe(u, { 0.25, 0, 0.5, 1, 0.7, 0 })
	ajoute(pose, "Racine", { z = a * (0.04 * recul - 0.12 * jab) })
	ajoute(pose, "Poitrine", { ry = a * (0.2 * recul - 0.22 * jab), rz = 0.03 * a * jab })
	ajoute(pose, "Bassin", { y = -0.03 * jab, ry = -0.06 * a * jab })
	ajoute(pose, "Cou", { rx = a * (0.08 * recul - 0.12 * jab) })
	ajoute(pose, "Tete", { rx = -0.1 * jab })
	ajoute(pose, "Machoire", { rx = -0.1 * jab })
	pattes.AvD.angle = 0.6 * jab - 0.25 * recul
	pattes.AvD.pli = 0.25 * a * recul
	pattes.AvD.flechi = 0.2 * recul
	pattes.AvG.angle = -0.12 * jab
	pattes.AvG.flechi = 0.25 * jab
	pattes.ArD.angle = 0.15 * jab
	pattes.ArD.flechi = 0.25 * jab
end

-- Coup de queue : la queue s'enroule, puis fouette latéralement ; le corps contre-tourne.
local function coupQueue(c: Corps, u: number)
	local a, pose = c.amplitude, c.pose
	local enroule = courbe(u, { 0, 0, 0.3, 1, 0.5, 0 })
	local fouet = courbe(u, { 0.3, 0, 0.5, 1, 0.7, 0 })
	ajoute(pose, "Racine", { ry = a * (-0.08 * enroule + 0.1 * fouet) })
	ajoute(pose, "Bassin", { ry = a * (-0.1 * enroule + 0.12 * fouet) })
	ajoute(pose, "Colonne", { ry = a * (-0.12 * enroule + 0.15 * fouet) })
	ajoute(pose, "Queue1", { rx = -0.4 * enroule, ry = a * (0.9 * enroule - 1.3 * fouet) })
	ajoute(pose, "Queue2", { rx = -0.2 * enroule, ry = a * (0.7 * enroule - 1.5 * fouet) })
end

-- Corne : la tête s'abaisse, puis se relève d'un coup sec.
local function corne(c: Corps, u: number)
	local a, pose, pattes = c.amplitude, c.pose, c.pattes
	local baisse = courbe(u, { 0, 0, 0.3, 1, 0.42, 1, 0.5, 0 })
	local releve = courbe(u, { 0.42, 0, 0.5, 1, 0.62, 0 })
	ajoute(pose, "Racine", { rx = -0.03 * baisse })
	ajoute(pose, "Cou", { rx = a * (-0.7 * baisse + 0.55 * releve) })
	ajoute(pose, "Tete", { rx = a * (-0.35 * baisse + 0.3 * releve) })
	ajoute(pose, "Machoire", { rx = -0.15 * baisse - 0.2 * releve })
	pattes.AvG.flechi = 0.3 * baisse
	pattes.AvD.flechi = 0.3 * baisse
end

-- Piqûre : l'aiguillon de la queue s'arme vers le haut, puis frappe d'un estoc rapide.
local function piqure(c: Corps, u: number)
	local a, pose = c.amplitude, c.pose
	local arme = courbe(u, { 0, 0, 0.3, 1, 0.5, 0 })
	local estoc = courbe(u, { 0.3, 0, 0.5, 1, 0.62, 0 })
	ajoute(pose, "Racine", { z = -0.05 * a * estoc, rx = -0.03 * estoc })
	ajoute(pose, "Cou", { rx = -0.1 * estoc })
	ajoute(pose, "Queue1", { rx = -0.9 * arme + 1.2 * estoc, ry = 0.1 * a * arme })
	ajoute(pose, "Queue2", { rx = -0.6 * arme + 0.9 * estoc })
end

-- Bec : deux coups de tête rapides vers le sol ; le second frappe.
local function bec(c: Corps, u: number)
	local a, pose = c.amplitude, c.pose
	local coup1 = courbe(u, { 0.08, 0, 0.22, 1, 0.36, 0 })
	local coup2 = courbe(u, { 0.36, 0, 0.5, 1, 0.64, 0 })
	local plonge = coup1 + coup2
	ajoute(pose, "Racine", { rx = -0.02 * plonge })
	ajoute(pose, "Colonne", { rx = -0.05 * a * plonge })
	ajoute(pose, "Cou", { rx = -0.55 * a * plonge })
	ajoute(pose, "Tete", { rx = -0.5 * a * plonge })
	ajoute(pose, "Machoire", { rx = -0.35 * plonge })
end

-- Lame : la tête lève, puis tranche en diagonale dans une fente.
local function lame(c: Corps, u: number)
	local a, pose, pattes = c.amplitude, c.pose, c.pattes
	local leve = courbe(u, { 0, 0, 0.3, 1, 0.42, 1, 0.5, 0 })
	local tranche = courbe(u, { 0.3, 0, 0.5, 1, 0.62, 0 })
	ajoute(pose, "Racine", { z = -0.12 * a * tranche, rx = -0.05 * tranche, y = -0.03 * tranche })
	ajoute(pose, "Poitrine", { ry = a * (0.12 * leve - 0.2 * tranche), rz = 0.05 * a * tranche })
	ajoute(
		pose,
		"Cou",
		{ rx = a * (0.35 * leve - 0.2 * tranche), ry = a * (0.25 * leve - 0.4 * tranche) }
	)
	ajoute(pose, "Tete", {
		rx = a * (0.2 * leve - 0.15 * tranche),
		ry = a * (0.2 * leve - 0.35 * tranche),
		rz = a * (-0.2 * leve + 0.3 * tranche),
	})
	pattes.AvG.angle = 0.5 * tranche
	pattes.AvG.pli = 0.25 * a * leve
	pattes.AvD.angle = -0.25 * tranche
	pattes.ArD.angle = -0.3 * tranche
end

-- Pince : les pinces s'ouvrent, puis se referment d'un coup sec.
local function pince(c: Corps, u: number)
	local a, pose, pattes = c.amplitude, c.pose, c.pattes
	local ouvert = courbe(u, { 0, 0, 0.3, 1, 0.44, 1, 0.5, 0 })
	local ferme = courbe(u, { 0.3, 0, 0.5, 1, 0.62, 0 })
	ajoute(pose, "Racine", { z = -0.04 * a * ferme })
	ajoute(pose, "Cou", { rx = -0.18 * ferme })
	ajoute(pose, "Tete", { rx = -0.1 * ferme })
	ajoute(pose, "Machoire", { rx = -0.15 * ouvert })
	for _, patte in { pattes.AvG, pattes.AvD } do
		patte.ecart = 0.5 * ouvert
		patte.pli = 0.3 * a * ouvert
		patte.angle = 0.35 * ferme
	end
end

-- Tentacule : une lanière sinueuse qui se propage de la tête à la queue.
local function tentacule(c: Corps, u: number)
	local a, pose = c.amplitude, c.pose
	local env = courbe(u, { 0, 0, 0.5, 1, 1, 0 })
	local onde = TAU * 2 * u
	ajoute(pose, "Colonne", { ry = 0.2 * a * env * math.sin(onde - 0.9) })
	ajoute(pose, "Cou", { rx = -0.1 * env, ry = 0.35 * a * env * math.sin(onde) })
	ajoute(pose, "Tete", { rx = -0.15 * env, ry = 0.3 * a * env * math.sin(onde - 0.6) })
	ajoute(pose, "Queue1", { rx = -0.2 * env, ry = 0.8 * a * env * math.sin(onde - 1.5) })
	ajoute(pose, "Queue2", { rx = -0.1 * env, ry = a * env * math.sin(onde - 2.2) })
end

-- Crachat : le corps se gonfle, puis la tête part vers l'avant, gueule ouverte.
local function crachat(c: Corps, u: number): Echelle
	local a, pose = c.amplitude, c.pose
	local gonfle = courbe(u, { 0, 0, 0.35, 1, 0.5, 0 })
	local projette = courbe(u, { 0.35, 0, 0.5, 1, 0.66, 0 })
	ajoute(pose, "Racine", { z = -0.04 * projette })
	ajoute(pose, "Poitrine", { y = 0.03 * a * gonfle })
	ajoute(pose, "Cou", { z = -0.1 * projette, rx = a * (0.15 * gonfle - 0.35 * projette) })
	ajoute(pose, "Tete", { rx = a * (0.1 * gonfle - 0.25 * projette) })
	ajoute(pose, "Machoire", { rx = -0.3 * gonfle - 0.55 * projette })
	return { x = 1 + 0.06 * gonfle, y = 1 + 0.05 * gonfle, z = 1 + 0.06 * gonfle }
end

-- Geste par nom de `style`. Un style inconnu donne le geste de base.
local GESTES_M1: { [string]: any } = {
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

local function m1(c: Corps): Echelle?
	local u = borne(c.t / c.duree)
	local geste = if c.style ~= nil then GESTES_M1[c.style] else nil
	if geste ~= nil then
		return geste(c, u)
	end
	if c.membre == "Tete" then
		coupDeTete(c, u)
	else
		morsure(c, u)
	end
	return nil
end

local function chargePrepare(c: Corps): Echelle
	local u = borne(c.t / c.duree)
	local t, a, pose = c.t, c.amplitude, c.pose
	local k = lisse(u / 0.35)
	local elan = lisse((u - 0.8) / 0.2)

	ajoute(pose, "Racine", {
		z = 0.06 * k + 0.06 * elan,
		rx = -0.07 * k,
		ry = 0.02 * elan * math.sin(t * 34),
	})
	ajoute(pose, "Bassin", { y = -0.05 * k, rx = 0.05 * k })
	ajoute(pose, "Colonne", { rx = -0.08 * a * k })
	ajoute(pose, "Cou", { rx = -0.5 * k })
	ajoute(pose, "Tete", { rx = -0.05 * k, ry = 0.08 * a * k * math.sin(t * 9) })
	ajoute(pose, "Machoire", { rx = -0.15 * k })
	ajoute(pose, "Queue1", { rx = -0.35 * k, ry = 0.35 * a * k * math.sin(t * 9) })
	ajoute(pose, "Queue2", { ry = 0.4 * a * k * math.sin(t * 9 - 1.2) })
	for _, patte in c.pattes :: any do
		patte.flechi = 0.55 * k
	end
	-- La patte avant droite gratte le sol : levée vers l'avant, traînée vers l'arrière.
	local envie = math.sin(PI * borne((u - 0.15) / 0.7))
	local s = TAU * t * 2.4
	c.pattes.AvD.angle = envie * (0.12 + 0.32 * math.sin(s))
	c.pattes.AvD.pli = envie * a * math.max(0, math.cos(s))
	return { x = 1 + 0.04 * k, y = 1 - 0.08 * k, z = 1 + 0.02 * k }
end

local function chargeFin(c: Corps)
	local u = borne(c.t / c.duree)
	local t, pose = c.t, c.pose
	local frein = courbe(u, { 0, 1, 0.45, 1, 1, 0 })
	local essouffle = courbe(u, { 0.4, 0, 0.7, 1, 1, 0.5 })
	local halete = essouffle * math.sin(t * 14)

	ajoute(pose, "Racine", { z = -0.06 * courbe(u, { 0, 1, 0.4, 0 }), rx = 0.1 * frein })
	ajoute(pose, "Bassin", { y = -0.07 * frein, rx = 0.14 * frein })
	ajoute(pose, "Colonne", { rx = -0.08 * frein })
	ajoute(pose, "Poitrine", { y = 0.02 * halete })
	ajoute(pose, "Cou", { rx = 0.2 * frein - 0.3 * essouffle })
	ajoute(pose, "Tete", { rx = -0.15 * frein + 0.05 * halete })
	ajoute(pose, "Machoire", { rx = -0.1 * frein - 0.3 * essouffle })
	ajoute(pose, "Queue1", { rx = -0.45 * frein + 0.2 * essouffle })
	-- Antérieurs tendus qui freinent, postérieurs ramenés sous le ventre.
	for nom, patte in c.pattes :: any do
		local avant = string.sub(nom, 1, 2) == "Av"
		patte.angle = (if avant then 0.55 else 0.45) * frein
		patte.flechi = if avant then 0 else 0.7 * frein
	end
end

-- Balayage de la patte avant droite, de droite à gauche. y : -1 armé à droite, 1 fini à gauche.
local function balayage(c: Corps, y: number, k: number)
	local demi = math.rad(c.angle) / 2
	local pose = c.pose
	ajoute(pose, "Racine", { ry = demi * 0.7 * y })
	ajoute(pose, "Bassin", { y = -0.04 * k })
	ajoute(pose, "Colonne", { ry = demi * 0.2 * y })
	ajoute(pose, "Poitrine", { ry = demi * 0.15 * y, rz = -0.08 * k })
	ajoute(pose, "Cou", { rx = -0.15 * k, ry = demi * 0.25 * y })
	ajoute(pose, "Tete", { ry = demi * 0.15 * y, rz = -0.12 * y })
	ajoute(pose, "Machoire", { rx = -0.3 * k })
	ajoute(pose, "Queue1", { rx = -0.2 * k, ry = -0.5 * y })
	ajoute(pose, "Queue2", { ry = -0.4 * y })
	c.pattes.AvG.flechi = 0.25 * k
	c.pattes.AvG.ecart = 0.12 * k
	c.pattes.ArG.flechi = 0.2 * k
	c.pattes.ArD.flechi = 0.2 * k
end

local function conePrepare(c: Corps)
	local u = borne(c.t / c.duree)
	local k = lisse(u / 0.6)
	local tremble = math.sin(PI * borne((u - 0.6) / 0.4)) * math.sin(c.t * 30)
	balayage(c, -k, k)
	ajoute(c.pose, "Racine", { z = 0.06 * k, rz = 0.012 * tremble })
	local patte = c.pattes.AvD
	patte.angle = -0.3 * k
	patte.pli = 0.9 * k
	patte.ecart = 0.55 * k
end

local function coneFrappe(c: Corps)
	local s = lisse(c.t / (0.85 * c.duree)) -- le coup occupe la durée de la frappe
	local tenue = 1 - lisse((c.t - c.duree) / 0.35) -- retour pendant la récupération
	balayage(c, mix(-1, 1, s) * tenue, tenue)
	ajoute(c.pose, "Racine", { z = mix(0.06, -0.08, s) * tenue })
	local patte = c.pattes.AvD
	patte.angle = (mix(-0.3, 0.5, s) + 0.55 * c.amplitude * math.sin(PI * s)) * tenue
	patte.pli = mix(0.9, 0.15, s) * tenue
	patte.ecart = mix(0.55, -0.45, s) * tenue
end

---------------------------------------------------------------------------------------------------
-- Variantes des compétences (`variante`). Chaque préparation, frappe ou charge repart de la pose de
-- la phase précédente, pour qu'il n'y ait pas de saut à la transition.

-- Cône, variante « souffle » : inspiration, corps gonflé, puis tête projetée gueule ouverte.
local function conePrepareSouffle(c: Corps): Echelle
	local k = lisse(borne(c.t / c.duree) / 0.7)
	local a, pose = c.amplitude, c.pose
	ajoute(pose, "Cou", { rx = 0.25 * a * k })
	ajoute(pose, "Tete", { rx = 0.2 * a * k })
	ajoute(pose, "Machoire", { rx = -0.1 * k })
	for _, patte in c.pattes :: any do
		patte.flechi = 0.15 * k
	end
	return { x = 1 + 0.03 * k, y = 1 + 0.05 * k, z = 1 + 0.05 * k }
end

local function coneSouffle(c: Corps): Echelle
	local a, pose = c.amplitude, c.pose
	local s = lisse(c.t / (0.85 * c.duree))
	local monte = 1 - s
	local tenue = 1 - lisse((c.t - c.duree) / 0.35)
	ajoute(pose, "Racine", { z = -0.03 * s * tenue })
	ajoute(pose, "Cou", { z = -0.1 * s * tenue, rx = a * (0.25 * monte - 0.7 * s) * tenue })
	ajoute(pose, "Tete", { rx = a * (0.2 * monte - 0.5 * s) * tenue })
	-- La gueule reste ouverte jusqu'à la fin de la frappe.
	ajoute(pose, "Machoire", { rx = -(0.1 * monte + 0.75 * s) })
	return { x = 1 + 0.03 * monte, y = 1 + 0.05 * monte, z = 1 + 0.05 * monte }
end

-- Cône, variante « jet » : recul, puis projection vers l'avant.
local function conePrepareJet(c: Corps)
	local k = lisse(borne(c.t / c.duree) / 0.6)
	local a, pose = c.amplitude, c.pose
	ajoute(pose, "Racine", { z = 0.07 * k })
	ajoute(pose, "Cou", { rx = 0.1 * a * k })
	ajoute(pose, "Machoire", { rx = -0.05 * k })
	for _, patte in c.pattes :: any do
		patte.flechi = 0.25 * k
	end
end

local function coneJet(c: Corps)
	local a, pose = c.amplitude, c.pose
	local s = lisse(c.t / (0.85 * c.duree))
	local tenue = 1 - lisse((c.t - c.duree) / 0.35)
	ajoute(pose, "Racine", { z = mix(0.07, -0.1, s) * tenue })
	ajoute(pose, "Cou", { z = -0.1 * s * tenue, rx = a * (0.1 * (1 - s) - 0.3 * s) * tenue })
	ajoute(pose, "Tete", { rx = -0.25 * s * tenue })
	ajoute(pose, "Machoire", { rx = -(0.05 * (1 - s) + 0.5 * s) * tenue })
end

-- Cône, variante « cri » : tête en arrière, corps qui vibre, puis tête en avant.
local function conePrepareCri(c: Corps)
	local k = lisse(borne(c.t / c.duree) / 0.6)
	local a, pose = c.amplitude, c.pose
	ajoute(pose, "Cou", { rx = 0.5 * a * k })
	ajoute(pose, "Tete", { rx = 0.3 * a * k })
	ajoute(pose, "Machoire", { rx = -0.15 * k })
	ajoute(pose, "Racine", { rz = 0.012 * a * k * math.sin(c.t * 40) })
end

local function coneCri(c: Corps)
	local a, pose = c.amplitude, c.pose
	local s = lisse(c.t / (0.85 * c.duree))
	local monte = 1 - s
	local tenue = 1 - lisse((c.t - c.duree) / 0.35)
	ajoute(pose, "Cou", { z = -0.08 * s * tenue, rx = a * (0.5 * monte - 0.4 * s) * tenue })
	ajoute(pose, "Tete", { rx = a * (0.3 * monte - 0.35 * s) * tenue })
	ajoute(pose, "Machoire", { rx = -(0.15 * monte + 0.6 * s) * tenue })
	ajoute(pose, "Racine", { rz = 0.02 * a * math.sin(c.t * 50) * tenue })
end

-- Cône, variante « onde » : deux membres levés, puis frappe au sol avec tassement du corps.
local function conePrepareOnde(c: Corps)
	local k = lisse(borne(c.t / c.duree) / 0.7)
	local a, pose, pattes = c.amplitude, c.pose, c.pattes
	ajoute(pose, "Cou", { rx = 0.2 * a * k })
	pattes.AvG.pli = a * k
	pattes.AvD.pli = a * k
	pattes.AvG.flechi = 0.3 * k
	pattes.AvD.flechi = 0.3 * k
end

local function coneOnde(c: Corps): Echelle
	local a, pose, pattes = c.amplitude, c.pose, c.pattes
	local s = lisse(c.t / (0.85 * c.duree))
	local monte = 1 - s
	local tenue = 1 - lisse((c.t - c.duree) / 0.35)
	ajoute(pose, "Bassin", { y = -0.06 * s * tenue })
	ajoute(pose, "Poitrine", { y = -0.03 * s * tenue })
	ajoute(pose, "Racine", { rx = 0.03 * s * tenue })
	for _, patte in { pattes.AvG, pattes.AvD } do
		patte.pli = a * monte * tenue
		patte.angle = 0.35 * s * tenue
		patte.flechi = (0.3 * monte + 0.4 * s) * tenue
	end
	return { x = 1 + 0.05 * s * tenue, y = 1 - 0.08 * s * tenue, z = 1 + 0.05 * s * tenue }
end

-- Cône, variante « attrape » : un membre avant se tend, se referme et saisit ; torse penché.
local function conePrepareAttrape(c: Corps)
	local k = lisse(borne(c.t / c.duree) / 0.7)
	local a, pose, pattes = c.amplitude, c.pose, c.pattes
	ajoute(pose, "Poitrine", { rx = -0.12 * k })
	ajoute(pose, "Cou", { rx = -0.1 * k })
	pattes.AvD.angle = 0.55 * k
	pattes.AvD.ecart = 0.25 * k
	pattes.AvD.pli = 0.15 * a * k
end

local function coneAttrape(c: Corps)
	local s = lisse(c.t / (0.85 * c.duree))
	local tenue = 1 - lisse((c.t - c.duree) / 0.35)
	local pose, pattes = c.pose, c.pattes
	ajoute(pose, "Poitrine", { rx = (-0.12 - 0.05 * s) * tenue })
	ajoute(pose, "Cou", { rx = -(0.1 + 0.2 * s) * tenue })
	pattes.AvD.angle = (0.55 + 0.05 * s) * tenue
	pattes.AvD.flechi = 0.7 * s * tenue
	pattes.AvD.ecart = mix(0.25, -0.1, s) * tenue
	pattes.AvG.angle = 0.4 * s * tenue
	pattes.AvG.flechi = 0.5 * s * tenue
end

-- Cône, variante « tourbillon » : le corps tourne d'un tour complet pendant la préparation,
-- puis reste orienté le temps de la frappe, avant de revenir.
local function conePrepareTourbillon(c: Corps)
	local k = lisse(borne(c.t / c.duree) / 0.6)
	local pose = c.pose
	ajoute(pose, "Racine", { ry = TAU * borne(c.t / c.duree) })
	ajoute(pose, "Bassin", { y = -0.03 * k })
	for _, patte in c.pattes :: any do
		patte.flechi = 0.25 * k
	end
end

local function coneTourbillon(c: Corps)
	local tenue = 1 - lisse((c.t - c.duree) / 0.35)
	local pose = c.pose
	ajoute(pose, "Racine", { ry = TAU * tenue })
	ajoute(pose, "Bassin", { y = -0.03 * tenue })
	for _, patte in c.pattes :: any do
		patte.flechi = 0.25 * tenue
	end
end

-- Cône, variante « rayon » : pose tendue, membre avant pointé vers l'avant, immobile.
local function conePrepareRayon(c: Corps)
	local k = lisse(borne(c.t / c.duree) / 0.6)
	local a, pose, pattes = c.amplitude, c.pose, c.pattes
	ajoute(pose, "Colonne", { rx = 0.04 * k })
	ajoute(pose, "Cou", { rx = 0.12 * a * k })
	ajoute(pose, "Tete", { rx = 0.05 * k })
	pattes.AvD.angle = 0.7 * k
	for _, patte in { pattes.AvG, pattes.ArG, pattes.ArD } do
		patte.flechi = 0.1 * k
	end
end

local function coneRayon(c: Corps)
	local a, pose, pattes = c.amplitude, c.pose, c.pattes
	local tenue = 1 - lisse((c.t - c.duree) / 0.35)
	ajoute(pose, "Colonne", { rx = 0.04 * tenue })
	ajoute(pose, "Cou", { rx = 0.12 * a * tenue })
	ajoute(pose, "Tete", { rx = 0.05 * tenue, ry = 0.01 * a * math.sin(c.t * 60) * tenue })
	pattes.AvD.angle = 0.7 * tenue
	for _, patte in { pattes.AvG, pattes.ArG, pattes.ArD } do
		patte.flechi = 0.1 * tenue
	end
end

-- Charge, variante « bond » : accroupissement profond, puis sauts avec phase aérienne.
local function chargePrepareBond(c: Corps): Echelle
	local k = lisse(borne(c.t / c.duree) / 0.6)
	local pose = c.pose
	ajoute(pose, "Bassin", { y = -0.08 * k, rx = 0.04 * k })
	ajoute(pose, "Cou", { rx = -0.3 * k })
	ajoute(pose, "Tete", { rx = -0.1 * k })
	for _, patte in c.pattes :: any do
		patte.flechi = 0.9 * k
	end
	return { x = 1 + 0.03 * k, y = 1 - 0.1 * k, z = 1 + 0.02 * k }
end

local function chargeBond(c: Corps)
	charge(c)
	local saut = (c.t * 1.6 + c.phase) % 1
	local air = math.sin(PI * saut)
	ajoute(c.pose, "Racine", { y = 0.1 * c.amplitude * air, rx = -0.06 * air })
	for _, patte in c.pattes :: any do
		patte.flechi += 0.7 * air
	end
end

local function chargeFinBond(c: Corps)
	chargeFin(c)
	local u = borne(c.t / c.duree)
	ajoute(c.pose, "Bassin", { y = -0.06 * courbe(u, { 0, 1, 0.5, 0 }) })
end

-- Charge, variante « roulade » : le corps roule en avant, tangage continu ; pattes repliées et
-- solidaires du corps (pas de compensation).
local function chargeRoulade(c: Corps)
	c.roule = true
	local pose = c.pose
	ajoute(pose, "Racine", { rx = TAU * 0.8 * c.t })
	ajoute(pose, "Cou", { rx = -0.2 })
	ajoute(pose, "Tete", { rx = -0.1 })
	for _, patte in c.pattes :: any do
		patte.flechi = 0.8
	end
end

-- Charge, variante « plongeon » : montée en préparation, puis piqué pendant la charge.
local function chargePreparePlongeon(c: Corps)
	local k = lisse(borne(c.t / c.duree) / 0.6)
	local pose, pattes = c.pose, c.pattes
	ajoute(pose, "Racine", { rx = 0.22 * k })
	ajoute(pose, "Cou", { rx = 0.3 * k })
	ajoute(pose, "Tete", { rx = 0.1 * k })
	pattes.ArG.angle = -0.25 * k
	pattes.ArD.angle = -0.25 * k
end

local function chargePlongeon(c: Corps)
	charge(c)
	local piquage = lisse(c.t / 0.3)
	ajoute(c.pose, "Racine", { rx = mix(0.22, -0.3, piquage) })
	ajoute(c.pose, "Cou", { rx = mix(0.3, -0.2, piquage) })
end

local function chargeFinPlongeon(c: Corps)
	chargeFin(c)
	local u = borne(c.t / c.duree)
	ajoute(c.pose, "Racine", { rx = -0.25 * courbe(u, { 0, 1, 0.5, 0 }) })
end

-- Table des variantes par animation. Variante absente ou inconnue : la fonction de base.
local VARIANTES: { [string]: { [string]: any } } = {
	cone_prepare = {
		balayage = conePrepare,
		souffle = conePrepareSouffle,
		jet = conePrepareJet,
		cri = conePrepareCri,
		onde = conePrepareOnde,
		attrape = conePrepareAttrape,
		tourbillon = conePrepareTourbillon,
		rayon = conePrepareRayon,
	},
	cone_frappe = {
		balayage = coneFrappe,
		souffle = coneSouffle,
		jet = coneJet,
		cri = coneCri,
		onde = coneOnde,
		attrape = coneAttrape,
		tourbillon = coneTourbillon,
		rayon = coneRayon,
	},
	charge_prepare = {
		ruee = chargePrepare,
		bond = chargePrepareBond,
		plongeon = chargePreparePlongeon,
	},
	charge = {
		ruee = charge,
		bond = chargeBond,
		roulade = chargeRoulade,
		plongeon = chargePlongeon,
	},
	charge_fin = {
		ruee = chargeFin,
		bond = chargeFinBond,
		plongeon = chargeFinPlongeon,
	},
}

---------------------------------------------------------------------------------------------------
-- Pattes : appliquées en dernier, elles compensent le tangage du dos pour rester d'aplomb.

local function appliquePattes(c: Corps)
	local pose = c.pose
	-- Posture ramassée : pattes un peu fléchies en permanence.
	local base = math.max(0, -c.posture) * 1.5
	local penteArriere = tangage(pose, "Racine") + tangage(pose, "Bassin")
	local penteAvant = penteArriere + tangage(pose, "Colonne") + tangage(pose, "Poitrine")
	-- Pendant un roulé, les pattes tournent avec le corps : pas de compensation.
	if c.roule then
		penteArriere, penteAvant = 0, 0
	end
	local affaissement = 0

	for nom, geste in c.pattes :: any do
		local avant = string.sub(nom, 1, 2) == "Av"
		local cote = if string.sub(nom, 3) == "G" then -1 else 1
		local pente = if avant then penteAvant else penteArriere
		local flechi = base + geste.flechi
		local haut = geste.angle - pente + (if avant then 0.15 else 0.35) * geste.pli + flechi / 2
		local bas = -(if avant then 1 else 0.9) * geste.pli - flechi
		-- Le pied reste à plat à l'appui et se replie quand la patte est levée.
		local pied = -(pente + haut + bas) - (if avant then 0.5 else 0.25) * geste.pli
		local epaule = if avant then "Epaule" else "Hanche"
		local coude = if avant then "Coude" else "Genou"
		ajoute(pose, epaule .. nom, { rx = haut, rz = cote * geste.ecart })
		ajoute(pose, coude .. nom, { rx = bas })
		ajoute(pose, "Patte" .. nom, { rx = pied, rz = -cote * geste.ecart })
		affaissement += JAMBE * (1 - math.cos(flechi / 2)) / 4
	end
	ajoute(pose, "Bassin", { y = -affaissement })
end

-- Seule la préparation de charge renvoie une échelle (le monstre se ramasse).
local ANIMATIONS: { [string]: (Corps) -> ...any } = {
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

-- Durées utilisées si le moteur n'en donne pas.
local DUREES: { [string]: number } = {
	reaction = 0.35,
	mort = 1.4,
	m1 = 0.7,
	charge_prepare = 0.9,
	charge_fin = 0.6,
	cone_prepare = 0.9,
	cone_frappe = 0.3,
}

function Quadrupede.sample(anim: AnimName, t: number, params: PoseParams): (Pose, Echelle?)
	local extra = params :: any
	local corps: Corps = {
		pose = {},
		pattes = { AvG = repose(), AvD = repose(), ArG = repose(), ArD = repose() },
		t = t,
		duree = math.max(0.05, params.duree or DUREES[anim] or 1),
		amplitude = params.amplitude,
		posture = params.posture,
		phase = params.phase,
		cote = if params.phase < 0.5 then 1 else -1,
		membre = extra.membre,
		angle = extra.angle or 90,
		style = params.style,
		allure = params.allure,
	}
	local animation = ANIMATIONS[anim] or repos
	local variante = params.variante
	local variantes = VARIANTES[anim]
	if variante ~= nil and variantes ~= nil and variantes[variante] ~= nil then
		animation = variantes[variante]
	end
	local echelle: Echelle? = animation(corps)
	if (anim == "marche" or anim == "course") and corps.allure ~= nil then
		appliqueAllure(corps, (t + params.phase) % 1)
	end
	if anim ~= "mort" then
		-- Hauteur de la tête propre à l'espèce.
		ajoute(corps.pose, "Cou", { rx = params.posture * 1.5 })
		ajoute(corps.pose, "Tete", { rx = -params.posture * 0.9 })
	end
	appliquePattes(corps)
	return corps.pose, echelle
end

-- Studs parcourus par cycle : la course du pied à l'appui, rapportée à sa part du cycle.
function Quadrupede.foulee(anim: AnimName, hauteur: number): number
	local allure = if anim == "marche" then MARCHE else TROT
	return 2 * JAMBE * math.sin(allure.balancement) / allure.appui * hauteur
end

return Quadrupede
