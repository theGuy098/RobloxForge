--!strict
-- Compile le geste propre à une compétence de classe (data/combat/PosesCompetences) pour l'arme
-- tenue. S'appuie sur Choreo : même corps, mêmes appuis et mêmes fondus que les coups d'arme.
-- L'impact tombe exactement à la fin de la préparation annoncée ; la garde est rendue à la fin.

local AnimDef = require("./AnimDef")
local Categories = require("../../data/combat/Categories")
local Choreo = require("./Choreo")
local Ik = require("./Ik")
local Moveset = require("./Moveset")
local PosesCompetences = require("../../data/combat/PosesCompetences")
local Rig = require("../../data/combat/Rig")
local Vec = require("./Vec")

local GestesCompetences = {}

-- Retour (s) après l'impact : dépassement, puis garde.
local SUITE, RETOUR, VOLTE = 0.1, 0.26, 0.34
-- Hauteur (studs) sous laquelle le bout de l'arme ne descend pas.
local MARGE_SOL = 0.15
-- Bras presque tendu (studs, de l'épaule au centre de la main).
local PORTEE = 1.8
local GENOU = { L = { -0.5, -0.85, 0, 0 }, R = { 0.5, 0.95, -25, 0.12 } }
local CROISE = { L = { 0.25, -0.75, -20, 0 }, R = { 0.35, 0.55, -35, 0 } }

local cache: { [string]: AnimDef.AnimDef } = {}
-- Erreurs de résolution inverse par geste (tests).
GestesCompetences.reports = {} :: { [string]: Choreo.Report }

local function copie(pose: any): any
	local out = {}
	for champ, valeur in pose do
		if champ ~= "suite" then
			out[champ] = if type(valeur) == "table" then table.clone(valeur) else valeur
		end
	end
	return out
end

local function poseNommee(nom: string): any
	local pose = PosesCompetences.preparations[nom] or PosesCompetences.frappes[nom]
	assert(pose, "pose de compétence inconnue : " .. nom)
	return pose
end

-- Allure de la classe et retouches de la compétence, en plus de la pose (`part` : 0 à 1).
local function corps(pose: any, allure: any, reglages: any, part: number)
	local function plus(champ: string): number
		return (allure[champ] or 0) + (reglages[champ] or 0) * part
	end
	local hips, chest = pose.hips, pose.chest
	-- Jamais plus bas que ce que les jambes savent plier, ni jambes trop tendues.
	hips.y = math.clamp((hips.y or 0) + plus("y"), -1.6, -0.2)
	hips.lean = (hips.lean or 0) + plus("lean") * 0.4
	hips.roll = (hips.roll or 0) + plus("roll")
	hips.yaw = (hips.yaw or 0) + plus("yaw") * 0.4
	chest.lean = math.clamp((chest.lean or 0) + plus("lean") * 0.6, -24, 42)
	chest.yaw = math.clamp((chest.yaw or 0) + plus("yaw") * 0.6, -60, 60)
	chest.tilt = (chest.tilt or 0) + plus("tilt")
	local ecart = (allure.ecart or 1) * (reglages.ecart or 1)
	if ecart ~= 1 and pose.feet then
		local pieds = {}
		for nom, pied in pose.feet do
			pieds[nom] = {
				math.clamp(pied[1] * ecart, -1.2, 1.2),
				math.clamp(pied[2] * ecart, -1.5, 1.1),
				pied[3],
				pied[4],
			}
		end
		pose.feet = pieds
	end
end

-- Échange gauche et droite (armes tenues de la main gauche : arcs, arbalètes).
local function miroir(pose: any)
	for _, champ in { "hand", "blade", "edge", "off" } do
		local v = pose[champ]
		if type(v) == "table" and v[1] then
			pose[champ] = { -v[1], v[2], v[3] }
		end
	end
	for _, champ in { "hips", "chest", "head" } do
		local v = pose[champ]
		if type(v) == "table" then
			local retourne = table.clone(v)
			for _, axe in { "yaw", "roll", "tilt", "x" } do
				if v[axe] then
					retourne[axe] = -v[axe]
				end
			end
			pose[champ] = retourne
		end
	end
	if pose.feet then
		local function inverse(pied: { number }?): { number }?
			return if pied then { -pied[1], pied[2], -(pied[3] or 0), pied[4] or 0 } else nil
		end
		pose.feet = { L = inverse(pose.feet.R), R = inverse(pose.feet.L) }
	end
end

-- Relève l'arme si sa pointe passerait sous le sol (un bâton est deux fois plus long qu'une dague).
local function horsDuSol(pose: any, longueur: number, coteArme: number)
	local hips, chest = pose.hips, pose.chest
	if not pose.hand or not pose.blade or not hips or not chest then
		return
	end
	local bassin = Ik.child(
		Ik.origin,
		"Root",
		Vec.euler(-(hips.lean or 0), hips.yaw or 0, hips.roll or 0),
		vector.create(hips.x or 0, (hips.y or 0) + (pose.air or 0), hips.z or 0)
	)
	local buste =
		Ik.child(bassin, "Waist", Vec.euler(-(chest.lean or 0), chest.yaw or 0, chest.tilt or 0))
	local droite = buste.pos + Vec.apply(buste.rot, Vec.new(Rig.joints.RightShoulder.a0))
	local gauche = buste.pos + Vec.apply(buste.rot, Vec.new(Rig.joints.LeftShoulder.a0))
	local epaules = (droite + gauche) * 0.5
	-- Une main demandée trop loin est ramenée à portée de son épaule.
	for champ, cote in { hand = coteArme, off = -coteArme } :: { [string]: number } do
		local v = pose[champ]
		if type(v) == "table" and v[1] then
			local epaule = (if cote > 0 then droite else gauche) - epaules
			local bras = Vec.new(v) - epaule
			local longueurBras = vector.magnitude(bras)
			if longueurBras > PORTEE then
				local p = epaule + bras * (PORTEE / longueurBras)
				pose[champ] = { p.x, p.y, p.z }
			end
		end
	end
	local lame = Vec.unit(Vec.new(pose.blade))
	local plancher = (Rig.floorY + MARGE_SOL - epaules.y - pose.hand[2]) / longueur
	if lame.y >= plancher then
		return
	end
	local y = math.clamp(plancher, -1, 0.9)
	local plat = math.sqrt(math.max(0, 1 - y * y))
		/ math.max(1e-3, math.sqrt(lame.x ^ 2 + lame.z ^ 2))
	pose.blade = { lame.x * plat, y, lame.z * plat }
