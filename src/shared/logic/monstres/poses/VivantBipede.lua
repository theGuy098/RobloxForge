--!strict
-- Bipèdes, bipèdes bestiaux et colosses « vivants » (drapeau animMonstres) : pas posés sans glisser, bassin qui porte
-- le poids, coup avec un vrai pas en avant, mort en deux temps (à genoux, puis face contre terre).
-- Les gestes de bras viennent de Bipede ; les jambes sont des appuis pliés par poses/Appuis.

local Bipede = require("./Bipede")
local Outils = require("./Outils")
local Types = require("../../../data/monstres/types")

type Pose = Types.Pose
type Echelle = Types.Echelle

local VivantBipede = {}

local TAU = math.pi * 2
local PI = math.pi

local COTES = { "G", "D" }
local SIGNE: { [string]: number } = { G = -1, D = 1 }
local OS_JAMBES = { "HancheG", "HancheD", "GenouG", "GenouD", "PiedG", "PiedD" }

-- Demi-pas et levée en longueur de jambe ; départ : instant où le pied gauche se pose (le droit, un demi-cycle après).
local MARCHE = { appui = 0.62, demi = 0.48, leve = 0.2, roule = 0.65, pointe = 0.25, depart = 0.19 }
local COURSE = { appui = 0.36, demi = 0.58, leve = 0.42, roule = 0.95, pointe = 0.1, depart = 0.2 }
local PAS_MAX = 0.3 -- demi-pas maximal, part de la hauteur

-- Une tête plus large que cela (part de la hauteur) empêche de tomber à plat : le corps reste affaissé à genoux.
local TETE_ENORME = 0.62

local ajoute, entre, lisse, sol = Outils.ajoute, Outils.entre, Outils.lisse, Outils.sol

local function corpsDe(anim: string, t: number, params: any): (Pose, Echelle?)
	local pose, echelle = (Bipede :: any).sample(anim, t, params)
	for _, os in OS_JAMBES do
		pose[os] = nil
	end
	return pose, echelle
end

local function demiPas(allure: typeof(MARCHE), params: any): number
	return math.min(PAS_MAX, allure.demi * Outils.mesures(params).jambe)
end

local function deplacement(t: number, params: any, allure: typeof(MARCHE)): Pose
	local estCourse = allure == COURSE
	local pose = corpsDe(if estCourse then "course" else "marche", t, params)
	local cycle = (t + params.phase) % 1
	local L = Outils.mesures(params).jambe
	local a = math.clamp(params.amplitude, 0.6, 1.3)
	local lourd = params.allure == "lourd"
	local w = TAU * cycle
	-- Milieu de l'appui gauche : le corps est au-dessus de ce pied, l'autre hanche descend.
	local appuiG = math.cos(w - TAU * (allure.depart + allure.appui / 2))
	local poids = (if lourd then 1.5 else 1) * a
	ajoute(pose, "Racine", {
		x = -(if estCourse then 0.012 else 0.026) * poids * appuiG,
		rz = 0.02 * poids * appuiG,
		rx = if estCourse then -0.08 else -0.03,
		y = if estCourse then 0.03 * a * math.cos(2 * (w - TAU * (allure.depart - 0.07))) else 0,
	})
	ajoute(pose, "Bassin", { rz = -0.07 * poids * appuiG })
	ajoute(pose, "Poitrine", {
		rz = 0.08 * poids * appuiG,
		rx = (if estCourse then -0.05 else -0.03)
			- 0.03 * poids * math.cos(2 * (w - TAU * (allure.depart + 0.08))),
	})
	ajoute(pose, "Tete", { rx = if estCourse then 0.2 else 0.05, rz = -0.03 * poids * appuiG })
	local leve = allure.leve * L * (if lourd then 0.75 else 1)
	for _, cote in COTES do
		local depart = allure.depart + (if cote == "D" then 0.5 else 0)
		local boite = params.allure == "boiteux" and cote == "G"
		local z, y, rx = Outils.pas(
			(cycle - depart) % 1,
			allure.appui,
			demiPas(allure, params),
			leve * (if boite then 0.35 else 1),
			allure.roule,
			allure.pointe
		)
		sol(pose, cote, -SIGNE[cote] * 0.1 * L, y, z, rx, 1)
	end
	return pose
end

local function planter(pose: Pose, ecart: number)
	for _, cote in COTES do
		sol(pose, cote, SIGNE[cote] * ecart, 0, 0, 0, 1)
	end
end

---------------------------------------------------------------------------------------------------
-- Attaque : le poids recule sur la jambe arrière, puis tout le corps fait un pas et suit le coup.

local STYLES_TETE: { [string]: boolean } =
	{ morsure = true, bec = true, corne = true, crachat = true }

