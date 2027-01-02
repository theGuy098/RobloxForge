--!nocheck
-- Ce que la page de cuisine promet, avec les vrais services sous Lune : chaque effet agit au combat suivant, l'attribut
-- expire, survit à une réapparition, part avec le joueur, et deux repas ne s'additionnent pas. Ne tourne pas dans Studio.
local HORS_ROBLOX = game == nil

return function()
	if not HORS_ROBLOX then
		return
	end
	local Faux = (require :: any)("./support/FauxServeur")
	local ServerConfig = require("../src/shared/data/ServerConfig")
	local CuisineData = require("../src/shared/data/CuisineData")

	local lieux = {}
	for _, lieu in CuisineData.places do
		lieux[lieu.id] = lieu
	end

	local function avecCuisine(essai)
		local avant = ServerConfig.features.cuisine
		ServerConfig.features.cuisine = true
		local ok, err = pcall(essai)
		ServerConfig.features.cuisine = avant
		assert(ok, err)
	end

	local function cuisinier(m)
		local marmite = lieux.marmite
		local joueur = m.joueur(3, Faux.profil(1), marmite.x, marmite.y, marmite.z)
		m.service("RepasService").start()
		return joueur
	end

	-- Cuisine la soupe avec ce qu'on a dans le sac, pose, mange seul. Rend la durée du bonus.
	local function repas(m, joueur, touche)
		local marmite, tableau = lieux.marmite, lieux.table_du_village
		local racine = joueur.Character.HumanoidRootPart
		racine.Position = Faux.Vector3.new(marmite.x, marmite.y, marmite.z)
		local sac = m.profils[joueur].materials
		for _, id in { "legume_poireau", "legume_navet", "herbe_melisse_des_rives" } do
			sac[id] = 1
		end
		local debut = m.appelle(
			joueur,
			"CuisineCommencer",
			"legumes",
			"herbe",
			"mijoter",
			touche or "nature",
			false
		)
		expect(debut.ok).to.equal(true)
		m.avance(debut.seconds)
		local fini = m.appelle(joueur, "CuisineFinir")
		racine.Position = Faux.Vector3.new(tableau.x, tableau.y, tableau.z)
		expect(m.appelle(joueur, "RepasPoser", fini.n).ok).to.equal(true)
		expect(m.appelle(joueur, "RepasAsseoir").ok).to.equal(true)
		expect(m.appelle(joueur, "RepasServir").ok).to.equal(true)
		m.avance(CuisineData.table.mealSeconds + 1, 0.5)
		return m.dernier(joueur, "RepasMeal").duration
	end

	describe("repas : les attributs", function()
		it(
			"expire à l'heure, survit à une réapparition, ne se cumule pas, part au départ",
			function()
				avecCuisine(function()
					local m = Faux.monde()
					local joueur = cuisinier(m)
					local duree = repas(m, joueur)
					local premier = joueur:GetAttribute("RepasEndurance")
					expect(premier > 0 and premier <= CuisineData.statMax).to.equal(true)
					m.personnage(joueur, 0, 0, 0)
					expect(joueur:GetAttribute("RepasEndurance")).to.equal(premier)

					-- Deuxième repas avant la fin du premier : remplacé, jamais additionné.
					m.avance(duree / 2, 1)
					duree = repas(m, joueur)
					expect(joueur:GetAttribute("RepasEndurance")).to.equal(premier)
					m.avance(duree - 5, 1)
					expect(joueur:GetAttribute("RepasEndurance")).to.equal(premier)
					m.avance(10, 1)
					expect(joueur:GetAttribute("RepasEndurance")).to.equal(nil)

					repas(m, joueur)
					m.quitte(joueur)
					expect(joueur:GetAttribute("RepasEndurance")).to.equal(nil)
					expect(m.compte("warn")).to.equal(0)
				end)
			end
		)

		it("rend la vie peu à peu avec l'effet de régénération, pas à un mort", function()
			avecCuisine(function()
				local m = Faux.monde()
				local joueur = cuisinier(m)
				repas(m, joueur)
				local humanoid = joueur.Character:FindFirstChildOfClass("Humanoid")
				joueur:SetAttribute("RepasRegeneration", 0.05)
				humanoid.Health = 50
				m.avance(CuisineData.regenPeriod, 0.5)
				expect(math.abs(humanoid.Health - 55) < 0.6).to.equal(true)
				humanoid.Health = 0
				m.avance(CuisineData.regenPeriod, 0.5)
				expect(humanoid.Health).to.equal(0)
			end)
		end)
	end)

	describe("cuisine : ce qui est proposé à un échange", function()
		it("n'est pas cuit sous le nez de l'autre, puis l'est une fois l'échange fini", function()
			avecCuisine(function()
				local gele = 1
				local m = Faux.monde({
					doubles = {
						TradeGel = {
							frozenQuantity = function(_, cle)
								return if cle == "material:legume_navet" then gele else 0
							end,
						},
					},
				})
				local joueur = cuisinier(m)
				local sac = m.profils[joueur].materials
				for _, id in { "legume_poireau", "legume_navet", "herbe_melisse_des_rives" } do
					sac[id] = 1
				end
				local debut = m.appelle(
					joueur,
					"CuisineCommencer",
					"legumes",
					"herbe",
					"mijoter",
					"nature",
					false
				)
				expect(debut.ok).to.equal(true)
				m.avance(debut.seconds)
				expect(m.appelle(joueur, "CuisineFinir").reason).to.equal("in_trade")
				expect(sac.legume_navet).to.equal(1)
				expect(sac.legume_poireau).to.equal(1)
				gele = 0
				expect(m.appelle(joueur, "CuisineFinir").ok).to.equal(true)
				expect(sac.legume_navet).to.equal(0)
			end)
		end)
	end)

	describe("repas : au combat suivant", function()
		it("réduit les coups reçus", function()
			local function coup(attribut)
				local m = Faux.monde()
				local joueur = m.joueur(4, Faux.profil(1), 0, 0, 0)
				joueur:SetAttribute("RepasEndurance", attribut)
				local humanoid = joueur.Character:FindFirstChildOfClass("Humanoid")
				return m.service("CombatService").hitPlayer(joueur, humanoid, 0.5)
			end
			local sans, avec = coup(nil), coup(0.1)
			expect(sans > 0).to.equal(true)
			expect(math.abs(avec - sans * 0.9) < 1e-6).to.equal(true)
		end)

		it("augmente l'expérience des monstres", function()
			local function gain(attribut)
				local m = Faux.monde({ doubles = { ProgressionService = false } })
				local joueur = m.joueur(5, Faux.profil(5), 0, 0, 0)
				joueur:SetAttribute("RepasEsprit", attribut)
				return (m.service("ProgressionService").rewardKill(joueur, 5))
			end
			local sans, avec = gain(nil), gain(0.1)
			expect(sans > 0).to.equal(true)
			expect(math.abs(avec - sans * 1.1) <= 1).to.equal(true)
			expect(avec > sans).to.equal(true)
		end)
	end)
end