end

-- Poses de tir de la catégorie (arc bandé, arbalète épaulée), avec le corps de la compétence.
local function epauler(pose: any, tir: any, reglages: any)
	pose.hand = table.clone(tir.hand)
	pose.blade = table.clone(tir.blade)
	pose.edge = { 0, 1, 0 }
	pose.off = table.clone(tir.off)
	pose.chest.yaw = tir.yaw
	pose.hips.yaw = -15
	pose.hips.lean = math.clamp(pose.hips.lean, -8, 10)
	pose.chest.lean = math.clamp(pose.chest.lean, -10, 12)
	pose.head = "target"
	if reglages.tir == "ciel" then
		pose.hand[2] += 0.75
		pose.hand[3] += 0.35
		pose.blade = { 0, 0.75, -0.66 }
		pose.off[2] -= 0.25
		pose.chest.lean = -14
	elseif reglages.tir == "sol" then
		pose.hand[2] -= 0.35
		pose.blade = { 0, -0.35, -0.94 }
	end
end

-- Déjà écrites pour la main gauche : pas de miroir.
local TIRS: { [string]: { [string]: any } } = {
	bow = {
		prep = {
			hand = { -0.15, 0.42, -2.1 },
			blade = { 0, 0, -1 },
			off = { 0.12, 0.5, -0.3 },
			yaw = -60,
		},
		impact = {
			hand = { -0.15, 0.45, -2.25 },
			blade = { 0, -0.05, -1 },
			off = { 0.45, 0.6, 0.4 },
			yaw = -60,
		},
		suite = {
			hand = { -0.2, 0.3, -2.05 },
			blade = { 0, -0.15, -1 },
			off = { 0.65, 0.5, 0.6 },
			yaw = -58,
		},
	},
	crossbow = {
		prep = {
			hand = { -0.05, -0.2, -1.4 },
			blade = { 0, -0.1, -1 },
			off = { 0.3, -0.05, -0.55 },
			yaw = -8,
		},
		impact = {
			hand = { -0.05, -0.05, -1.52 },
			blade = { 0, 0, -1 },
			off = { 0.3, 0.08, -0.6 },
			yaw = -8,
		},
		suite = {
			hand = { -0.05, 0.2, -1.32 },
			blade = { 0, 0.32, -0.95 },
			off = { 0.3, 0.2, -0.45 },
			yaw = -14,
		},
	},
}

