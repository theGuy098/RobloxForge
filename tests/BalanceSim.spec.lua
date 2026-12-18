--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local BalanceSim = Loader.load("logic", "BalanceSim")
local Bestiary = Loader.load("data", "Bestiary")

-- Identifiants de référence, présents dans shared/data/Bestiary.lua et ClassData.lua.
local CLASS = "epeiste" -- commune, possède la stat Force
local CLASS_WITHOUT_FORCE = "assassin" -- commune, ne possède pas la stat Force
local NORMAL = "gelatin" -- facteur de vie 0,8
local HEAVY_NORMAL = "crabe_de_roche" -- facteur de vie 1,1
local BOSS = "vieux_crabe_roi"

return function()
	-- Nombre fini et strictement positif (ni NaN, ni infini, ni zéro).
	local function assertFinite(value: number)
		expect(value ~= value).to.equal(false)
		expect(value == math.huge or value == -math.huge).to.equal(false)
		expect(value > 0).to.equal(true)
	end

	describe("profil du joueur", function()
		it("donne un dps positif et fini au niveau 1", function()
			local player = BalanceSim.playerProfile(1, CLASS)
			assertFinite(player.dps)
			assertFinite(player.hp)
			expect(player.level).to.equal(1)
		end)

		it("répartit les points à égalité entre les six stats", function()
			local player = BalanceSim.playerProfile(10, CLASS)
			-- 3 points par niveau et 10 points de départ par stat : (3 * 10 + 60) / 6 = 15 points
			expect(player.points).to.equal(15)
		end)

		it("ne réduit aucun dégât sans armure", function()
			expect(BalanceSim.playerProfile(20, CLASS).defense).to.equal(1)
		end)

		it("accepte une tenue d'armure, sans la compter comme une réduction chiffrée", function()
			local armored = BalanceSim.playerProfile(20, CLASS, nil, "plaque")
			expect(armored.defense).to.equal(1)
			expect(armored.armorTier).to.equal("plaque")
			expect(#armored.notes > 0).to.equal(true)
		end)

		it(
			"donne un dps plus élevé au même niveau pour une classe qui possède Force",
			function()
				local withForce = BalanceSim.playerProfile(30, CLASS).damage
				local withoutForce = BalanceSim.playerProfile(30, CLASS_WITHOUT_FORCE).damage
				-- Même rareté (commune) : seul le bonus de +5 % sur Force diffère.
				expect(withForce / withoutForce).to.be.near(1.05, 1e-9)
			end
		)

		it("donne une arme de niveau 1 plus faible au niveau 100 qu'à pleine puissance", function()
			local unarmed = BalanceSim.playerProfile(100, CLASS).damage
			local starter = BalanceSim.playerProfile(100, CLASS, "epees_001").damage
			expect(starter < unarmed).to.equal(true)
		end)

		it("ne change pas les dégâts d'un coup avec l'arme de départ au niveau 1", function()
			local unarmed = BalanceSim.playerProfile(1, CLASS).damage
			local starter = BalanceSim.playerProfile(1, CLASS, "epees_001").damage
			expect(starter).to.be.near(unarmed, 1e-9)
		end)

		it("prend le délai entre coups de la catégorie de l'arme", function()
			local starter = BalanceSim.playerProfile(1, CLASS, "epees_001")
			expect(starter.cooldown).to.be.near(0.8, 1e-9)
		end)

		it("est déterministe : deux appels identiques donnent le même résultat", function()
			local first = BalanceSim.playerProfile(57, CLASS, "epees_001", "cuir")
			local second = BalanceSim.playerProfile(57, CLASS, "epees_001", "cuir")
			expect(first.dps).to.equal(second.dps)
			expect(first.hp).to.equal(second.hp)
		end)
	end)

	describe("entrées invalides", function()
		it("refuse un niveau nul, négatif, fractionnaire, NaN ou infini", function()
			for _, level in { 0, -3, 2.5, 0 / 0, math.huge } do
				local ok = pcall(BalanceSim.playerProfile, level, CLASS)
				expect(ok).to.equal(false)
			end
		end)

		it("accepte le niveau 1 et le niveau maximal des zones", function()
			expect(BalanceSim.playerProfile(1, CLASS).level).to.equal(1)
			expect(BalanceSim.playerProfile(BalanceSim.MAX_LEVEL, CLASS).level).to.equal(199)
		end)

		it("signale une classe inconnue par un message clair", function()
			local ok, err = pcall(BalanceSim.playerProfile, 10, "classe_inexistante")
			expect(ok).to.equal(false)
			expect(string.find(tostring(err), "classe inconnue", 1, true) ~= nil).to.equal(true)
		end)

		it("signale une arme inconnue et une tenue d'armure inconnue", function()
			local okWeapon, errWeapon = pcall(BalanceSim.playerProfile, 10, CLASS, "arme_fantome")
			expect(okWeapon).to.equal(false)
			expect(string.find(tostring(errWeapon), "arme inconnue", 1, true) ~= nil).to.equal(true)
			local okArmor = pcall(BalanceSim.playerProfile, 10, CLASS, nil, "mithril")
			expect(okArmor).to.equal(false)
		end)

		it("signale une espèce inconnue", function()
			local ok, err = pcall(BalanceSim.monsterProfile, "espece_fantome")
			expect(ok).to.equal(false)
			expect(string.find(tostring(err), "espèce inconnue", 1, true) ~= nil).to.equal(true)
		end)
	end)

	describe("profil des monstres", function()
		it("donne plus de points de vie à un monstre au facteur plus élevé", function()
			local light = BalanceSim.monsterProfile(NORMAL, 1)
			local heavy = BalanceSim.monsterProfile(HEAVY_NORMAL, 1)
			expect(light.hp < heavy.hp).to.equal(true)
		end)

		it(
			"place un monstre normal au bas de sa zone et un boss au niveau de boss de sa zone",
			function()
				-- Première zone du bestiaire : niveaux 1 à 30, boss à 30 + 20.
				expect(BalanceSim.monsterProfile(NORMAL).level).to.equal(Bestiary.zones[1].minLevel)
				expect(BalanceSim.monsterProfile(BOSS).level).to.equal(
					Bestiary.zones[1].maxLevel + Bestiary.bossLevelOffset
				)
			end
		)

		it("marque le boss comme tel et garde le facteur de vie du bestiaire", function()
			local boss = BalanceSim.monsterProfile(BOSS, 10)
			expect(boss.boss).to.equal(true)
			expect(boss.healthFactor).to.equal(Bestiary.zones[1].bosses[1].healthFactor)
		end)
	end)

	describe("temps de combat", function()
		it("baisse quand le niveau du joueur monte, le monstre restant le même", function()
			local monster = BalanceSim.referenceMonster(10, false)
			local low = BalanceSim.timeToKill(BalanceSim.playerProfile(10, CLASS), monster).ideal
			local high = BalanceSim.timeToKill(BalanceSim.playerProfile(50, CLASS), monster).ideal
			expect(high < low).to.equal(true)
		end)

		it("augmente quand la vie du monstre monte, le joueur restant le même", function()
			local player = BalanceSim.playerProfile(30, CLASS)
			local normal =
				BalanceSim.timeToKill(player, BalanceSim.referenceMonster(30, false)).ideal
			local boss = BalanceSim.timeToKill(player, BalanceSim.referenceMonster(30, true)).ideal
			expect(boss > normal).to.equal(true)
		end)

		it("calcule le TTK réaliste comme le TTK idéal divisé par l'efficacité", function()
			local player = BalanceSim.playerProfile(30, CLASS)
			local ttk = BalanceSim.timeToKill(player, BalanceSim.referenceMonster(30, false))
			expect(ttk.realistic).to.be.near(ttk.ideal / 0.6, 1e-9)
		end)

		it("ne donne jamais de temps négatif, NaN ou infini", function()
			for _, level in { 1, 2, 50, 100, 199 } do
				local player = BalanceSim.playerProfile(level, CLASS)
				local monster = BalanceSim.referenceMonster(level, false)
				local ttk = BalanceSim.timeToKill(player, monster)
				assertFinite(ttk.ideal)
				assertFinite(ttk.realistic)
				assertFinite(BalanceSim.timeToDie(monster, player))
			end
		end)

		it(
			"fait mourir le joueur plus vite face à un boss qu'à un monstre normal de même niveau",
			function()
				local player = BalanceSim.playerProfile(30, CLASS)
				local normalDie =
					BalanceSim.timeToDie(BalanceSim.referenceMonster(30, false), player)
				local bossDie = BalanceSim.timeToDie(BalanceSim.referenceMonster(30, true), player)
				expect(bossDie < normalDie).to.equal(true)
			end
		)

		it("plafonne la fraction des PV retirée par une attaque", function()
			local strongest = BalanceSim.referenceMonster(BalanceSim.MAX_LEVEL, true)
			local fraction = BalanceSim.attackFraction(strongest, 1)
			expect(fraction <= 0.6 * BalanceSim.ATTACK_DAMAGE_MULT + 1e-9).to.equal(true)
		end)
	end)

	describe("évaluation", function()
		it(
			"ne signale aucune anomalie pour un monstre normal au niveau 50 avec une classe standard",
			function()
				local evaluation = BalanceSim.evaluate(50, CLASS)
				expect(evaluation.normal.ttk.realistic >= BalanceSim.MIN_TTK).to.equal(true)
				expect(evaluation.normal.ttk.realistic <= BalanceSim.MAX_TTK).to.equal(true)
			end
		)

		it("utilise le boss réel quand il est précisé", function()
			local evaluation = BalanceSim.evaluate(30, CLASS, { bossId = BOSS, bossLevel = 30 })
			expect(evaluation.boss.monster.speciesId).to.equal(BOSS)
		end)

		it("est déterministe", function()
			local first = BalanceSim.evaluate(120, CLASS)
			local second = BalanceSim.evaluate(120, CLASS)
			expect(first.boss.ratio).to.equal(second.boss.ratio)
			expect(#first.anomalies).to.equal(#second.anomalies)
		end)
	end)

	describe("boss de référence (bug 2 : « boss non dangereux » à niveau égal)", function()
		-- Facteurs de dégâts des boss réels du bestiaire, triés.
		local function bossDamageFactors(): { number }
			local factors = {}
			for _, zone in Bestiary.zones do
				for _, boss in zone.bosses do
					table.insert(factors, boss.damageFactor)
				end
			end
			table.sort(factors)
			return factors
		end

		it(
			"frappe avec la médiane des boss réels, pas avec les dégâts d'un monstre normal",
			function()
				local factors = bossDamageFactors()
				local median = factors[math.ceil(#factors / 2)]
				expect(BalanceSim.REFERENCE_BOSS_DAMAGE_FACTOR).to.equal(median)
				expect(median > 1).to.equal(true)
				expect(BalanceSim.referenceMonster(30, true).damageFactor).to.equal(median)
			end
		)

		it("garde un facteur de dégâts de 1 pour le monstre normal de référence", function()
			expect(BalanceSim.referenceMonster(30, false).damageFactor).to.equal(1)
		end)

		it("garde la vie du bestiaire pour le boss de référence", function()
			local boss = BalanceSim.referenceMonster(30, true)
			expect(boss.healthFactor).to.equal(Bestiary.bossHealthFactor)
		end)

		it(
			"ne signale aucune classe « non dangereuse » à niveau égal, aux niveaux jalons",
			function()
				for _, classId in BalanceSim.classIds() do
					for _, level in { 1, 30, 100, BalanceSim.MAX_LEVEL } do
						local evaluation = BalanceSim.evaluate(level, classId)
						expect(evaluation.boss.ratio <= BalanceSim.BOSS_SAFETY_RATIO).to.equal(true)
					end
				end
			end
		)

		it("donne un facteur de dégâts fini et strictement positif", function()
			assertFinite(BalanceSim.REFERENCE_BOSS_DAMAGE_FACTOR)
		end)
	end)

	describe("courbes et données", function()
		it("ne contient aucune anomalie de monotonie pour une classe", function()
			expect(#BalanceSim.monotonyAnomalies(CLASS)).to.equal(0)
		end)

		it("donne une XP requise croissante sur les premiers niveaux", function()
			local previous = BalanceSim.progressionAt(1).xpRequired
			expect(previous > 0).to.equal(true)
			for level = 2, 40 do
				local current = BalanceSim.progressionAt(level).xpRequired
				expect(current >= previous).to.equal(true)
				previous = current
			end
		end)

		it("liste les 63 classes du jeu, dont la classe de référence", function()
			local ids = BalanceSim.classIds()
			expect(#ids).to.equal(63)
			expect(table.find(ids, CLASS) ~= nil).to.equal(true)
		end)

		it(
			"signale seulement des espèces dont la vie est sous la référence de 10 niveaux plus bas",
			function()
				local anomalies = BalanceSim.speciesAnomalies()
				for _, anomaly in anomalies do
					expect(anomaly.severity == "grave" or anomaly.severity == "moyenne").to.equal(
						true
					)
					expect(anomaly.subject ~= nil).to.equal(true)
				end
			end
		)
	end)
end
