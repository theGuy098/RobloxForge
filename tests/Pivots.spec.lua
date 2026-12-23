--!nocheck
-- Pivots : un pivot loin de son maillage réduit l'angle de l'articulation au lieu de détacher la pièce.
local Pivots
if game ~= nil then
	Pivots =
		require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").logic.monstres.Pivots)
else
	Pivots = require("../src/shared/logic/monstres/Pivots")
end

return function()
	describe("Pivots.distanceBoite", function()
		it("0 dans la boîte ou sur sa surface", function()
			expect(Pivots.distanceBoite(0, 0, 0, 1, 1, 1)).to.equal(0)
			expect(Pivots.distanceBoite(1, 0.5, -1, 1, 1, 1)).to.equal(0)
		end)

		it("distance au bord, en 3D près d'un coin", function()
			expect(Pivots.distanceBoite(3, 0, 0, 1, 1, 1)).to.be.near(2, 1e-9)
			expect(Pivots.distanceBoite(2, 2, 2, 1, 1, 1)).to.be.near(math.sqrt(3), 1e-9)
		end)
	end)

	describe("Pivots.facteur", function()
		it("garde tout l'angle d'un pivot bien placé", function()
			expect(Pivots.facteur(0, 4)).to.equal(1)
			expect(Pivots.facteur(Pivots.ECART_MAX * 4, 4)).to.equal(1)
		end)

		it("réduit l'angle en raison inverse de la distance au-delà de la tolérance", function()
			-- hauteur 4 : tolérance 0,28 ; pivot à 0,56 : moitié de l'angle
			expect(Pivots.facteur(0.56, 4)).to.be.near(0.5, 1e-9)
		end)

		it(
			"le déplacement du maillage par radian ne dépasse pas la tolérance, sauf au plancher",
			function()
				for _, d in { 0.3, 0.5, 0.8, 1.0 } do
					local k = Pivots.facteur(d, 4)
					if k > Pivots.FACTEUR_MIN then
						expect(d * k <= Pivots.ECART_MAX * 4 + 1e-9).to.equal(true)
					end
				end
			end
		)

		it("ne fige jamais une articulation", function()
			expect(Pivots.facteur(50, 4)).to.equal(Pivots.FACTEUR_MIN)
		end)

		it("décroît avec la distance", function()
			expect(Pivots.facteur(0.4, 3) > Pivots.facteur(0.8, 3)).to.equal(true)
		end)
	end)
end
