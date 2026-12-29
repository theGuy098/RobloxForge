--!nocheck
-- Stats automatiques (guide §5) : réglage, conversion unique, force du joueur équilibré, refus et dette.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local StatsAuto = Loader.load("logic", "StatsAuto")
local Stats = Loader.load("logic", "Stats")
local DataSchema = Loader.load("logic", "DataSchema")
local DataHealth = Loader.load("logic", "DataHealth")
local DeathFlow = Loader.load("logic", "DeathFlow")
local PlayerDefaults = Loader.load("data", "PlayerDefaults")
local ProgressionData = Loader.load("data", "ProgressionData")

local schema = DataSchema.new(PlayerDefaults)
local stats =
	Stats.new(ProgressionData.stats, ProgressionData.advancements, ProgressionData.economy)
local NAMES = ProgressionData.stats.names

-- Faux arbre : un nœud vaut son nombre de points de stat dans la stat nommée par sa clé.
local fake = {
	totalStats = function(noeuds)
		return table.clone(noeuds)
	end,
	valider = function(noeuds)
		if noeuds.interdit then
			return false, "noeud inconnu"
		end
		return true
	end,
}

return function()
	local function veteran(level)
		local data = schema.default(1000)
		data.level = level
		data.stats.Force += level
		data.unspentPoints = 3 * level - level
		return data
	end

	-- Le joueur équilibré : ses points de compétence (1,5 point de stat chacun) répartis sur les six stats.
	local function balanced(level)
		local data = veteran(level)
		expect(StatsAuto.convertir(data)).to.equal(true)
		for _, name in NAMES do
			data.arbre.noeuds[name] = 1.5 * level / #NAMES
		end
		return data
	end

	describe("StatsAuto", function()
		beforeEach(function()
			StatsAuto.arbreMarque = fake
		end)

		it("donne au joueur équilibré la force du tableau du guide", function()
			local table_ =
				{ [1] = 10.5, [50] = 35, [100] = 60, [200] = 110, [300] = 160, [500] = 260 }
			for level, expected in table_ do
				local data = balanced(level)
				local values = StatsAuto.stats(data)
				for _, name in NAMES do
					expect(values[name]).to.be.near(expected, 1e-9)
					-- Même valeur de combat qu'avec l'ancienne répartition égale.
					expect(stats.effectiveValue(level, name, values[name])).to.be.near(
						stats.effectiveValue(level, name, stats.totalPoints(level) / #NAMES),
						1e-6
					)
				end
			end
		end)

		it("donne le maximum du tableau à qui met tout dans une stat", function()
			local table_ =
				{ [1] = 11.75, [50] = 97.5, [100] = 185, [200] = 360, [300] = 535, [500] = 885 }
			for level, expected in table_ do
				expect(StatsAuto.maximum(level)).to.be.near(expected, 1e-9)
			end
		end)

		it("convertit une seule fois et garde les anciennes stats", function()
			local data = veteran(40)
			local before = table.clone(data.stats)
			expect(StatsAuto.convertir(data)).to.equal(true)
			expect(data.arbre.converti).to.equal(true)
			expect(data.arbre.anciennesStats.stats.Force).to.equal(before.Force)
			expect(data.arbre.anciennesStats.unspentPoints).to.equal(80)
			expect(data.unspentPoints).to.equal(0)
			for _, name in NAMES do
				expect(data.stats[name]).to.equal(10)
			end
			expect(StatsAuto.pointsCompetence(data.level)).to.equal(40)
			local ok, reason = schema.validate(data)
			expect(reason).to.equal(nil)
			expect(ok).to.equal(true)
			local again, why = StatsAuto.convertir(data)
			expect(again).to.equal(false)
			expect(why).to.equal("converti")
			expect(data.arbre.anciennesStats.stats.Force).to.equal(before.Force)
		end)

		it("sans arbre, ne convertit personne", function()
			StatsAuto.arbreMarque = false
			local data = veteran(40)
			local ok, reason = StatsAuto.convertir(data)
			StatsAuto.arbreMarque = fake
			expect(ok).to.equal(false)
			expect(reason).to.equal("arbre_absent")
			expect(data.stats.Force).to.equal(50)
		end)

		it("laisse un profil non converti tel quel", function()
			local data = veteran(40)
			local values = StatsAuto.stats(data)
			expect(values.Force).to.equal(50)
			expect(values).never.to.equal(data.stats)
		end)

		it("refuse répartition et réattribution une fois converti, sans rien débiter", function()
			local data = balanced(40)
			data.ecus = 1000000
			data.unspentPoints = 5
			local ok, reason = stats.allocate(data, "Force", 1)
			expect(ok).to.equal(false)
			expect(reason).to.equal("converted")
			expect(select(2, stats.respec(data, nil))).to.equal("converted")
			expect(select(2, stats.respec(data, "Force"))).to.equal("converted")
			expect(data.ecus).to.equal(1000000)
		end)

		it("perte de niveau : dette, aucun nœud arraché, profil valide", function()
			local data = balanced(150)
			data.xp = 0
			local before = table.clone(data.arbre.noeuds)
			local report = DeathFlow.apply(data, { cause = "monster" }, {
				xpRequired = function()
					return 1000
				end,
				stats = PlayerDefaults,
			})
			expect(report.levelsLost).to.equal(1)
			expect(data.level).to.equal(149)
			expect(data.unspentPoints).to.equal(0)
			expect(data.stats.Force).to.equal(10)
			for id, value in before do
				expect(data.arbre.noeuds[id]).to.equal(value)
			end
			expect(StatsAuto.dette(data, 150)).to.equal(1)
			expect(StatsAuto.disponibles(data, 150)).to.equal(0)
			expect(schema.validate(data)).to.equal(true)
		end)

		it("un arbre refusé est remis à zéro par la réparation, et gardé de côté", function()
			local data = balanced(40)
			data.arbre.noeuds.interdit = 1
			expect(schema.validate(data)).to.equal(false)
			local repaired, repairs = DataHealth.repair(data, PlayerDefaults)
			expect(#repairs > 0).to.equal(true)
			expect(schema.validate(repaired)).to.equal(true)
			expect(next(repaired.arbre.noeuds)).to.equal(nil)
			expect(repaired.arbre.anciensNoeuds.interdit).to.equal(1)
			expect(repaired.arbre.converti).to.equal(true)
			expect(repaired.unspentPoints).to.equal(0)
		end)

		it("la réparation d'un profil converti ne rend pas de points de stat", function()
			local data = balanced(40)
			local repaired, repairs = DataHealth.repair(data, PlayerDefaults)
			expect(#repairs).to.equal(0)
			expect(repaired.unspentPoints).to.equal(0)
			data.unspentPoints = 7
			data.stats.Force = 30
			repaired = DataHealth.repair(data, PlayerDefaults)
			expect(repaired.unspentPoints).to.equal(0)
			expect(repaired.stats.Force).to.equal(10)
			expect(schema.validate(repaired)).to.equal(true)
		end)

		it("profil converti au niveau illisible : reprend le niveau de la conversion", function()
			for _, bad in { 0 / 0, -3, "x" } do
				local data = balanced(40)
				data.level = bad
				local repaired = DataHealth.repair(data, PlayerDefaults)
				expect(repaired.level).to.equal(40)
				expect(schema.validate(repaired)).to.equal(true)
			end
		end)

		it("s'accorde avec le vrai arbre de la marque", function()
			StatsAuto.arbreMarque = nil
			if StatsAuto.arbre() == nil then
				return
			end
			local data = veteran(40)
			expect(StatsAuto.convertir(data)).to.equal(true)
			data.arbre.noeuds = { "1.1.1" }
			expect(schema.validate(data)).to.equal(true)
			local values = StatsAuto.stats(data)
			local sum = 0
			for _, name in NAMES do
				sum += values[name] - StatsAuto.base(40)
			end
			expect(sum > 0).to.equal(true)
			data.arbre.noeuds = { "9.9.9" }
			expect(schema.validate(data)).to.equal(false)
		end)

		-- Dernier : rend le vrai arbre aux autres fichiers de test.
		it("retire le faux arbre", function()
			StatsAuto.arbreMarque = nil
			expect(StatsAuto.converti(schema.default(1000))).to.equal(false)
		end)
	end)
end
