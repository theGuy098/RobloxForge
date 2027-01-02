--!nocheck
-- Déplacements (drapeau animDeplacement) : nage, escalade, air, arrivée, blessure, allure de l'arme.
-- Lune seulement : le vrai AnimPlayer tourne dans un faux Roblox.
if game ~= nil then
	return function() end
end

local Faux = (require :: any)("../tools/interface/faux_roblox")
local roblox = (require :: any)("@lune/roblox")
local AnimDef = (require :: any)("../src/shared/logic/combat/AnimDef")
local AnimVie = (require :: any)("../src/shared/logic/AnimVie")
local Ik = (require :: any)("../src/shared/logic/combat/Ik")
local Rig = (require :: any)("../src/shared/data/combat/Rig")
local Data = (require :: any)("../src/shared/data/gestes/Deplacement")
local Deplacement = (require :: any)("../src/shared/logic/Deplacement")
local Categories = (require :: any)("../src/shared/data/combat/Categories")

local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local IMAGE = 1 / 60

local function contexte(change)
	local c = { etat = "Running", vitesse = 0, vy = 0, action = false, vie = 1 }
	for cle, valeur in change or {} do
		c[cle] = valeur
	end
	return c
end

local function mode(change, suivi)
	local choix = Deplacement.avancer(suivi or Deplacement.suivi(), contexte(change), IMAGE)
	return if choix then choix.id else nil
end

local function angle(a, b)
	local _, w = (a.Rotation:Inverse() * b.Rotation):ToAxisAngle()
	return math.deg(math.abs(w))
end

