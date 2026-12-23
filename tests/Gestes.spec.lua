--!nocheck
local Gestes, Poses, GestesAnimaux, WildlifeData
if game ~= nil then
	local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	Gestes = require(shared.logic.monstres.Gestes)
	Poses = require(shared.logic.monstres.Poses)
	GestesAnimaux = require(shared.data.monstres.gestes_animaux)
	WildlifeData = require(shared.data.WildlifeData)
else
	Gestes = require("../src/shared/logic/monstres/Gestes")
	Poses = require("../src/shared/logic/monstres/Poses")
	GestesAnimaux = require("../src/shared/data/monstres/gestes_animaux")
	WildlifeData = require("../src/shared/data/WildlifeData")
end

local function entree(extra)
	local e = {
		famille = "brouter",
		morphotype = "Quadrupede",
		cle = "repos",
		horloge = 0,
		depuisEtat = 0,
		cycles = 0,
		phase = 0,
		statique = false,
	}
	for k, v in extra or {} do
		e[k] = v
	end
	return e
end

local function rx(pose, nom)
	return if pose[nom] then pose[nom].rx or 0 else 0
end

return function()
	describe("Gestes : brouter", function()
		it(
			"le cycle va de la tête haute à la tête au sol, puis à l'alerte, puis revient",
			function()
				local bas0, haut0 = Gestes.brouteur(0)
				expect(bas0).to.equal(0)
				expect(haut0).to.equal(0)
				local basMilieu = Gestes.brouteur(4)
				expect(basMilieu).to.equal(1)
				local _, hautAlerte = Gestes.brouteur(8)
				expect(hautAlerte).to.equal(1)
				local basFin, hautFin = Gestes.brouteur(11.9)
				expect(basFin).to.equal(0)
				expect(hautFin).to.equal(0)
				for i = 0, 120 do
					local bas, haut, regard, mache = Gestes.brouteur(i * 0.1)
					expect(bas >= 0 and bas <= 1 and haut >= 0 and haut <= 1).to.equal(true)
					expect(math.abs(regard) <= 1 and mache >= 0 and mache <= 1).to.equal(true)
				end
			end
		)

		it("baisse le cou et la tête quand il broute, sans modifier la pose reçue", function()
			local pose = { Cou = { rx = 0.1 } }
			local sortie = Gestes.ajouter(pose, nil, entree({ horloge = 4 }))
			expect(rx(sortie, "Cou") < -0.5).to.equal(true)
			expect(rx(sortie, "Tete") < 0).to.equal(true)
			expect(pose.Cou.rx).to.equal(0.1)
			expect(sortie ~= pose).to.equal(true)
		end)

		it("lève la tête en alerte juste après", function()
			local sortie = Gestes.ajouter({}, nil, entree({ horloge = 8 }))
			expect(rx(sortie, "Cou") > 0.2).to.equal(true)
		end)

		it("ne touche pas à la marche ni à la mort", function()
			for _, cle in { "marche", "course", "mort", "m1" } do
				local sortie =
					Gestes.ajouter({ Cou = { rx = 0.2 } }, nil, entree({ horloge = 4, cle = cle }))
				expect(rx(sortie, "Cou")).to.equal(0.2)
			end
		end)

		it("un modèle statique se penche en entier (Racine)", function()
			local sortie = Gestes.ajouter({}, nil, entree({ horloge = 4, statique = true }))
			expect(rx(sortie, "Racine") < -0.1).to.equal(true)
			expect(sortie.Cou).to.equal(nil)
		end)
	end)

	describe("Gestes : picorer, envol, nage", function()
		it(
			"picorer : le corps et la tête piquent pendant la série, puis regardent autour",
			function()
				local piques = 0
				for i = 0, 70 do
					local s = Gestes.ajouter(
						{},
						nil,
						entree({ famille = "picorer", morphotype = "Volant", horloge = i * 0.1 })
					)
					if rx(s, "Corps") < -0.3 then
						piques += 1
						expect(rx(s, "Tete") < 0).to.equal(true)
					end
				end
				expect(piques >= 4).to.equal(true)
				local regarde = Gestes.ajouter(
					{},
					nil,
					entree({ famille = "picorer", morphotype = "Volant", horloge = 3.4 })
				)
				expect(regarde.Tete ~= nil and math.abs(regarde.Tete.ry or 0) > 0.05).to.equal(true)
			end
		)

		it("envol : à la course l'oiseau monte et bat des ailes, au repos rien", function()
			local base = entree({
				famille = "picorer",
				envol = true,
				morphotype = "Volant",
				cle = "course",
				horloge = 2.1,
			})
			base.depuisEtat = 0
			local sol = Gestes.ajouter({}, nil, base)
			expect(math.abs(sol.Racine.y or 0) < 1e-6).to.equal(true)
			base.depuisEtat = 2
			local air = Gestes.ajouter({}, nil, base)
			expect(math.abs(air.Racine.y - 0.9) < 1e-6).to.equal(true)
			expect(air.AileG ~= nil and air.AileD ~= nil).to.equal(true)
			expect(math.abs(air.AileG.rz + air.AileD.rz) < 1e-6).to.equal(true) -- ailes symétriques
			base.cle = "repos"
			expect(Gestes.quitteLeSol(base)).to.equal(false)
			base.cle = "course"
			expect(Gestes.quitteLeSol(base)).to.equal(true)
		end)

		it(
			"nager : seulement dans l'eau, le corps s'enfonce et les pattes pagayent à la marche",
			function()
				local sec = Gestes.ajouter(
					{},
					nil,
					entree({
						famille = "brouter",
						nage = true,
						cle = "marche",
						horloge = 0.2,
						dansEau = false,
					})
				)
				expect(sec.Racine).to.equal(nil)
				local eau = Gestes.ajouter(
					{},
					nil,
					entree({
						famille = "brouter",
						nage = true,
						cle = "marche",
						horloge = 0.2,
						dansEau = true,
					})
				)
				expect(eau.Racine.y < -0.2).to.equal(true)
				expect(eau.EpauleAvG ~= nil and eau.HancheArD ~= nil).to.equal(true)
				expect(math.abs(eau.EpauleAvG.rx + eau.EpauleAvD.rx) < 1e-6).to.equal(true) -- diagonales en opposition
			end
		)
	end)

	describe("Fuite au galop (Quadrupede, allure « fuite »)", function()
		local function cou(allure)
			local params = Poses.params(
				"Quadrupede",
				{ vitesse = 1, amplitude = 1, posture = 0, allure = allure },
				0
			)
			return rx(Poses.compute("Quadrupede", "course", 0.3, params), "Cou")
		end
		it("lève le cou par rapport au même galop sans allure particulière", function()
			local params =
				Poses.params("Quadrupede", { vitesse = 1, amplitude = 1.2, posture = 0 }, 0)
			local galop = rx(Poses.compute("Quadrupede", "course", 0.3, params), "Cou")
			local params2 = Poses.params(
				"Quadrupede",
				{ vitesse = 1, amplitude = 1.2, posture = 0, allure = "fuite" },
				0
			)
			local fuite = rx(Poses.compute("Quadrupede", "course", 0.3, params2), "Cou")
			expect(fuite - galop > 0.3).to.equal(true)
		end)
		it("galope même à faible amplitude (le trot ne s'applique pas)", function()
			-- Galop : les deux pattes arrière ne sont pas en opposition parfaite (décalage 0,12 du cycle), contrairement au trot.
			local params = Poses.params(
				"Quadrupede",
				{ vitesse = 1, amplitude = 1, posture = 0, allure = "fuite" },
				0
			)
			local pose = Poses.compute("Quadrupede", "course", 0.3, params)
			local trotParams =
				Poses.params("Quadrupede", { vitesse = 1, amplitude = 1, posture = 0 }, 0)
			local trot = Poses.compute("Quadrupede", "course", 0.3, trotParams)
			expect(math.abs(rx(pose, "HancheArG") - rx(trot, "HancheArG")) > 0.01).to.equal(true)
			expect(cou("fuite") > cou(nil)).to.equal(true)
		end)
	end)

	describe("Données des gestes d'animaux", function()
		it("chaque espèce existe dans la faune et le geste convient à sa silhouette", function()
			local faune = {}
			for _, e in WildlifeData.species do
				faune[e.id] = e
			end
			local n = 0
			for id, g in GestesAnimaux do
				n += 1
				expect(faune[id] ~= nil).to.equal(true)
				local e = faune[id]
				if g.famille == "brouter" then
					expect(e.silhouette).to.equal("bete")
					expect(e.flying).to.equal(false)
				elseif g.famille == "picorer" then
					expect(e.silhouette).to.equal("volant")
				end
				if g.envol then
					expect(g.famille).to.equal("picorer") -- seuls les oiseaux de terre décollent
				end
			end
			expect(n >= 15).to.equal(true)
		end)

		describe("Gestes : alerte du serveur", function()
			it("alerte : tête haute en continu au lieu de brouter, sans mastication", function()
				local basMax, hautMin = 0, math.huge
				for i = 0, 60 do
					local pose =
						Gestes.ajouter({}, nil, entree({ horloge = i * 0.4, alerte = true }))
					basMax = math.max(basMax, rx(pose, "Poitrine"))
					hautMin = math.min(hautMin, rx(pose, "Cou"))
					expect(rx(pose, "Machoire")).to.equal(0)
				end
				expect(basMax).to.equal(0) -- jamais le cou baissé vers l'herbe
				expect(hautMin > 0.25).to.equal(true)
			end)

			it("sans alerte, le cycle de broute reste celui d'avant", function()
				local avec = Gestes.ajouter({}, nil, entree({ horloge = 2, alerte = false }))
				local sans = Gestes.ajouter({}, nil, entree({ horloge = 2 }))
				expect(rx(avec, "Cou")).to.equal(rx(sans, "Cou"))
			end)

			it("un oiseau en alerte cesse de piquer et guette", function()
				local regard = 0
				for i = 0, 30 do
					local p = Gestes.ajouter(
						{},
						nil,
						entree({
							famille = "picorer",
							morphotype = "Volant",
							horloge = i * 0.3,
							alerte = true,
						})
					)
					expect(rx(p, "Corps")).to.equal(0)
					regard = math.max(regard, math.abs(p.Tete and p.Tete.ry or 0))
				end
				expect(regard > 0.3).to.equal(true)
			end)
		end)
	end)
end
