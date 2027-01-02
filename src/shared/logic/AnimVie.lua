--!strict
-- Lit les gestes de data/AnimVieData : version longue (entrée, boucle, sortie), version courte, nombre de tours pour
-- tenir dans une durée, et contrôle des articulations. Logique pure : aucun service Roblox.
-- Le choix longue ou courte est celui des interfaces : GestureTimeline.choose (en combat, toujours courte).

local AnimVieData = require("../data/AnimVieData")
local AnimDef = require("./combat/AnimDef")
local GestureTimeline = require("./GestureTimeline")
local Rig = require("../data/combat/Rig")
local Vec = require("./combat/Vec")

local AnimVie = {}

export type Def = AnimDef.AnimDef
export type Clip = {
	id: string,
	complet: Def,
	entree: Def?, -- absente quand tout le geste est une boucle
	boucle: Def?, -- absente quand le geste se joue une fois
	sortie: Def?, -- retour au repos d'une boucle ; un geste joué une fois y revient déjà tout seul
	courte: Def,
	impact: number?, -- depuis le début de la boucle, ou du geste
	impactCourt: number?, -- dans la version courte
}

-- Version courte : la pose utile est atteinte en 0,2 s (comme les interfaces), et le corps revient en autant.
AnimVie.COURTE_ALLER = GestureTimeline.SHORT
AnimVie.COURTE_RETOUR = GestureTimeline.SHORT
-- Sortie d'une boucle : l'entrée à l'envers, sans dépasser cette durée (s).
AnimVie.SORTIE_MAX = 0.6
-- Vitesse d'un tour : au-delà, le corps ment.
AnimVie.VITESSE = { min = 0.7, max = 1.6 }

-- Limites d'un corps humain (degrés). Le coude et le genou ne plient que dans un sens. Poignet : angle total.
AnimVie.limites = {
	coude = { min = -1, max = 150 },
	genou = { min = -152, max = 1 },
	hanche = { min = -72, max = 142 },
	epaule = { min = -112, max = 212 },
	poignet = 105,
	cheville = 75,
	taille = { avant = 48, arriere = 25, lacet = 45, cote = 22 },
	cou = { avant = 45, arriere = 45, lacet = 65, cote = 25 },
}

local HAUT = Rig.upperBody :: { [string]: boolean }
local clips: { [string]: Clip } = {}

---------------------------------------------------------------------------------------------------
-- Versions

local function repos(): { [string]: AnimDef.JointPose }
	local def = GestureTimeline.compile({ id = "repos", duration = 1, keys = { { t = 0 } } })
	return def.keyposes[1].joints
end

function AnimVie.estJambe(nom: string): boolean
	return not HAUT[nom] and nom ~= "Root"
end

-- Garde le haut du corps seul : jouable assis sur un siège, ou en marchant (priorité Movement, voir AnimPlayer).
function AnimVie.haut(def: Def): Def
	local keyposes = {}
	for index, key in def.keyposes do
		local joints = {}
		for nom, joint in key.joints do
			if HAUT[nom] then
				joints[nom] = joint
			end
		end
		keyposes[index] = { t = key.t, joints = joints }
	end
	local copie = table.clone(def)
	copie.id = def.id .. ".haut"
	copie.priority = "Movement"
	copie.keyposes = keyposes
	return copie
end

local function vers(pose: { [string]: AnimDef.JointPose }, t: number, dir: string): AnimDef.KeyPose
	local joints = {}
	for nom, joint in pose do
		joints[nom] = { rot = joint.rot, pos = joint.pos, ease = "Quad", dir = dir }
	end
	return { t = t, joints = joints } :: any
end

-- Pose la plus proche d'un instant du geste complet.
local function poseA(def: Def, t: number): { [string]: AnimDef.JointPose }
	local mieux, ecart = def.keyposes[1], math.huge
	for _, key in def.keyposes do
		local d = math.abs(key.t - t)
		if d < ecart then
			mieux, ecart = key, d
		end
	end
	return mieux.joints
end

