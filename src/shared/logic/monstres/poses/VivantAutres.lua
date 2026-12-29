--!strict
-- Serpents, oiseaux, esprits et gelées « vivants » (drapeau animMonstres) : onde du corps, morts et bras refaits.
-- Tout ce qui n'est pas ici reste dans Serpentiforme, Volant, Flottant et Amorphe.

local Flottant = require("./Flottant")
local Outils = require("./Outils")
local Types = require("../../../data/monstres/types")
local Volant = require("./Volant")

type Pose = Types.Pose
type Echelle = Types.Echelle

local VivantAutres = {}

local TAU = math.pi * 2
local PI = math.pi

local ajoute, entre, lisse = Outils.ajoute, Outils.entre, Outils.lisse

---------------------------------------------------------------------------------------------------
-- Serpents : la chaîne est accrochée par la tête. L'anneau S5 est ancré au sol (Appuis.ancrer) ; de S4 à S1 le cou
-- plie au-dessus de lui, S6 et S7 traînent derrière. Un angle donné à `cou` incline tout ce qui est au-dessus : il
-- est donc écrit à l'envers dans l'articulation, dont l'enfant est en dessous.

local ANCRE = "S5"
local COU = { "S4", "S3", "S2", "S1" } -- du bas vers la tête
local RETARD = TAU / 7 -- l'onde met un tour à parcourir les sept anneaux

local function cou(pose: Pose, i: number, rx: number, ry: number, rz: number)
	ajoute(pose, COU[i], { rx = -rx, ry = -ry, rz = -rz })
end

-- Onde qui part de la queue et monte jusqu'à la tête. `a` : angle par anneau.
local function onde(pose: Pose, phase: number, a: number, ampleurCou: number)
	for i = 1, 4 do
		local s = math.sin(phase - i * RETARD)
		cou(
			pose,
			i,
			0.18 * a * math.sin(2 * (phase - i * RETARD)),
			0.45 * a * s,
			ampleurCou * a * s
		)
	end
	-- La tête compense : elle regarde devant pendant que le corps ondule.
	local bilan = 0
	for i = 1, 4 do
		bilan += math.sin(phase - i * RETARD)
	end
	ajoute(pose, "Tete", { ry = 0 })
	cou(pose, 4, 0, -0.45 * a * bilan * 0.8, -ampleurCou * a * bilan * 0.7)
	ajoute(pose, "S6", { ry = a * math.sin(phase + RETARD) })
	ajoute(pose, "S7", { ry = 1.3 * a * math.sin(phase + 2 * RETARD) })
end

local function serpentBase(poids: number): Pose
	return { ["Ancre" .. ANCRE] = { ry = poids } } :: Pose
end

local SERPENT_FOULEE = { marche = 0.75, course = 1.35 }

local function serpent(anim: string, t: number, params: any): Pose?
	local a = math.clamp(params.amplitude, 0.6, 1.3)
	local pose = serpentBase(1)
	if anim == "repos" then
		onde(pose, TAU * (t / 3.4 + params.phase), 0.09 * a, 0.7)
		local souffle = math.sin(TAU * (t / 3.4 + params.phase))
		cou(pose, 2, 0.03 * souffle, 0, 0)
		cou(pose, 4, -0.03 * souffle, 0, 0)
		return pose
	elseif anim == "marche" or anim == "course" then
		local rapide = anim == "course"
		local phase = TAU * (t + params.phase)
		local force = if rapide then 0.35 else 0.25
		onde(pose, phase, force * a, if rapide then 0.5 else 0.6)
		-- Le ventre glisse d'un côté à l'autre, le corps s'oriente dans la courbe.
		pose.Racine = {
			x = (if rapide then 0.05 else 0.035) * a * math.sin(phase),
			ry = -(if rapide then 0.2 else 0.14) * a * math.cos(phase),
		}
		if rapide then
			cou(pose, 1, -0.2, 0, 0)
			cou(pose, 2, -0.22, 0, 0)
			cou(pose, 4, 0.36, 0, 0)
		end
		return pose
	elseif anim == "m1" then
		local duree = params.duree or 0.7
		local prep = params.prep or duree * 0.6
		local c = Outils.coup(
			t,
			prep,
			duree + (params.traine or 0),
			params.coups or 1,
			params.intervalle or 0.25
		)
		local arme, frappe = c.arme, c.frappe
		local cote = if c.numero % 2 == 1 then 1 else -1
		-- S1 à S3 se redressent en S, puis la tête part et entraîne le cou.
		cou(pose, 1, a * (0.22 * arme - 0.32 * frappe), 0, 0)
		cou(pose, 2, a * (0.4 * arme - 0.42 * frappe), 0.12 * cote * arme, 0)
		cou(pose, 3, a * (0.1 * arme - 0.36 * frappe), 0, 0)
		cou(pose, 4, a * (-0.62 * arme + 0.7 * frappe), 0, 0.14 * cote * frappe)
		ajoute(pose, "Machoire", { rx = -math.min(0.95, 0.9 * a) * arme })
		ajoute(pose, "S6", { ry = 0.25 * arme - 0.2 * frappe })
		ajoute(pose, "S7", { ry = 0.35 * arme - 0.3 * frappe })
		pose.Racine = { z = 0.05 * arme - 0.13 * frappe }
		return pose
	elseif anim == "mort" then
		local cote = if params.phase < 0.5 then 1 else -1
		-- Sursaut, puis le cou se vide de sa force de bas en haut et la tête fouette le sol.
		local sursaut = math.sin(PI * Outils.borne(t / 0.3))
		local q = Outils.borne((t - 0.18) / 0.62)
		local chute = q * q * (1.5 - 0.5 * q)
		local rebond = math.sin(PI * Outils.borne((t - 0.8) / 0.3))
		local mou = entre(t, 0.75, 1.15)
		pose.Vie = { x = Outils.borne((t - 0.15) / 0.8) }
		cou(pose, 1, 0.12 * sursaut, 0, cote * (0.62 * chute - 0.06 * rebond))
		cou(pose, 2, 0.15 * sursaut - 0.1 * chute, 0, cote * (0.6 * chute - 0.05 * rebond))
		cou(pose, 3, -0.15 * chute, 0, cote * (0.3 * chute - 0.05 * rebond))
		cou(
			pose,
			4,
			-0.1 * sursaut,
			0.35 * cote * mou,
			cote * (-0.35 * chute * (1 - mou) + 0.05 * mou)
		)
		ajoute(pose, "Machoire", { rx = -0.4 * chute })
		ajoute(pose, "S6", { ry = 0.2 * cote * chute })
		ajoute(pose, "S7", { ry = 0.35 * cote * chute })
		return pose
	end
	return nil
