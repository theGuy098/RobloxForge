--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local BalanceTuningApply = Loader.load("logic", "BalanceTuningApply")

-- Espèce présente dans la table générée (multiplicateur de vie 1,04, dégâts 1).
local SPECIES = "anguille_des_clairieres"
-- Boss présent dans la table générée seulement si la correction des boss en a besoin : on passe donc
-- par une table explicite pour tester le repli sur bossMultipliers.
local BOSS = "boss_test"

local function tuningWith(speciesMultipliers: any, bossMultipliers: any): any
	return {
		speciesMultipliers = speciesMultipliers or {},
		bossMultipliers = bossMultipliers or {},
	}
end

return function()
	describe("BalanceTuningApply.scaledStats", function()
		it(
			"applique le multiplicateur de vie d'une espèce présente dans la table générée",
			function()
				local stats = BalanceTuningApply.scaledStats(SPECIES, { hp = 1000, damage = 10 })
				-- 1000 x 1,04 = 1040 ; les dégâts gardent un multiplicateur de 1.
				expect(stats.hp).to.equal(1040)
				expect(stats.damage).to.equal(10)
			end
		)

		it("applique le multiplicateur de dégâts d'une table explicite", function()
			local tuning = tuningWith({ [SPECIES] = { hp = 1, damage = 1.1 } }, nil)
			local stats = BalanceTuningApply.scaledStats(SPECIES, { hp = 500, damage = 20 }, tuning)
			expect(stats.hp).to.equal(500)
			expect(stats.damage).to.be.near(22, 1e-9)
		end)

		it("renvoie les statistiques inchangées pour une espèce absente de la table", function()
			local stats =
				BalanceTuningApply.scaledStats("espece_inconnue", { hp = 321, damage = 7 })
			expect(stats.hp).to.equal(321)
			expect(stats.damage).to.equal(7)
		end)

		it("cherche un boss dans bossMultipliers quand il n'est pas une espèce", function()
			local tuning = tuningWith({}, { [BOSS] = { hp = 1, damage = 1.2 } })
			local stats = BalanceTuningApply.scaledStats(BOSS, { hp = 900, damage = 50 }, tuning)
			expect(stats.hp).to.equal(900)
			expect(stats.damage).to.be.near(60, 1e-9)
		end)

		it("préfère speciesMultipliers à bossMultipliers pour une même clé", function()
			local tuning = tuningWith(
				{ [BOSS] = { hp = 1.1, damage = 1 } },
				{ [BOSS] = { hp = 2, damage = 1 } }
			)
			expect(BalanceTuningApply.scaledStats(BOSS, { hp = 100, damage = 1 }, tuning).hp).to.equal(
				110
			)
		end)

		it("plafonne un multiplicateur au-dessus de 1,25", function()
			local tuning = tuningWith({ [SPECIES] = { hp = 3, damage = 9 } }, nil)
			local stats = BalanceTuningApply.scaledStats(SPECIES, { hp = 100, damage = 2 }, tuning)
			expect(stats.hp).to.equal(125)
			expect(stats.damage).to.be.near(2.5, 1e-9)
		end)

		it("ne descend jamais sous 1, même pour un multiplicateur inférieur à 1", function()
			local tuning = tuningWith({ [SPECIES] = { hp = 0.5, damage = 0 } }, nil)
			local stats = BalanceTuningApply.scaledStats(SPECIES, { hp = 200, damage = 4 }, tuning)
			expect(stats.hp).to.equal(200)
			expect(stats.damage).to.equal(4)
		end)

		it("ignore un multiplicateur NaN et laisse la statistique inchangée", function()
			local tuning = tuningWith({ [SPECIES] = { hp = 0 / 0, damage = 1 } }, nil)
			expect(BalanceTuningApply.scaledStats(SPECIES, { hp = 80, damage = 3 }, tuning).hp).to.equal(
				80
			)
		end)

		it("arrondit la vie à l'entier le plus proche", function()
			local tuning = tuningWith({ [SPECIES] = { hp = 1.25, damage = 1 } }, nil)
			-- 333 x 1,25 = 416,25 -> 416 ; 334 x 1,25 = 417,5 -> 418.
			expect(BalanceTuningApply.scaledStats(SPECIES, { hp = 333, damage = 1 }, tuning).hp).to.equal(
				416
			)
			expect(BalanceTuningApply.scaledStats(SPECIES, { hp = 334, damage = 1 }, tuning).hp).to.equal(
				418
			)
		end)

		it("est déterministe : deux appels identiques donnent le même résultat", function()
			local first = BalanceTuningApply.scaledStats(SPECIES, { hp = 1234, damage = 17 })
			local second = BalanceTuningApply.scaledStats(SPECIES, { hp = 1234, damage = 17 })
			expect(first.hp).to.equal(second.hp)
			expect(first.damage).to.equal(second.damage)
		end)

		it("ne modifie pas la table de statistiques d'entrée", function()
			local base = { hp = 1000, damage = 10 }
			BalanceTuningApply.scaledStats(SPECIES, base)
			expect(base.hp).to.equal(1000)
			expect(base.damage).to.equal(10)
		end)

		it("renvoie une nouvelle table, même quand l'espèce est absente", function()
			local base = { hp = 50, damage = 5 }
			local stats = BalanceTuningApply.scaledStats("espece_inconnue", base)
			expect(stats == base).to.equal(false)
		end)

		it("refuse un nom d'espèce vide ou non textuel", function()
			expect(function()
				BalanceTuningApply.scaledStats("", { hp = 1, damage = 1 })
			end).to.throw("BalanceTuningApply")
			expect(function()
				BalanceTuningApply.scaledStats(42 :: any, { hp = 1, damage = 1 })
			end).to.throw("BalanceTuningApply")
		end)

		it("refuse des statistiques de base absentes ou non tables", function()
			expect(function()
				BalanceTuningApply.scaledStats(SPECIES, nil :: any)
			end).to.throw("BalanceTuningApply")
		end)

		it("refuse des PV nuls, négatifs, NaN ou infinis", function()
			expect(function()
				BalanceTuningApply.scaledStats(SPECIES, { hp = 0, damage = 1 })
			end).to.throw("BalanceTuningApply")
			expect(function()
				BalanceTuningApply.scaledStats(SPECIES, { hp = -5, damage = 1 })
			end).to.throw("BalanceTuningApply")
			expect(function()
				BalanceTuningApply.scaledStats(SPECIES, { hp = 0 / 0, damage = 1 })
			end).to.throw("BalanceTuningApply")
			expect(function()
				BalanceTuningApply.scaledStats(SPECIES, { hp = math.huge, damage = 1 })
			end).to.throw("BalanceTuningApply")
		end)

		it("refuse des dégâts de base nuls ou négatifs", function()
			expect(function()
				BalanceTuningApply.scaledStats(SPECIES, { hp = 10, damage = 0 })
			end).to.throw("BalanceTuningApply")
			expect(function()
				BalanceTuningApply.scaledStats(SPECIES, { hp = 10, damage = -1 })
			end).to.throw("BalanceTuningApply")
		end)

		it(
			"garde les bornes : aucun multiplicateur de la table générée ne sort de [1 ; 1,25]",
			function()
				local BalanceTuningData = Loader.load("data", "BalanceTuning")
				for _, map in
					{ BalanceTuningData.speciesMultipliers, BalanceTuningData.bossMultipliers }
				do
					for _, entry in map do
						expect(entry.hp >= 1 and entry.hp <= 1.25).to.equal(true)
						expect(entry.damage >= 1 and entry.damage <= 1.25).to.equal(true)
					end
				end
			end
		)
	end)
end
