-- Joue les animations d'un monstre comme le fait le client (pose, appuis, suiveurs, contact au sol) à 60 images par
-- seconde, hors de Roblox, et écrit la place de chaque articulation. Appelé par tools/monstres/planches_anim.py :
--   lune run tools/monstres/lua/planches_anim.luau <rig.json> <sortie.json>
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")

local Appuis = require("../../../src/shared/logic/monstres/poses/Appuis")
local Poses = require("../../../src/shared/logic/monstres/Poses")
local Secondaires = require("../../../src/shared/logic/monstres/poses/Secondaires")

local rig = serde.decode("json", fs.readFile(process.args[1]))
local H = rig.hauteur
local DT = 1 / 60
local AU_SOL =
	{ repos = true, marche = true, reaction = true, etourdi = true, mort = true, m1 = true }
local EN_L_AIR = { Volant = true, Flottant = true }

local CHARGES = { ruee = true, bond = true, roulade = true, plongeon = true }
local GESTE_PREP = 0.9

local geo = { hauteur = H, pivots = rig.pivots, parents = rig.parents, pieds = rig.pieds }
local ordre = {}
do
	local faits = {}
	local function range(nom)
		if faits[nom] then
			return
		end
		faits[nom] = true
		if rig.parents[nom] then
			range(rig.parents[nom])
		end
		table.insert(ordre, nom)
	end
	for nom in rig.pivots do
		range(nom)
	end
end

local function lisse(k)
	return k * k * (3 - 2 * k)
end
local function fondre(a, b, k)
	local s = {}
	local function mel(x, y)
		local r = {}
		for _, c in { "x", "y", "z", "rx", "ry", "rz" } do
			r[c] = (x[c] or 0) + ((y[c] or 0) - (x[c] or 0)) * k
		end
		return r
	end
	for n, t in b do
		s[n] = mel(a[n] or {}, t)
	end
	for n, t in a do
		if b[n] == nil then
			s[n] = mel(t, {})
		end
	end
	return s
end

local function identiques(a, b)
	for _, c in { "x", "y", "z", "rx", "ry", "rz" } do
		if (a[c] or 0) ~= (b[c] or 0) then
			return false
		end
	end
	return true
end

local function placer(pose, echelle, correction)
	local e = echelle or { x = 1, y = 1, z = 1 }
	local monde = {}
	for _, nom in ordre do
		local t = pose[nom] or {}
		if
			nom == "Racine"
			and pose.Racine
			and pose.Corps
			and identiques(pose.Racine, pose.Corps)
		then
			t = {} -- même décalage écrit deux fois : ModelAnimator ne garde que « Corps »
		end
		local r = Appuis.rotation(t.rx or 0, t.ry or 0, t.rz or 0)
		local parent = rig.parents[nom]
		local x, y, z = (t.x or 0) * H, (t.y or 0) * H, (t.z or 0) * H
		if parent == nil then
			monde[nom] = { r = r, p = { x, y + correction, z } }
		else
			local m, a, b = monde[parent], rig.pivots[nom], rig.pivots[parent]
			local dx, dy, dz = Appuis.applique(
				m.r,
				(a[1] - b[1]) * e.x + x,
				(a[2] - b[2]) * e.y + y,
				(a[3] - b[3]) * e.z + z
			)
			monde[nom] = {
				r = Appuis.produit(m.r, r),
				p = { m.p[1] + dx, m.p[2] + dy, m.p[3] + dz },
			}
		end
	end
	return monde
end

-- Point le plus bas des boîtes des pièces, comme ModelAnimator.colle. `garde` : pièces à mesurer.
local function plusBas(monde, e, garde)
	local bas = math.huge
	for _, piece in rig.pieces do
		if garde and not garde(piece.articulation) then
			continue
		end
		local m = monde[piece.articulation]
		local pv = rig.pivots[piece.articulation]
		local cy = m.p[2]
			+ m.r[4] * (piece.centre[1] - pv[1]) * e.x
			+ m.r[5] * (piece.centre[2] - pv[2]) * e.y
			+ m.r[6] * (piece.centre[3] - pv[3]) * e.z
		local demi = (
			math.abs(m.r[4]) * piece.taille[1] * e.x
			+ math.abs(m.r[5]) * piece.taille[2] * e.y
			+ math.abs(m.r[6]) * piece.taille[3] * e.z
		) / 2
		bas = math.min(bas, cy - demi)
	end
	return bas
end

