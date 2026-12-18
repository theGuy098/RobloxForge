--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local LootTuning = Loader.load("data", "LootTuning")
local LootTuningApply = Loader.load("logic", "LootTuningApply")
local LootPity = Loader.load("logic", "LootPity")
local LootAudit = Loader.load("logic", "LootAudit")
local EquipmentData = Loader.load("data", "EquipmentData")

-- Échantillon de monstre normal fabriqué : seule la quantité de matériaux par tirage compte pour l'anomalie.
local function monsterRow(level: number, unitsPerDrop: number)
	local trials = 20000
	return LootAudit.summarize({
		id = "monstre_" .. level,
		label = "Monstre normal, niveau " .. level,
		kind = "monstre",
		level = level,
		trials = trials,
		withAny = 0,
		withEquipment = 0,
		equipmentItems = 0,
		materialUnits = unitsPerDrop * trials,
		ecus = 0,
		value = 0,
		equipmentShares = LootAudit.shares({ commun = 1 }),
		materialShares = LootAudit.shares({ commun = 1 }),
	})
end

-- Anomalies de matériaux (« quasi aucun matériau ») d'une ligne donnée.
local function thinMaterialAnomalies(row)
	local found = {}
	for _, anomaly in LootAudit.findAnomalies({ row }) do
		if anomaly.source == row.label and string.find(anomaly.message, "matériau", 1, true) then
			table.insert(found, anomaly)
		end
	end
	return found
end

