--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Ambiance = Loader.load("logic", "AmbianceRegions")
local Data = Loader.load("data", "AmbianceRegionsData")
local Region = Loader.load("logic", "Region")
local RegionMap = Loader.load("data", "RegionMap")
local SfxData = Loader.load("data", "SfxData")
local Moods = Loader.load("data", "LightingMoodsData")
local Weather = Loader.load("data", "WeatherData")
local DungeonData = Loader.load("data", "DungeonData")
local ServerConfig = Loader.load("data", "ServerConfig")

local function ctx(o)
	local c = { region = "val_d_aube", night = false }
	for k, v in o or {} do
		c[k] = v
	end
	return c
end

local function count(t)
	local n = 0
	for _ in t do
		n += 1
	end
	return n
end

-- Premier passage de frontière entre deux régions le long d'une rangée.
local function border()
	for z = -20000, 20000, 2000 do
		local before = nil
		for x = -28000, 28000, 16 do
			local here = Region.regionAt(x, z)
			if before and here and here ~= before then
				return before, here, x, z
			end
			before = here
		end
	end
	error("aucune frontière trouvée")
end

return function()
	describe("données", function()
		it("chaque région a son ambiance de jour et de nuit, et sa lumière", function()
			local ids = { "cruxmont" }
			for _, region in RegionMap.regions do
				table.insert(ids, region.id)
			end
			for _, id in ids do
				local profile = Data.regions[id]
				expect(profile).to.be.ok()
				expect(Moods.regions[id]).to.be.ok()
				expect(Moods.climates[id]).to.be.ok()
				for _, night in { false, true } do
					local levels = Ambiance.levels(ctx({ region = id, night = night }), true)
					expect(count(levels) >= 1).to.equal(true)
				end
			end
		end)
		it("chaque région sonne différemment de jour", function()
			local seen = {}
			for id, profile in Data.regions do
				local names = {}
				for name, level in profile.jour do
					table.insert(names, `{name}={level}`)
				end
				table.sort(names)
				local key = table.concat(names, ",")
				expect(seen[key]).to.equal(nil)
				seen[key] = id
			end
		end)
		it("chaque ville a son entrée, chaque couche des sons existants", function()
			for _, town in RegionMap.towns do
				expect(Data.towns[town.id]).to.be.ok()
			end
			for _, layer in Data.layers do
				for _, part in layer.parts do
					expect(SfxData.sounds[part.sound]).to.be.ok()
				end
			end
			for _, group in { Data.regions, Data.towns } do
				for _, entry in group do
					for _, levels in (entry.jour and { entry.jour, entry.nuit } or { entry }) do
						for name in levels do
							expect(Data.layers[name]).to.be.ok()
						end
					end
				end
			end
			for state in Data.weather do
				local known = false
				for _, weights in Weather.weights do
					for _, entry in weights do
						known = known or entry[1] == state
					end
				end
				expect(known).to.equal(true)
			end
		end)
		it("chaque donjon a un thème connu et un intérieur existant", function()
			for _, def in DungeonData.dungeons do
				expect(Data.dungeons[def.theme]).to.be.ok()
			end
			for _, dungeon in Data.dungeons do
				expect(Moods.interiors[dungeon.interior]).to.be.ok()
				for name in dungeon.levels do
					expect(Data.layers[name]).to.be.ok()
				end
			end
		end)
	end)

	describe("frontières", function()
		it("la région ne change qu'au-delà de la marge, sans va-et-vient", function()
			local from, to, x, z = border()
			local current = Ambiance.region(nil, x - 400, z)
			expect(current).to.equal(Region.regionAt(x - 400, z))
			for step = 1, 10 do
				current = Ambiance.region(from, x + (step % 2) * 32 - 16, z)
				expect(current).to.equal(from)
			end
			local deep = x + Data.margin.region + 80
			expect(Region.regionAt(deep, z)).to.equal(to)
			expect(Ambiance.region(from, deep, z)).to.equal(to)
			expect(Ambiance.region(to, x - 8, z)).to.equal(to)
		end)
		it("en mer on garde la dernière région", function()
			expect(Ambiance.region("cote_des_brisants", 1e6, 0)).to.equal("cote_des_brisants")
			expect(Ambiance.region(nil, 1e6, 0)).to.equal("val_d_aube")
		end)
		it("ville : entrée au rayon, sortie avec marge, la plus petite l'emporte", function()
			expect(Ambiance.town(nil, -250, 7150)).to.equal("val_daube")
			expect(Ambiance.town(nil, -250 + 930, 7150)).never.to.equal("val_daube")
			expect(Ambiance.town("val_daube", -250 + 930, 7150)).to.equal("val_daube")
			expect(Ambiance.town("val_daube", -250 + 1000, 7150)).never.to.equal("val_daube")
		end)
		it(
			"le fondu passe d'une région à l'autre sans saut ni dépassement du plafond",
			function()
				local levels = {}
				local function run(region, seconds)
					local targets = Ambiance.levels(ctx({ region = region }), true)
					for _ = 1, seconds * 10 do
						local after = Ambiance.advance(levels, targets, 0.1, false, true)
						local loops = 0
						for name, level in after do
							expect(level - (levels[name] or 0) <= 0.021).to.equal(true)
							if Data.layers[name].kind == "boucle" then
								loops += 1
							end
						end
						expect(loops <= Data.maxLayers.mobile).to.equal(true)
						levels = after
					end
					return targets
				end
				run("val_d_aube", 6)
				local targets = run("terres_de_braise", 8)
				for name, level in levels do
					expect(math.abs(level - (targets[name] or -1)) < 1e-6).to.equal(true)
				end
			end
		)
	end)

	describe("situations", function()
		it("jour et nuit", function()
			expect(Ambiance.levels(ctx(), false).oiseaux).to.be.ok()
			local night = Ambiance.levels(ctx({ night = true }), false)
			expect(night.oiseaux).to.equal(nil)
			expect(night.chouette).to.be.ok()
		end)
		it("la pluie s'entend et fait taire les oiseaux", function()
			local dry = Ambiance.targets(ctx())
			local wet = Ambiance.targets(ctx({ weather = "pluie", intensity = 1 }))
			expect(wet.pluie > 0).to.equal(true)
			expect(wet.oiseaux < dry.oiseaux).to.equal(true)
		end)
		it("en ville : la ville s'entend, la faune recule", function()
			local town = Ambiance.targets(ctx({ town = "val_daube" }))
			expect(town.ville > 0).to.equal(true)
			expect(town.oiseaux < Ambiance.targets(ctx()).oiseaux).to.equal(true)
		end)
		it("la ville minière de Cruxmont a sa propre ambiance", function()
			expect(Ambiance.placeId("verte_demesure", "cruxmont")).to.equal("cruxmont")
			expect(Ambiance.placeId("verte_demesure", nil)).to.equal("verte_demesure")
		end)
		it("le combat efface l'ambiance, tient 8 s puis la rend", function()
			local calm = Ambiance.targets(ctx({ town = "val_daube" }))
			local fight = Ambiance.targets(ctx({ town = "val_daube", combat = true }))
			expect(fight.brise < calm.brise).to.equal(true)
			expect(fight.oiseaux).to.equal(0)
			expect(fight.ville).to.equal(0)
			local on, last = Ambiance.combat(nil, 100, true)
			expect(on).to.equal(true)
			expect((Ambiance.combat(last, 107, false))).to.equal(true)
			expect((Ambiance.combat(last, 109, false))).to.equal(false)
		end)
		it("donjon : le dehors se tait, puis le retour rend la région", function()
			local inside =
				Ambiance.targets(ctx({ dungeon = "marais", weather = "pluie", intensity = 1 }))
			expect(inside.oiseaux).to.equal(nil)
			expect(inside.pluie).to.equal(nil)
			expect(inside.gouttes > 0).to.equal(true)
			expect(Ambiance.interior("marais")).to.equal("donjon_noye")
			expect(Ambiance.interior("inconnu")).to.equal("donjon_pierre")
			expect(Ambiance.targets(ctx()).oiseaux).to.equal(1)
			expect(Ambiance.dungeonSlot(-70000, -69950)).to.equal(1)
			expect(Ambiance.dungeonSlot(-68800, -70000)).to.equal(2)
			expect(Ambiance.dungeonSlot(-250, 7150)).to.equal(nil)
		end)
		it("sous un toit le vent baisse", function()
			expect(Ambiance.targets(ctx({ indoors = true })).brise < 0.2).to.equal(true)
		end)
		it("plafond : peu de couches sur téléphone", function()
			local busy = ctx({
				region = "verte_demesure",
				town = "feuillancre",
				weather = "orage",
				water = 5,
				fire = 5,
			})
			expect(count(Ambiance.levels(busy, true)) <= 3).to.equal(true)
			expect(count(Ambiance.levels(busy, false)) <= 5).to.equal(true)
		end)
		it("gains des fichiers d'AudioBalade", function()
			expect(Ambiance.baladeGain(ctx({ region = "mer_de_sable" }), "grillons")).to.equal(0)
			expect(Ambiance.baladeGain(ctx({ weather = "pluie" }), "grillons")).to.equal(0)
			expect(Ambiance.baladeGain(ctx({ dungeon = "cave" }), "vent_herbe")).to.equal(0)
		end)
	end)

	describe("drapeau", function()
		it("ambianceRegions n'est allumé par aucun réglage par défaut", function()
			expect(ServerConfig.features.ambianceRegions == true).to.equal(false)
		end)
	end)
end