local function jouer(vivant, anim, duree)
	local params = Poses.params(rig.morphotype, {
		vitesse = 1,
		amplitude = rig.amplitude,
		posture = rig.posture,
		style = rig.style,
		allure = rig.allure,
	}, 0)
	params.vivant = vivant
	params.mesures = if vivant then rig.mesures else nil
	local appuis = if vivant then Appuis.preparer(geo) else nil
	if appuis then
		rig.mesures.aile = rig.pivots.AileG ~= nil
		rig.mesures.jambe = Appuis.jambe(geo)
		rig.mesures.patte, rig.mesures.plie = Appuis.portee(appuis)
	end
	local suiveurs = if vivant
		then Secondaires.preparer(H, rig.pivots, rig.parents, rig.centres)
		else nil
	local vitesse = if anim == "marche" then rig.vitesseMarche elseif anim == "course" then 12 else 0
	local foulee = Poses.foulee(rig.morphotype, anim, H, params)
	local prep, attaque = rig.prep, rig.prep + 0.25 * rig.coups
	local images, cycles, correction, depart = {}, 0, 0, nil
	local derniere = (Poses.compute(rig.morphotype, "repos", 0, params))
	local monde = placer(derniere, nil, 0)
	local poses = false
	local cle, fondu, reste, depuisPose = "repos", 0, 0, derniere
	local eprec = { x = 1, y = 1, z = 1 }
	for i = 0, math.floor(duree * 60 + 0.5) do
		local t = i * DT
		if foulee > 0 then
			cycles += vitesse * DT / foulee
		end
		local choix = Poses.choisir(rig.morphotype, {
			etat = if anim == "marche" then "walk" elseif anim == "course" then "run" else "idle",
			depuisEtat = t,
			horloge = t,
			cycles = cycles,
			vitesse = vitesse,
			vivant = vivant,
			mort = if anim == "mort" then t else nil,
			attaque = if anim == "m1"
				then { genre = "m1", depuis = t, preparation = prep, duree = attaque, numero = 1 }
				else nil,
		})
		if string.sub(anim, 1, 2) == "g:" then
			-- Geste d'attaque (poses/Attaque) : « g:<nom> » ; charges : 0,35 s de trajet.
			local nom = string.sub(anim, 3)
			local trajet = if CHARGES[nom] then 0.35 else nil
			local fin = GESTE_PREP + (if trajet then trajet + 0.6 else 0.7)
			if t < fin then
				choix = {
					anim = "geste",
					t = t,
					cle = "geste",
					bref = true,
					geste = nom,
					instants = { prep = GESTE_PREP, duree = fin, trajet = trajet, numero = 1 },
				}
			end
		end
		params.geste, params.instants = choix.geste, choix.instants
		params.duree, params.prep, params.coups = choix.duree, choix.prep, choix.coups
		params.intervalle, params.traine = choix.intervalle, choix.traine
		if choix.cle ~= cle then
			cle, fondu = choix.cle, if choix.bref then 0.08 else 0.2
			reste, depuisPose = fondu, derniere
		end
		local pose, echelle = Poses.compute(rig.morphotype, choix.anim, choix.t, params)
		reste = math.max(0, reste - DT)
		if reste > 0 then
			pose = fondre(depuisPose, pose, lisse(1 - reste / fondu))
		end
		derniere = pose
		-- Contact au sol, mesuré sur l'image précédente (ModelAnimator.colle).
		local ecart
		if poses then
			-- Pieds posés par calcul : le corps n'est relevé que si le tronc touche le sol, puis il revient à zéro.
			local tronc = plusBas(monde, eprec, Appuis.estTronc)
			correction += (math.max(0, correction - tronc) - correction) * 0.8
			ecart = 0
		else
			if vivant and pose.Vie then
				local membres = plusBas(monde, eprec, Appuis.compteMort)
				local tronc = Appuis.porteCouche(
					plusBas(monde, eprec, function(nom)
						return Appuis.estTronc(nom) and not Appuis.estTete(nom)
					end),
					plusBas(monde, eprec, Appuis.estTete),
					H
				)
				local couche = if derniere.Vie then derniere.Vie.y or 0 else 0
				ecart = if tronc == math.huge then membres else membres + (tronc - membres) * couche
			else
				ecart = plusBas(monde, eprec)
			end
		end
		if poses then
			poses = false
		elseif ecart < 0 or (AU_SOL[anim] and not EN_L_AIR[rig.morphotype]) then
			local borne = H * (if anim == "mort" then 0.9 else 0.35)
			correction = math.clamp(correction - ecart * 0.8, -borne, borne)
		end
		if appuis then
			poses = Appuis.portent(appuis, pose)
			pose = Appuis.resoudre(appuis, pose)
		end
		if vivant then
			pose = Appuis.ancrer(geo, pose, "S5")
		end
		if suiveurs then
			pose = Secondaires.avancer(suiveurs, pose, DT)
		end
		eprec = echelle or { x = 1, y = 1, z = 1 }
		monde = placer(pose, echelle, correction)
		local os = {}
		for nom, m in monde do
			local r = table.create(9)
			for j = 1, 9 do
				r[j] = m.r[j]
			end
			os[nom] = { r = r, p = m.p }
		end
		table.insert(images, {
			t = t,
			os = os,
			e = { eprec.x, eprec.y, eprec.z },
			vie = if pose.Vie then pose.Vie.x else 0,
		})
	end
	return { images = images, vitesse = vitesse, foulee = foulee }
end

local sortie = {}
for _, nom in { "avant", "apres" } do
	sortie[nom] = {}
	for anim, duree in rig.animations do
		sortie[nom][anim] = jouer(nom == "apres", anim, duree)
	end
end
fs.writeFile(process.args[2], serde.encode("json", sortie))
