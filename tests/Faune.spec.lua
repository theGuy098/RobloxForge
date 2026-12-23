--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Faune = Loader.load("logic", "Faune")
local WildlifeData = Loader.load("data", "WildlifeData")
local MaterialData = Loader.load("data", "MaterialData")
local FauneModelIds = Loader.load("data", "FauneModelIds")
local LocalWorldData = Loader.load("data", "LocalWorldData")

local BIOMES = { prairie = true, lisiere = true, rivage = true, ciel = true }
-- Seuls ces animaux ripostent quand on les frappe ; tous les autres fuient.
local DEFENDERS = {
	faune_sanglier = true,
	faune_ours = true,
	faune_loup = true,
	faune_bison = true,
	faune_aurochs = true,
}

local function cities()
	local list = {}
	for _, city in LocalWorldData.cities do
		table.insert(list, { x = city.x, z = city.z, radius = city.radius })
	end
	return list
end

return function()
	describe("Faune : apparition", function()
		it(
			"ne place la faune que sur de l'herbe, de la lisière ou du sable au bord de l'eau",
			function()
				expect(Faune.materialBiome("Grass", false)).to.equal("prairie")
				expect(Faune.materialBiome("LeafyGrass", false)).to.equal("lisiere")
				expect(Faune.materialBiome("Sand", true)).to.equal("rivage")
				expect(Faune.materialBiome("Sand", false)).to.equal(nil)
				for _, name in { "Water", "Cobblestone", "Ground", "Rock", "Snow", "Air", "Mud" } do
					expect(Faune.materialBiome(name, true)).to.equal(nil)
				end
			end
		)

		it(
			"reste loin des villes : aucun point de la ville ni de ses abords n'est valable",
			function()
				local places = cities()
				for _, city in places do
					for angle = 0, 7 do
						for _, fraction in { 0, 0.5, 1, 1.5 } do
							local a = angle * math.pi / 4
							local x = city.x + math.cos(a) * city.radius * fraction
							local z = city.z + math.sin(a) * city.radius * fraction
							expect(Faune.farFrom(x, z, places, Faune.config.cityMargin)).to.equal(
								false
							)
						end
					end
				end
				expect(Faune.farFrom(1400, 1400, places, Faune.config.cityMargin)).to.equal(true)
			end
		)

		it("tire une espèce par biome, jamais un oiseau du ciel sur la prairie", function()
			for _, biome in { "prairie", "lisiere", "rivage", "ciel" } do
				local found = false
				for step = 0, 19 do
					local species = Faune.pickSpecies(WildlifeData.species, biome, step / 20, 12)
					if species then
						found = true
						expect(table.find(species.biomes, biome) ~= nil).to.equal(true)
					end
				end
				expect(found).to.equal(true)
			end
		end)

		it("préfère les nocturnes la nuit et les diurnes le jour", function()
			expect(Faune.activity("hibou", 23) > Faune.activity("hibou", 13)).to.equal(true)
			expect(Faune.activity("cerf", 13) > Faune.activity("cerf", 23)).to.equal(true)
			expect(Faune.resting("cerf", 2)).to.equal(true)
			expect(Faune.resting("blaireau", 2)).to.equal(false)
		end)

		it("borne la taille des groupes et le total de faune", function()
			for _, species in WildlifeData.species do
				for step = 0, 9 do
					local n = Faune.groupSize(species, step / 10)
					expect(n >= species.group[1] and n <= species.group[2]).to.equal(true)
				end
			end
			expect(Faune.cap(0)).to.equal(Faune.config.capBase)
			expect(Faune.cap(1) > Faune.cap(0)).to.equal(true)
			expect(Faune.cap(100)).to.equal(Faune.config.capMax)
		end)

		it(
			"donne la même graine à la même case et couvre 3 x 3 cases autour d'un joueur",
			function()
				expect(Faune.cellSeed(3, -4)).to.equal(Faune.cellSeed(3, -4))
				expect(Faune.cellSeed(3, -4) ~= Faune.cellSeed(4, -3)).to.equal(true)
				expect(#Faune.cellsAround(10, 10)).to.equal(9)
				local cx, cz = Faune.cellOf(-1, -1)
				expect(cx).to.equal(-1)
				expect(cz).to.equal(-1)
			end
		)
	end)

	describe("Faune : comportement", function()
		local byId = {}
		for _, species in WildlifeData.species do
			byId[species.id] = species
		end

		it("broute loin, lève la tête à l'approche, fuit tout près", function()
			local lapin = byId.faune_lapin
			expect(Faune.decide(lapin, 200, false, false)).to.equal("brouter")
			expect(Faune.decide(lapin, Faune.config.alertRadius - 1, false, false)).to.equal(
				"alerte"
			)
			expect(Faune.decide(lapin, Faune.config.fleeRadius - 1, false, false)).to.equal("fuite")
		end)

		it("au repos, réagit moins vite", function()
			local cerf = byId.faune_cerf
			local d = Faune.config.fleeRadius - 9
			expect(Faune.decide(cerf, d, false, false)).to.equal("fuite")
			expect(Faune.decide(cerf, d, false, true)).to.equal("alerte")
		end)

		it("seuls le sanglier, l'ours, le loup et les taureaux ripostent", function()
			for _, species in WildlifeData.species do
				expect(species.defends).to.equal(DEFENDERS[species.id] == true)
				expect(Faune.decide(species, 5, true, false)).to.equal(
					if species.defends then "riposte" else "fuite"
				)
			end
		end)

		it("un défenseur non frappé ne fuit pas", function()
			expect(Faune.decide(byId.faune_sanglier, 3, false, false)).to.equal("alerte")
			expect(Faune.decide(byId.faune_ours, 300, false, false)).to.equal("brouter")
		end)

		it("fuit à l'opposé de la menace et contourne l'obstacle", function()
			local dx, dz = Faune.fleeDirection(10, 0, { { x = 0, z = 0 }, { x = 100, z = 100 } }, 0)
			expect(math.abs(dx - 1) < 1e-6 and math.abs(dz) < 1e-6).to.equal(true)
			local rx, rz = Faune.fleeDirection(10, 0, { { x = 0, z = 0 } }, 1)
			expect(rz ~= 0 and math.abs(rx * rx + rz * rz - 1) < 1e-6).to.equal(true)
			local _, lz = Faune.fleeDirection(10, 0, { { x = 0, z = 0 } }, 2)
			expect(lz * rz < 0).to.equal(true)
		end)

		it("ne plante pas quand l'animal est sur la menace", function()
			local dx, dz = Faune.fleeDirection(5, 5, { { x = 5, z = 5 } }, 0)
			expect(math.abs(dx * dx + dz * dz - 1) < 1e-6).to.equal(true)
		end)
	end)

	describe("Faune : les 37 espèces", function()
		it("ont chacune un modèle, un biome, un groupe et un butin valides", function()
			local butin = {}
			for _, material in MaterialData.materials do
				if material.source == "chasse" and material.animal then
					butin[material.animal] = butin[material.animal] or {}
					butin[material.animal][material.family] = true
				end
			end
			expect(#WildlifeData.species).to.equal(37)
			for _, species in WildlifeData.species do
				expect(species.model).to.equal(species.id)
				expect(FauneModelIds.species[species.id] ~= nil).to.equal(true)
				expect(FauneModelIds.lots[FauneModelIds.species[species.id]] ~= nil).to.equal(true)
				expect(#species.biomes >= 1).to.equal(true)
				for _, biome in species.biomes do
					expect(BIOMES[biome]).to.equal(true)
				end
				expect(species.group[1] >= 1 and species.group[1] <= species.group[2]).to.equal(
					true
				)
				expect(if species.flying then species.run == 0 else species.run > 0).to.equal(true)
				local found = butin[species.animal]
				expect(found ~= nil and found.viande == true).to.equal(true)
				expect(found.cuir or found.fourrure or found.plume).to.equal(true)
			end
		end)

		it("ont une taille cohérente avec leur modèle (studs)", function()
			for _, species in WildlifeData.species do
				expect(species.size > 0.4 and species.size < 8).to.equal(true)
			end
		end)

		it("couvrent les quatre biomes, les oiseaux du ciel survolant les autres", function()
			local covered = {}
			for _, species in WildlifeData.species do
				for _, biome in species.biomes do
					covered[biome] = true
				end
			end
			for biome in BIOMES do
				expect(covered[biome]).to.equal(true)
			end
		end)
	end)
end
