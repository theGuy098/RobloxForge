--!nocheck
-- Préparation du M1 selon la masse : 0,30 s (petit), 0,45 s (moyen), 0,70 s (gros). Les dégâts par seconde ne changent pas.
local Attaques, Reglages, Catalogue
if game ~= nil then
	local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	Attaques = require(shared.logic.monstres.Attaques)
	Reglages = require(shared.data.monstres.equilibrage)
	Catalogue = require(shared.data.monstres.catalogue)
else
	Attaques = require("../src/shared/logic/monstres/Attaques")
	Reglages = require("../src/shared/data/monstres/equilibrage")
	Catalogue = require("../src/shared/data/monstres/catalogue")
end

return function()
	local attaques = Attaques.new(Reglages)

	local function def(coups: number, cadence: string)
		return {
			m1 = { portee = "Melee", coups = coups, cadenceKey = cadence },
			charge = { longueur = 12, preparation = 0.9 },
			cone = { angle = 90, portee = 8, preparation = 0.9 },
		}
	end

	describe("préparation du M1 selon la masse", function()
		it("0,30 s sous 3,5 studs, 0,45 s de 3,5 à 7, 0,70 s à partir de 7", function()
			for hauteur, attendu in
				{
					[1.0] = 0.3,
					[3.4] = 0.3,
					[3.5] = 0.45,
					[5] = 0.45,
					[6.9] = 0.45,
					[7] = 0.7,
					[12] = 0.7,
				}
			do
				local reglage = attaques.profil(def(1, "normale"), hauteur, hauteur)
				expect(reglage.m1.preparation).to.be.near(attendu, 1e-9)
			end
		end)

		it(
			"l'impact tombe à la préparation de sa masse, aussi pour un enchaînement de trois coups",
			function()
				for _, cas in { { 3, 0.3 }, { 5, 0.45 }, { 10, 0.7 } } do
					local reglage = attaques.profil(def(3, "lente"), cas[1], cas[1])
					local etat = attaques.nouvelEtat()
					local attaque = attaques.lancer(etat, reglage, "m1", 100, 1)
					expect(attaque.preparation).to.be.near(cas[2], 1e-9)
					expect(attaque.impacts[1]).to.be.near(100 + cas[2], 1e-9)
					expect(attaque.impacts[3]).to.be.near(
						100 + cas[2] + 2 * Reglages.m1.intervalle,
						1e-9
					)
				end
			end
		)

		it("aucun impact avant la préparation, un impact juste après", function()
			for _, cas in { { 3, 0.3 }, { 5, 0.45 }, { 10, 0.7 } } do
				local reglage = attaques.profil(def(1, "normale"), cas[1], cas[1])
				local etat = attaques.nouvelEtat()
				etat.pretSpeciale = 1000
				attaques.lancer(etat, reglage, "m1", 10, 1)
				expect(#attaques.avancer(etat, 10 + cas[2] - 0.01)).to.equal(0)
				expect(#attaques.avancer(etat, 10 + cas[2] + 0.01)).to.equal(1)
			end
		end)

		it(
			"les dégâts par seconde ne changent pas : le cycle reste la cadence, pour tout le catalogue",
			function()
				for id, entree in Catalogue do
					local reglage = attaques.profil(entree, entree.taille, entree.taille)
					local coups = reglage.m1.coups
					local duree = reglage.m1.preparation
						+ (coups - 1) * Reglages.m1.intervalle
						+ Reglages.m1.recuperation
					if duree > reglage.m1.cadence then
						error(
							id
								.. " : enchaînement de "
								.. duree
								.. " s pour une cadence de "
								.. reglage.m1.cadence
								.. " s",
							0
						)
					end
				end
			end
		)
	end)
end