-- Pose de passage quand l'arme fait presque demi-tour : elle passe par le haut ou par le côté, bras
-- tendu, au lieu de couper à travers le corps ou le sol. Rien si les deux poses sont proches.
local function passage(de: any, vers: any, cote: number, seuil: number): any?
	local a, b = Vec.unit(Vec.new(de.blade)), Vec.unit(Vec.new(vers.blade))
	if vector.dot(a, b) > seuil then
		return nil
	end
	local lame = a + b + vector.create(0.25 * cote, 0.15, -0.25)
	if vector.magnitude(a + b) < 0.9 then
		lame = if math.max(a.y, b.y) > 0.35
			then vector.create(0.25 * cote, 1, -0.3)
			else vector.create(cote, 0.25, -0.35)
	end
	-- Jamais pointe en arrière au passage : elle raserait la tête.
	lame = Vec.unit(vector.create(lame.x, lame.y, math.min(lame.z, -0.2)))
	local function milieu(x: number?, y: number?): number
		return ((x or 0) + (y or 0)) / 2
	end
	local pose: any = {
		hips = {},
		chest = {},
		hand = {
			milieu(de.hand[1], vers.hand[1]) + 0.35 * cote,
			milieu(de.hand[2], vers.hand[2])
				+ 0.15
				+ math.max(0, -0.9 - milieu(de.hand[2], vers.hand[2])) * 0.8,
			math.min(-1.0, milieu(de.hand[3], vers.hand[3])),
		},
		blade = { lame.x, lame.y, lame.z },
		air = milieu(de.air, vers.air) * 1.3,
	}
	for _, champ in { "yaw", "lean", "y", "roll" } do
		pose.hips[champ] = milieu(de.hips[champ], vers.hips[champ])
	end
	for _, champ in { "yaw", "lean", "tilt" } do
		pose.chest[champ] = milieu(de.chest[champ], vers.chest[champ])
	end
	if type(vers.off) == "table" and type(de.off) == "table" and vers.off[1] and de.off[1] then
		pose.off = {
			milieu(de.off[1], vers.off[1]),
			milieu(de.off[2], vers.off[2]),
			milieu(de.off[3], vers.off[3]),
		}
	end
	return pose
end

-- Demi-tailles de la tête et du buste, pour la réparation ci-dessous.
local CORPS: { [string]: vector } = {
	Head = vector.create(0.6, 0.6, 0.6),
	UpperTorso = vector.create(1, 0.8, 0.5),
}

-- Cinématique du buste, de la tête et du bras armé seulement : trois fois moins de calcul.
local function cadresUtiles(pose: AnimDef.Sample, prefixe: string): any
	local racine = pose.Root
	local bassin = Ik.child(
		Ik.origin,
		"Root",
		Vec.euler(racine[1], racine[2], racine[3]),
		vector.create(racine[4] or 0, racine[5] or 0, racine[6] or 0)
	)
	local function enfant(parent: any, nom: string): any
		local r = pose[nom]
		return Ik.child(parent, nom, Vec.euler(r[1], r[2], r[3]))
	end
	local buste = enfant(bassin, "Waist")
	local bras = enfant(enfant(buste, prefixe .. "Shoulder"), prefixe .. "Elbow")
	return {
		UpperTorso = buste,
		Head = enfant(buste, "Neck"),
		[prefixe .. "LowerArm"] = bras,
		[prefixe .. "Hand"] = enfant(bras, prefixe .. "Wrist"),
	}
