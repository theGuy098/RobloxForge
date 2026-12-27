--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local DayNight = Loader.load("logic", "DayNight")
local LightingData = Loader.load("data", "LightingData")

-- Une journée de jeu fait 2400 secondes réelles avec la configuration par défaut.
local CYCLE = 2400

-- Vérifie que chaque canal RGB de a est à moins de `tolerance` de celui de b.
local function sameColor(a: { number }, b: { number }, tolerance: number): boolean
	for i = 1, 3 do
		if math.abs(a[i] - b[i]) > tolerance then
			return false
		end
	end
	return true
end

-- Plus grand écart absolu d'un canal entre deux échantillons successifs.
local function maxStep(a: { number }, b: { number }): number
	local worst = 0
	for i = 1, 3 do
		worst = math.max(worst, math.abs(a[i] - b[i]))
	end
	return worst
end

return function()
	describe("DayNight.clockTime", function()
		it("donne minuit au début du cycle et midi à mi-cycle", function()
			expect(DayNight.clockTime(0)).to.equal(0)
			expect(DayNight.clockTime(CYCLE / 2)).to.equal(12)
		end)

		it("donne 6 h au quart du cycle et 18 h aux trois quarts", function()
			expect(DayNight.clockTime(CYCLE / 4)).to.equal(6)
			expect(DayNight.clockTime(CYCLE * 0.75)).to.equal(18)
		end)

		it("reboucle après une journée complète", function()
			expect(DayNight.clockTime(CYCLE)).to.equal(0)
			expect(DayNight.clockTime(CYCLE * 3 + 600)).to.equal(6)
		end)

		it(
			"est déterministe : la même heure serveur donne toujours la même heure de jeu",
			function()
				local first = DayNight.clockTime(1234.5)
				for _ = 1, 10 do
					expect(DayNight.clockTime(1234.5)).to.equal(first)
				end
			end
		)

		it("ramène une heure serveur négative dans [0, 24[", function()
			expect(DayNight.clockTime(-600)).to.equal(18)
			local clock = DayNight.clockTime(-1)
			expect(clock).to.be.greaterThan(23)
			expect(clock).to.be.lessThan(24)
		end)

		it("applique le décalage de configuration", function()
			local config = { cycleSeconds = CYCLE, offsetSeconds = 600 }
			expect(DayNight.clockTime(0, config)).to.equal(6)
		end)

		it("accélère ou ralentit selon la durée de cycle configurée", function()
			local config = { cycleSeconds = 240, offsetSeconds = 0 }
			expect(DayNight.clockTime(120, config)).to.equal(12)
		end)

		it("revient à la configuration par défaut si la durée de cycle est invalide", function()
			expect(DayNight.clockTime(600, { cycleSeconds = 0, offsetSeconds = 0 })).to.equal(6)
			expect(DayNight.clockTime(600, { cycleSeconds = -5, offsetSeconds = 0 })).to.equal(6)
		end)

		it("traite une heure serveur NaN comme zéro au lieu de propager NaN", function()
			expect(DayNight.clockTime(0 / 0)).to.equal(0)
		end)

		it("reste toujours dans [0, 24[ sur une longue plage de temps", function()
			for t = -5000, 20000, 37 do
				local clock = DayNight.clockTime(t)
				expect(clock >= 0 and clock < 24).to.be.ok()
			end
		end)
	end)

	describe("DayNight.phase et isNight", function()
		it("classe les heures nominales dans la bonne phase", function()
			expect(DayNight.phase(2)).to.equal("nuit")
			expect(DayNight.phase(6)).to.equal("aube")
			expect(DayNight.phase(12)).to.equal("jour")
			expect(DayNight.phase(18)).to.equal("crepuscule")
			expect(DayNight.phase(22)).to.equal("nuit")
		end)

		it("change de phase exactement aux bornes 5 h, 8 h, 17 h et 20 h", function()
			expect(DayNight.phase(4.99)).to.equal("nuit")
			expect(DayNight.phase(5)).to.equal("aube")
			expect(DayNight.phase(7.99)).to.equal("aube")
			expect(DayNight.phase(8)).to.equal("jour")
			expect(DayNight.phase(16.99)).to.equal("jour")
			expect(DayNight.phase(17)).to.equal("crepuscule")
			expect(DayNight.phase(19.99)).to.equal("crepuscule")
			expect(DayNight.phase(20)).to.equal("nuit")
		end)

		it("considère 24 h comme minuit (nuit)", function()
			expect(DayNight.phase(24)).to.equal("nuit")
		end)

		it("isNight est vrai la nuit et faux le jour", function()
			expect(DayNight.isNight(23.5)).to.be.ok()
			expect(DayNight.isNight(12)).to.never.be.ok()
		end)
	end)

	describe("DayNight.lighting", function()
		it("donne à midi l'image clé de LightingData (ambiance basse, soleil fort)", function()
			local noon = DayNight.lighting(12)
			local key
			for _, frame in LightingData.keyframes do
				if frame.hour == 12 then
					key = frame
				end
			end
			expect(key ~= nil).to.be.ok()
			expect(noon.brightness).to.equal(key.brightness)
			expect(sameColor(noon.ambient, key.ambient, 0.5)).to.be.ok()
			expect(sameColor(noon.outdoorAmbient, key.outdoorAmbient, 0.5)).to.be.ok()
			-- Ambiance basse, soleil fort : la lumière directe domine, l'ombre reste neutre (pas de murs bleus).
			expect(noon.brightness >= 1.8).to.be.ok()
			expect(noon.outdoorAmbient[3] - noon.outdoorAmbient[1] <= 14).to.be.ok()
		end)

		it("garde la nuit jouable : luminosité et ambiance ne tombent jamais trop bas", function()
			for step = 0, 480 do
				local light = DayNight.lighting(step / 20)
				expect(light.brightness >= 0.5).to.be.ok()
				for i = 1, 3 do
					expect(light.ambient[i] >= DayNight.AMBIENT_FLOOR).to.be.ok()
					expect(light.outdoorAmbient[i] >= DayNight.AMBIENT_FLOOR).to.be.ok()
				end
			end
		end)

		it("se referme sans saut entre 23 h 59 et minuit", function()
			local before = DayNight.lighting(23.999)
			local midnight = DayNight.lighting(0)
			expect(sameColor(before.ambient, midnight.ambient, 1)).to.be.ok()
			expect(math.abs(before.brightness - midnight.brightness) < 0.01).to.be.ok()
			expect(math.abs(before.fogEnd - midnight.fogEnd) < 10).to.be.ok()
		end)

		it("traite 24 h exactement comme minuit", function()
			local a = DayNight.lighting(24)
			local b = DayNight.lighting(0)
			expect(sameColor(a.ambient, b.ambient, 0)).to.be.ok()
			expect(a.clock).to.equal(0)
		end)

		it("n'a pas de saut visible entre deux échantillons rapprochés", function()
			local previous = DayNight.lighting(0).ambient
			local worst = 0
			for step = 1, 480 do
				local current = DayNight.lighting(step / 20).ambient
				worst = math.max(worst, maxStep(previous, current))
				previous = current
			end
			-- Un pas de 0,05 h (3 minutes de jeu) ne doit pas faire bouger un canal de plus de 6 unités.
			expect(worst <= 6).to.be.ok()
		end)

		it("interpole le brouillard à mi-chemin entre 7 h 30 et midi (9 h 45)", function()
			local mid = DayNight.lighting(9.75)
			-- 7 h 30 : 11000, 12 h : 12000 ; le lissage vaut 0,5 à mi-segment.
			expect(mid.fogEnd).to.be.near(11500, 0.001)
		end)

		it(
			"donne le soleil de Roblox : au plus bas à minuit, à l'horizon, au plus haut à midi",
			function()
				local noon = LightingData.sunNoonElevation
				expect(DayNight.lighting(0).sunElevation).to.be.near(-noon, 0.001)
				expect(DayNight.lighting(12).sunElevation).to.be.near(noon, 0.001)
			end
		)

		it(
			"place le lever (0°) entre 5 h et 6 h de jeu et le coucher entre 18 h et 19 h",
			function()
				local rise, set
				for step = 0, 480 do
					local hour = step / 20
					local e = DayNight.lighting(hour).sunElevation
					local nextE = DayNight.lighting(hour + 0.05).sunElevation
					if e < 0 and nextE >= 0 then
						rise = hour
					elseif e >= 0 and nextE < 0 then
						set = hour
					end
				end
				expect(rise ~= nil and rise >= 5 and rise <= 6).to.be.ok()
				expect(set ~= nil and set >= 18 and set <= 19).to.be.ok()
			end
		)

		it("garde toutes les couleurs dans [0, 255] et la densité dans [0, 1]", function()
			for step = 0, 480 do
				local light = DayNight.lighting(step / 20)
				for _, color in
					{ light.ambient, light.outdoorAmbient, light.colorShift, light.fogColor }
				do
					for i = 1, 3 do
						expect(color[i] >= 0 and color[i] <= 255).to.be.ok()
					end
				end
				expect(light.atmosphereDensity >= 0 and light.atmosphereDensity <= 1).to.be.ok()
			end
		end)

		it(
			"renvoie une table neuve à chaque appel (pas de partage d'état entre appels)",
			function()
				local expected = DayNight.lighting(12).ambient[1]
				local first = DayNight.lighting(12)
				first.ambient[1] = 0
				local second = DayNight.lighting(12)
				expect(second.ambient[1]).to.equal(expected)
			end
		)

		it("normalise une heure négative ou supérieure à 24 h", function()
			expect(DayNight.lighting(-1).clock).to.be.near(23, 0.000001)
			expect(DayNight.lighting(25).clock).to.be.near(1, 0.000001)
		end)

		it("ramène une heure NaN à minuit au lieu de propager NaN", function()
			expect(DayNight.lighting(0 / 0).clock).to.equal(0)
		end)
	end)

	describe("DayNight.lighting : ambiances", function()
		it("expose tous les champs de rendu (atmosphère, étalonnage, effets, nuages)", function()
			local light = DayNight.lighting(10)
			for _, key in
				{
					"exposure",
					"atmosphereOffset",
					"atmosphereHaze",
					"atmosphereGlare",
					"gradeSaturation",
					"gradeContrast",
					"gradeBrightness",
					"bloomIntensity",
					"raysIntensity",
					"cloudCover",
					"cloudDensity",
					"atmosphereStart",
					"woods",
					"waterReflectance",
					"waterWaves",
				}
			do
				expect(type(light[key])).to.equal("number")
			end
			for _, key in
				{ "atmosphereColor", "atmosphereDecay", "gradeTint", "cloudColor", "waterColor" }
			do
				expect(#light[key]).to.equal(3)
			end
		end)

		it("embrase le couchant : orange du côté du soleil, mauve à l'opposé", function()
			-- Documentation Roblox : Atmosphere.Color est la brume côté soleil, Decay celle vers laquelle elle glisse
			-- en s'en éloignant (l'ancien réglage les inversait).
			local dusk = DayNight.lighting(18.5)
			expect(dusk.atmosphereColor[1] - dusk.atmosphereColor[3] >= 100).to.be.ok()
			expect(dusk.atmosphereDecay[3] > dusk.atmosphereDecay[1]).to.be.ok()
			expect(dusk.atmosphereDecay[1] > dusk.atmosphereDecay[2]).to.be.ok()
			local noon = DayNight.lighting(12)
			expect(noon.atmosphereColor[1] - noon.atmosphereColor[3] <= 60).to.be.ok()
			expect(noon.atmosphereDecay[1] - noon.atmosphereDecay[3] <= 60).to.be.ok()
		end)

		it("distingue aube, jour, crépuscule et nuit par la teinte du soleil", function()
			local function warmth(hour: number): number
				local c = DayNight.lighting(hour).colorShift
				return c[1] - c[3]
			end
			expect(warmth(6) > warmth(12)).to.be.ok()
			expect(warmth(17.5) > warmth(12)).to.be.ok()
			-- La nuit est froide : le bleu dépasse le rouge.
			expect(warmth(23) < 0).to.be.ok()
		end)

		it("retient la saturation en plein jour (le vert ne doit pas fluorer)", function()
			expect(DayNight.lighting(12).gradeSaturation < 0).to.be.ok()
			expect(DayNight.lighting(13).gradeSaturation <= 0).to.be.ok()
		end)

		it("garde la nuit lisible sur téléphone : ambiance, exposition et luminosité", function()
			local night = DayNight.lighting(23)
			expect(night.exposure >= 0.3).to.be.ok()
			expect(night.brightness >= 1).to.be.ok()
			for i = 1, 3 do
				expect(night.outdoorAmbient[i] >= 80).to.be.ok()
			end
		end)

		it("ne saute jamais : chaque valeur de rendu varie peu entre deux échantillons", function()
			local previous = DayNight.lighting(0)
			for step = 1, 480 do
				local current = DayNight.lighting(step / 20)
				expect(math.abs(current.brightness - previous.brightness) < 0.2).to.be.ok()
				expect(math.abs(current.gradeSaturation - previous.gradeSaturation) < 0.02).to.be.ok()
				expect(math.abs(current.atmosphereHaze - previous.atmosphereHaze) < 0.15).to.be.ok()
				expect(maxStep(previous.gradeTint, current.gradeTint) <= 6).to.be.ok()
				expect(maxStep(previous.cloudColor, current.cloudColor) <= 12).to.be.ok()
				previous = current
			end
		end)
	end)

	describe("DayNight.clockTime : jour et nuit de durées différentes", function()
		local cfg = {
			cycleSeconds = 480,
			offsetSeconds = 0,
			daySeconds = 360,
			dayFrom = 5,
			dayTo = 20,
		}
		it("donne 6 minutes de jour et 2 minutes de nuit, sans saut", function()
			local jour, avant = 0, DayNight.clockTime(0, cfg)
			for step = 1, 4800 do
				local heure = DayNight.clockTime(step / 10, cfg)
				expect(heure >= 0 and heure < 24).to.equal(true)
				if heure >= 5 and heure < 20 then
					jour += 0.1
				end
				expect((heure - avant) % 24 < 0.02).to.equal(true)
				avant = heure
			end
			expect(jour).to.be.near(360, 1)
			expect(DayNight.clockTime(480, cfg)).to.be.near(5, 1e-6)
		end)
	end)

	describe("DayNight.groundLuma : lisibilité du sol", function()
		it(
			"colle aux mesures faites dans Studio à 0 h, 12 h, 16 h 36 et 17 h 18 (37, 77, 53, 47)",
			function()
				-- Herbe du Val d'Aube au premier plan, près de l'arrivée, le 24 décembre après la baisse des reflets
				-- (LightingData.blancMax) : luminance moyenne en bas au centre de l'image. Le modèle reste à 15 % près.
				-- 0 h remesuré le 27 décembre après la nuit bleue (capture 9853) : 37 ; même cadrage, 44,2 avant.
				for _, point in { { 0, 37 }, { 12, 76.6 }, { 16.6, 52.8 }, { 17.3, 46.5 } } do
					expect(DayNight.groundLuma(point[1])).to.be.near(point[2], point[2] * 0.15)
				end
			end
		)

		it("ne descend jamais sous le minimum de lisibilité, nuit comprise", function()
			for step = 0, 480 do
				local luma = DayNight.groundLuma(step / 20)
				expect(luma >= LightingData.ground.minLuma).to.be.ok()
			end
		end)

		it(
			"reste en pleine lumière à l'aube (6 h à 8 h) et au crépuscule (17 h à 18 h 30)",
			function()
				local g = LightingData.ground
				for _, window in { { g.dawnFrom, g.dawnTo }, { g.duskFrom, g.duskTo } } do
					local hour = window[1]
					while hour <= window[2] do
						expect(DayNight.groundLuma(hour) >= g.dawnDuskMinLuma).to.be.ok()
						hour += 0.05
					end
				end
			end
		)

		it("ne donne pas un sol plus clair à l'aube qu'à midi (pas de surexposition)", function()
			for _, hour in { 6, 7, 18, 18.5 } do
				expect(DayNight.groundLuma(hour) < DayNight.groundLuma(12)).to.be.ok()
			end
		end)
		describe("heure du soleil (sunClock)", function()
			it("est égale à l'heure de jeu hors de l'aube et du crépuscule", function()
				for _, hour in { 0, 3, 4.6, 7.6, 10, 12, 15, 16.4, 21, 23.5 } do
					expect(math.abs(DayNight.sunClock(hour) - hour) < 1e-9).to.be.ok()
				end
			end)

			it("avance à l'aube : le soleil est déjà levé à 6 h", function()
				expect(DayNight.sunClock(6) > 6.3).to.be.ok()
				expect(DayNight.lighting(6).sunElevation > 3).to.be.ok()
			end)

			it("retarde le soir : le soleil est encore bas à 18 h 30, pas couché", function()
				expect(DayNight.sunClock(18.5) < 18).to.be.ok()
				expect(DayNight.lighting(18.5).sunElevation > 0).to.be.ok()
			end)

			it("ne recule jamais : le soleil avance toujours avec l'horloge", function()
				local previous = DayNight.sunClock(0)
				for step = 1, 479 do
					local current = DayNight.sunClock(step / 20)
					expect(current > previous).to.be.ok()
					previous = current
				end
			end)

			it("est celle que l'éclairage expose", function()
				expect(DayNight.lighting(18.5).sunClock).to.equal(DayNight.sunClock(18.5))
			end)
		end)
		describe("lointains : pas plus clairs que le ciel", function()
			it(
				"garde une densité d'atmosphère basse la nuit (sinon la mer et les montagnes deviennent laiteuses)",
				function()
					local far = LightingData.far
					for step = 0, 479 do
						local hour = step / 20
						if hour >= far.nightFrom or hour <= far.nightTo then
							expect(DayNight.lighting(hour).atmosphereDensity <= far.maxNightDensity).to.be.ok()
						end
					end
				end
			)

			it("fixe une tolérance de 10 % sur la luminance des lointains", function()
				expect(LightingData.far.maxRatio).to.equal(1.1)
			end)

			it("règle la part du ciel dans les ombres : basse à midi, pleine la nuit", function()
				expect(DayNight.lighting(12).environmentDiffuse < 0.6).to.be.ok()
				expect(DayNight.lighting(23).environmentDiffuse).to.equal(1)
			end)
		end)
	end)
end
