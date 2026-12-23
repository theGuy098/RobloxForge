--!nocheck
-- Cadence : fréquence de mise à jour selon la distance, champ de vision, mesure du contact au sol.
local Cadence, Performance
if game ~= nil then
	local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	Cadence = require(shared.logic.monstres.Cadence)
	Performance = require(shared.data.monstres.performance)
else
	Cadence = require("../src/shared/logic/monstres/Cadence")
	Performance = require("../src/shared/data/monstres/performance")
end

return function()
	describe("Cadence.intervalle", function()
		it("tout près : à chaque image ; plus loin : 30, puis 15 images par seconde", function()
			expect(Cadence.intervalle(10, "haut")).to.equal(0)
			expect(math.abs(Cadence.intervalle(60, "haut") - 1 / 30) < 1e-9).to.equal(true)
			expect(math.abs(Cadence.intervalle(150, "haut") - 1 / 15) < 1e-9).to.equal(true)
		end)

		it("au-delà de la coupure : 8 images par seconde, au repos", function()
			expect(math.abs(Cadence.intervalle(400, "haut") - 1 / 8) < 1e-9).to.equal(true)
		end)

		it("la cadence ne s'accélère jamais avec la distance", function()
			local precedent = 0
			for d = 0, 500, 5 do
				local i = Cadence.intervalle(d, "moyen")
				expect(i >= precedent).to.equal(true)
				precedent = i
			end
		end)

		it("une qualité basse espace les mises à jour, y compris tout près", function()
			expect(Cadence.intervalle(10, "bas") > Cadence.intervalle(10, "haut")).to.equal(true)
			expect(Cadence.intervalle(60, "tres_bas") > Cadence.intervalle(60, "haut")).to.equal(
				true
			)
			expect(Cadence.intervalle(60, "inconnue")).to.equal(Cadence.intervalle(60, "haut"))
		end)
	end)

	describe("Cadence.horsChamp", function()
		local demi = Cadence.demiChamp(70, 16 / 9)
		it("devant la caméra : jamais hors champ", function()
			expect(Cadence.horsChamp(50, 1, demi, 3)).to.equal(false)
		end)
		it("derrière la caméra, à distance : hors champ", function()
			expect(Cadence.horsChamp(50, -1, demi, 3)).to.equal(true)
		end)
		it("tout près : jamais hors champ", function()
			expect(Cadence.horsChamp(4, -1, demi, 3)).to.equal(false)
		end)
		it("grand monstre juste au bord : encore vu", function()
			local angle = demi + 0.05
			expect(Cadence.horsChamp(30, math.cos(angle), demi, 4)).to.equal(false)
		end)
		it("le demi-champ croît avec le fov et l'aspect", function()
			expect(Cadence.demiChamp(90, 16 / 9) > Cadence.demiChamp(60, 16 / 9)).to.equal(true)
			expect(Cadence.demiChamp(70, 2) > Cadence.demiChamp(70, 1)).to.equal(true)
		end)
	end)

	describe("Cadence.modeColle", function()
		it("mort, coup reçu et étourdissement : mesure complète à chaque fois", function()
			for _, cle in { "mort", "reaction3", "etourdi" } do
				for compteur = 1, 12 do
					expect(Cadence.modeColle(cle, 50, compteur)).to.equal("complete")
				end
			end
		end)

		it("changement d'animation : complète les premières mises à jour", function()
			for depuis = 0, Performance.colleImagesCompletes - 1 do
				expect(Cadence.modeColle("marche", depuis, 7)).to.equal("complete")
			end
		end)

		it("marche établie : une mesure légère sur trois, deux sans mesure", function()
			local legeres, aucunes, completes = 0, 0, 0
			for compteur = 1, 29 do
				local m = Cadence.modeColle("marche", 100, compteur)
				if m == "legere" then
					legeres += 1
				elseif m == "aucune" then
					aucunes += 1
				else
					completes += 1
				end
			end
			expect(completes).to.equal(0)
			expect(legeres).to.equal(9)
			expect(aucunes).to.equal(20)
		end)

		it("les pièces suivies sont rafraîchies par une mesure complète périodique", function()
			expect(Cadence.modeColle("marche", 100, Performance.colleRafraichit)).to.equal(
				"complete"
			)
		end)
	end)
end
