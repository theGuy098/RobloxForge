--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Data = Loader.load("data", "ForestGlowsData")
local Logic = Loader.load("logic", "ForestGlows")
local QualityPresets = Loader.load("data", "QualityPresets")

-- Budget mobile de la zone : brins et vraies lumières au palier bas.
local LOW_STRAND_CAP = 80
local LOW_LIGHT_CAP = 2

local function forest(count: number)
	local trees = {}
	for i = 1, count do
		table.insert(trees, {
			key = "a" .. i,
			x = (i % 6) * 18,
			y = 5,
			z = math.floor(i / 6) * 18,
			height = 30,
			radius = 10,
		})
	end
	return trees
end

return function()
	describe("ForestGlows : paliers", function()
		it("couvre chaque préréglage et reste sobre sur téléphone", function()
			for _, id in QualityPresets.order do
				expect(Data.tiers[id] ~= nil).to.equal(true)
			end
			local low = Logic.tier("bas")
			expect(low.clusters * low.strands <= LOW_STRAND_CAP).to.equal(true)
			for _, tier in Data.tiers do
				expect(tier.strands <= Data.STRANDS).to.equal(true)
			end
			expect(low.lights <= LOW_LIGHT_CAP).to.equal(true)
			expect(Logic.tier("tres_bas").lights).to.equal(0)
			expect(Logic.tier("inconnu")).to.equal(Data.tiers[Data.DEFAULT_TIER])
		end)
	end)

	describe("ForestGlows : allumage", function()
		it("éteint de jour, allume la nuit, sans saut", function()
			expect(Logic.level(40)).to.equal(0)
			expect(Logic.level(Data.FADE_START)).to.equal(0)
			expect(Logic.level(Data.FADE_END)).to.equal(1)
			expect(Logic.level(-60)).to.equal(1)
			local middle = Logic.level((Data.FADE_START + Data.FADE_END) / 2)
			expect(middle > 0.4 and middle < 0.6).to.equal(true)
		end)

		it("garde le halo entre 0 et son opacité de repos", function()
			expect(Logic.haloAlpha(0, 1)).to.equal(0)
			expect(Logic.haloAlpha(1, 1)).to.be.near(Data.HALO_ALPHA, 1e-9)
			expect(Logic.haloAlpha(1, 0) < Logic.haloAlpha(1, 1)).to.equal(true)
		end)
	end)

	describe("ForestGlows : grappes", function()
		it("ne pose rien hors d'une forêt", function()
			expect(#Logic.clusters({}, 0, 0, Logic.tier("haut"))).to.equal(0)
			expect(#Logic.clusters(forest(Data.MIN_TREES - 1), 0, 0, Logic.tier("haut"))).to.equal(
				0
			)
			expect(#Logic.clusters(forest(30), 2000, 0, Logic.tier("haut"))).to.equal(0)
		end)

		it("respecte le plafond de grappes et de vraies lumières", function()
			for _, id in QualityPresets.order do
				local tier = Logic.tier(id)
				local clusters = Logic.clusters(forest(60), 40, 40, tier)
				local lit = 0
				for _, cluster in clusters do
					if cluster.lit then
						lit += 1
					end
				end
				expect(#clusters).to.equal(tier.clusters)
				expect(lit <= tier.lights).to.equal(true)
			end
		end)

		it("reste dans le houppier, au-dessus de la tête d'un joueur", function()
			local trees = forest(12)
			for _, cluster in Logic.clusters(trees, 40, 20, Logic.tier("haut")) do
				local key = string.match(cluster.id, "^(.-)#")
				for _, tree in trees do
					if tree.key == key then
						local reach = math.sqrt((cluster.x - tree.x) ^ 2 + (cluster.z - tree.z) ^ 2)
						expect(reach <= tree.radius * Data.shell.reachMax + 1e-6).to.equal(true)
						expect(cluster.y - tree.y >= 6).to.equal(true)
						expect(cluster.y - tree.y <= tree.height).to.equal(true)
					end
				end
			end
		end)

		it("donne toujours les mêmes grappes et les mêmes brins", function()
			local a = Logic.clusters(forest(20), 30, 10, Logic.tier("moyen"))
			local b = Logic.clusters(forest(20), 30, 10, Logic.tier("moyen"))
			for i, cluster in a do
				expect(cluster.id).to.equal(b[i].id)
				expect(cluster.x).to.equal(b[i].x)
			end
			local strands, again = Logic.strands(77), Logic.strands(77)
			expect(#strands).to.equal(Data.STRANDS)
			for i, strand in strands do
				expect(strand.y).to.equal(again[i].y)
				expect(strand.y < 0).to.equal(true)
			end
		end)
	end)
end