end

-- Gravité (0 = rien) d'une arme qui traverse le corps ou le sol à un instant.
local function faute(cadres: any, main: string, longueur: number): number
	local f = cadres[main]
	local axe = Vec.apply(f.rot, vector.create(0, 0, -1))
	local pire = math.max(0, Rig.floorY - 0.2 - (f.pos.y + axe.y * longueur))
	for nom, demi in CORPS do
		local piece = cadres[nom]
		for k = 0, 6 do
			local l =
				Vec.invApply(piece.rot, f.pos + axe * (0.6 + (longueur - 0.6) * k / 6) - piece.pos)
			local dedans =
				math.min(demi.x - math.abs(l.x), demi.y - math.abs(l.y), demi.z - math.abs(l.z))
			pire = math.max(pire, dedans - 0.2)
		end
	end
	return pire
end

-- Entre deux poses justes, le poignet peut faire passer l'arme à travers le corps ou le sol. On
-- ajoute alors une pose au milieu, où seul le poignet change : l'arme passe par la voie libre.
local function reparer(anim: AnimDef.AnimDef, cote: number, longueur: number)
	local prefixe = if cote > 0 then "Right" else "Left"
	local main, poignet = prefixe .. "Hand", prefixe .. "Wrist"
	local tampon: AnimDef.Sample = {}
	local function segment(i: number): (number, number)
		local a, b = anim.keyposes[i].t, anim.keyposes[i + 1].t
		local pire, quand = 0, (a + b) / 2
		local pas = math.max(3, math.floor((b - a) / 0.033))
		for k = 1, pas - 1 do
			local t = a + (b - a) * k / pas
			local grave =
				faute(cadresUtiles(AnimDef.sample(anim, t, tampon), prefixe), main, longueur)
			if grave > pire then
				pire, quand = grave, t
			end
		end
		return pire, quand
	end
	local i, essais = 1, 0
	while i < #anim.keyposes do
		local pire, quand = segment(i)
		local de, vers = anim.keyposes[i], anim.keyposes[i + 1]
		if pire <= 0.05 or essais >= 12 or vers.t - de.t < 0.03 then
			i += 1
			continue
		end
		essais += 1
		local t = math.clamp(quand, de.t + 0.012, vers.t - 0.012)
		local valeurs = AnimDef.sample(anim, t)
		local cadres = cadresUtiles(valeurs, prefixe)
		local bras = cadres[prefixe .. "LowerArm"].rot
		local haut = Vec.apply(cadres[main].rot, vector.create(0, 1, 0))
		local joints: { [string]: AnimDef.JointPose } = {}
		local suivants: { [string]: AnimDef.JointPose } = {}
		for nom, v in valeurs do
			local but = vers.joints[nom]
			joints[nom] = {
				rot = { v[1], v[2], v[3] },
				pos = if v[4] then { v[4], v[5], v[6] } else nil,
				ease = if but.dir == "Out" then "Linear" else but.ease,
				dir = "In",
			}
			local lineaire = but.dir == "In"
			suivants[nom] = {
				rot = but.rot,
				pos = but.pos,
				ease = if lineaire then "Linear" else but.ease,
				dir = "Out",
			}
		end
		local avant, apres = de.joints[poignet].rot, vers.joints[poignet].rot
		local anciens = vers.joints
		table.insert(anim.keyposes, i + 1, { t = t, joints = joints })
		vers.joints = suivants
		local actuelle = Vec.apply(cadres[main].rot, vector.create(0, 0, -1))
		local meilleur, retenu = pire, nil
		for _, voie in
			{
				actuelle + vector.create(0.4 * cote, 0.6, -0.3),
				vector.create(0.3 * cote, 0.9, -0.4),
				vector.create(0.9 * cote, 0.3, -0.4),
				vector.create(0.2 * cote, 0.2, -1),
				vector.create(0.8 * cote, 0.4, 0.4),
				vector.create(-0.6 * cote, 0.4, -0.8),
				vector.create(cote, 0, -0.1),
				vector.create(0.1 * cote, 1, 0.4),
			}
		do
			local x, y, z = Vec.toEuler(Vec.relative(bras, Vec.basis(voie, haut)))
			x, y, z = Vec.continuous(x, y, z, avant[1], avant[2], avant[3])
			joints[poignet].rot = { x, y, z }
			local a, b, c = Vec.continuous(apres[1], apres[2], apres[3], x, y, z)
			suivants[poignet].rot = { a, b, c }
			local grave = math.max((segment(i)), (segment(i + 1)))
			if grave < meilleur - 0.02 then
				meilleur, retenu = grave, { joints[poignet].rot, suivants[poignet].rot }
			end
		end
		if retenu then
			joints[poignet].rot, suivants[poignet].rot = retenu[1], retenu[2]
			-- La suite garde la même écriture d'angles, sans tour de poignet en trop.
			for k = i + 3, #anim.keyposes do
				local r, d = anim.keyposes[k].joints[poignet], anim.keyposes[k - 1].joints[poignet]
				local a, b, c =
					Vec.continuous(r.rot[1], r.rot[2], r.rot[3], d.rot[1], d.rot[2], d.rot[3])
				r.rot = { a, b, c }
			end
		else
			table.remove(anim.keyposes, i + 1)
			vers.joints = anciens
			i += 1
		end
	end
