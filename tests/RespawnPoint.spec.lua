--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local RespawnPoint = Loader.load("logic", "RespawnPoint")
local WorldPlaces = Loader.load("logic", "WorldPlaces")
local DataSchema = Loader.load("logic", "DataSchema")
local DataHealth = Loader.load("logic", "DataHealth")
local PlayerDefaults = Loader.load("data", "PlayerDefaults")

local schema = DataSchema.new(PlayerDefaults)
local places = WorldPlaces.cities(false)

-- Rayon de Mareval : un point à l'intérieur, un autre à l'extérieur de toute ville.
local MAREVAL = WorldPlaces.byId(false, "port_de_mareval")
local OPEN_FIELD_X, OPEN_FIELD_Z = 1400, 1400

return function()
	describe("point de réapparition : dernière ville visitée", function()
		it("un joueur neuf réapparaît à l'Anse-aux-Mouettes", function()
			local place = RespawnPoint.resolve(places, nil)
			expect(place.id).to.equal("anse_aux_mouettes")
			expect(RespawnPoint.DEFAULT_ID).to.equal("anse_aux_mouettes")
		end)

		it("le dernier lieu enregistré est celui de la réapparition", function()
			expect(RespawnPoint.resolve(places, "port_de_mareval").id).to.equal("port_de_mareval")
			expect(RespawnPoint.resolve(places, "brechemoulin").id).to.equal("brechemoulin")
		end)

		it(
			"un lieu absent du monde chargé retombe sur l'Anse, jamais sur un lieu du continent",
			function()
				expect(RespawnPoint.resolve(places, "aureval").id).to.equal("anse_aux_mouettes")
				expect(RespawnPoint.resolve(places, 42).id).to.equal("anse_aux_mouettes")
				expect(RespawnPoint.resolve(places, "").id).to.equal("anse_aux_mouettes")
			end
		)

		it("reconnaît la ville dont le joueur foule le territoire", function()
			expect(RespawnPoint.placeAt(places, MAREVAL.x, MAREVAL.z)).to.equal("port_de_mareval")
			expect(RespawnPoint.placeAt(places, OPEN_FIELD_X, OPEN_FIELD_Z)).to.equal(nil)
		end)

		it("mémorise une nouvelle ville, garde l'ancienne en pleine nature", function()
			expect(RespawnPoint.remember(places, nil, MAREVAL.x, MAREVAL.z)).to.equal(
				"port_de_mareval"
			)
			expect(RespawnPoint.remember(places, "port_de_mareval", 0, 250)).to.equal(
				"anse_aux_mouettes"
			)
			expect(RespawnPoint.remember(places, "port_de_mareval", OPEN_FIELD_X, OPEN_FIELD_Z)).to.equal(
				"port_de_mareval"
			)
			expect(RespawnPoint.remember(places, nil, OPEN_FIELD_X, OPEN_FIELD_Z)).to.equal(nil)
		end)

		it("en cas de chevauchement, la ville au centre le plus proche gagne", function()
			local overlap = {
				{ id = "a", x = 0, z = 0, radius = 100, kind = "ville" },
				{ id = "b", x = 120, z = 0, radius = 100, kind = "ville" },
			}
			expect(RespawnPoint.placeAt(overlap, 90, 0)).to.equal("b")
			expect(RespawnPoint.placeAt(overlap, 30, 0)).to.equal("a")
		end)
	end)

	describe("profil : champ lastPlace (facultatif, sans perte)", function()
		it("un profil sans lastPlace reste valide", function()
			local data = schema.default(1000)
			expect(data.lastPlace).to.equal(nil)
			expect(schema.validate(data)).to.equal(true)
		end)

		it("un profil ancien migré garde tout et reste valide sans lastPlace", function()
			local v9 = schema.default(1000)
			v9.specialization = nil
			v9.schemaVersion = 9
			v9.ecus = 777
			local result, _, err = schema.migrate(v9, 2000)
			expect(err).to.equal(nil)
			expect(result.ecus).to.equal(777)
			expect(schema.validate(result)).to.equal(true)
		end)

		it("accepte un identifiant de lieu et refuse le reste", function()
			local data = schema.default(1000)
			data.lastPlace = "port_de_mareval"
			expect(schema.validate(data)).to.equal(true)
			for _, bad in { 12, true, "", string.rep("x", 200), {} } do
				data.lastPlace = bad
				local ok, reason = schema.validate(data)
				expect(ok).to.equal(false)
				expect(reason).to.equal("invalid lastPlace")
			end
		end)

		it("la réparation remet un lieu illisible à « aucun » sans toucher au reste", function()
			local data = schema.default(1000)
			data.lastPlace = 12
			data.ecus = 55
			local repaired = DataHealth.repair(data)
			expect(repaired.lastPlace).to.equal(nil)
			expect(repaired.ecus).to.equal(55)
			expect(schema.validate(repaired)).to.equal(true)
		end)
	end)
end
