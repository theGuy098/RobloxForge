--!nocheck
-- Poses « vivantes » des monstres (drapeau animMonstres) : drapeau éteint = poses d'origine, valeurs finies, continuité,
-- coup à l'instant du serveur, pieds qui ne glissent pas, monstre à terre à la fin de la mort. Sur les vrais squelettes
-- des 38 fiches (data/monstres/rigs_fiches).
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local function module(chemin: string)
	if game ~= nil then
		local noeud: any = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
		for morceau in string.gmatch(chemin, "[^/]+") do
			noeud = noeud:FindFirstChild(morceau)
		end
		return (require :: any)(noeud)
	end
	return (require :: any)("../src/shared/" .. chemin)
end
local Poses = module("logic/monstres/Poses")
local Appuis = module("logic/monstres/poses/Appuis")
local Outils = module("logic/monstres/poses/Outils")
local Quadrupede = module("logic/monstres/poses/Quadrupede")
local Squelettes = module("data/monstres/squelettes")
local Rigs = module("data/monstres/rigs_fiches")
local _ = Loader

local MORPHOTYPES = {
	"Quadrupede",
	"Bipede",
	"BipedeBestial",
	"Massif",
	"Amorphe",
	"Flottant",
	"Volant",
	"Serpentiforme",
	"Crustace",
	"Hexapode",
	"Octopode",
	"Generique",
}
local COUP_JUSTE = { "Quadrupede", "Bipede", "BipedeBestial", "Massif", "Volant", "Serpentiforme" }
local STYLES = {
	"morsure",
	"griffes",
	"corne",
	"coup_queue",
	"piqure",
	"ecrasement",
	"lame",
	"crachat",
	"coup_poing",
	"pince",
	"bec",
	"tentacule",
}
local ANIMS = {
	repos = 6,
	marche = 2,
	course = 2,
	m1 = 1.6,
	mort = 3,
	reaction = 0.45,
	etourdi = 3,
	charge_prepare = 0.7,
	charge = 1,
	charge_fin = 0.8,
	cone_prepare = 0.7,
	cone_frappe = 0.6,
}
local CHAMPS = { "x", "y", "z", "rx", "ry", "rz" }
local INTERVALLE, RECUPERATION = 0.25, 0.25
local DT = 1 / 60

local function parametres(morphotype: string, style: string?, allure: string?, amplitude: number?)
	local params = Poses.params(morphotype, {
		vitesse = 1,
		amplitude = amplitude or 1,
		posture = 0,
		style = style,
		allure = allure,
	}, 0)
	params.vivant = true
	return params
end

-- Modèle d'une fiche : pivots en repère du jeu et géométrie pour Appuis.
local function modele(rig)
	local pivots, parents = {}, {}
	for nom, p in rig.pivots do
		pivots[nom] = { -p[1], p[3], p[2] }
	end
	pivots.Racine = { 0, 0, 0 }
	for _, os in Squelettes[rig.morphotype] do
		if pivots[os[1]] and pivots[os[2]] then
			parents[os[1]] = os[2]
		end
	end
	local geo = { hauteur = rig.hauteur, pivots = pivots, parents = parents, pieds = {} }
	local appuis = Appuis.preparer(geo)
	local mesures = table.clone(Outils.MESURES_DEFAUT)
	mesures.jambe = Appuis.jambe(geo) or mesures.jambe
	if appuis then
		mesures.patte, mesures.plie = Appuis.portee(appuis)
	end
	return geo, appuis, mesures
end