end

-- Entre deux poses, une cheville peut s'enfoncer : on ajoute une pose où le bassin la relève.
local function releverPieds(anim: AnimDef.AnimDef)
	local i, essais = 1, 0
	while i < #anim.keyposes and essais < 4 do
		local de, vers = anim.keyposes[i], anim.keyposes[i + 1]
		local creux, quand = 0, de.t
		for k = 1, 4 do
			local t = de.t + (vers.t - de.t) * k / 5
			local cadres = Ik.solve(AnimDef.sample(anim, t))
			for _, cote in { "Right", "Left" } do
				local jambe = cadres[cote .. "LowerLeg"]
				local cheville = jambe.pos
					+ Vec.apply(jambe.rot, Vec.new(Rig.joints[cote .. "Ankle"].a0))
				local fond = Rig.floorY + Rig.ankleHeight - cheville.y
				if fond > creux then
					creux, quand = fond, t
				end
			end
		end
		if creux > 0.18 and vers.t - de.t > 0.03 then
			essais += 1
			local joints: { [string]: AnimDef.JointPose } = {}
			local suivants: { [string]: AnimDef.JointPose } = {}
			for nom, v in AnimDef.sample(anim, quand) do
				local but = vers.joints[nom]
				joints[nom] = {
					rot = { v[1], v[2], v[3] },
					pos = if v[4] then { v[4], v[5] + creux, v[6] } else nil,
					ease = if but.dir == "Out" then "Linear" else but.ease,
					dir = "In",
				}
				suivants[nom] = {
					rot = but.rot,
					pos = but.pos,
					ease = if but.dir == "In" then "Linear" else but.ease,
					dir = "Out",
				}
			end
			vers.joints = suivants
			table.insert(anim.keyposes, i + 1, { t = quand, joints = joints })
			i += 1
		end
		i += 1
	end
end

local function cle(t: number, pose: any, style: string, sens: string): any
	pose.t = math.floor(t * 1000 + 0.5) / 1000
	pose.ease = { style, sens }
	return pose
end

function GestesCompetences.existe(id: string): boolean
	return PosesCompetences.gestes[id] ~= nil
end

local function cleCache(id: string, categorie: string, preparation: number): string
	return string.format("%s|%s|%.3f", id, categorie, preparation)
end

-- Geste déjà calculé, sinon nil (ne calcule rien : sûr en plein combat).
function GestesCompetences.pret(
	id: string,
	categorie: string?,
	preparation: number
): AnimDef.AnimDef?
	return cache[cleCache(id, Categories.get(categorie).id, preparation)]
end

