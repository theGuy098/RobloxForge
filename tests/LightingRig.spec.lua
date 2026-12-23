--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local DayNight = Loader.load("logic", "DayNight")
local LightingRig = Loader.load("logic", "LightingRig")
local LightingData = Loader.load("data", "LightingData")
local QualityPresets = Loader.load("data", "QualityPresets")

local function tier(id: string)
	return LightingRig.tierOf(QualityPresets.byId[id])
end

return function()
	describe("LightingRig.tierOf : paliers de qualité", function()
		it("coupe rayons et flou de profondeur sur mobile (tres_bas, bas) et en moyen", function()
			for _, id in { "tres_bas", "bas", "moyen" } do
				expect(tier(id).rays).to.equal(false)
				expect(tier(id).dof).to.equal(false)
			end
		end)

		it("réserve rayons et flou de profondeur à la qualité haute", function()
			expect(tier("haut").rays).to.equal(true)
			expect(tier("haut").dof).to.equal(true)
		end)

		it("reprend l'échelle de bloom du préréglage et coupe les nuages en tres_bas", function()
			expect(tier("bas").bloomScale).to.equal(QualityPresets.byId.bas.bloomScale)
			expect(tier("tres_bas").clouds).to.equal(false)
			expect(tier("bas").clouds).to.equal(true)
		end)

		it("donne un palier sobre pour un préréglage absent", function()
			local t = LightingRig.tierOf(nil)
			expect(t.rays).to.equal(false)
			expect(t.dof).to.equal(false)
		end)
	end)

	describe("LightingRig.goals", function()
		it("reproduit l'éclairage calculé quand rien ne le modifie", function()
			local light = DayNight.lighting(12)
			local goals = LightingRig.goals(light, { tier = tier("haut") })
			expect(goals.lighting.Brightness).to.be.near(
				light.brightness * LightingData.blancMax,
				1e-9
			)
			expect(goals.lighting.FogEnd).to.equal(light.fogEnd)
			expect(goals.atmosphere.Density).to.be.near(light.atmosphereDensity, 1e-9)
			expect(goals.atmosphere.Decay[1]).to.equal(light.atmosphereDecay[1])
			expect(goals.grade.Saturation).to.be.near(
				(1 + light.gradeSaturation) * LightingData.saturationMonde - 1,
				1e-6
			)
			expect(goals.bloom.Intensity).to.be.near(light.bloomIntensity, 1e-9)
		end)

		it("ne brûle aucune surface blanche, à aucune heure", function()
			for heure = 0, 23.75, 0.25 do
				local goals = LightingRig.goals(DayNight.lighting(heure), { tier = tier("haut") })
				for canal = 1, 3 do
					expect(goals.grade.TintColor[canal] <= 255 * 0.93).to.equal(true)
				end
				expect(goals.lighting.Brightness <= 2.6).to.equal(true)
				expect(goals.lighting.ExposureCompensation <= 0.65).to.equal(true)
			end
			expect(LightingData.static.bloomThreshold >= 2).to.equal(true)
		end)

		it("pose les rayons à zéro hors qualité haute", function()
			local light = DayNight.lighting(17.5)
			expect(LightingRig.goals(light, { tier = tier("bas") }).rays.Intensity).to.equal(0)
			expect(LightingRig.goals(light, { tier = tier("haut") }).rays.Intensity > 0).to.be.ok()
		end)

		it("réduit le bloom d'après le palier", function()
			local light = DayNight.lighting(18.5)
			local high = LightingRig.goals(light, { tier = tier("haut") }).bloom.Intensity
			local low = LightingRig.goals(light, { tier = tier("tres_bas") }).bloom.Intensity
			expect(low < high).to.be.ok()
		end)

		it("raccourcit le brouillard et épaissit la brume quand la visibilité baisse", function()
			local light = DayNight.lighting(12)
			local clear = LightingRig.goals(light, { visibility = 1 })
			local fog = LightingRig.goals(light, { visibility = 0.5 })
			expect(fog.lighting.FogEnd).to.be.near(clear.lighting.FogEnd * 0.5, 1e-6)
			expect(fog.atmosphere.Haze > clear.atmosphere.Haze).to.be.ok()
			expect(fog.atmosphere.Density > clear.atmosphere.Density).to.be.ok()
			expect(fog.atmosphere.Density <= 1).to.be.ok()
		end)

		it("assombrit, grise et couvre le ciel sous la pluie", function()
			local light = DayNight.lighting(12)
			local clear = LightingRig.goals(light, { visibility = 1 })
			local rain = LightingRig.goals(light, { visibility = 0.6 })
			expect(rain.lighting.Brightness < clear.lighting.Brightness).to.be.ok()
			expect(rain.grade.Saturation < clear.grade.Saturation).to.be.ok()
			expect(rain.clouds.Cover > clear.clouds.Cover).to.be.ok()
			expect(rain.clouds.Cover <= 1).to.be.ok()
			expect(rain.rays.Intensity <= clear.rays.Intensity).to.be.ok()
		end)

		it("ajoute la brume grise du sous-bois la nuit, jamais de jour ni en plaine", function()
			local night = DayNight.lighting(0)
			local open = LightingRig.goals(night, { forest = 0 })
			local woods = LightingRig.goals(night, { forest = 1 })
			local fog = LightingData.woodsFog
			expect(open.atmosphere.Density).to.be.near(night.atmosphereDensity, 1e-9)
			expect(woods.atmosphere.Density).to.be.near(fog.atmosphereDensity, 1e-9)
			expect(woods.atmosphere.StartDistance).to.be.near(fog.atmosphereStart, 1e-9)
			expect(woods.grade.Saturation < open.grade.Saturation).to.be.ok()
			local noon = DayNight.lighting(12)
			expect(LightingRig.goals(noon, { forest = 1 }).atmosphere.Density).to.be.near(
				noon.atmosphereDensity,
				1e-9
			)
			-- Le réglage de l'heure n'est jamais modifié sur place.
			expect(night.atmosphereDensity < fog.atmosphereDensity).to.be.ok()
		end)

		it("assombrit l'eau au couchant pour que l'orange s'y détache", function()
			local function sum(hour)
				local c = LightingRig.goals(DayNight.lighting(hour)).water.WaterColor
				return c[1] + c[2] + c[3]
			end
			expect(sum(18.6) < sum(12)).to.be.ok()
			expect(sum(17.8) < sum(12)).to.be.ok()
		end)

		it("applique les facteurs de grotte à l'ambiance et au brouillard", function()
			local light = DayNight.lighting(12)
			local cave = LightingRig.goals(light, { caveAmbient = 0.5, caveFog = 0.5 })
			expect(cave.lighting.Ambient[1]).to.be.near(light.ambient[1] * 0.5, 1e-9)
			expect(cave.lighting.FogEnd).to.be.near(light.fogEnd * 0.5, 1e-6)
		end)

		it("donne des valeurs finies à toute heure et à tout palier", function()
			for step = 0, 479 do
				local light = DayNight.lighting(step / 20)
				for _, id in QualityPresets.order do
					local goals = LightingRig.goals(light, { tier = tier(id), visibility = 0.7 })
					for _, group in goals do
						for _, value in group do
							if type(value) == "number" then
								expect(value == value).to.be.ok()
							else
								for i = 1, 3 do
									expect(value[i] >= 0 and value[i] <= 255).to.be.ok()
								end
							end
						end
					end
				end
			end
		end)
	end)

	describe("LightingData", function()
		it(
			"a des images clés triées, de 0 h à 24 h, avec la nuit identique aux deux bouts",
			function()
				local keys = LightingData.keyframes
				expect(keys[1].hour).to.equal(0)
				expect(keys[#keys].hour).to.equal(24)
				for i = 2, #keys do
					expect(keys[i].hour > keys[i - 1].hour).to.be.ok()
				end
				for _, field in { "brightness", "exposure", "fogEnd", "gradeSaturation" } do
					expect(keys[1][field]).to.equal(keys[#keys][field])
				end
				for i = 1, 3 do
					expect(keys[1].ambient[i]).to.equal(keys[#keys].ambient[i])
				end
			end
		)

		it("garde l'ambiance de toute image clé au-dessus du plancher de nuit", function()
			for _, key in LightingData.keyframes do
				for i = 1, 3 do
					expect(key.ambient[i] >= LightingData.AMBIENT_FLOOR).to.be.ok()
					expect(key.outdoorAmbient[i] >= LightingData.AMBIENT_FLOOR).to.be.ok()
				end
			end
		end)

		it(
			"a une heure de base entre midi et le crépuscule (lumière chaude d'après-midi)",
			function()
				expect(LightingData.BASE_HOUR >= 12 and LightingData.BASE_HOUR <= 18).to.be.ok()
			end
		)

		it("garde l'herbe et le feuillage sobres : saturation HSV sous 0,5", function()
			local function saturation(c)
				local hi, lo = math.max(c[1], c[2], c[3]), math.min(c[1], c[2], c[3])
				return (hi - lo) / hi
			end
			for _, name in { "Grass", "LeafyGrass" } do
				expect(saturation(LightingData.terrain.materials[name]) < 0.5).to.be.ok()
			end
		end)
	end)
end
