--!nocheck
-- Vérifie les données de biomes générées (src/shared/data/monde/biomes.lua) : nombre, clés, slimes.
local Biomes = (require :: any)(
	if game ~= nil
		then game:GetService("ReplicatedStorage")
			:WaitForChild("Shared")
			:WaitForChild("data")
			:WaitForChild("monde")
			:WaitForChild("biomes")
		else "../src/shared/data/monde/biomes"
)

return function()
	describe("Biomes", function()
		it("compte au moins 35 biomes (42 attendus)", function()
			expect(#Biomes.liste >= 35).to.equal(true)
			expect(#Biomes.liste).to.equal(42)
		end)

		it("a des identifiants uniques et un index par id", function()
			local vus = {}
			for _, b in Biomes.liste do
				expect(vus[b.id]).to.equal(nil)
				vus[b.id] = true
				expect(Biomes.parId[b.id]).to.equal(b)
			end
		end)

		it("définit pour chaque biome sols, ambiance, météo, faune et végétation", function()
			for _, b in Biomes.liste do
				expect(type(b.nom)).to.equal("string")
				expect(#b.materiaux >= 1).to.equal(true)
				expect(type(b.ambiance.brouillardCouleur)).to.equal("string")
				expect(b.ambiance.brouillardDensite > 0).to.equal(true)
				expect(type(b.meteo)).to.equal("string")
				expect(#b.faune >= 3).to.equal(true)
				expect(#b.vegetation >= 1).to.equal(true)
			end
		end)

		it("donne un slime à chaque biome, plus haut que la zone de 3 niveaux", function()
			for _, b in Biomes.liste do
				expect(type(b.slime.apparence)).to.equal("string")
				expect(b.slime.ecartNiveau).to.equal(3)
			end
		end)

		it("garde les biomes sombres lisibles (brouillard pas trop dense)", function()
			for _, id in { "terres_corrompues", "gouffres_profonds", "plaine_cendres" } do
				expect(Biomes.parId[id].ambiance.brouillardDensite <= 0.0055).to.equal(true)
			end
		end)
	end)
end