local function m1(t: number, params: any): Pose
	local duree = params.duree or 0.7
	local prep = params.prep or duree * 0.6
	local fin = duree + (params.traine or 0)
	local c = Outils.coup(t, prep, fin, params.coups or 1, params.intervalle or 0.25)
	local arme, frappe = c.arme, c.frappe
	local a = math.clamp(params.amplitude, 0.8, 1.25)
	local L = math.clamp(Outils.mesures(params).jambe, 0.2, 0.42)
	local style = params.style or "coup_poing"
	local deux = style == "ecrasement"
	local pose: Pose = {}
	local droitier = c.numero % 2 == 1 or style ~= "griffes"
	if style == "griffes" or style == "lame" then
		-- Le bras monte haut et en dehors, puis fauche en travers, tendu à l'impact.
		local bras, autre = if droitier then "D" else "G", if droitier then "G" else "D"
		local s = SIGNE[bras]
		ajoute(pose, "Epaule" .. bras, {
			rx = a * (2.15 * arme + 1.15 * frappe),
			rz = s * a * (0.55 * arme - 0.45 * frappe),
		})
		ajoute(pose, "Coude" .. bras, { rx = 0.75 * arme + 0.08 * frappe })
		ajoute(
			pose,
			"Epaule" .. autre,
			{ rx = 0.6 * arme - 0.55 * frappe, rz = -s * 0.3 * (arme + frappe) }
		)
		ajoute(pose, "Coude" .. autre, { rx = 0.6 * (arme + frappe) })
	elseif style == "coup_poing" then
		-- Poing ramené derrière la hanche, coude plié, puis bras tendu droit devant.
		ajoute(
			pose,
			"EpauleD",
			{ rx = a * (-0.85 * arme + 1.5 * frappe), rz = 0.35 * arme - 0.15 * frappe }
		)
		ajoute(pose, "CoudeD", { rx = 1.7 * arme + 0.05 * frappe })
		ajoute(
			pose,
			"EpauleG",
			{ rx = a * (0.8 * arme - 0.5 * frappe), rz = -0.2 * (arme + frappe) }
		)
		ajoute(pose, "CoudeG", { rx = 0.9 * arme + 0.7 * frappe })
	else
		Bipede.gesteM1(pose :: any, a, style, arme, frappe, 0)
	end
	local tourne = if droitier then 1 else -1
	local torsion = if deux or STYLES_TETE[style] then 0 else tourne
	ajoute(pose, "Racine", {
		z = L * (0.26 * arme - 0.55 * frappe),
		y = -L * (0.1 * arme + 0.14 * frappe),
		rx = 0.07 * arme - 0.08 * frappe,
	})
	ajoute(pose, "Bassin", { ry = torsion * (-0.2 * arme + 0.25 * frappe) })
	ajoute(pose, "Poitrine", {
		rx = a * ((if deux then 0.24 else 0.16) * arme - (if deux then 0.3 else 0.2) * frappe),
		ry = torsion * a * (-0.55 * arme + 0.55 * frappe),
	})
	-- La tête reste tournée vers la cible.
	ajoute(
		pose,
		"Tete",
		{ rx = 0.16 * frappe - 0.1 * arme, ry = torsion * a * (0.55 * arme - 0.5 * frappe) }
	)
	-- Jambe gauche : fait le pas (en l'air pendant la détente, au sol à l'impact). Jambe droite : pousse, talon levé.
	sol(
		pose,
		"G",
		-0.08 * L * (arme + frappe),
		0.28 * L * math.sin(PI * frappe),
		-0.85 * L * frappe,
		0.15 * math.sin(PI * frappe),
		1
	)
	sol(pose, "D", 0.1 * L * (arme + frappe), 0, 0.12 * L * arme, -0.6 * frappe, 1)
	return pose
end

---------------------------------------------------------------------------------------------------
-- Mort (1,4 s) : les genoux cèdent, le corps bascule vers l'avant, choc, petit rebond, tête et bras retombent.

local GENOUX = 0.42
local CHOC = 0.92
local REBOND_FIN = 1.18

