--!strict
-- Poses du morphotype Quadrupède (document « PNJ et monstres », §6 à §9). Calcul pur, sans API Roblox.
-- Repère de types.lua : avant -Z ; rx positif lève le museau et avance un pied ; ry positif tourne
-- vers la gauche. La queue pointe vers l'arrière : pour elle, rx positif l'abaisse.
-- Champs facultatifs lus en plus de PoseParams (posés par le moteur) :
--   membre : m1.membre du catalogue (« Tete » donne un coup de tête, sinon une morsure) ;
--   angle : cone.angle en degrés, que le balayage couvre.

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
	ajoute(pose, "Cou", { rx = -0.22 - 0.1 * a * math.sin(w) })
	ajoute(pose, "Tete", { rx = 0.18 - dos * 0.5 })
	ajoute(pose, "Machoire", { rx = -0.2 })
	ajoute(pose, "Queue1", { rx = -0.25 + 0.2 * a * math.sin(w - 1.5) })
	ajoute(pose, "Queue2", { rx = -0.05 + 0.25 * a * math.sin(w - 2.5) })
	avancer(c, cycle, GALOP)
end

local function course(c: Corps)
	local cycle = (c.t + c.phase) % 1
	if c.amplitude >= GALOP_AMPLITUDE or c.posture <= GALOP_POSTURE then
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
-- Repos, coups reçus, mort

local function repos(c: Corps)
	local t, a, pose = c.t, c.amplitude, c.pose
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
	for _, patte in c.pattes do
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
	for _, patte in c.pattes do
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

local function m1(c: Corps)
	local u = borne(c.t / c.duree)
	if c.membre == "Tete" then
		coupDeTete(c, u)
	else
		morsure(c, u)
	end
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
	for _, patte in c.pattes do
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
-- Pattes : appliquées en dernier, elles compensent le tangage du dos pour rester d'aplomb.

local function appliquePattes(c: Corps)
	local pose = c.pose
	-- Posture ramassée : pattes un peu fléchies en permanence.
	local base = math.max(0, -c.posture) * 1.5
	local penteArriere = tangage(pose, "Racine") + tangage(pose, "Bassin")
	local penteAvant = penteArriere + tangage(pose, "Colonne") + tangage(pose, "Poitrine")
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
	}
	local animation = ANIMATIONS[anim] or repos
	local echelle: Echelle? = animation(corps)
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
