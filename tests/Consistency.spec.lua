--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
-- Compare les modules Luau aux chiffres de simulation (params.json) et aux valeurs de référence
-- exportées par simulations/export_reference.py. Exécuté seulement sous Lune.
local Progression = Loader.load("logic", "Progression")
local Stats = Loader.load("logic", "Stats")
local ProgressionData = Loader.load("data", "ProgressionData")
local ClassData = Loader.load("data", "ClassData")
local Repair = Loader.load("logic", "Repair")
local EquipmentData = Loader.load("data", "EquipmentData")
local CraftingData = Loader.load("data", "CraftingData")
local AtelierData = Loader.load("data", "AtelierData")
local DeathPenalty = Loader.load("logic", "DeathPenalty")

return function()
	if game ~= nil then
		return
	end
	local fs = (require :: any)("@lune/fs")
	local serde = (require :: any)("@lune/serde")
	local params = serde.decode("json", fs.readFile("simulations/params.json"))
	local ref = serde.decode("json", fs.readFile("simulations/reference/progression_ref.json"))

	local progression = Progression.new(ProgressionData.xp)
	local stats =
		Stats.new(ProgressionData.stats, ProgressionData.advancements, ProgressionData.economy)

	local function near(a, b)
		return math.abs(a - b) <= 1e-9 * math.max(1, math.abs(b))
	end

	describe("données identiques à params.json", function()
		it("artisanat", function()
			local a, d = params.artisanat, CraftingData
			expect(d.maxLevel).to.equal(a.niveau_max)
			expect(d.xpBase).to.equal(a.xp_base)
			expect(d.xpExponent).to.equal(a.xp_exposant)
			expect(d.recipeXpBase).to.equal(a.xp_recette_base)
			expect(d.recipeXpPerLevel).to.equal(a.xp_recette_par_niveau)
			expect(d.trivialFree).to.equal(a.trivial_gratuit)
			expect(d.trivialDropPerLevel).to.equal(a.trivial_baisse_par_niveau)
			expect(d.hourlyCapBase).to.equal(a.plafond_xp_heure_base)
			expect(d.hourlyCapPerLevel).to.equal(a.plafond_xp_heure_par_niveau)
			expect(d.windowSeconds).to.equal(a.fenetre_secondes)
			expect(d.npcSellRatio).to.equal(a.ratio_vente_pnj)
			expect(d.monsterSellRatio).to.equal(a.ratio_vente_pnj_butin_monstre)
			for _, source in a.sources_butin_monstre do
				expect(d.monsterSources[source]).to.equal(true)
			end
			expect(d.materialBaseValue).to.equal(a.valeur_materiau_base)
		end)

		it("équipement et forge", function()
			local e, d = params.equipement, EquipmentData
			for rarity, weight in e.poids_base do
				expect(d.baseWeights[rarity]).to.equal(weight)
			end
			for rarity, gain in e.forge_gain_max do
				expect(d.forgeGainMax[rarity]).to.equal(gain)
			end
			for rarity, multiplier in e.multiplicateur_stats do
				expect(d.statMultiplier[rarity]).to.equal(multiplier)
			end
			for rarity, multiplier in e.multiplicateur_prix do
				expect(d.priceMultiplier[rarity]).to.equal(multiplier)
			end
			for name, bonus in e.bonus_classe_forge do
				expect(d.classForgeBonus[name]).to.equal(bonus)
			end
			expect(d.forgeHalfSaturation).to.equal(e.forge_demi_saturation)
			expect(d.failureStatPenalty).to.equal(e.echec_malus_stats)
			expect(d.failureMaterialLoss).to.equal(e.echec_perte_materiaux)
			expect(d.basePower).to.equal(e.puissance_base)
			expect(d.powerGrowthPerLevel).to.equal(e.puissance_croissance_par_niveau)
			expect(d.materialLevelWeight).to.equal(e.poids_niveau_materiaux)
			local f, df = params.forge, d.forge
			for rarity, coefficient in f.xp_coefficient_rarete do
				expect(df.xpRarityCoefficient[rarity]).to.equal(coefficient)
			end
			expect(df.xpBase).to.equal(f.xp_base)
			expect(df.xpExponent).to.equal(f.xp_exposant)
			expect(df.failureBase).to.equal(f.echec_base)
			expect(df.failureSlope).to.equal(f.echec_pente)
			expect(df.failureMin).to.equal(f.echec_min)
			expect(df.failureMax).to.equal(f.echec_max)
			expect(df.statReductionMax).to.equal(f.reduction_max)
			expect(df.concentrationWeight).to.equal(f.poids_concentration)
			expect(df.intelligenceWeight).to.equal(f.poids_intelligence)
			expect(df.specializationGainMax).to.equal(f.specialisation_gain_max)
		end)

		it("xp", function()
			local x, d = params.xp, ProgressionData.xp
			expect(d.minutesLevel1).to.equal(x.minutes_niveau_1)
			expect(d.minutesLevelReference).to.equal(x.minutes_niveau_300)
			expect(d.referenceLevel).to.equal(x.niveau_reference)
			expect(d.plateauAfterLevel).to.equal(x.plateau_apres_niveau)
			expect(d.scale).to.equal(x.echelle_s)
			expect(d.xpPerMinuteBase).to.equal(x.xp_par_minute_base)
			expect(d.xpPerMinutePerLevel).to.equal(x.xp_par_minute_par_niveau)
			expect(d.monstersPerMinute).to.equal(x.monstres_par_minute)
			expect(d.acceleration.untilLevel).to.equal(x.acceleration.jusqu_au_niveau)
			expect(d.acceleration.factor).to.equal(x.acceleration.facteur)
			expect(d.acceleration.returnLevel).to.equal(x.acceleration.retour_au_niveau)
			expect(d.gap.freeBelow).to.equal(x.ecart_niveau.gratuit_en_dessous)
			expect(d.gap.penaltyPerLevel).to.equal(x.ecart_niveau.malus_par_niveau)
			expect(d.gap.floor).to.equal(x.ecart_niveau.plancher)
			expect(d.gap.bonusPerLevel).to.equal(x.ecart_niveau.bonus_par_niveau)
			expect(d.gap.bonusCap).to.equal(x.ecart_niveau.bonus_max)
		end)

		it("stats, avancements, économie", function()
			local s, d = params.stats, ProgressionData.stats
			expect(d.maxShare).to.equal(s.plafond_part_par_stat)
			expect(d.pointsPerLevel).to.equal(s.points_par_niveau)
			expect(d.startingPointsPerStat).to.equal(s.points_depart_par_stat)
			expect(d.autoPointsPerLevel).to.equal(s.points_auto_par_niveau)
			expect(d.skillPointsPerLevel).to.equal(s.points_competence_par_niveau)
			expect(d.statPointsPerSkillPoint).to.equal(s.points_stat_par_competence)
			expect(d.baseValue).to.equal(s.base_stat)
			expect(d.baseGrowthPerLevel).to.equal(s.croissance_base_par_niveau)
			expect(d.relativeGainPerPoint).to.equal(s.gain_relatif_par_point)
			expect(table.concat(d.names, ",")).to.equal(table.concat(s.noms, ","))
			expect(d.affinity.specialty).to.equal(s.affinite_classe.specialite)
			expect(d.affinity.hybrid).to.equal(s.affinite_classe.hybride)
			expect(d.affinity.craftInCombat).to.equal(s.affinite_classe.metier_en_combat)
			expect(d.affinity.outOfDomain).to.equal(s.affinite_classe.hors_domaine)
			local a, da = params.avancements, ProgressionData.advancements
			expect(da.firstLevel).to.equal(a.premier_niveau)
			expect(da.stepLevels).to.equal(a.pas_niveaux)
			expect(da.startBonus).to.equal(a.bonus_depart)
			expect(da.stepBonus).to.equal(a.bonus_pas)
			expect(da.maxBonus).to.equal(a.bonus_max)
			expect(table.concat(da.rotation, ",")).to.equal(table.concat(a.rotation_stats, ","))
			local e, de = params.economie, ProgressionData.economy
			expect(de.baseHourlyIncome).to.equal(e.revenu_horaire_base)
			expect(de.incomePivotLevel).to.equal(e.revenu_horaire_niveau_pivot)
			expect(de.respecAllHours).to.equal(e.reattribution_complete_en_heures_de_farm)
			expect(de.respecOneHours).to.equal(e.reattribution_une_stat_en_heures_de_farm)
			expect(de.monsterGoldFactor).to.equal(e.facteur_or_monstre)
		end)
	end)

	describe("prix et mort identiques à params.json", function()
		it("le revenu horaire du plan 16.2 : formule, cibles et table de l'atelier", function()
			for key, target in params.prix_reference.revenu_horaire_cible do
				local level = tonumber(key)
				expect(stats.hourlyIncome(level)).to.equal(target)
				-- La table de l'atelier (réparations, amélioration) doit donner la même heure de revenu.
				expect(Repair.hourlyIncome(level)).to.equal(target)
			end
		end)

		it(
			"la mort : fraction d'expérience, usure, réparation en dix minutes de revenu",
			function()
				local m = params.mort
				local config = DeathPenalty.DEFAULT_CONFIG
				expect(config.xpFraction).to.equal(m.xp_fraction)
				expect(config.durabilityLoss).to.equal(m.usure_pourcent)
				expect(config.protectedBelowLevel).to.equal(m.niveau_protege_en_dessous)
				expect(config.levelLossFromLevel).to.equal(m.niveau_perdu_a_partir_de)
				expect(AtelierData.repair.pointsPerHour).to.equal(m.points_reparables_par_heure)
				local minutes = m.objets_portes
					* m.usure_pourcent
					/ m.points_reparables_par_heure
					* 60
				expect(near(minutes, m.reparation_cible_minutes)).to.equal(true)
			end
		)
	end)

	describe("classes identiques à params.json", function()
		it("effectifs, poids de tirage et barème de rareté", function()
			local c = params.classes
			local rarityKeys =
				{ commune = "commune", rare = "rare", epique = "epique", legendaire = "legendaire" }
			for rarity, key in rarityKeys do
				local rule = ClassData.rarities[rarity]
				local scale = c.bareme[key]
				expect(rule.count).to.equal(c.nombre[key])
				expect(rule.drawWeight).to.equal(c.poids_tirage[key])
				expect(rule.actives).to.equal(scale.actives)
				expect(rule.passives).to.equal(scale.passives)
				expect(rule.statBonus).to.equal(scale.bonus_stats)
				expect(rule.statCount).to.equal(scale.nombre_stats)
				expect(rule.unlocks).to.equal(scale.debloque)
			end
		end)

		it(
			"répartition des non communs, délai, prix, chance de livre, plafond, composition",
			function()
				local c = params.classes
				expect(ClassData.nonCommonSplit.rare).to.equal(c.repartition_non_commun.rare)
				expect(ClassData.nonCommonSplit.epique).to.equal(c.repartition_non_commun.epique)
				expect(ClassData.nonCommonSplit.legendaire).to.equal(
					c.repartition_non_commun.legendaire
				)
				expect(ClassData.changeCooldownSeconds).to.equal(c.cooldown_changement_secondes)
				expect(ClassData.commonBookPrice).to.equal(params.economie.prix_livre_commun)
				expect(ClassData.questBookChance).to.equal(c.probabilite_livre_par_quete)
				expect(ClassData.maxBooksPerPlayer).to.equal(c.nombre_maximum_livres_par_joueur)
				expect(ClassData.commonComposition.combat).to.equal(c.composition_communes.combat)
				expect(ClassData.commonComposition.hybride).to.equal(c.composition_communes.hybride)
				expect(ClassData.commonComposition.metier).to.equal(c.composition_communes.metier)
			end
		)
	end)

	describe("résultats identiques à la simulation Python", function()
		it("XP requise pour les 1100 premiers niveaux (valeur exacte)", function()
			for level, expected in ref.xpRequise do
				expect(progression.xpRequired(level)).to.equal(expected)
			end
			expect(#ref.xpRequise).to.equal(1100)
		end)

		it("XP par monstre, base de stat, plafond de points", function()
			for key, expected in ref.xpParMonstre do
				expect(near(progression.xpPerMonster(tonumber(key)), expected)).to.equal(true)
			end
			for key, expected in ref.baseStat do
				expect(near(stats.baseValue(tonumber(key)), expected)).to.equal(true)
			end
			for key, expected in ref.pointsMax do
				expect(stats.maxPointsPerStat(tonumber(key))).to.equal(expected)
			end
		end)

		it("valeur de stat", function()
			for _, row in ref.valeurStat do
				expect(near(stats.statValue(row.niveau, row.points), row.valeur)).to.equal(true)
			end
		end)

		it("avancements", function()
			for _, row in ref.avancements do
				expect(near(stats.advancementBonus(row.n), row.bonus)).to.equal(true)
				expect(stats.advancementStat(row.n)).to.equal(row.stat)
			end
		end)

		it("écart de niveau", function()
			for _, row in ref.ecart do
				expect(near(progression.gapMultiplier(row.joueur, row.monstre), row.mult)).to.equal(
					true
				)
			end
		end)

		it("coût de réattribution", function()
			for _, row in ref.reattribution do
				expect(stats.respecCost(row.niveau, false)).to.equal(math.floor(row.toutes + 0.5))
				expect(stats.respecCost(row.niveau, true)).to.equal(math.floor(row.une + 0.5))
			end
		end)

		it("effets selon l'affinité", function()
			for _, row in ref.effets do
				expect(near(stats.combatEffect(row.points, row.affinite), row.combat)).to.equal(
					true
				)
				expect(near(stats.activityEffect(row.points, row.affinite, 0.25), row.activite)).to.equal(
					true
				)
			end
		end)
	end)
end
