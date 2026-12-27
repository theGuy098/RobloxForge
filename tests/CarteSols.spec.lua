--!nocheck
-- Matières du sol : tous les biomes de la carte sont couverts, et la pente comme l'eau l'emportent.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local CarteSols = Loader.load("logic", "CarteSols")
local Carte = Loader.load("data", "carte")
local SolsData = Loader.load("data", "SolsData")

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
			expect(CarteSols.pick("prairie_vallonnee", 10, 10, 0, 0, -5, true)).to.equal("Mud")
			expect(CarteSols.pick("prairie_vallonnee", 10, 10, 2, 0, math.huge, false)).to.equal(
				"Rock"
			)
		end)

		it("varie dans un pré, et ne laisse que peu de terre nue dans un bois", function()
			local function share(biome, material, slope)
				local found, total = 0, 0
				for x = 0, 3000, 25 do
					for z = 0, 3000, 25 do
						total += 1
						if CarteSols.pick(biome, x, z, slope, 0, math.huge, false) == material then
							found += 1
						end
					end
				end
				return found / total
			end
			local shade = share("prairie_vallonnee", "LeafyGrass", 0.05)
			expect(shade > 0.01 and shade < 0.12).to.equal(true)
			for _, slope in { 0, 0.3, 0.5 } do
				local bare = share("foret_feuillus", "Ground", slope)
				if bare < 0.005 or bare > 0.09 then
					error(`terre nue : {bare} pour une pente de {slope}`)
				end
				expect(share("foret_feuillus", "Rock", slope)).to.equal(0)
			end
		end)

		it("pave le milieu d'une route principale et garde l'herbe à l'écart", function()
			local paved, dirt = 0, 0
			for x = 0, 4000, 4 do
				local middle = CarteSols.pick(
					"prairie_vallonnee",
					x,
					50,
					0,
					0,
					math.huge,
					false,
					1,
					10,
					"principale"
				)
				paved += if middle == "Cobblestone" then 1 else 0
				dirt += if middle == "Ground" then 1 else 0
				local away = CarteSols.pick(
					"prairie_vallonnee",
					x,
					50,
					0,
					0,
					math.huge,
					false,
					30,
					10,
					"principale"
				)
				expect(away == "Grass" or away == "LeafyGrass").to.equal(true)
			end
			expect(paved + dirt).to.equal(1001)
			expect(paved > 600 and dirt > 40).to.equal(true)
		end)

		-- Surfaces posées par peindre_chemins.luau : elles n'ont pas de matière d'origine du même nom.
		local SURFACES: { [string]: string } = {
			route = "Ground",
			battue = "Ground",
			lisiere = "LeafyGrass", -- pas Grass : aucun brin animé ne doit pousser au bord des chemins
			pave = "Cobblestone",
			pave_use = "Cobblestone",
		}

		it("peint le Val d'Aube avec des cases libres, distinctes et complètes", function()
			expect(CarteSols.slot(SolsData, "val_daube", "Ground", true)).to.equal(23)
			expect(CarteSols.slot(SolsData, "val_daube", "Ground", false)).to.equal(26)
			expect(CarteSols.slot(SolsData, "val_daube", "Grass", false)).to.equal(nil)
			expect(CarteSols.slot(SolsData, "inconnue", "Ground", true)).to.equal(nil)
			local seen = {}
			for _, case in SolsData.cases do
				expect(case.numero >= 23 and case.numero <= 63).to.equal(true)
				expect(seen[case.numero]).to.equal(nil)
				seen[case.numero] = true
				expect(SolsData.matieres[case.matiere]).to.be.ok()
			end
			for _, paint in SolsData.regions do
				for material, key in paint do
					local slot = SolsData.cases[key]
					expect(slot).to.be.ok()
					-- La matière de base donne le son des pas : elle doit rester celle d'origine.
					local base = SolsData.matieres[slot.matiere].base
					expect(base).to.equal(SURFACES[material] or material)
				end
			end
		end)
	end)
end
