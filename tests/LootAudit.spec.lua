--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local LootAudit = Loader.load("logic", "LootAudit")

-- Parts réalistes : même forme que les poids de base d'équipement du jeu.
local REAL_SHARES =
	LootAudit.shares({ commun = 0.99, rare = 0.008, epique = 0.0019, legendaire = 0.0001 })
local BALANCED = LootAudit.shares({ commun = 0.5, rare = 0.3, epique = 0.15, legendaire = 0.05 })
local MATERIAL_SHARES =
	LootAudit.shares({ commun = 0.99, rare = 0.006, epique = 0.003, legendaire = 0.001 })

-- Échantillon fabriqué de 1000 tirages ; les champs se surchargent à l'appel.
local function sample(overrides)
	local base = {
		id = "boss_test",
		label = "Boss test",
		kind = "boss",
		level = 50,
		trials = 1000,
		withAny = 900,
		withEquipment = 600,
		equipmentItems = 800,
		materialUnits = 2000,
		ecus = 5000,
		value = 20000,
		equipmentShares = REAL_SHARES,
		materialShares = MATERIAL_SHARES,
		referenceValue = nil,
	}
	for key, value in overrides do
		base[key] = value
	end
	return base
end

-- Ligne de coffre : `rarity` sert d'identifiant, comme attendu par findAnomalies.
local function chest(rarity, meanValue, pEquipment, meanEcus)
	return LootAudit.summarize(sample({
		id = rarity,
		label = `Coffre {rarity}`,
		kind = "coffre",
		level = 40,
		withEquipment = pEquipment * 1000,
		equipmentItems = pEquipment * 1000,
		value = meanValue * 1000,
		ecus = meanEcus * 1000,
		equipmentShares = BALANCED,
	}))
end

local function hasAnomaly(anomalies, severity, fragment)
	for _, anomaly in anomalies do
		if
			anomaly.severity == severity
			and string.find(anomaly.message, fragment, 1, true) ~= nil
		then
			return true
		end
	end
	return false
end

local function sumOf(list)
	local total = 0
	for _, value in list do
		total += value
	end
	return total
end

