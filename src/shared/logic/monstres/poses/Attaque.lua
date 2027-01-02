--!strict
-- Gestes d'attaque des monstres et des boss (drapeau animAttaques, en plus d'animMonstres) : bond, morsure tenue,
-- balayage de queue, coup au sol, souffle, tir, invocation, tournoiement... Un geste se décrit par des poses clés
-- (poses/attaques/<Famille>) ; ce moteur en fait un mouvement : anticipation tenue, détente courte, impact, retour.
-- L'impact tombe toujours à `prep`, l'instant donné par le serveur. Quel geste pour quelle attaque :
-- data/monstres/gestes_attaques. Calcul pur, sans API Roblox.
--
-- Poses clés : A (anticipation), F (frappe, ou réception d'une charge), V (en pleine charge). Un nom qui finit par
-- « * » vaut pour les deux côtés : écrit pour la droite, renversé à gauche. Racine et appuis (Sol) des bêtes à pattes
-- articulées sont en longueurs de patte, le reste en part de la hauteur.

local Amorphe = require("./attaques/Amorphe")
local Arthropode = require("./attaques/Arthropode")
local Bipede = require("./attaques/Bipede")
local Boss = require("./attaques/Boss")
local Flottant = require("./attaques/Flottant")
local FlottantBase = require("./Flottant")
local Outils = require("./Outils")
local Quadrupede = require("./attaques/Quadrupede")
local Serpent = require("./attaques/Serpent")
local Types = require("../../../data/monstres/types")
local VivantBipede = require("./VivantBipede")
local VivantQuadrupede = require("./VivantQuadrupede")
local Volant = require("./attaques/Volant")

type Pose = Types.Pose
type Transform = Types.Transform
type Echelle = Types.Echelle

export type Cles = { [string]: Transform }
-- Oscillation ajoutée : pendant l'anticipation (« a »), la frappe tenue (« f ») ou les deux (« af »).
export type Secousse = { os: string, champ: string, amp: number, hz: number, quand: string }
export type Geste = {
	A: Cles?,
	F: Cles?,
	V: Cles?,
	tenue: number?, -- s : la frappe reste affichée
	detente: number?, -- s : passage de l'anticipation à la frappe
	tour: number?, -- tours du corps sur lui-même
	contre: number?, -- rad : élan pris à l'envers avant de tourner
	axe: string?, -- « ry » par défaut
	roule: boolean?, -- la charge se fait en boule
	centre: number?, -- hauteur du centre de la boule
	leve: number?, -- un corps long roule plus haut, sinon sa tête passerait sous le sol
	saut: number?, -- hauteur du vol pendant la charge
	tangage: { number }?, -- inclinaison au départ et à la fin du vol
	envol: number?, -- attaque sur place : hauteur du saut fait pendant la détente, retombée à l'impact
	court: boolean?, -- la charge se fait en courant
	gratte: string?, -- appui qui gratte le sol pendant l'anticipation
	choc: number?, -- rebond du corps à l'impact
	recul: number?, -- recul du corps juste après l'impact (tir)
	secoue: { Secousse }?,
}

-- Ce que le moteur sait de l'attaque en cours, en secondes.
export type Instants = {
	prep: number,
	duree: number,
	trajet: number?, -- charge : durée de la ruée ; nil : attaque sur place
	numero: number,
	coups: number?, -- M1 enchaîné
	intervalle: number?,
}

type Famille = {
	gestes: { [string]: any },
	corps: string, -- articulation qui porte tout le corps
	pieds: { string }?, -- appuis posés par calcul (poses/Appuis)
}

local Attaque = {}

local TAU = math.pi * 2
local PI = math.pi

local FAMILLES: { [string]: Famille } = {
	Quadrupede = {
		gestes = Quadrupede,
		corps = "Racine",
		pieds = { "SolAvG", "SolAvD", "SolArG", "SolArD" },
	},
	Bipede = { gestes = Bipede, corps = "Racine", pieds = { "SolG", "SolD" } },
	Volant = { gestes = Volant, corps = "Corps" },
	Flottant = { gestes = Flottant, corps = "Corps" },
	Amorphe = { gestes = Amorphe, corps = "Corps" },
	Serpentiforme = { gestes = Serpent, corps = "Racine" },
	Crustace = { gestes = Arthropode, corps = "Racine" },
	Hexapode = { gestes = Arthropode, corps = "Racine" },
	Octopode = { gestes = Arthropode, corps = "Racine" },
}
FAMILLES.BipedeBestial = FAMILLES.Bipede
FAMILLES.Massif = FAMILLES.Bipede

-- Arthropodes : pattes avant et toutes les pattes, sous un seul nom dans les poses clés.
local AVANT: { [string]: string } = { Crustace = "P1", Hexapode = "Av", Octopode = "P1" }
local PATTES: { [string]: { string } } = {
	Crustace = { "P1", "P2", "P3" },
	Hexapode = { "Av", "Mi", "Ar" },
	Octopode = { "P1", "P2", "P3", "P4" },
}

local GARDE_MAX = 0.8 -- part du vide sous le ventre que le corps peut perdre
local PENTE_LEVE = 0.5 -- hauteur gagnée par radian d'inclinaison en vol
local PATTE_MARGE = 1.15 -- un geste ne demande pas plus que cette part de la vraie longueur de patte
local DETENTE = 0.12
local DETENTE_PART = 0.4 -- au plus cette part de la préparation
local TENUE = 0.1
local MONTEE = 0.6 -- part de l'anticipation passée à armer ; ensuite la pose est tenue et se tend encore un peu
local TENSION = 0.12
local ENVOL = 0.08 -- s : avant le départ de la charge, le corps se détend déjà
local RECEPTION = 0.16 -- part de la récupération
local CADENCE_COURSE = 3.4 -- foulées par seconde pendant une ruée
local GRATTE_HZ = 2.6
local TETE_ORDINAIRE = 0.5 -- largeur de tête au-delà de laquelle le cou plie moins
local LIBRE_DEBUT, LIBRE_FIN = 0.2, 0.65 -- rad : le corps tourne, les pieds quittent leur place

local ajoute, borne, lisse, mix = Outils.ajoute, Outils.borne, Outils.lisse, Outils.mix

local CHAMPS = { "x", "y", "z", "rx", "ry", "rz" }
local MIROIR: { [string]: number } = { x = -1, y = 1, z = 1, rx = 1, ry = -1, rz = -1 }

local function reflete(t: any): any
	local r = {}
	for _, c in CHAMPS do
		if t[c] then
			r[c] = t[c] * MIROIR[c]
		end
	end
	return r
end

-- Développe les noms « X* » et les noms communs des arthropodes. Fait une fois par table, puis gardé.
local developpees: { [string]: { [any]: Cles } } = {}
local function developper(cles: Cles, morphotype: string): Cles
	local cache = developpees[morphotype]
	if cache == nil then
		cache = {}
		developpees[morphotype] = cache
	end
	local connue = cache[cles]
	if connue then
		return connue
	end
	local sortie: Cles = {}
	local function range(nom: string, t: any)
		if string.sub(nom, -1) == "*" then
			local base = string.sub(nom, 1, -2)
			ajoute(sortie, base .. "D", table.clone(t))
			ajoute(sortie, base .. "G", reflete(t))
		else
			ajoute(sortie, nom, table.clone(t))
		end
	end
	for nom, t in cles do
		if string.sub(nom, 1, 5) == "Avant" and AVANT[morphotype] then
			range(AVANT[morphotype] .. string.sub(nom, 6), t)
		elseif string.sub(nom, 1, 6) == "Toutes" and PATTES[morphotype] then
			for _, prefixe in PATTES[morphotype] do
				range(prefixe .. string.sub(nom, 7), t)
			end
		else
			range(nom, t)
		end
	end
	cache[cles] = sortie
	return sortie
end

-- Échange gauche et droite : les coups d'un enchaînement alternent, et deux attaques de suite aussi.
local function retourner(pose: Pose): Pose
	local sortie: Pose = {}
	for nom, t in pose do
		local fin = string.sub(nom, -1)
		local autre = nom
		if nom ~= "Racine" and (fin == "G" or fin == "D") then
			autre = string.sub(nom, 1, -2) .. (if fin == "G" then "D" else "G")
		end
		local r = reflete(t)
		if string.sub(nom, 1, 3) == "Sol" or string.sub(nom, 1, 5) == "Ancre" then
			r.ry = t.ry -- poids de l'appui, pas un angle
		end
		sortie[autre] = r
	end
	return sortie
end

local function trouver(morphotype: string, nom: string): (Geste?, Famille?)
	local famille = FAMILLES[morphotype]
	if famille == nil then
		return nil, nil
	end
	local propre = (Boss :: any)[nom]
	if propre then
		if propre[morphotype] then
			return propre[morphotype], famille
		end
		nom = propre.defaut -- le boss porte un autre squelette : geste commun le plus proche
	end
	local g = famille.gestes[nom]
	if g == nil and nom == "piqure" then -- dard : seules quelques familles en ont un
		g = famille.gestes.estocade
	end
	if type(g) == "string" then -- geste que cette famille remplace par un autre
		g = famille.gestes[g]
	end
	return g, famille
end

function Attaque.connait(morphotype: string, nom: string): boolean
	return (trouver(morphotype, nom)) ~= nil
end

-- Familles dont animMonstres n'a pas refait le M1, et que ce moteur reprend.
function Attaque.refaitM1(morphotype: string): boolean
	return PATTES[morphotype] ~= nil
end

-- Poids de l'anticipation et de la frappe à l'instant t.
local function poids(t: number, i: Instants, g: Geste): (number, number, number)
	local d = math.min(g.detente or DETENTE, DETENTE_PART * i.prep)
	local depart = i.prep - d
	if t < depart then
		local x = t / math.max(depart, 1e-3)
		return (1 - TENSION) * lisse(x / MONTEE) + TENSION * borne(x), 0, depart
	elseif t < i.prep then
		local u = (t - depart) / math.max(d, 1e-3)
		return 1 - u * u, u * u, depart
	end
	local reste = math.max(0.05, i.duree - i.prep)
	local tenue = math.min(g.tenue or TENUE, 0.55 * reste)
	return 0, 1 - lisse((t - i.prep - tenue) / (reste - tenue)), depart
end

-- Angle d'un corps qui tourne : élan à l'envers, demi-tour pile à l'impact (la queue passe devant), puis fin des tours.
local function lacet(t: number, i: Instants, g: Geste, a: number, depart: number): number
	local total = (g.tour :: number) * TAU
	local contre = g.contre or 0.5
	if t < depart then
		return -contre * a
	elseif t < i.prep then
		local u = (t - depart) / math.max(i.prep - depart, 1e-3)
		return mix(-contre, PI, u * u)
	end
	local fin = 0.88 * (i.duree - i.prep)
	local u = borne((t - i.prep) / math.max(fin, 0.05))
	return mix(PI, total, 1 - (1 - u) ^ 1.6)
end

function Attaque.sample(
	morphotype: string,
	nom: string,
	t: number,
	i: Instants,
	params: any
): (Pose?, Echelle?)
	local g, famille = trouver(morphotype, nom)
	if g == nil or famille == nil then
		return nil, nil
	end
	local mesures = Outils.mesures(params)
	local pieds = famille.pieds
	local portee = mesures.patte
	local patte = if portee
		then math.min(mesures.jambe, PATTE_MARGE * portee.longueur)
		else mesures.jambe
	local L = if pieds
		then math.clamp(patte, 0.12, if famille.gestes == Bipede then 0.42 else 0.46)
		else 1
	local ampleur = math.clamp(params.amplitude, 0.85, 1.15)
	local cou = if famille.gestes == Quadrupede
		then math.clamp(TETE_ORDINAIRE / math.max(0.1, mesures.tete), 0.35, 1)
		else 1

	local pose: Pose = {}
	local function pese(cles: Cles?, k: number)
		if cles == nil or k == 0 then
			return
		end
		for os, d in developper(cles, morphotype) do
			local sol = string.sub(os, 1, 3) == "Sol"
			local u = if pieds and (sol or os == "Racine") then L * k else k
			local r = if sol
				then k
				elseif os == "Cou" or os == "Tete" then k * ampleur * cou
				else k * ampleur
			ajoute(pose, os, {
				x = (d.x or 0) * u,
				y = (d.y or 0) * u,
				z = (d.z or 0) * u,
				rx = (d.rx or 0) * r,
				ry = (d.ry or 0) * r,
				rz = (d.rz or 0) * r,
			})
		end
	end

	local a, f, v, vol, depart = 0, 0, 0, 0, i.prep
	local trajet = i.trajet
	if trajet then
		-- Charge : anticipation, vol ou course pendant le trajet du serveur, réception pendant sa récupération.
		v = lisse((t - i.prep + ENVOL) / 0.14)
		a = ((1 - TENSION) * lisse(t / (MONTEE * i.prep)) + TENSION * borne(t / i.prep)) * (1 - v)
		vol = borne((t - i.prep) / trajet)
		local r = borne((t - i.prep - trajet) / math.max(0.05, i.duree - i.prep - trajet))
		local pose1 = lisse(r / RECEPTION)
		v *= 1 - pose1
		f = pose1 * (1 - lisse((r - 0.35) / 0.65))
	elseif i.coups then
		local c =
			Outils.coup(t, i.prep, i.duree + (params.traine or 0), i.coups, i.intervalle or 0.25)
		a, f = c.arme, c.frappe
	else
		a, f, depart = poids(t, i, g)
	end
	pese(g.A, a)
	pese(g.F, f)
	pese(g.V, v)

	-- Appuis : pieds plantés, qui suivent le corps en vol et se libèrent quand il tourne.
	local corps = famille.corps
	local enVol = if trajet and g.saut then 4 * vol * (1 - vol) * g.saut else 0
	if g.envol and not trajet and t > depart and t < i.prep then
		local u = (t - depart) / math.max(i.prep - depart, 1e-3)
		enVol = 4 * u * (1 - u) * g.envol
	end
	local porte = 1
	if g.tangage and trajet then
		local pente = mix(g.tangage[1], g.tangage[2], vol) * v
		-- Incliné près du sol, il monte un peu : sans cela, la croupe ou le museau passerait dessous.
		ajoute(pose, corps, { rx = pente })
		enVol += PENTE_LEVE * math.abs(pente)
	end
	if g.tour then
		local angle = lacet(t, i, g, a, depart)
		local reste = math.min(math.abs(angle), math.abs(g.tour * TAU - angle))
		porte = 1 - lisse((reste - LIBRE_DEBUT) / (LIBRE_FIN - LIBRE_DEBUT))
		if t >= i.duree or g.tour * TAU - angle < 1e-3 then
			angle = 0 -- tour complet : on repart de zéro, sinon le fondu suivant le déferait à l'envers
		end
		ajoute(pose, corps, { [g.axe or "ry"] = angle } :: any)
		pose.Tourne = { ry = 1 }
	end
	if g.roule and trajet then
		-- En boule : le corps tourne autour de son centre, pas autour du sol.
		local tours = if trajet > 0.6 then 2 else 1
		local fin = trajet + 0.12 * math.max(0.05, i.duree - i.prep - trajet)
		local u = borne((t - i.prep + ENVOL) / (fin + ENVOL))
		local angle = -tours * TAU * (if u < 1 then u * (1.25 - 0.25 * u) else 0)
		local h = g.centre or 0.4
		ajoute(pose, corps, {
			rx = angle,
			y = (if corps == "Racine" then h * (1 - math.cos(angle)) else 0)
				+ (g.leve or 0) * math.min(1, 2.5 * v),
			z = if corps == "Racine" then -h * math.sin(angle) else 0,
		})
		porte = 1 - math.min(1, 1.6 * v)
		pose.Tourne = { ry = 1 }
	end
	if pieds and pose[corps] then
		-- Le ventre ne passe pas sous le sol ; et quand les pieds ne sont plus tenus, le corps remonte à sa hauteur.
		local c: any = pose[corps]
		c.y = math.max(c.y or 0, -GARDE_MAX * mesures.garde)
		if porte < 1 and c.y < 0 then
			c.y *= porte
		end
	end
	ajoute(pose, corps, { y = enVol })
	if g.court and v > 0 and pieds then
		-- Ruée : la vraie course de la famille, par-dessus l'attitude du geste.
		local cycles = (t - i.prep) * CADENCE_COURSE
		local vivant: any = if famille.gestes == Bipede then VivantBipede else VivantQuadrupede
		local course: Pose = vivant.sample("course", math.max(0, cycles), params)
		for os, d in course do
			local r: any = {}
			for _, c in CHAMPS do
				r[c] = ((d :: any)[c] or 0) * v
			end
			ajoute(pose, os, r)
		end
	end
	if pieds then
		for _, pied in pieds do
			local s: any = pose[pied] or {}
			pose[pied] = {
				x = s.x or 0,
				y = math.max(0, (s.y or 0) + enVol),
				z = s.z or 0,
				rx = s.rx or 0,
				ry = porte,
			}
		end
		if g.gratte and a > 0 then
			local w = TAU * GRATTE_HZ * t
			local s: any = pose[g.gratte]
			s.y += L * 0.4 * a * math.max(0, math.sin(w))
			s.z += -L * 0.32 * a * math.cos(w)
			s.rx -= 0.5 * a * math.max(0, math.sin(w))
		end
	end

	for _, s in g.secoue or {} :: { Secousse } do
		local k = (if string.find(s.quand, "a") then a else 0)
			+ (if string.find(s.quand, "f") then f else 0)
			+ (if string.find(s.quand, "v") then v else 0)
		if k > 0 then
			local d = { [s.champ] = s.amp * k * math.sin(TAU * s.hz * t) }
			for os, t2 in developper({ [s.os] = d } :: any, morphotype) do
				ajoute(pose, os, t2)
			end
		end
	end

	-- Après l'impact : le choc fait rebondir le corps, un tir le repousse.
	local apres = t - i.prep - (trajet or 0)
	if apres > 0 and f > 0 then
		if g.choc then
			ajoute(pose, corps, {
				y = g.choc * math.exp(-9 * apres) * math.abs(math.sin(TAU * 4 * apres)) * f,
			})
		end
		if g.recul then
			ajoute(pose, corps, { z = g.recul * math.sin(PI * borne(apres / 0.3) ^ 0.5) })
		end
	end

	-- Base propre à la famille.
	if morphotype == "Serpentiforme" then
		-- La chaîne pend de la tête : C1 (bas du cou) à C4 (sous la tête) s'écrivent à l'envers, l'anneau S5 reste au sol.
		for n, os in { "S4", "S3", "S2", "S1" } do
			local d = pose["C" .. n]
			if d then
				ajoute(pose, os, { rx = -(d.rx or 0), ry = -(d.ry or 0), rz = -(d.rz or 0) })
				pose["C" .. n] = nil
			end
		end
		pose.AncreS5 = { ry = 1 }
	elseif morphotype == "Flottant" then
		local calme: Pose = FlottantBase.sample("repos", t, params)
		for os, d in calme do
			ajoute(pose, os, table.clone(d))
		end
	elseif morphotype == "Quadrupede" then
		if not g.roule then -- dressé sur l'arrière, il garde la queue hors du sol
			local cabre: any = pose.Racine
			ajoute(pose, "Queue1", { rx = -1.1 * math.max(0, cabre.rx or 0) })
			ajoute(pose, "Queue2", { rx = -0.5 * math.max(0, cabre.rx or 0) })
		end
		ajoute(pose, "Cou", { rx = params.posture * 1.5 })
		ajoute(pose, "Tete", { rx = -params.posture * 0.9 })
	end

	local e: any = pose.E
	local echelle: Echelle? = nil
	if e then
		pose.E = nil :: any
		echelle = { x = 1 + (e.x or 0), y = 1 + (e.y or 0), z = 1 + (e.z or 0) }
	end
	if i.numero % 2 == 0 then
		pose = retourner(pose)
	end
	return pose, echelle
end

return Attaque
