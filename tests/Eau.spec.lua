--!nocheck
-- Vérifie les calculs de l'eau (src/shared/logic/Eau.lua) et la cohérence de EauData.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Eau = Loader.load("logic", "Eau")
local EauData = Loader.load("data", "EauData")

return function()
	describe("Eau", function()
		it("lire garde x et z, valeurs négatives comprises", function()
			local p = Eau.lire("10,-20,3.5,18;-30.5,40,3,19")
			expect(#p).to.equal(2)
			expect(p[2].x).to.equal(-30.5)
			expect(p[1].z).to.equal(-20)
		end)
		it("les repères sont réguliers et suivent le courant", function()
			local r = Eau.reperes({ { x = 0, z = 0 }, { x = 70, z = 0 }, { x = 200, z = 0 } }, 48)
			expect(#r).to.equal(5)
			for i, p in r do
				expect(math.abs(p.x - (i - 1) * 48) < 1e-6).to.equal(true)
				expect(math.abs(p.dx - 1) < 1e-6).to.equal(true)
			end
		end)
		it("une bande n'est jamais plus large que l'eau", function()
			expect(Eau.largeur({ part = 0.5, min = 5, max = 13 }, 3)).to.equal(3)
			expect(Eau.largeur({ part = 0.5, min = 5, max = 13 }, 100)).to.equal(13)
		end)
		it("le fond passe du sable à la vase", function()
			local lit = EauData.types.riviere.lit
			expect(Eau.fond(lit, 0)).to.equal("Sand")
			expect(Eau.fond(lit, 50)).to.equal("Mud")
		end)
		it("la qualité basse porte moins loin et cache les couches riches", function()
			expect(Eau.visible(100, 1, 1, EauData.portees)).to.equal(true)
			expect(not Eau.visible(100, 2, 1, EauData.portees)).to.equal(true)
			expect(not Eau.visible(800, 1, 1, EauData.portees)).to.equal(true)
			expect(Eau.visible(800, 1, 4, EauData.portees)).to.equal(true)
		end)
		it("chaque type a un haut-fond visible au palier le plus bas", function()
			for _, genre in EauData.types do
				local vu = false
				for _, c in genre.couches do
					vu = vu or c.palier == 1
					expect(c.min <= c.max and c.repetition > 0).to.equal(true)
				end
				expect(vu).to.equal(true)
			end
		end)
	end)
end