-- Place de chaque articulation dans le repère du monstre (studs).
local function placer(geo, pose)
	local rot, pos = {}, {}
	local H = geo.hauteur
	local function place(nom)
		if pos[nom] then
			return
		end
		local parent = geo.parents[nom]
		local t = pose[nom] or {}
		if nom == "Racine" and pose.Corps and pose.Corps == pose.Racine then
			t = {}
		end
		local r = Appuis.rotation(t.rx or 0, t.ry or 0, t.rz or 0)
		local x, y, z = (t.x or 0) * H, (t.y or 0) * H, (t.z or 0) * H
		if parent == nil then
			rot[nom], pos[nom] = r, { x, y, z }
			return
		end
		place(parent)
		local a, b, p = geo.pivots[nom], geo.pivots[parent], pos[parent]
		local dx, dy, dz =
			Appuis.applique(rot[parent], a[1] - b[1] + x, a[2] - b[2] + y, a[3] - b[3] + z)
		rot[nom] = Appuis.produit(rot[parent], r)
		pos[nom] = { p[1] + dx, p[2] + dy, p[3] + dz }
	end
	for nom in geo.pivots do
		if nom == "Racine" or geo.parents[nom] then
			place(nom)
		end
	end
	return pos
end

local function verifierFini(pose, quoi: string)
	for nom, t in pose do
		for _, champ in CHAMPS do
			local v = t[champ]
			if v ~= nil and not (v == v and math.abs(v) < 20) then
				error(`{quoi} : {nom}.{champ} = {v}`)
			end
		end
	end
end

-- Plus grand écart d'un champ entre deux poses.
local function ecart(a, b): (number, string)
	local maxi, ou = 0, ""
	local function compare(u, v)
		for nom in u do
			for _, champ in CHAMPS do
				local d = math.abs(((u[nom] or {})[champ] or 0) - ((v[nom] or {})[champ] or 0))
				if d > maxi then
					maxi, ou = d, nom .. "." .. champ
				end
			end
		end
	end
	compare(a, b)
	compare(b, a)
	return maxi, ou
end

local function entree(prep: number, coups: number, depuis: number)
	return {
		etat = "idle",
		depuisEtat = 5,
		horloge = 5,
		cycles = 0,
		vitesse = 0,
		vivant = true,
		attaque = {
			genre = "m1",
			depuis = depuis,
			preparation = prep,
			duree = prep + (coups - 1) * INTERVALLE + RECUPERATION,
			numero = 1,
		},
	}
end

-- Pose du M1 comme le client la calcule (Lecteur : choisir, puis instants recopiés dans les paramètres).
local function poseM1(morphotype: string, params, prep: number, coups: number, t: number)
	local choix = Poses.choisir(morphotype, entree(prep, coups, t))
	params.duree, params.prep, params.coups = choix.duree, choix.prep, choix.coups
	params.intervalle, params.traine = choix.intervalle, choix.traine
	local pose = Poses.compute(morphotype, choix.anim, choix.t, params)
	return pose, choix
end