end

---------------------------------------------------------------------------------------------------
-- Oiseaux et volants : les ailes lâchent, le corps tombe, ailes ouvertes à plat. Jamais plus de 90 degrés.

local OISEAU_CHOC = 0.62
local GARDE_FLANC = 0.12 -- vide sous le ventre (part de la hauteur) à partir duquel l'oiseau tombe sur le flanc
-- Un oiseau qui bat des ailes est en l'air : hauteur du vol (part de sa hauteur), serres repliées.
local VOL_HAUT = { marche = 0.3, course = 0.38 }
local VOL_SERRES = -0.75

-- Volant écrit la même transformée sur Corps et Racine et ModelAnimator n'en garde qu'une si elles sont égales. Ici
-- Corps seul la porte : un envol ou un boss penché peut ajouter la sienne à Racine sans doubler la hauteur du vol.
local function ajouteCorps(pose: Pose, d: Types.Transform)
	ajoute(pose, "Corps", d)
	pose.Racine = nil :: any
end

local function ailes(pose: Pose, haut: number, bout: number)
	ajoute(pose, "AileG", { rz = -haut })
	ajoute(pose, "AileD", { rz = haut })
	ajoute(pose, "BoutAileG", { rz = -bout })
	ajoute(pose, "BoutAileD", { rz = bout })
end

