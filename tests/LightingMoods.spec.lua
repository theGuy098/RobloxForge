--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Data = Loader.load("data", "LightingMoodsData")
local LightingData = Loader.load("data", "LightingData")
local WeatherData = Loader.load("data", "WeatherData")
local ContinentData = Loader.load("data", "ContinentData")
local Moods = Loader.load("logic", "LightingMoods")
local DayNight = Loader.load("logic", "DayNight")
local LightingRig = Loader.load("logic", "LightingRig")

local HOURS = { 0, 6, 8, 12, 16.6, 17.8, 18.6, 21 }

local function luma(c)
	return 0.2126 * c[1] + 0.7152 * c[2] + 0.0722 * c[3]
end

local function eachMood(visit)
	for _, group in { Data.regions, Data.weather, Data.interiors } do
		for id, mood in group do
			visit(id, mood)
		end
	end
	visit("apres_pluie", Data.afterRain)
end

return function()
	describe("LightingMoods : données", function()
		it(
			"couvre les dix régions du plan, Cruxmont, et toute la météo sauf le ciel clair",
			function()
				for _, id in
					{
						"val_d_aube",
						"marches_sylvestres",
						"cote_des_brisants",
						"basses_fanges",
						"steppes_d_ocre",
						"mer_de_sable",
						"couronne_blanche",
						"verte_demesure",
						"cruxmont",
						"terres_de_braise",
						"confins_brises",
					}
				do
					expect(Data.regions[id] ~= nil).to.equal(true)
					expect(Data.regions[id].glow ~= nil).to.equal(true)
				end
				for id in WeatherData.states do
					expect(id == "clair" or Data.weather[id] ~= nil).to.equal(true)
				end
			end
		)

		it("n'utilise que des champs connus de la lumière de l'heure", function()
			local light = DayNight.lighting(12)
			eachMood(function(_, mood)
				for _, part in { mood.add or {}, mood.mul or {}, mood.set or {} } do
					for field in part do
						expect(light[field] ~= nil).to.equal(true)
					end
				end
			end)
		end)

		it("traduit chaque région de l'ancien continent, et l'inconnu en Val d'Aube", function()
			for _, region in ContinentData.regions do
				expect(Data.regions[Moods.regionId(region.id)] ~= nil).to.equal(true)
			end
			expect(Moods.regionId(nil)).to.equal(Data.DEFAULT_REGION)
			expect(Moods.regionId("mer_de_sable")).to.equal("mer_de_sable")
		end)
	end)

	describe("LightingMoods.apply", function()
		it("ne change rien à poids nul et ne modifie jamais son entrée", function()
			local light = DayNight.lighting(12)
			local before = light.atmosphereColor[1]
			expect(Moods.apply(light, Data.regions.mer_de_sable, 0)).to.equal(light)
			Moods.apply(light, Data.regions.mer_de_sable, 1)
			expect(light.atmosphereColor[1]).to.equal(before)
		end)

		it(
			"garde la lisibilité : chaque région à chaque heure garde l'ombre de la base",
			function()
				for _, hour in HOURS do
					local light = DayNight.lighting(hour)
					for _, mood in Data.regions do
						local out = Moods.apply(light, mood, 1)
						expect(luma(out.outdoorAmbient) >= luma(light.outdoorAmbient) * 0.9).to.equal(
							true
						)
						expect(out.brightness >= light.brightness * 0.8).to.equal(true)
						expect(out.exposure >= light.exposure - 0.15).to.equal(true)
					end
				end
			end
		)

		it("donne à chaque région un climat connu de la météo", function()
			for id in Data.regions do
				expect(WeatherData.weights[Data.climates[id]] ~= nil).to.equal(true)
			end
		end)

		it("ne rallume pas la nuit : la brume garde la force de l'heure", function()
			local night = DayNight.lighting(0)
			for _, mood in Data.regions do
				local out = Moods.apply(night, mood, 1)
				expect(math.max(table.unpack(out.atmosphereColor)) <= 160).to.equal(true)
			end
		end)

		it("donne à chaque région une brume distincte à midi", function()
			local light = DayNight.lighting(12)
			local seen = {}
			for id, mood in Data.regions do
				if id ~= "val_d_aube" then
					local c = Moods.apply(light, mood, 1).atmosphereColor
					for _, other in seen do
						local gap = math.abs(c[1] - other[1])
							+ math.abs(c[2] - other[2])
							+ math.abs(c[3] - other[3])
						expect(gap >= 10).to.equal(true)
					end
					table.insert(seen, c)
				end
			end
		end)

		it("reste dans les bornes, même région et tempête empilées", function()
			for _, hour in HOURS do
				local light = DayNight.lighting(hour)
				for _, region in Data.regions do
					for _, weather in Data.weather do
						local goals = LightingRig.goals(light, {
							visibility = 0.5,
							moods = {
								{ mood = region, weight = 1 },
								{ mood = weather, weight = 1 },
							},
						})
						expect(goals.clouds.Cover >= 0 and goals.clouds.Cover <= 1).to.equal(true)
						expect(goals.atmosphere.Density <= 1).to.equal(true)
						expect(goals.lighting.EnvironmentSpecularScale <= 1).to.equal(true)
					end
				end
			end
		end)

		it("garde chaque intérieur au-dessus du plancher de lisibilité", function()
			for _, mood in Data.interiors do
				for i = 1, 3 do
					expect(mood.set.ambient[i] >= LightingData.AMBIENT_FLOOR).to.equal(true)
					expect(mood.set.outdoorAmbient[i] >= LightingData.AMBIENT_FLOOR).to.equal(true)
				end
			end
		end)
	end)

	describe("LightingMoods.approach : fondus", function()
		it("passe d'une région à l'autre sans saut ni pic", function()
			local weights = { mer_de_sable = 1 }
			local previous = 1
			for _ = 1, 40 do
				Moods.approach(weights, "couronne_blanche", 1, 0.25, 4)
				local sum = (weights.mer_de_sable or 0) + (weights.couronne_blanche or 0)
				expect(sum <= 1 + 1e-6).to.equal(true)
				expect(math.abs((weights.mer_de_sable or 0) - previous) <= 0.07).to.equal(true)
				previous = weights.mer_de_sable or 0
			end
			expect(weights.mer_de_sable).to.equal(nil)
			expect(weights.couronne_blanche).to.be.near(1, 1e-6)
		end)

		it("suit l'intensité de la météo, puis s'efface", function()
			local weights = {}
			for _ = 1, 50 do
				Moods.approach(weights, "pluie", 0.6, 0.25, 8)
			end
			expect(weights.pluie).to.be.near(0.6, 1e-6)
			for _ = 1, 50 do
				Moods.approach(weights, nil, 0, 0.25, 8)
			end
			expect(next(weights)).to.equal(nil)
		end)

		it("rend une liste ordonnée des seules ambiances connues", function()
			local list = Moods.weighted(Data.weather, { pluie = 0.5, neige = 0.2, clair = 0.3 })
			expect(#list).to.equal(2)
			expect(list[1].weight).to.equal(0.2)
		end)
	end)
end
