--!nocheck
-- Matières du sol : tous les biomes de la carte sont couverts, et la pente comme l'eau l'emportent.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local CarteSols = Loader.load("logic", "CarteSols")
local Carte = Loader.load("data", "carte")

-- Matières acceptées par le terrain ; « Pebble », citée par data/monde/biomes, n'en fait pas partie.
local TERRAIN = {}
for name in
	string.gmatch(
		"Basalt CrackedLava Glacier Grass Ground Ice LeafyGrass Limestone Mud Rock Salt Sand Sandstone Slate Snow",
		"%a+"
	)
do
	TERRAIN[name] = true
end
-- Biomes ponctuels : ils n'existent pas dans la grille (îles, grottes, gouffres).
local OFF_GRID = { grottes_cristallines = true, gouffres_profonds = true, iles_flottantes = true }

return function()
	describe("CarteSols", function()
		it("couvre chaque biome de la grille par des matières de terrain", function()
			local meadow = CarteSols.of(nil)
			for _, biome in Carte.nomsBiomes do
				local soil = CarteSols.of(biome)
				for _, field in { "ground", "patch", "cliff", "bank" } do
					expect(TERRAIN[soil[field]]).to.equal(true)
				end
				if
					soil == meadow
					and not OFF_GRID[biome]
					and biome ~= "prairie_vallonnee"
					and biome ~= "bocage_agricole"
					and biome ~= "vallee_fluviale"
				then
					error(`{biome} n'a pas de sol à lui`)
				end
			end
		end)

		it("met la rive dans l'eau et la paroi sur une pente raide", function()
			expect(CarteSols.pick("prairie_vallonnee", 10, 10, 0, -5, true)).to.equal("Mud")
			expect(CarteSols.pick("prairie_vallonnee", 10, 10, 2, math.huge, false)).to.equal(
				"Rock"
			)
		end)

		it("varie dans un pré sans le couvrir de taches", function()
			local patches, total = 0, 0
			for x = 0, 3000, 25 do
				for z = 0, 3000, 25 do
					total += 1
					if
						CarteSols.pick("prairie_vallonnee", x, z, 0.05, math.huge, false)
						== "LeafyGrass"
					then
						patches += 1
					end
				end
			end
			expect(patches / total > 0.08 and patches / total < 0.4).to.equal(true)
		end)
	end)
end
