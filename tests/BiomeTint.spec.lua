--!nocheck
-- Vérifie la teinte de végétation par biome (src/shared/logic/BiomeTint.lua) et ses données (teintes.lua).
local BiomeTint = (require :: any)(
	if game ~= nil
		then game:GetService("ReplicatedStorage")
			:WaitForChild("Shared")
			:WaitForChild("logic")
			:WaitForChild("BiomeTint")
		else "../src/shared/logic/BiomeTint"
)
local Biomes = (require :: any)(
	if game ~= nil
		then game:GetService("ReplicatedStorage")
			:WaitForChild("Shared")
			:WaitForChild("data")
			:WaitForChild("monde")
			:WaitForChild("biomes")
		else "../src/shared/data/monde/biomes"
)

local PIECES = { "Trunk", "Foliage_A", "Foliage_B", "Accent", "Glow" }

local function memeCouleur(a, b)
	for i = 1, 3 do
		if a[i] ~= b[i] then
			return false
		end
	end
	return true
end

return function()
	describe("BiomeTint", function()
		it("donne à chaque biome une palette à 5 pièces aux canaux entre 0 et 255", function()
			for _, b in Biomes.liste do
				local palette = BiomeTint.paletteFor(b.id)
				expect(palette ~= nil).to.equal(true)
				for _, piece in PIECES do
					local c = palette[piece]
					expect(c ~= nil).to.equal(true)
					expect(#c).to.equal(3)
					for i = 1, 3 do
						expect(c[i] >= 0).to.equal(true)
						expect(c[i] <= 255).to.equal(true)
					end
				end
			end
		end)

		it("rend nil pour un biome inconnu", function()
			expect(BiomeTint.paletteFor("inconnu")).to.equal(nil)
		end)

		it("mix rend a à t=0, b à t=1, et la moyenne arrondie à t=0,5", function()
			local a = { 10, 20, 30 }
			local b = { 20, 40, 51 }
			expect(memeCouleur(BiomeTint.mix(a, b, 0), a)).to.equal(true)
			expect(memeCouleur(BiomeTint.mix(a, b, 1), b)).to.equal(true)
			-- moyennes : 15, 30, 40.5 -> 41 (arrondi vers le haut au demi)
			expect(memeCouleur(BiomeTint.mix(a, b, 0.5), { 15, 30, 41 })).to.equal(true)
		end)

		it("jitter est déterministe, borné, et sans effet quand amount vaut 0", function()
			local base = { 0, 128, 255 }
			local premier = BiomeTint.jitter(base, 42, 0.05)
			local second = BiomeTint.jitter(base, 42, 0.05)
			expect(memeCouleur(premier, second)).to.equal(true)
			for seed = 1, 50 do
				local c = BiomeTint.jitter(base, seed, 0.05)
				for i = 1, 3 do
					expect(c[i] >= 0).to.equal(true)
					expect(c[i] <= 255).to.equal(true)
					expect(math.abs(c[i] - base[i]) <= 13).to.equal(true)
				end
			end
			expect(memeCouleur(BiomeTint.jitter(base, 42, 0), base)).to.equal(true)
		end)

		it(
			"retient le feuillage : saturation plus basse, teinte conservée, fleurs intactes",
			function()
				local function sat(c)
					local hi, lo = math.max(c[1], c[2], c[3]), math.min(c[1], c[2], c[3])
					return (hi - lo) / hi
				end
				local Teintes = (require :: any)(
					if game ~= nil
						then game:GetService("ReplicatedStorage")
							:WaitForChild("Shared")
							:WaitForChild("data")
							:WaitForChild("monde")
							:WaitForChild("teintes")
						else "../src/shared/data/monde/teintes"
				)
				local brut = Teintes.prairie_vallonnee
				local doux = BiomeTint.paletteFor("prairie_vallonnee")
				expect(sat(doux.Foliage_B) < sat(brut.Foliage_B) * 0.85).to.equal(true)
				-- Le canal vert reste dominant : la teinte ne change pas.
				expect(
					doux.Foliage_B[2] > doux.Foliage_B[1] and doux.Foliage_B[2] > doux.Foliage_B[3]
				).to.equal(true)
				expect(memeCouleur(doux.Accent, brut.Accent)).to.equal(true)
				expect(memeCouleur(doux.Trunk, brut.Trunk)).to.equal(true)
			end
		)

		it("soften rend la couleur inchangée à saturation et clarté 1", function()
			expect(memeCouleur(BiomeTint.soften({ 60, 200, 30 }, 1, 1), { 60, 200, 30 })).to.equal(
				true
			)
		end)

		it("blend à t=0 rend la palette du premier biome", function()
			local premier = BiomeTint.paletteFor("prairie_vallonnee")
			local melange = BiomeTint.blend("prairie_vallonnee", "terres_corrompues", 0)
			expect(melange ~= nil).to.equal(true)
			for _, piece in PIECES do
				expect(memeCouleur(melange[piece], premier[piece])).to.equal(true)
			end
			expect(BiomeTint.blend("prairie_vallonnee", "inconnu", 0.5)).to.equal(nil)
		end)
	end)
end