-- Version courte. Un geste joué une fois : la pose utile, puis le retour. Une boucle : on entre droit dans la pose et on
-- y reste (la boucle prend la suite), sinon un seul coup. Bras seuls, sauf `entier` : les jambes restent au joueur.
local function courte(geste: AnimVieData.Geste, complet: Def): (Def, number?)
	local depart = if geste.depuis ~= nil then complet.keyposes[1].joints else repos()
	local utile: number
	local impact = geste.impact
	if impact ~= nil then
		utile = (geste.boucle or 0) + impact
	else
		utile = geste.boucle or complet.duration
	end
	-- Tenues : couché, assis, ou main tendue en attendant la suite.
	local tenue = geste.tenu == true
		or (geste.boucle ~= nil and (geste.entier == true or geste.vers ~= nil))
	local cible = if tenue
		then (if geste.boucle ~= nil
			then poseA(complet, geste.boucle)
			else complet.keyposes[#complet.keyposes].joints)
		else poseA(complet, utile)
	local aller = AnimVie.COURTE_ALLER
	local keyposes = { vers(depart, 0, "Out"), vers(cible, aller, "InOut") }
	local duree = aller
	if not tenue then
		local fin = if geste.vers ~= nil or geste.boucle == 0
			then complet.keyposes[#complet.keyposes].joints
			else repos()
		duree += AnimVie.COURTE_RETOUR
		table.insert(keyposes, vers(fin, duree, "InOut"))
	end
	local def: Def = {
		id = complet.id .. ".courte",
		duration = duree,
		looped = false,
		priority = "Action",
		keyposes = keyposes,
		markers = {},
	}
	if geste.entier ~= true then
		def = AnimVie.haut(def)
	end
	return def, if impact ~= nil then aller else nil
end

function AnimVie.clip(id: string): Clip?
	local connu = clips[id]
	if connu ~= nil then
		return connu
	end
	local geste = AnimVieData.gestes[id]
	if geste == nil then
		return nil
	end
	local complet =
		GestureTimeline.compile({ id = "vie." .. id, duration = geste.duree, keys = geste.keys })
	local entree: Def?, boucle: Def?, sortie: Def?
	if geste.boucle == 0 then
		local _, tour = GestureTimeline.split(complet, 0)
		boucle = tour
	elseif geste.boucle ~= nil then
		local avant, tour = GestureTimeline.split(complet, geste.boucle)
		entree, boucle = avant, tour
		sortie = GestureTimeline.reverse(avant, math.min(avant.duration, AnimVie.SORTIE_MAX))
	else
		entree = complet
	end
	local bref, impactCourt = courte(geste, complet)
	local clip: Clip = {
		id = id,
		complet = complet,
		entree = entree,
		boucle = boucle,
		sortie = sortie,
		courte = bref,
		impact = geste.impact,
		impactCourt = impactCourt,
	}
	clips[id] = clip
	return clip
end

-- Le même geste sur un vrai siège (Humanoid.Sit) : les jambes restent à Roblox, seul le haut du corps joue.
local assis: { [string]: Clip } = {}

function AnimVie.clipAssis(id: string): Clip?
	local clip = AnimVie.clip(id)
	if clip == nil or assis[id] ~= nil then
		return assis[id]
	end
	local copie = table.clone(clip)
	copie.complet = AnimVie.haut(clip.complet)
	copie.courte = AnimVie.haut(clip.courte)
	copie.entree = if clip.entree ~= nil then AnimVie.haut(clip.entree) else nil
	copie.boucle = if clip.boucle ~= nil then AnimVie.haut(clip.boucle) else nil
	copie.sortie = if clip.sortie ~= nil then AnimVie.haut(clip.sortie) else nil
	assis[id] = copie
	return copie
end

---------------------------------------------------------------------------------------------------
-- Tenir dans une durée

export type Plan = { tours: number, vitesse: number, entree: number, reste: number }

-- Combien de tours, et à quelle vitesse, pour remplir `duree` secondes (geste de récolte, cuisson). Le nombre de tours
-- est entier : un coup de pioche ne s'arrête jamais en l'air. `reste` : à tenir en pose, quand la durée est trop courte
-- ou trop longue pour les vitesses permises.
function AnimVie.plan(id: string, duree: number): Plan?
	local clip = AnimVie.clip(id)
	if clip == nil or duree ~= duree or duree <= 0 then
		return nil
	end
	local entree = if clip.entree and clip.boucle then clip.entree.duration else 0
	local tour = if clip.boucle then clip.boucle.duration else clip.complet.duration
	local total = entree + tour
	local tours = 1
	if clip.boucle ~= nil then
		tours = math.max(1, math.floor((duree - entree) / tour + 0.5))
		total = entree + tours * tour
	end
	local vitesse = math.clamp(total / duree, AnimVie.VITESSE.min, AnimVie.VITESSE.max)
	return {
		tours = tours,
		vitesse = vitesse,
		entree = entree / vitesse,
		reste = math.max(0, duree - total / vitesse),
	}
end

---------------------------------------------------------------------------------------------------
-- Quel geste ?

function AnimVie.pourGisement(genre: string?, outil: string?): string?
	return (if genre ~= nil then AnimVieData.parGisement[genre] else nil)
		or (if outil ~= nil then AnimVieData.parOutil[outil] else nil)
end

-- Geste d'un habitant : son activité d'abord, son métier ensuite ; nil : la famille simple de npc/Gestures.
function AnimVie.pourHabitant(metier: string?, activite: string?): string?
	return (if activite ~= nil then AnimVieData.parActivite[activite] else nil)
		or (if metier ~= nil then AnimVieData.parMetier[metier] else nil)
end

---------------------------------------------------------------------------------------------------
-- Contrôle

local function angle(rot: { number }): number
	return Vec.angle(Vec.euler(rot[1], rot[2], rot[3]))
end

-- Articulations hors des limites d'une pose : liste de phrases, vide si tout va bien.
function AnimVie.horsLimites(pose: { [string]: { number } }): { string }
	local erreurs = {}
	local function borne(nom: string, valeur: number, min: number, max: number)
		if valeur < min - 0.01 or valeur > max + 0.01 then
			table.insert(erreurs, `{nom} à {math.floor(valeur * 10 + 0.5) / 10}`)
		end
	end
	local l = AnimVie.limites
	for _, cote in { "Right", "Left" } do
		borne(cote .. "Elbow", pose[cote .. "Elbow"][1], l.coude.min, l.coude.max)
		borne(cote .. "Shoulder", pose[cote .. "Shoulder"][1], l.epaule.min, l.epaule.max)
		borne(cote .. "Wrist", angle(pose[cote .. "Wrist"]), 0, l.poignet)
		borne(cote .. "Knee", pose[cote .. "Knee"][1], l.genou.min, l.genou.max)
		borne(cote .. "Hip", pose[cote .. "Hip"][1], l.hanche.min, l.hanche.max)
		borne(cote .. "Ankle", angle(pose[cote .. "Ankle"]), 0, l.cheville)
	end
	local function tronc(nom: string, limite: typeof(l.taille))
		local rot = pose[nom]
		borne(nom .. " avant", rot[1], -limite.avant, limite.arriere)
		borne(nom .. " lacet", rot[2], -limite.lacet, limite.lacet)
		borne(nom .. " côté", rot[3], -limite.cote, limite.cote)
	end
	tronc("Waist", l.taille)
	tronc("Neck", l.cou)
	return erreurs
end

return AnimVie
