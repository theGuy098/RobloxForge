--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local DayNight = Loader.load("logic", "DayNight")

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
		it("reprend exactement l'éclairage de jour de SceneryStyle à midi", function()
			local noon = DayNight.lighting(12)
			expect(noon.brightness).to.equal(2.5)
			expect(sameColor(noon.ambient, { 118, 116, 134 }, 0.5)).to.be.ok()
			expect(sameColor(noon.outdoorAmbient, { 168, 172, 190 }, 0.5)).to.be.ok()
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

		it("interpole le brouillard à mi-chemin entre l'aube et le midi (9 h)", function()
			local nine = DayNight.lighting(9)
			-- 6 h : 9000, 12 h : 12000 ; le lissage vaut 0,5 à mi-segment.
			expect(nine.fogEnd).to.equal(10500)
		end)

		it("donne un soleil à -90° à minuit, 0° à 6 h et 90° à midi", function()
			expect(DayNight.lighting(0).sunElevation).to.be.near(-90, 0.001)
			expect(DayNight.lighting(6).sunElevation).to.be.near(0, 0.001)
			expect(DayNight.lighting(12).sunElevation).to.be.near(90, 0.001)
		end)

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
				local first = DayNight.lighting(12)
				first.ambient[1] = 0
				local second = DayNight.lighting(12)
				expect(second.ambient[1]).to.equal(118)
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
end