-- Geste de la compétence `id` pour la catégorie d'arme donnée ; nil si elle n'en a pas.
function GestesCompetences.build(
	id: string,
	categorie: string?,
	preparation: number
): AnimDef.AnimDef?
	local geste = PosesCompetences.gestes[id]
	if not geste then
		return nil
	end
	local category = Categories.get(categorie)
	local nomCache = cleCache(id, category.id, preparation)
	local pret = cache[nomCache]
	if pret then
		return pret
	end

	local moveset = category.moveset
	local attente = Moveset.get(category.id).common.idle
	local reglages = geste[3]
	local allure = PosesCompetences.allures[string.match(id, "^([%w_]+)%.") :: string] or {}
	local gauche = moveset.weaponSide == "Left"
	local tirs = if reglages.tir then TIRS[moveset.family] else nil
	local impact = math.max(0.12, preparation)
	local cote = if gauche then -1 else 1

	local modele = poseNommee(geste[2])
	local prep, frappe, suite = copie(poseNommee(geste[1])), copie(modele), copie(modele)
	for champ, valeur in modele.suite or {} :: { [string]: any } do
		if type(suite[champ]) == "table" and (champ == "hips" or champ == "chest") then
			for sous, v in valeur do
				suite[champ][sous] = v
			end
		else
			suite[champ] = table.clone(valeur)
		end
	end
	for _, pose in { frappe, suite } do
		if reglages.main then
			pose.off = table.clone(PosesCompetences.mains[reglages.main])
		end
		if reglages.prise then
			pose.off = { grip = -0.6 }
		end
		if reglages.genou then
			pose.feet = GENOU
			pose.hips.y = -1.5
		elseif reglages.croise then
			pose.feet = CROISE
		end
		corps(pose, allure, reglages, 1)
	end
	corps(prep, allure, reglages, 0.35)
	if reglages.genou then
		prep.hips.y = -0.9
	end
	-- Lancer de l'arme elle-même : le bras armé fait le geste de l'autre main.
	if reglages.bras == "arme" then
		for _, pose in { frappe, suite } do
			pose.hand, pose.off = { 0.45, pose.off[2], pose.off[3] }, { -1.2, -0.7, 0.35 }
			pose.blade = { -0.1, -0.15, -1 }
			pose.chest.yaw = 24
			pose.hips.yaw = 10
		end
	end

	local poses = { prep, frappe, suite }
	for _, pose in poses do
		-- Les tirs sont déjà écrits pour la main gauche, appuis compris.
		if gauche and not tirs then
			miroir(pose)
		end
		pose.air = 0
		pose.space = "world"
		pose.head = pose.head or "target"
		pose.feet = pose.feet or table.clone(moveset.poses.guard.feet)
	end
	if tirs then
		epauler(prep, tirs.prep, reglages)
		epauler(frappe, tirs.impact, reglages)
		epauler(suite, tirs.suite, reglages)
	end
	prep.air = reglages.saut or 0
	if prep.air > 0 then
		local pieds = {}
		for nom, pied in prep.feet do
			pieds[nom] =
				{ pied[1] * 0.7, pied[2] * 0.6, pied[3], if nom == "L" then 0.35 else 0.15 }
		end
		prep.feet = pieds
	end
	for _, pose in poses do
		horsDuSol(pose, moveset.weaponLength, cote)
	end

	-- Bras tendu qui tourne avec les hanches, pour les tours sur soi.
	local function tourne(t: number, lacet: number, air: number): any
		return cle(t, {
			space = "body",
			head = "follow",
			hips = { yaw = lacet, lean = 6, y = -0.32, roll = 0 },
			chest = { yaw = -10 * cote, lean = 8, tilt = 0 },
			hand = { 1.7 * cote, -0.1, -0.35 },
			blade = { cote, 0.14, -0.15 },
			off = { -1.35 * cote, -0.25, 0.1 },
			feet = { L = { -0.5, -0.15, 0, 0.35 }, R = { 0.5, 0.15, 0, 0.25 } },
			air = air,
		}, "Linear", "InOut")
	end

	local keys: { any } = { { t = 0, pose = "guard", ease = { "Sine", "InOut" } } }
	-- Élan : pris vite, tenu un instant quand la préparation est longue, puis frappe sèche.
	local elan = if reglages.tour then impact * 0.36 else impact * 0.55
	table.insert(keys, cle(elan, prep, "Quad", "Out"))
	if reglages.tour then
		local sens = reglages.tour * (if gauche then -1 else 1)
		local depart = prep.hips.yaw
		local arrivee = frappe.hips.yaw + 360 * sens
		table.insert(keys, tourne(impact * 0.68, depart + (arrivee - depart) * 0.5, prep.air * 0.8))
		frappe.hips.yaw = arrivee
		suite.hips.yaw += 360 * sens
	elseif impact >= 0.3 then
		local retenue = copie(prep)
		retenue.chest.lean += if retenue.chest.lean < 0 then -3 else 3
		table.insert(keys, cle(impact * 0.76, retenue, "Sine", "InOut"))
	end
	if not reglages.tour and not tirs then
		local milieu = passage(prep, frappe, cote, -0.1)
		if milieu then
			horsDuSol(milieu, moveset.weaponLength, cote)
			local depart = keys[#keys].t
			table.insert(keys, cle(depart + (impact - depart) * 0.62, milieu, "Quad", "In"))
		end
	end
	table.insert(keys, cle(impact, frappe, if impact >= 0.3 then "Cubic" else "Quad", "In"))
	local t = impact + SUITE
	table.insert(keys, cle(t, suite, "Quad", "Out"))
	if reglages.volte then
		local sens = reglages.volte * (if gauche then -1 else 1)
		local lacet = suite.hips.yaw
		table.insert(keys, tourne(t + VOLTE * 0.22, lacet + 80 * sens, 0))
		table.insert(keys, tourne(t + VOLTE * 0.5, lacet + 180 * sens, 0))
		table.insert(keys, tourne(t + VOLTE * 0.85, lacet + 310 * sens, 0))
		t += VOLTE
	else
		local tenue = reglages.tenue or 0.05
		if string.find(id, "%.") and modele.suite == nil then
			tenue += 0.3 -- renfort : la posture se tient, elle est toute la compétence
		end
		table.insert(keys, cle(t + tenue, copie(suite), "Sine", "InOut"))
		t += tenue
		-- Après un tour, la garde est écrite au plus près : on ne se dévisse pas.
		local garde = table.clone(moveset.poses.guard)
		garde.hips = table.clone(garde.hips)
		garde.hips.yaw = Vec.near(garde.hips.yaw or 0, suite.hips.yaw)
		local milieu = if tirs then nil else passage(suite, garde, cote, 0.6)
		if milieu then
			horsDuSol(milieu, moveset.weaponLength, cote)
			table.insert(keys, cle(t + RETOUR * 0.5, milieu, "Sine", "In"))
		end
		t += RETOUR
	end
	local dernier = keys[#keys]
	local fin = t + (if reglages.volte then 0.12 else 0)
	table.insert(keys, {
		t = math.floor(fin * 1000 + 0.5) / 1000,
		pose = "guard",
		space = "world",
		air = 0,
		head = moveset.poses.guard.head,
		hips = {
			yaw = Vec.near(moveset.poses.guard.hips.yaw or 0, dernier.hips.yaw),
			roll = 0,
		},
		ease = { "Sine", "InOut" },
	})

	local repos = attente.keyposes[1].joints
	local rapport = Moveset.reports[attente.id]
	local anim, report = Choreo.compile({
		id = "competence." .. id,
		duration = keys[#keys].t,
		keys = keys,
		markers = { { t = math.floor(impact * 1000 + 0.5) / 1000, name = "Hit" } },
	}, {
		vocabulary = moveset.poses,
		base = moveset.poses.guard,
		weaponSide = moveset.weaponSide,
		weaponLength = moveset.weaponLength,
		previous = { joints = repos, edge = rapport.edge },
	})
	-- Fin exactement dans la garde d'attente, sans vrille.
	local cles = anim.keyposes
	for nom, joint in repos do
		local avant = cles[#cles - 1].joints[nom].rot
		local x, y, z =
			Vec.continuous(joint.rot[1], joint.rot[2], joint.rot[3], avant[1], avant[2], avant[3])
		cles[#cles].joints[nom].rot = { x, y, z }
	end
	releverPieds(anim)
	reparer(anim, cote, moveset.weaponLength)
	GestesCompetences.reports[nomCache] = report
	cache[nomCache] = anim
	return anim
end

return GestesCompetences