return function()
	describe("LootAudit", function()
		it("calcule le nombre attendu d'essais comme l'inverse de la probabilité", function()
			expect(LootAudit.expectedTries(0.1)).to.be.near(10, 1e-9)
			expect(LootAudit.expectedTries(0.0001)).to.be.near(10000, 1e-6)
		end)

		it("renvoie un nombre infini d'essais pour une probabilité nulle ou négative", function()
			expect(LootAudit.expectedTries(0)).to.equal(math.huge)
			expect(LootAudit.expectedTries(-0.5)).to.equal(math.huge)
		end)

		it("normalise une table de poids à une somme de 1", function()
			local shares = LootAudit.shares({ commun = 2, rare = 1, epique = 1, legendaire = 0 })
			expect(shares.commun).to.be.near(0.5, 1e-12)
			expect(shares.legendaire).to.equal(0)
			expect(sumOf({ shares.commun, shares.rare, shares.epique, shares.legendaire })).to.be.near(
				1,
				1e-12
			)
		end)

		it("ne divise jamais par zéro sur une table vide", function()
			local shares = LootAudit.shares({})
			expect(shares.commun).to.equal(0)
		end)

		it("calcule les taux par tirage pour les probabilités de présence", function()
			local row = LootAudit.summarize(sample({}))
			expect(row.pAnything).to.be.near(0.9, 1e-12)
			expect(row.pEquipment).to.be.near(0.6, 1e-12)
			expect(row.itemsPerTrial).to.be.near(0.8, 1e-12)
		end)

		it("calcule le taux de chaque rareté comme objets par tirage fois sa part", function()
			local row = LootAudit.summarize(sample({ equipmentShares = BALANCED }))
			expect(row.equipmentRate.legendaire).to.be.near(0.8 * 0.05, 1e-12)
			expect(row.equipmentRate.commun).to.be.near(0.8 * 0.5, 1e-12)
		end)

		it("donne le nombre d'essais pour un légendaire, inverse du taux", function()
			local row = LootAudit.summarize(sample({ equipmentShares = BALANCED }))
			expect(row.equipmentTries.legendaire).to.be.near(1 / (0.8 * 0.05), 1e-9)
		end)

		it("calcule les matériaux par tirage et leurs essais attendus", function()
			local row = LootAudit.summarize(sample({ materialUnits = 3000 }))
			expect(row.materialsPerTrial).to.be.near(3, 1e-12)
			expect(row.materialRate.legendaire).to.be.near(3 * 0.001, 1e-12)
			expect(row.materialTries.legendaire).to.be.near(1 / 0.003, 1e-6)
		end)

		it("calcule les écus et la valeur moyens par tirage", function()
			local row = LootAudit.summarize(sample({ ecus = 7000, value = 21000 }))
			expect(row.meanEcus).to.be.near(7, 1e-12)
			expect(row.meanValue).to.be.near(21, 1e-12)
		end)

		it("refuse un échantillon sans tirage", function()
			expect(function()
				LootAudit.summarize(sample({ trials = 0 }))
			end).to.throw("aucun tirage")
		end)

		it("transporte la valeur de référence d'un monstre normal", function()
			local row = LootAudit.summarize(sample({ referenceValue = 12.5 }))
			expect(row.referenceValue).to.equal(12.5)
		end)

		it("calcule le nombre de tirages pour une cible en faisant la part requise", function()
			expect(LootAudit.requiredShare(1000, 1)).to.be.near(0.001, 1e-12)
			expect(LootAudit.requiredShare(100, 0.5)).to.be.near(0.02, 1e-12)
			expect(LootAudit.requiredShare(0.5, 10)).to.equal(0.2)
		end)

		it("rejette une cible ou un nombre d'objets non positif pour la part requise", function()
			expect(function()
				LootAudit.requiredShare(0, 1)
			end).to.throw("positifs")
		end)

		it(
			"ne signale aucune anomalie pour des coffres bien ordonnés et des boss sains",
			function()
				local rows = {
					chest("commun", 20, 0.05, 20),
					chest("rare", 60, 0.3, 70),
					chest("epique", 200, 0.4, 240),
					chest("legendaire", 900, 0.8, 900),
				}
				local anomalies = LootAudit.findAnomalies(rows)
				expect(hasAnomaly(anomalies, "grave", "vaut en moyenne")).to.equal(false)
				expect(hasAnomaly(anomalies, "moyenne", "écus moyens")).to.equal(false)
			end
		)

		it("signale en grave un coffre commun qui vaut plus qu'un rare", function()
			local rows = {
				chest("commun", 80, 0.05, 20),
				chest("rare", 60, 0.3, 70),
			}
			expect(hasAnomaly(LootAudit.findAnomalies(rows), "grave", "« Coffre rare »")).to.equal(
				true
			)
		end)

		it(
			"signale en moyenne un coffre qui donne moins souvent un équipement que le rang inférieur",
			function()
				local rows = {
					chest("commun", 20, 0.5, 20),
					chest("rare", 60, 0.3, 70),
				}
				expect(hasAnomaly(LootAudit.findAnomalies(rows), "moyenne", "moins souvent")).to.equal(
					true
				)
			end
		)

		it(
			"signale en grave un boss qui donne moins qu'un monstre normal de même niveau",
			function()
				local row = LootAudit.summarize(sample({ value = 50 * 1000, referenceValue = 60 }))
				expect(
					hasAnomaly(
						LootAudit.findAnomalies({ row }),
						"grave",
						"moins qu'un monstre normal"
					)
				).to.equal(true)
			end
		)

		it("ne signale pas un boss qui donne plus qu'un monstre normal", function()
			local row = LootAudit.summarize(sample({ value = 90 * 1000, referenceValue = 60 }))
			expect(
				hasAnomaly(LootAudit.findAnomalies({ row }), "grave", "moins qu'un monstre normal")
			).to.equal(false)
		end)

		it("signale en grave une rareté d'équipement jamais produite", function()
			local row = LootAudit.summarize(sample({
				equipmentShares = { commun = 1, rare = 0, epique = 0, legendaire = 0 },
			}))
			local anomalies = LootAudit.findAnomalies({ row })
			expect(hasAnomaly(anomalies, "grave", "« rare » jamais produite")).to.equal(true)
		end)

		it("signale en moyenne une rareté attendue plus de CAP_TRIES fois", function()
			local row =
				LootAudit.summarize(sample({ equipmentItems = 800, equipmentShares = REAL_SHARES }))
			expect(row.equipmentTries.legendaire > LootAudit.CAP_TRIES).to.equal(true)
			expect(hasAnomaly(LootAudit.findAnomalies({ row }), "moyenne", "inatteignable")).to.equal(
				true
			)
		end)

		it(
			"signale un légendaire hors d'atteinte de toutes les sources, pas source par source",
			function()
				local rows = {
					LootAudit.summarize(
						sample({ id = "b1", label = "B1", equipmentShares = REAL_SHARES })
					),
					LootAudit.summarize(
						sample({ id = "b2", label = "B2", equipmentShares = REAL_SHARES })
					),
				}
				expect(
					hasAnomaly(
						LootAudit.findAnomalies(rows),
						"moyenne",
						"« legendaire » inatteignable"
					)
				).to.equal(true)
			end
		)

		it("ne signale pas un légendaire de coffre commun si une autre source le donne", function()
			local commonChest = LootAudit.summarize(sample({
				id = "commun",
				label = "Coffre commun",
				kind = "coffre",
				equipmentShares = REAL_SHARES,
			}))
			local legendaryChest = LootAudit.summarize(sample({
				id = "legendaire",
				label = "Coffre légendaire",
				kind = "coffre",
				equipmentItems = 1400,
				withEquipment = 900,
				equipmentShares = { commun = 0.5, rare = 0.3, epique = 0.15, legendaire = 0.05 },
			}))
			local anomalies = LootAudit.findAnomalies({ commonChest, legendaryChest })
			expect(hasAnomaly(anomalies, "moyenne", "inatteignable")).to.equal(false)
		end)

		it("ne signale pas une rareté accessible", function()
			local row = LootAudit.summarize(sample({ equipmentShares = BALANCED }))
			local anomalies = LootAudit.findAnomalies({ row })
			expect(hasAnomaly(anomalies, "moyenne", "inatteignable")).to.equal(false)
			expect(hasAnomaly(anomalies, "grave", "jamais produite")).to.equal(false)
		end)

		it("ignore les contrôles d'équipement pour un monstre normal", function()
			local row = LootAudit.summarize(sample({
				kind = "monstre",
				equipmentItems = 0,
				equipmentShares = { commun = 0, rare = 0, epique = 0, legendaire = 0 },
			}))
			expect(#LootAudit.findAnomalies({ row })).to.equal(0)
		end)

		it("signale un monstre normal qui ne lâche presque plus de matériaux", function()
			local row = LootAudit.summarize(sample({
				kind = "monstre",
				id = "monstre_haut",
				label = "Monstre haut",
				equipmentItems = 0,
				materialUnits = 20,
				equipmentShares = { commun = 0, rare = 0, epique = 0, legendaire = 0 },
			}))
			expect(hasAnomaly(LootAudit.findAnomalies({ row }), "moyenne", "quasi aucun matériau")).to.equal(
				true
			)
		end)

		it("ne signale pas un monstre normal qui lâche des matériaux", function()
			local row = LootAudit.summarize(sample({
				kind = "monstre",
				equipmentItems = 0,
				materialUnits = 700,
				equipmentShares = { commun = 0, rare = 0, epique = 0, legendaire = 0 },
			}))
			expect(#LootAudit.findAnomalies({ row })).to.equal(0)
		end)

		it("trie les anomalies par gravité puis par source", function()
			local rows = {
				LootAudit.summarize(
					sample({ id = "b", label = "B", value = 1000, referenceValue = 9000 })
				),
				LootAudit.summarize(sample({
					id = "a",
					label = "A",
					equipmentItems = 800,
					equipmentShares = REAL_SHARES,
				})),
			}
			local anomalies = LootAudit.findAnomalies(rows)
			expect(anomalies[1].severity).to.equal("grave")
			local last = anomalies[#anomalies]
			expect(last.severity).to.equal("moyenne")
		end)
	end)
end