-- Un corps R15 dont chaque articulation se pose à la main. `etat`, `vitesse`, `vie` : ce que le jeu en dit.
local function monter(drapeau)
	local w = Faux.monde({
		width = 640,
		height = 360,
		insets = { left = 0, right = 0, top = 36, bottom = 0 },
		touch = true,
		langue = "fr",
	})
	local m = { w = w, etat = "Running", rayon = nil }
	w.module("src/shared/data/ServerConfig.lua").features.animDeplacement = drapeau
	local Enum = w.env.Enum
	w.humanoid.RigType = Enum.HumanoidRigType.R15
	w.humanoid.HipHeight = 2.68
	w.humanoid.MaxHealth = 100
	w.humanoid.Health = 100
	w.humanoid:FindFirstChildOfClass("Animator").EvaluationThrottled = false
	w.humanoid.GetState = function()
		return Enum.HumanoidStateType[m.etat]
	end
	m.racine = w.character:FindFirstChild("HumanoidRootPart")
	m.racine.Size = Vector3.new(2, 2, 1)
	w.env.workspace.Raycast = function()
		return m.rayon
	end
	m.joints = {}
	for nom in Rig.joints do
		local joint = w.env.Instance.new("Motor6D")
		joint.Name = nom
		joint.Transform = CFrame.new()
		joint.Parent = m.racine
		m.joints[nom] = joint
	end
	m.anim = w.module("src/client/controllers/combat/AnimPlayer.lua")
	w.fait(function()
		m.anim.start()
	end)
	m.marche = {}
	function m.va(x, y, z)
		m.racine.AssemblyLinearVelocity = Vector3.new(x, y, z)
	end
	-- L'Animator réécrit tout à chaque image (`muet` : il se repose), puis le moteur passe.
	function m.images(n, chaque, muet)
		for _ = 1, n do
			if not muet then
				for nom, joint in m.joints do
					joint.Transform = m.marche[nom] or CFrame.new()
				end
			end
			w.avance(IMAGE, IMAGE)
			if chaque then
				chaque()
			end
		end
		assert(#w.errors == 0, w.errors[1])
	end
	function m.bouge()
		local total = 0
		for nom, joint in m.joints do
			total = math.max(total, angle(joint.Transform, m.marche[nom] or CFrame.new()))
		end
		return total
	end
	return m
end

return function()
	describe("Déplacement : poses", function()
		it("articulations dans leurs limites, mains et pieds là où la pose le demande", function()
			for id, cycle in Data.cycles do
				local def = Deplacement.def(id)
				local rapport = Deplacement.rapports[id]
				assert(rapport.hand < 0.15, `{id} : main à {rapport.hand} de sa cible`)
				assert(rapport.foot < 0.05, `{id} : pied à {rapport.foot} de sa cible`)
				for pas = 0, 60 do
					local t = cycle.duree * pas / 60 - (if pas == 60 then 1e-4 else 0)
					local faux = AnimVie.horsLimites(AnimDef.sample(def, t))
					assert(#faux == 0, `{id} à {t} : {faux[1]}`)
				end
			end
		end)

		it("une boucle se referme et aucun membre ne saute d'une image à l'autre", function()
			for id, cycle in Data.cycles do
				local def = Deplacement.def(id)
				local avant = Ik.solve(AnimDef.sample(def, 0))
				local debut = avant
				local n = math.floor(cycle.duree / IMAGE)
				for pas = 1, n do
					local ici = Ik.solve(AnimDef.sample(def, pas * IMAGE - 1e-4))
					for nom, os in ici do
						local d = vector.magnitude(os.pos - avant[nom].pos)
						assert(d < 0.34, `{id} : {nom} saute de {d} à {pas * IMAGE}`)
					end
					avant = ici
				end
				if cycle.boucle then
					local fin = Ik.solve(AnimDef.sample(def, cycle.duree - 1e-4))
					for nom, os in fin do
						local d = vector.magnitude(os.pos - debut[nom].pos)
						assert(d < 0.05, `{id} : {nom} finit à {d} du début`)
					end
				end
			end
		end)

		it("escalade : la main qui tient ne glisse pas sur le mur", function()
			for id, course in Data.course do
				local def = Deplacement.def(id)
				for nom, depart in { RightHand = 0, LeftHand = 0.5, LeftFoot = 0, RightFoot = 0.5 } do
					local bas, haut = math.huge, -math.huge
					for pas = 1, 19 do
						local p = depart + pas / 40
						local y = Ik.solve(AnimDef.sample(def, p % 1))[nom].pos.y + p * course
						bas, haut = math.min(bas, y), math.max(haut, y)
					end
					assert(haut - bas < 0.2, `{id} : {nom} glisse de {haut - bas}`)
				end
			end
		end)
	end)

	describe("Déplacement : choix", function()
		it("nage : surface, plongée, sur place", function()
			expect(mode({ etat = "Swimming" })).to.equal("nage_place")
			local large = { etat = "Swimming", vitesse = 14, profondeur = 1 }
			expect(mode(large)).to.equal("nage_surface")
			large.profondeur = 9
			expect(mode(large)).to.equal("nage_plongee")
			expect(mode({ etat = "Swimming", vitesse = 3, vy = -12, profondeur = 1 })).to.equal(
				"nage_plongee"
			)
		end)

		it(
			"nageur à plat, tête en bas quand il descend, droit sur place ou s'il frappe",
			function()
				local function penche(vitesse, vy, action)
					return Deplacement.inclinaison(
						contexte({ vitesse = vitesse, vy = vy, action = action or false })
					)
				end
				expect(penche(0, 0)).to.equal(0)
				assert(penche(14, 0) > 70 and penche(14, 0) < 90, "pas à plat")
				assert(penche(2, -14) > 120, "descend sans piquer")
				assert(penche(0, 14) < 10, "remonte couché")
				assert(penche(14, 0, true) < 20, "frappe couché")
			end
		)

		it("escalade : avance avec le corps, recule en descendant, tient à l'arrêt", function()
			local suivi = Deplacement.suivi()
			local c = contexte({ etat = "Climbing", vy = 6, echelle = true })
			local choix
			for _ = 1, 10 do
				choix = Deplacement.avancer(suivi, c, IMAGE)
			end
			expect(choix.id).to.equal("escalade_echelle")
			local haut = choix.t
			assert(math.abs(haut - 9 * IMAGE * 6 / Data.course.escalade_echelle) < 1e-6, haut)
			c.vy = 0
			expect(Deplacement.avancer(suivi, c, IMAGE).t).to.equal(haut)
			c.vy = -6
			assert(Deplacement.avancer(suivi, c, IMAGE).t < haut, "descend en montant")
			c.echelle = false
			expect(Deplacement.avancer(suivi, c, IMAGE).id).to.equal("escalade_paroi")
		end)

		it(
			"air et arrivée selon l'arme ; une marche ne compte pas, l'élan n'est pas retenu",
			function()
				local function tombe(categorie, chute, suite)
					local suivi = Deplacement.suivi()
					local saute = contexte({ etat = "Freefall", vy = 30, categorie = categorie })
					local monte = mode(saute, suivi)
					saute.vy = -chute
					local descend = mode(saute, suivi)
					suite = suite or {}
					suite.categorie = categorie
					return monte, descend, mode(suite, suivi), suivi
				end
				local a, b, c, suivi = tombe("dagues", 50)
				expect(a).to.equal("saut_leger")
				expect(b).to.equal("chute_leger")
				expect(c).to.equal("arrivee_leger")
				for _ = 1, 30 do
					mode({}, suivi)
				end
				expect(mode({}, suivi)).to.equal(nil)
				expect((select(3, tombe("masses", 50)))).to.equal("arrivee_lourd")
				expect((select(3, tombe("masses", 20)))).to.equal(nil)
				expect((select(3, tombe("masses", 50, { vitesse = 16 })))).to.equal(nil)
				expect((select(3, tombe("masses", 50, { action = true })))).to.equal(nil)
				expect(mode({ etat = "Freefall", action = true })).to.equal(nil)
			end
		)

		it("chaque catégorie d'arme a son allure", function()
			for _, categorie in Categories.order do
				local arme = Deplacement.arme(categorie)
				assert(arme ~= Data.armes.aucune, categorie)
				assert(Data.styles[arme.style], categorie)
			end
		end)

		it("blessé : sous 25 %, jusqu'à 30 %, jamais mort ni pendant un coup", function()
			local suivi = Deplacement.suivi()
			expect(mode({ vie = 0.26 }, suivi)).to.equal(nil)
			expect(mode({ vie = 0.24 }, suivi)).to.equal("blesse")
			expect(mode({ vie = 0.28 }, suivi)).to.equal("blesse")
			expect(mode({ vie = 0.24, action = true }, suivi)).to.equal(nil)
			expect(mode({ vie = 0.31 }, suivi)).to.equal(nil)
			expect(mode({ vie = 0 })).to.equal(nil)
		end)
	end)

	describe("Déplacement : dans le moteur", function()
		it("éteint : l'eau, la paroi et la vie basse restent à Roblox", function()
			local m = monter(false)
			m.anim.setCategory(m.w.character, "epees")
			m.anim.sheathe(m.w.character, false)
			m.images(40)
			for _, etat in { "Swimming", "Climbing" } do
				m.etat = etat
				m.images(20)
				expect(m.bouge()).to.equal(0)
			end
			m.anim.setCategory(m.w.character, nil)
			m.etat = "Running"
			m.images(40)
			m.w.humanoid.Health = 10
			m.images(40)
			assert(m.bouge() < 0.01, "main au côté, drapeau éteint")
		end)

		it("nage : le corps se couche dans le sens de la marche, sans à-coup", function()
			local m = monter(true)
			m.anim.setCategory(m.w.character, nil)
			m.etat = "Swimming"
			m.va(0, 0, -14)
			local avant, saut = {}, 0
			m.images(90, function()
				for nom, joint in m.joints do
					if avant[nom] then
						local d = angle(avant[nom], joint.Transform)
						saut = math.max(saut, d)
					end
					avant[nom] = joint.Transform
				end
			end)
			assert(saut < 30, `une articulation saute de {saut}° en une image`)
			local haut = m.joints.Root.Transform.UpVector
			assert(haut.Z < -0.8, `le haut du corps pointe vers {haut}`)
			m.etat = "Running"
			m.va(0, 0, 0)
			m.images(40)
			assert(m.bouge() < 0.01, "reste couché hors de l'eau")
		end)

		it("nage armée : le coup va au bout et garde ses bras, les jambes nagent", function()
			local m = monter(true)
			m.anim.setCategory(m.w.character, "epees")
			m.anim.sheathe(m.w.character, false)
			m.etat = "Swimming"
			m.va(0, 0, -14)
			m.images(60)
			local coup = m.anim.set(m.w.character).combo[1].anim
			local fini, coupe = false, nil
			m.anim.play(m.w.character, coup, {
				onDone = function(interrompu)
					fini, coupe = true, interrompu
				end,
			})
			m.images(12)
			local _, t = m.anim.current(m.w.character)
			local voulu = AnimDef.sample(coup, t).RightShoulder
			local pose = CFrame.fromEulerAnglesYXZ(
				math.rad(voulu[1]),
				math.rad(voulu[2]),
				math.rad(voulu[3])
			)
			assert(
				angle(pose, m.joints.RightShoulder.Transform) < 3,
				`le bras à {angle(pose, m.joints.RightShoulder.Transform)} du coup`
			)
			assert(angle(CFrame.new(), m.joints.RightHip.Transform) > 2, "jambes mortes")
			m.images(60)
			assert(fini and not coupe, "coup interrompu dans l'eau")
		end)

		it("paroi : les mains sont prises, le coup est coupé", function()
			local m = monter(true)
			m.anim.setCategory(m.w.character, "epees")
			m.etat = "Climbing"
			m.va(0, 8, 0)
			m.images(20)
			local coupe
			m.anim.play(m.w.character, m.anim.set(m.w.character).combo[1].anim, {
				onDone = function(interrompu)
					coupe = interrompu
				end,
			})
			m.images(2)
			expect(coupe).to.equal(true)
			assert(m.bouge() > 20, "ne grimpe pas")
		end)

		it(
			"blessé : voûté et main au côté ; un coup les efface ; rien ne s'accumule",
			function()
				local m = monter(true)
				m.anim.setCategory(m.w.character, nil)
				m.w.humanoid.Health = 20
				m.images(40)
				local dos = angle(CFrame.new(), m.joints.Waist.Transform)
				assert(dos > 8 and dos < 25, `dos voûté de {dos}`)
				assert(
					angle(CFrame.new(), m.joints.LeftElbow.Transform) > 30,
					"main loin du côté"
				)
				assert(angle(CFrame.new(), m.joints.RightHip.Transform) < 0.01, "jambes touchées")
				m.images(40, nil, true)
				assert(
					math.abs(angle(CFrame.new(), m.joints.Waist.Transform) - dos) < 2,
					"le dos se plie un peu plus à chaque image"
				)
				m.anim.setCategory(m.w.character, "epees")
				m.anim.sheathe(m.w.character, false)
				m.images(40)
				local coup = m.anim.set(m.w.character).combo[1].anim
				m.anim.play(m.w.character, coup, {})
				m.images(9)
				local _, t = m.anim.current(m.w.character)
				local v = AnimDef.sample(coup, t).Waist
				local pose =
					CFrame.fromEulerAnglesYXZ(math.rad(v[1]), math.rad(v[2]), math.rad(v[3]))
				assert(
					angle(pose, m.joints.Waist.Transform) < 1,
					`dos à {angle(pose, m.joints.Waist.Transform)} du coup, {t}`
				)
			end
		)

		it("course : la masse se balance plus que l'arc", function()
			local function balance(categorie)
				local m = monter(true)
				m.anim.setCategory(m.w.character, categorie)
				m.anim.sheathe(m.w.character, true)
				m.va(0, 0, -24)
				m.images(40)
				local _, _, z = m.joints.Waist.Transform:ToEulerAnglesYXZ()
				m.marche.RightHip = CFrame.fromEulerAnglesYXZ(math.rad(40), 0, 0)
				m.images(40)
				local _, _, z2 = m.joints.Waist.Transform:ToEulerAnglesYXZ()
				return math.deg(math.abs(z2 - z))
			end
			assert(balance("masses") > balance("arcs") + 2, "même allure")
		end)

		it("en selle : rien", function()
			local m = monter(true)
			m.anim.setCategory(m.w.character, nil)
			m.w.env.game:GetService("Players").GetPlayerFromCharacter = function()
				return m.w.player
			end
			m.w.player:SetAttribute("MountId", "mule_de_bat")
			m.w.humanoid.Health = 10
			m.images(40)
			expect(m.bouge()).to.equal(0)
		end)
	end)
end
