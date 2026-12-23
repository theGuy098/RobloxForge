--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Progression = Loader.load("logic", "Progression")
local ProgressionData = Loader.load("data", "ProgressionData")

local progression = Progression.new(ProgressionData.xp)

return function()
	describe("courbe de temps", function()
		-- Attente changée par la refonte (PLAN_DIRECTEUR 11.1) : le niveau 1 vaut 10 minutes x 0,56 (début de
		-- partie accéléré), au lieu de 10 minutes. Le niveau 300 reste à 240 minutes : l'accélération a fini.
		it("vaut 10 minutes x l'accélération au niveau 1 et 240 minutes au niveau 300", function()
			local xp = ProgressionData.xp
			expect(progression.minutesPerLevel(1)).to.be.near(
				xp.minutesLevel1 * xp.acceleration.factor,
				1e-9
			)
			expect(progression.minutesPerLevel(300)).to.be.near(240, 1e-9)
		end)

		it(
			"revient progressivement à la courbe normale entre le niveau 20 et le niveau 30",
			function()
				local xp = ProgressionData.xp
				local function baseMinutes(level)
					return xp.minutesLevel1
						* (1 + (level - 1) / xp.scale)
							^ (
								math.log(xp.minutesLevelReference / xp.minutesLevel1)
								/ math.log(1 + (xp.referenceLevel - 1) / xp.scale)
							)
				end
				local function ratio(level)
					return progression.minutesPerLevel(level) / baseMinutes(level)
				end
				expect(ratio(xp.acceleration.untilLevel)).to.be.near(xp.acceleration.factor, 1e-9)
				expect(ratio(xp.acceleration.returnLevel)).to.be.near(1, 1e-9)
				for level = xp.acceleration.untilLevel, xp.acceleration.returnLevel - 1 do
					expect(ratio(level + 1) > ratio(level)).to.equal(true)
				end
			end
		)

		it("atteint le niveau 20 en 2 h 30 environ (PLAN_DIRECTEUR 11.1)", function()
			local minutes = 0
			for level = 1, 19 do
				minutes += progression.minutesPerLevel(level)
			end
			expect(math.abs(minutes / 60 - 2.5) < 0.1).to.equal(true)
		end)

		it("reste à 240 minutes (4 h) au-delà du niveau 300", function()
			expect(progression.minutesPerLevel(301)).to.be.near(240, 1e-9)
			expect(progression.minutesPerLevel(1000)).to.be.near(240, 1e-9)
		end)

		it("est strictement croissante jusqu'au niveau 300", function()
			local previous = 0
			for level = 1, 300 do
				local minutes = progression.minutesPerLevel(level)
				expect(minutes).to.be.greaterThan(previous)
				previous = minutes
			end
		end)
	end)

	describe("XP requise", function()
		it("est un entier positif et croissant", function()
			local previous = 0
			for level = 1, 1100 do
				local needed = progression.xpRequired(level)
				expect(needed).to.be.greaterThan(previous)
				expect(needed == math.floor(needed)).to.equal(true)
				previous = needed
			end
		end)

		-- Attente changée par la refonte : 246 au lieu de 440 (10 minutes x 0,56 x 44 XP par minute).
		it("donne des valeurs de départ connues", function()
			local xp = ProgressionData.xp
			expect(progression.xpRequired(1)).to.equal(
				math.floor(
					xp.minutesLevel1
							* xp.acceleration.factor
							* (xp.xpPerMinuteBase + xp.xpPerMinutePerLevel)
						+ 0.5
				)
			)
			expect(progression.xpRequired(1)).to.equal(246)
		end)
	end)

	describe("temps de grind mesuré", function()
		local function hoursToReach(targetLevel)
			-- Un joueur tue des monstres de son niveau au rythme de référence et on compte le temps.
			local level, xp, kills = 1, 0, 0
			while level < targetLevel do
				local gain = progression.monsterXp(level, level)
				local result = progression.applyXp(level, xp, gain)
				level, xp = result.level, result.xp
				kills += 1
			end
			return kills / ProgressionData.xp.monstersPerMinute / 60
		end

		it(
			"colle à la courbe théorique (écart < 1 %) pour les niveaux 50, 100 et 300",
			function()
				for _, target in { 50, 100, 300 } do
					local expected = 0
					for level = 1, target - 1 do
						expected += progression.minutesPerLevel(level) / 60
					end
					local measured = hoursToReach(target)
					expect(math.abs(measured - expected) / expected < 0.01).to.equal(true)
				end
			end
		)

		-- Attente changée par la refonte : 59 h (tableau du PLAN_DIRECTEUR 11.1) au lieu de 61 h.
		it("atteint le niveau 100 en environ 59 heures", function()
			expect(math.abs(hoursToReach(100) - 59) < 1.5).to.equal(true)
		end)
	end)

	describe("écart de niveau", function()
		it("ne pénalise pas jusqu'à 10 niveaux d'écart", function()
			expect(progression.gapMultiplier(50, 50)).to.equal(1)
			expect(progression.gapMultiplier(50, 40)).to.equal(1)
		end)

		it("pénalise de 10 % par niveau au-delà, avec un plancher à 10 %", function()
			expect(progression.gapMultiplier(50, 39)).to.be.near(0.9, 1e-9)
			expect(progression.gapMultiplier(50, 1)).to.equal(0.1)
		end)

		it("récompense les monstres plus forts de 5 % par niveau, plafonné à +50 %", function()
			expect(progression.gapMultiplier(50, 52)).to.be.near(1.1, 1e-9)
			expect(progression.gapMultiplier(1, 200)).to.be.near(1.5, 1e-9)
		end)

		it("donne toujours au moins 1 XP", function()
			expect(progression.monsterXp(1000, 1) >= 1).to.equal(true)
		end)
	end)

	describe("applyXp", function()
		it("monte d'un niveau avec le reste d'XP conservé", function()
			local needed = progression.xpRequired(1)
			local result = progression.applyXp(1, 0, needed + 7)
			expect(result.level).to.equal(2)
			expect(result.xp).to.equal(7)
			expect(result.levelsGained).to.equal(1)
		end)

		it("monte de plusieurs niveaux d'un coup", function()
			local total = progression.xpRequired(1)
				+ progression.xpRequired(2)
				+ progression.xpRequired(3)
			local result = progression.applyXp(1, 0, total)
			expect(result.level).to.equal(4)
			expect(result.xp).to.equal(0)
		end)

		it("ignore un gain négatif et ne fait jamais baisser le niveau", function()
			local result = progression.applyXp(5, 10, -1000)
			expect(result.level).to.equal(5)
			expect(result.xp).to.equal(10)
		end)

		it("ne boucle pas indéfiniment sur un gain gigantesque", function()
			local result = progression.applyXp(1, 0, 1e18)
			expect(result.levelsGained).to.equal(500)
			expect(result.xp < progression.xpRequired(result.level)).to.equal(true)
		end)
	end)
end