return function()
	describe("données générées", function()
		it("couvre les tranches 1 à 8, sans trou", function()
			for tier = 1, 8 do
				expect(LootTuning.tierMultipliers[tier]).to.be.ok()
			end
		end)

		it("borne chaque multiplicateur dans [1 ; 15]", function()
			for _, multiplier in LootTuning.tierMultipliers do
				expect(multiplier >= 1).to.be.ok()
				expect(multiplier <= 15).to.be.ok()
			end
		end)

		it(
			"ne réduit aucune tranche : les multiplicateurs ne décroissent pas avec la tranche",
			function()
				for tier = 2, 8 do
					expect(LootTuning.tierMultipliers[tier] >= LootTuning.tierMultipliers[tier - 1]).to.be.ok()
				end
			end
		)

		it("laisse les tranches de référence (1 à 5) sans correction", function()
			for tier = 1, 5 do
				expect(LootTuning.tierMultipliers[tier]).to.equal(1)
			end
		end)

		it(
			"porte les tranches 6 à 8 à environ 15 : le seul canal restant est l'essence",
			function()
				-- Les tranches 6 à 8 n'ont aucun matériau de silhouette (catalogue limité au niveau 8) : seule l'essence
				-- (5 % par tirage, quantité 1) reste. Le multiplicateur doit donc être proche du plafond de 15.
				for tier = 6, 8 do
					expect(LootTuning.tierMultipliers[tier] >= 14).to.be.ok()
					expect(LootTuning.tierMultipliers[tier] <= 15).to.be.ok()
				end
			end
		)

		it(
			"atteint au moins 0,70 matériau par tirage sur les tranches 150+ (critère 1)",
			function()
				-- Taux d'essence par tirage (5 %, LootService) ; la quantité arrondie est celle de LootTuningApply.scaleCount.
				local ESSENCE_RATE = 0.05
				local TARGET = 0.70
				for tier = 6, 8 do
					local count = math.floor(1 * LootTuning.tierMultipliers[tier] + 0.5)
					local perDrop = ESSENCE_RATE * count
					expect(perDrop >= TARGET).to.be.ok()
				end
			end
		)
		it("déclare la tranche de référence 5 et des chiffres de calibration entiers", function()
			expect(LootTuning.calibration.referenceTier).to.equal(5)
			expect(LootTuning.calibration.legendaryKillTarget).to.equal(1500)
			expect(LootTuning.calibration.expectedLegendaryKills % 1).to.equal(0)
			expect(LootTuning.calibration.worstLegendaryKills % 1).to.equal(0)
		end)

		it("donne 0,702 objet d'équipement par kill de boss (0,45 + 0,18 + 0,072)", function()
			expect(math.abs(LootTuning.calibration.bossItemsPerKill - 0.702) < 0.0005).to.be.ok()
		end)
	end)

	describe("pitié générée", function()
		it("passe la validation de LootPity", function()
			expect(pcall(LootPity.validate, LootTuning.pity)).to.equal(true)
		end)

		it("garde les valeurs par défaut de LootPity pour le rare et l'épique", function()
			expect(LootTuning.pity.rare.soft).to.equal(LootPity.DEFAULT_CONFIG.rare.soft)
			expect(LootTuning.pity.rare.hard).to.equal(LootPity.DEFAULT_CONFIG.rare.hard)
			expect(LootTuning.pity.epique.soft).to.equal(LootPity.DEFAULT_CONFIG.epique.soft)
			expect(LootTuning.pity.epique.hard).to.equal(LootPity.DEFAULT_CONFIG.epique.hard)
		end)

		it("garantit le légendaire au pire cas en moins de 1 500 kills de boss", function()
			local worstKills = LootTuning.pity.legendaire.hard
				/ LootTuning.calibration.bossItemsPerKill
			expect(worstKills <= LootTuning.calibration.legendaryKillTarget).to.be.ok()
		end)

		it("a une espérance de kills sous la cible, et au plus égale au pire cas", function()
			local expected = LootTuning.calibration.expectedLegendaryKills
			expect(expected > 0).to.be.ok()
			expect(expected <= LootTuning.calibration.legendaryKillTarget).to.be.ok()
			expect(expected <= LootTuning.calibration.worstLegendaryKills).to.be.ok()
		end)

		it("ne change rien avant le seuil soft du légendaire", function()
			local base = LootPity.adjust(EquipmentData.baseWeights, {}, LootTuning.pity)
			local early = LootPity.adjust(
				EquipmentData.baseWeights,
				{ legendaire = LootTuning.pity.legendaire.soft - 1 },
				LootTuning.pity
			)
			expect(early.legendaire).to.equal(base.legendaire)
		end)

		it("fait monter le légendaire dans la rampe entre soft et hard", function()
			local soft = LootTuning.pity.legendaire.soft
			local hard = LootTuning.pity.legendaire.hard
			local early = LootPity.adjust(
				EquipmentData.baseWeights,
				{ legendaire = soft + 10 },
				LootTuning.pity
			)
			local late = LootPity.adjust(
				EquipmentData.baseWeights,
				{ legendaire = hard - 10 },
				LootTuning.pity
			)
			expect(late.legendaire > early.legendaire).to.be.ok()
		end)

		it("garantit le légendaire au seuil hard : tout le poids va aux légendaires", function()
			local hard = LootTuning.pity.legendaire.hard
			local forced =
				LootPity.adjust(EquipmentData.baseWeights, { legendaire = hard }, LootTuning.pity)
			expect(forced.legendaire).to.equal(1)
			expect(forced.commun).to.equal(0)
		end)

		it("remet le compteur du légendaire à zéro après un légendaire", function()
			local counters = LootPity.update({ legendaire = 500 }, "legendaire", LootTuning.pity)
			expect(counters.legendaire).to.equal(0)
		end)
	end)

	describe("avant / après d'après LootAudit (niveaux 150 et plus)", function()
		it("signale un monstre de niveau 150 qui ne lâche presque aucun matériau", function()
			local before = monsterRow(150, 0.050)
			expect(#thinMaterialAnomalies(before)).to.equal(1)
		end)

		it("ne signale plus ce monstre une fois sa quantité corrigée", function()
			local multiplier = LootTuningApply.multiplierFor(150, LootTuning)
			local after = monsterRow(150, 0.050 * multiplier)
			expect(#thinMaterialAnomalies(after)).to.equal(0)
			expect(after.materialsPerTrial >= LootAudit.MIN_MONSTER_UNITS).to.be.ok()
		end)

		it("ne touche pas au monstre de niveau 125, déjà dans la référence", function()
			local multiplier = LootTuningApply.multiplierFor(125, LootTuning)
			expect(multiplier).to.equal(1)
			expect(#thinMaterialAnomalies(monsterRow(125, 0.737))).to.equal(0)
		end)
	end)
end