return function()
	describe("poses vivantes", function()
		it("ne changent rien quand le drapeau est éteint", function()
			for anim in ANIMS do
				for t = 0, 1.4, 0.2 do
					local params = parametres("Quadrupede", "morsure", "trot")
					params.vivant = nil
					params.duree = 0.7
					local a = Poses.compute("Quadrupede", anim, t, params)
					expect((ecart(a, (Quadrupede.sample(anim, t, params))))).to.equal(0)
					expect(a.SolAvG).to.equal(nil)
				end
			end
		end)

		it(
			"ne donnent jamais de valeur infinie, pour toutes les familles et tous les coups",
			function()
				for _, morphotype in MORPHOTYPES do
					for anim, duree in ANIMS do
						for _, style in if anim == "m1" then STYLES else { "morsure" } do
							for _, amplitude in { 0.4, 1, 1.8 } do
								local params =
									parametres(morphotype, style, "bondissant", amplitude)
								params.duree = if anim == "m1" then 0.7 else nil
								for t = 0, duree, 0.05 do
									verifierFini(
										(Poses.compute(morphotype, anim, t, params)),
										`{morphotype} {anim} {style} {t}`
									)
								end
							end
						end
					end
				end
			end
		)

		it(
			"restent finies et sans saut une fois les pieds posés sur les vrais squelettes",
			function()
				for id, rig in Rigs do
					local geo, appuis, mesures = modele(rig)
					if appuis == nil then
						continue
					end
					for _, anim in { "marche", "course", "mort", "repos" } do
						local params = parametres(rig.morphotype, rig.style, rig.allure)
						params.mesures = mesures
						local avant = nil
						-- marche : une foulée en 0,8 s ; course : en 0,4 s.
						local pas = if anim == "marche"
							then DT / 0.8
							elseif anim == "course" then DT / 0.4
							else DT
						for i = 0, 120 do
							local pose = Appuis.resoudre(
								appuis,
								(Poses.compute(rig.morphotype, anim, i * pas, params))
							)
							verifierFini(pose, `{id} {anim} {i}`)
							local pos = placer(geo, pose)
							if avant then
								for nom, p in pos do
									local q = avant[nom]
									local d = math.sqrt(
										(p[1] - q[1]) ^ 2 + (p[2] - q[2]) ^ 2 + (p[3] - q[3]) ^ 2
									) / rig.hauteur
									if d > 0.3 then
										error(`{id} {anim} image {i} : {nom} saute de {d} hauteur`)
									end
								end
							end
							avant = pos
						end
					end
				end
			end
		)

		it("bouclent sans à-coup à la fin d'une foulée", function()
			for _, morphotype in { "Quadrupede", "Bipede", "Volant", "Serpentiforme", "Flottant" } do
				for _, anim in { "marche", "course" } do
					local params = parametres(morphotype, "morsure", "standard")
					local a = Poses.compute(morphotype, anim, 0.9999, params)
					local b = Poses.compute(morphotype, anim, 1.0001, params)
					expect((ecart(a, b)) < 0.05).to.equal(true)
				end
			end
		end)

		it("frappent à l'instant du serveur, à chaque coup de l'enchaînement", function()
			for _, morphotype in COUP_JUSTE do
				for _, prep in { 0.3, 0.5, 0.7 } do
					for coups = 1, 3 do
						local params = parametres(morphotype, "griffes")
						for numero = 1, coups do
							-- Autour de l'impact : le corps est au plus loin vers l'avant (-Z) à l'instant exact.
							local impact = prep + (numero - 1) * INTERVALLE
							local meilleur, instant = math.huge, 0
							for i = -6, 6 do
								local t = impact + i * DT
								local pose, choix = poseM1(morphotype, params, prep, coups, t)
								expect(choix.anim).to.equal("m1")
								expect(choix.coups).to.equal(coups)
								local z = (pose.Racine or pose.Corps).z or 0
								if z < meilleur - 1e-9 then
									meilleur, instant = z, t
								end
							end
							if math.abs(instant - impact) > DT + 1e-6 then
								error(
									`{morphotype} prep {prep} coup {numero} : {instant} au lieu de {impact}`
								)
							end
						end
						-- Annonce : le corps recule avant de frapper.
						local annonce = poseM1(morphotype, params, prep, coups, prep * 0.6)
						expect((annonce.Racine or annonce.Corps).z > 0.01).to.equal(true)
						-- Retour : plus aucun écart à la fin du geste.
						local fin = prep + (coups - 1) * INTERVALLE + RECUPERATION + Poses.TRAINE_M1
						local pose = poseM1(morphotype, params, prep, coups, fin - 1e-4)
						expect(math.abs((pose.Racine or pose.Corps).z or 0) < 0.01).to.equal(true)
					end
				end
			end
		end)

		it("montrent l'attaque même si le monstre reçoit un coup pendant qu'il frappe", function()
			local e = entree(0.5, 1, 0.3)
			e.reaction = { depuis = 0.1, numero = 1 }
			expect(Poses.choisir("Quadrupede", e).anim).to.equal("m1")
			e.vivant = nil
			expect(Poses.choisir("Quadrupede", e).anim).to.equal("reaction")
		end)

		it(
			"ne font pas glisser les pieds : à l'appui, le pied recule à la vitesse du corps",
			function()
				for id, rig in Rigs do
					local geo, appuis, mesures = modele(rig)
					if appuis == nil then
						continue
					end
					local params = parametres(rig.morphotype, rig.style, "standard")
					params.mesures = mesures
					local foulee = Poses.foulee(rig.morphotype, "marche", rig.hauteur, params)
					expect(foulee > 0.1 * rig.hauteur).to.equal(true)
					local pas = 1 / 60
					for _, sol in { "AvG", "ArD", "G" } do
						local os = if #sol == 1 then "Pied" .. sol else "Patte" .. sol
						local porte = false
						for _, m in appuis.membres do
							porte = porte or m.bas == os
						end
						if not porte then
							continue -- pas de patte, ou un moignon qui reste fixe (crocodile, ours assis)
						end
						local mesurees = 0
						for i = 0, 60 do
							local a = Poses.compute(rig.morphotype, "marche", i * pas, params)
							local b = Poses.compute(rig.morphotype, "marche", (i + 1) * pas, params)
							if a["Sol" .. sol].y == 0 and b["Sol" .. sol].y == 0 then
								local p = placer(geo, Appuis.resoudre(appuis, a))[os]
								local q = placer(geo, Appuis.resoudre(appuis, b))[os]
								local recul = q[3] - p[3]
								if math.abs(recul - foulee * pas) > 0.12 * foulee * pas then
									error(`{id} {os} image {i} : {recul} au lieu de {foulee * pas}`)
								end
								mesurees += 1
							end
						end
						expect(mesurees > 20).to.equal(true)
					end
				end
			end
		)

		it("couchent le monstre à la fin de la mort, immobile, lueurs éteintes", function()
			for id, rig in Rigs do
				local geo, appuis, mesures = modele(rig)
				local params = parametres(rig.morphotype, rig.style, rig.allure)
				params.mesures = mesures
				local function corps(t)
					local pose, echelle = Poses.compute(rig.morphotype, "mort", t, params)
					if appuis then
						pose = Appuis.resoudre(appuis, pose)
					end
					return placer(geo, pose), pose, echelle
				end
				local debut = placer(geo, {})
				local fin, pose, echelle = corps(1.4)
				local apres = corps(2.6)
				for nom, p in fin do
					expect(math.abs(p[2] - apres[nom][2]) < 0.03 * rig.hauteur).to.equal(true)
				end
				if rig.morphotype == "Amorphe" then
					expect(echelle.y < 0.5).to.equal(true) -- flaque
					continue
				end
				expect(pose.Vie.x).to.equal(1)
				-- Le haut du corps est descendu : tête ou buste au ras des autres pièces.
				local nom = if fin.Tete then "Tete" else "Corps"
				local bas = math.huge
				for _, p in fin do
					bas = math.min(bas, p[2])
				end
				local hauteurFin, hauteurDebut = fin[nom][2] - math.min(bas, 0), debut[nom][2]
				-- Une bête déjà au ras du sol debout (crocodile) n'a pas à descendre. Un corps qui flottait se juge à son
				-- inclinaison : le contact au sol (ModelAnimator.colle) le pose ensuite.
				local couche = false
				if fin.Corps and fin.Tete then
					couche = fin.Tete[2] - fin.Corps[2] < 0.5 * (debut.Tete[2] - debut.Corps[2])
				end
				if
					not couche
					and hauteurFin > 0.8 * hauteurDebut
					and hauteurFin > 0.55 * rig.hauteur
				then
					error(`{id} : {nom} à {hauteurFin} (debout : {hauteurDebut})`)
				end
			end
		end)

		it("couchent aussi le serpent et le crabe", function()
			local serpent = Poses.compute("Serpentiforme", "mort", 1.4, parametres("Serpentiforme"))
			local bascule = 0
			for _, nom in { "S1", "S2", "S3", "S4" } do
				bascule += serpent[nom].rz or 0
			end
			expect(math.abs(bascule) > 1.3).to.equal(true) -- le cou dressé est à plat
			expect(serpent.Vie.x).to.equal(1)
			for _, morphotype in { "Crustace", "Hexapode", "Octopode" } do
				local pose = Poses.compute(morphotype, "mort", 1.4, parametres(morphotype))
				expect(pose.Racine.rx).to.be.near(math.pi, 0.01) -- sur le dos
			end
		end)
	end)
end
