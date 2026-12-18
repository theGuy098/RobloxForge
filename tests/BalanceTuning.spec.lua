--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local BalanceSim = Loader.load("logic", "BalanceSim")
local BalanceTuningApply = Loader.load("logic", "BalanceTuningApply")
local BalanceTuning = Loader.load("data", "BalanceTuning")
local Bestiary = Loader.load("data", "Bestiary")

-- Même définition que BalanceSim.speciesAnomalies (écart de 10 niveaux, pire niveau de la zone),
-- mais avec les statistiques passées par BalanceTuningApply.scaledStats : seul le tuning change.
-- Sans tuning explicite, la table générée du jeu est utilisée ; avec une table vide, c'est la référence.
local function speciesBelowReference(tuning: any?): number
	local count = 0
	for _, zone in Bestiary.zones do
		for _, species in zone.species do
			local worstRatio = math.huge
			for level = zone.minLevel, zone.maxLevel do
				local lower = level - BalanceSim.NEIGHBOUR_LEVEL_GAP
				if lower >= 1 then
					local monster = BalanceSim.monsterProfile(species.id, level)
					local scaled = BalanceTuningApply.scaledStats(
						species.id,
						{ hp = monster.hp, damage = 1 },
						tuning
					)
					local ratio = scaled.hp / BalanceSim.referenceMonster(lower, false).hp
					worstRatio = math.min(worstRatio, ratio)
				end
			end
			if worstRatio < 1 then
				count += 1
			end
		end
	end
	return count
end

local EMPTY_TUNING = { speciesMultipliers = {}, bossMultipliers = {} }

return function()
	describe("correction d'équilibrage des espèces", function()
		it(
			"sans correction, le comptage reproduit exactement BalanceSim.speciesAnomalies",
			function()
				-- Vérifie que la reconstitution de ce fichier est fidèle à la simulation de référence.
				expect(speciesBelowReference(EMPTY_TUNING)).to.equal(#BalanceSim.speciesAnomalies())
			end
		)

		it(
			"avec les multiplicateurs appliqués, le nombre d'anomalies diminue strictement",
			function()
				local before = #BalanceSim.speciesAnomalies()
				local after = speciesBelowReference(BalanceTuning)
				expect(after < before).to.equal(true)
			end
		)

		it("aucun multiplicateur généré ne sort de [1 ; 1,25]", function()
			for _, map in { BalanceTuning.speciesMultipliers, BalanceTuning.bossMultipliers } do
				for _, entry in map do
					expect(entry.hp >= 1 and entry.hp <= 1.25).to.equal(true)
					expect(entry.damage >= 1 and entry.damage <= 1.25).to.equal(true)
				end
			end
		end)

		it("ne corrige que des espèces réellement sous la référence", function()
			local anomalous = {}
			for _, anomaly in BalanceSim.speciesAnomalies() do
				anomalous[anomaly.subject] = true
			end
			for id in BalanceTuning.speciesMultipliers do
				expect(anomalous[id] == true).to.equal(true)
			end
		end)
	end)
end