local function mort(t: number, params: any): Pose
	local mes = Outils.mesures(params)
	local L = mes.jambe
	local cote = if params.phase < 0.5 then 1 else -1
	local genoux = Outils.borne(t / GENOUX) ^ 1.6
	local q = Outils.borne((t - GENOUX) / (CHOC - GENOUX))
	local chute = q * q * (1.5 - 0.5 * q)
	local rebond = if t > CHOC
		then math.sin(PI * Outils.borne((t - CHOC) / (REBOND_FIN - CHOC)))
		else 0
	local relache = entre(t, CHOC - 0.05, CHOC + 0.3)
	local pose: Pose = {}
	pose.Vie = { x = Outils.borne((t - 0.15) / 0.8), y = chute }
	if mes.tete > TETE_ENORME then
		-- Affaissé : à genoux, buste plié vers l'avant, tête au sol.
		ajoute(pose, "Racine", {
			y = -L * (0.55 * genoux + 0.25 * chute) + 0.02 * rebond,
			z = -0.2 * L * genoux,
			rx = 0.05 * genoux * (1 - chute) - 0.35 * chute + 0.05 * rebond,
			rz = 0.08 * cote * chute,
		})
		ajoute(pose, "Poitrine", { rx = 0.1 * genoux * (1 - chute) - 0.45 * chute })
		ajoute(pose, "Cou", { rx = -0.3 * chute })
		ajoute(pose, "Tete", { rx = -0.25 * genoux - 0.1 * relache, rz = 0.3 * cote * relache })
		for _, c in COTES do
			local s = SIGNE[c]
			sol(pose, c, s * 0.12 * L * genoux, 0, 0.45 * L * genoux, -1.1 * genoux, 1)
			ajoute(pose, "Epaule" .. c, { rx = 0.75 * chute + 0.1 * rebond, rz = 0.2 * s * genoux })
			ajoute(pose, "Coude" .. c, { rx = 0.3 * genoux })
		end
		return pose
	end
	ajoute(pose, "Racine", {
		y = -0.5 * L * genoux * (1 - chute) + 0.13 * chute + 0.025 * rebond,
		z = -0.25 * L * genoux * (1 - chute) + 0.28 * chute,
		rx = 0.06 * genoux * (1 - chute) - PI / 2 * chute + 0.12 * rebond,
		rz = 0.1 * cote * chute * (1 - chute),
	})
	ajoute(pose, "Poitrine", { rx = 0.12 * genoux * (1 - chute) + 0.2 * chute * (1 - relache) })
	ajoute(pose, "Cou", { rx = -0.2 * genoux * (1 - chute) + 0.15 * chute * (1 - relache) })
	ajoute(pose, "Tete", {
		rx = -0.3 * genoux * (1 - chute) + 0.35 * chute * (1 - relache) + 0.1 * relache,
		rz = 0.2 * cote * relache,
	})
	ajoute(pose, "Machoire", { rx = -0.3 * relache })
	for _, c in COTES do
		local s = SIGNE[c]
		local dehors = if s == cote then 1 else 0
		-- À genoux : pieds derrière, talons levés ; puis les jambes s'allongent mollement.
		sol(
			pose,
			c,
			s * 0.06 * L * genoux,
			0,
			0.4 * L * genoux,
			-1.1 * genoux,
			1 - lisse(chute * 1.5)
		)
		ajoute(pose, "Hanche" .. c, { rx = -0.05 * chute, rz = s * (0.1 + 0.08 * dehors) * chute })
		ajoute(pose, "Genou" .. c, { rx = -(0.06 + 0.12 * dehors) * chute - 0.2 * rebond })
		ajoute(pose, "Pied" .. c, { rx = -1.2 * chute })
		-- Bras ballants, puis jetés de part et d'autre de la tête, dans le plan du sol.
		ajoute(pose, "Epaule" .. c, {
			rx = -0.25 * genoux * (1 - chute) + 0.5 * chute * (1 - relache),
			rz = s * (0.15 * genoux + (0.65 + 0.7 * dehors) * chute),
		})
		ajoute(pose, "Coude" .. c, { rx = 0.25 * genoux * (1 - chute), rz = s * 0.4 * chute })
	end
	return pose
end

---------------------------------------------------------------------------------------------------

function VivantBipede.sample(anim: string, t: number, params: any): (Pose?, Echelle?)
	if anim == "marche" then
		return deplacement(t, params, MARCHE), nil
	elseif anim == "course" then
		return deplacement(t, params, COURSE), nil
	elseif anim == "m1" then
		return m1(t, params), nil
	elseif anim == "mort" then
		return mort(t, params), nil
	elseif anim == "repos" or anim == "reaction" or anim == "etourdi" then
		local pose, echelle = corpsDe(anim, t, params)
		local L = Outils.mesures(params).jambe
		if anim == "repos" then
			-- Le poids passe lentement d'une jambe à l'autre.
			local s = math.sin(TAU * (t / 5.2 + params.phase))
			ajoute(pose, "Racine", { x = 0.012 * s })
			ajoute(pose, "Bassin", { rz = 0.02 * s, y = -0.01 })
			ajoute(pose, "Poitrine", { rz = -0.025 * s })
		elseif anim == "reaction" then
			local k = math.sin(PI * Outils.borne(t / (params.duree or 0.45)) ^ 0.6)
			ajoute(pose, "Racine", { z = 0.18 * L * k, y = -0.1 * L * k })
		end
		planter(pose, if anim == "etourdi" then 0.12 * L else 0.03 * L)
		return pose, echelle
	end
	return nil, nil
end

function VivantBipede.foulee(anim: string, hauteur: number, params: any): number
	local allure = if anim == "marche" then MARCHE else COURSE
	return 2 * demiPas(allure, params) / allure.appui * hauteur
end

return VivantBipede