-- Coup d'un volant : il s'élève ailes hautes (l'annonce se lit de loin), puis fond sur la cible.
local STYLES_SERRES: { [string]: boolean } =
	{ griffes = true, pince = true, ecrasement = true, lame = true, tentacule = true }
local STYLES_DARD: { [string]: boolean } = { piqure = true, coup_queue = true }

local function m1Volant(t: number, params: any): Pose
	local duree = params.duree or 0.7
	local c = Outils.coup(
		t,
		params.prep or duree * 0.6,
		duree + (params.traine or 0),
		params.coups or 1,
		params.intervalle or 0.25
	)
	local arme, frappe = c.arme, c.frappe
	local a = math.clamp(params.amplitude, 0.8, 1.2)
	local cote = if c.numero % 2 == 1 then 1 else -1
	local style = params.style
	local pose: Pose = {}
	-- Léger battement pendant la tenue : il plane sur place au lieu d'être figé.
	local bat = 0.12 * math.sin(TAU * 5 * t) * arme
	if style ~= nil and STYLES_SERRES[style] then
		-- Serres en avant, corps cabré : un rapace qui se pose sur sa proie.
		ajouteCorps(pose, {
			y = 0.32 * a * arme + 0.08 * frappe,
			z = 0.12 * arme - 0.42 * a * frappe,
			rx = -0.12 * arme + 0.38 * a * frappe,
			rz = 0.1 * cote * frappe,
		})
		ailes(pose, 0.75 * a * arme + 0.35 * frappe + bat, 0.35 * arme - 0.25 * frappe)
		for _, nom in { "G", "D" } do
			local premier = (nom == "D") == (cote == 1)
			ajoute(pose, "Serre" .. nom, {
				rx = -0.6 * arme + (if premier then 1.15 else 0.7) * a * frappe,
			})
		end
		ajoute(pose, "Tete", { rx = 0.1 * arme - 0.35 * frappe })
	elseif style ~= nil and STYLES_DARD[style] then
		-- Le corps se courbe et l'arrière passe devant.
		ajouteCorps(pose, {
			y = 0.3 * a * arme + 0.12 * frappe,
			z = 0.14 * arme - 0.3 * a * frappe,
			rx = -0.25 * arme + 0.75 * a * frappe,
		})
		ailes(pose, 0.5 * a * arme + 0.6 * frappe + bat, 0.3 * arme)
		ajoute(pose, "Tete", { rx = 0.15 * arme - 0.4 * frappe })
	else
		-- Bec, cornes ou gueule : piqué tête la première. Crachat : il reste en l'air, seule la tête part.
		local reste = if style == "crachat" then 0.35 else 1
		ajouteCorps(pose, {
			y = 0.3 * a * arme + (0.3 - 0.26 * reste) * frappe,
			z = 0.12 * arme - 0.45 * a * reste * frappe,
			rx = 0.28 * a * arme - 0.42 * a * reste * frappe,
		})
		ailes(pose, 0.75 * a * arme + 0.45 * frappe + bat, 0.35 * arme + 0.2 * frappe)
		ajoute(pose, "Tete", { rx = 0.3 * arme - 0.35 * a * frappe, rz = 0.15 * cote * frappe })
		for _, nom in { "SerreG", "SerreD" } do
			ajoute(pose, nom, { rx = -0.7 * (arme + frappe) })
		end
	end
	return pose
end

local function volant(anim: string, t: number, params: any): Pose?
	if anim == "marche" or anim == "course" then
		local pose = (Volant :: any).sample(anim, t, params)
		ajouteCorps(pose, { y = (VOL_HAUT :: any)[anim] })
		for _, nom in { "SerreG", "SerreD" } do
			ajoute(pose, nom, { rx = VOL_SERRES })
		end
		return pose
	elseif anim == "m1" then
		return m1Volant(t, params)
	end
	return nil
end

local function mortVolant(t: number, params: any): Pose
	local m = Outils.mesures(params)
	local cote = if params.phase < 0.5 then 1 else -1
	local sursaut = math.sin(PI * Outils.borne(t / 0.28))
	local q = Outils.borne((t - 0.12) / (OISEAU_CHOC - 0.12))
	local chute = q * q
	local rebond = math.sin(PI * Outils.borne((t - OISEAU_CHOC) / 0.28))
	local mou = entre(t, OISEAU_CHOC, OISEAU_CHOC + 0.35)
	local pose: Pose = { Vie = { x = Outils.borne((t - 0.1) / 0.8), y = chute } }
	-- Un oiseau sur pattes finit sur le flanc, une aile à plat dessous, l'autre rabattue ; une raie reste à plat.
	local flanc = if m.couche and m.garde >= GARDE_FLANC then 1 else 0
	local bascule = if m.couche then 0.28 else PI / 2
	ajoute(pose, "Racine", {
		y = 0.06 * sursaut
			+ (if m.couche then -m.garde * (1 - 0.8 * flanc) else 0.12) * chute
			+ 0.04 * rebond,
		z = (if m.couche then 0 else 0.3) * chute,
		rx = 0.15 * sursaut - bascule * chute + 0.1 * rebond,
		ry = 0.25 * cote * chute,
		rz = 0.1 * cote * math.sin(PI * chute)
			+ (if m.couche then (0.2 + 0.9 * flanc) * cote * chute else 0),
	})
	-- Pendant la chute l'air soulève les ailes ; au sol elles s'étalent, l'une plus que l'autre.
	local leve = 0.7 * math.sin(PI * Outils.borne(t / OISEAU_CHOC))
	local pend = if m.couche then 0.22 * mou else 0.12 * mou
	ajoute(
		pose,
		"AileG",
		{ rz = -leve + pend + (if cote == 1 then 0.12 * mou else 0) - 0.15 * rebond }
	)
	ajoute(
		pose,
		"AileD",
		{ rz = leve - pend - (if cote == 1 then 0 else 0.12 * mou) + 0.15 * rebond }
	)
	if flanc == 1 then
		-- rz positif : l'aile gauche descend. Aile du dessous relevée d'autant que le corps bascule, celle du dessus tombe.
		local dessous, dessus = -1 * cote * chute, -1.45 * cote * chute
		ajoute(pose, "AileG", { rz = if cote == 1 then dessous else dessus })
		ajoute(pose, "AileD", { rz = if cote == 1 then dessus else dessous })
	end
	ajoute(pose, "BoutAileG", { rz = -0.4 * leve + 0.15 * mou })
	ajoute(pose, "BoutAileD", { rz = 0.4 * leve - 0.15 * mou })
	ajoute(pose, "Tete", {
		rx = (if m.couche then -0.25 else 0.25) * chute * (1 - 0.6 * mou),
		ry = 0.35 * cote * mou,
	})
	for _, c in { "G", "D" } do
		ajoute(pose, "Serre" .. c, { rx = (if m.couche then -0.4 else -1.2) * chute })
	end
	return pose
end

---------------------------------------------------------------------------------------------------
-- Esprits : bras qui flottent au repos, tendus vers la cible au coup, corps qui perd sa lévitation à la mort.

local function flottant(anim: string, t: number, params: any): (Pose?, Echelle?)
	local a = math.clamp(params.amplitude, 0.7, 1.3)
	if anim == "mort" then
		local cote = if params.phase < 0.5 then 1 else -1
		local depart = (Flottant.sample("repos", 0, params).Corps :: any).y or 0
		local sursaut = math.sin(PI * Outils.borne(t / 0.3))
		local q = Outils.borne((t - 0.15) / 0.5)
		local chute = q * q
		local bascule = Outils.borne((t - 0.6) / 0.35) ^ 1.8
		local rebond = math.sin(PI * Outils.borne((t - 0.95) / 0.28))
		local mou = entre(t, 0.9, 1.25)
		return {
			Vie = { x = Outils.borne((t - 0.1) / 0.8), y = bascule },
			Corps = {
				y = depart * (1 - chute) + 0.05 * sursaut + 0.1 * bascule + 0.02 * rebond,
				z = 0.25 * bascule,
				rx = 0.16 * sursaut - 1.45 * bascule + 0.1 * rebond,
				ry = 0.2 * cote * chute,
			},
			Tete = { rx = -0.25 * chute * (1 - mou) + 0.1 * mou, ry = 0.3 * cote * mou },
			BrasG = { rx = -0.5 * chute * (1 - mou), rz = -0.2 - 0.9 * chute * (1 - 0.3 * mou) },
			BrasD = { rx = -0.5 * chute * (1 - mou), rz = 0.2 + 0.9 * chute * (1 - 0.3 * mou) },
		},
			nil
	end
	local pose = Flottant.sample(anim, t, params)
	if anim == "repos" or anim == "marche" then
		local w = if anim == "repos"
			then TAU * (t / 2.6 + params.phase)
			else TAU * (t + params.phase)
		for i, c in { "G", "D" } do
			local s = if i == 1 then -1 else 1
			local d = if i == 1 then 0 else 0.9
			ajoute(pose, "Bras" .. c, {
				rx = 0.22 * a * math.sin(w - d),
				rz = s * (0.1 + 0.12 * a * math.sin(w - d - 0.8)),
			})
		end
	elseif anim == "m1" then
		-- Même découpage que Flottant : préparation, coup 0,12 s après, retour en 0,5 s.
		local prep = params.duree or 0.3
		local arme = lisse(t / prep) * (1 - entre(t, prep, prep + 0.12))
		local frappe = entre(t, prep, prep + 0.12) * (1 - entre(t, prep + 0.17, prep + 0.62))
		ajoute(
			pose,
			"BrasG",
			{ rx = a * (-0.45 * arme + 1.25 * frappe), rz = -0.2 * arme + 0.1 * frappe }
		)
		ajoute(pose, "BrasD", { rx = 0.25 * a * frappe, rz = 0.2 * arme - 0.05 * frappe })
		ajoute(pose, "Tete", { rx = 0.12 * arme - 0.1 * frappe })
	end
	return pose, nil
end

---------------------------------------------------------------------------------------------------

function VivantAutres.sample(
	morphotype: string,
	anim: string,
	t: number,
	params: any
): (Pose?, Echelle?)
	if morphotype == "Serpentiforme" then
		return serpent(anim, t, params), nil
	elseif morphotype == "Volant" then
		if anim == "mort" then
			return mortVolant(t, params), nil
		end
		return volant(anim, t, params), nil
	elseif morphotype == "Flottant" then
		if anim == "mort" or anim == "repos" or anim == "marche" or anim == "m1" then
			return flottant(anim, t, params)
		end
	end
	return nil, nil
end

function VivantAutres.foulee(morphotype: string, anim: string, hauteur: number): number?
	if morphotype == "Serpentiforme" then
		return (SERPENT_FOULEE :: any)[anim] * hauteur
	end
	return nil
end

VivantAutres.ancre = ANCRE

return VivantAutres
