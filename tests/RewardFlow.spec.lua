--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local RewardFlow = Loader.load("logic", "RewardFlow")
local DailyReward = Loader.load("logic", "DailyReward")
local Achievements = Loader.load("logic", "Achievements")

-- Jours et heures : D est un jour arbitraire (pas une date réelle), les tests ne dépendent que des écarts.
local DAY = 86400
local D = 20000
local function noon(day: number): number
	return day * DAY + DAY / 2
end

local function fresh(): { lastClaimDay: number, streak: number }
	return { lastClaimDay = -1, streak = 0 }
end

-- Données de succès réduites : deux succès, un titre et un cosmétique sur le dernier palier du second.
local function miniAchievements()
	return {
		categories = { "combat" },
		tierOrder = { "bronze", "argent", "or" },
		achievements = {
			{
				id = "chasseur",
				category = "combat",
				name = "Chasseur",
				description = "Vaincre des monstres.",
				metric = "monsters_killed",
				hidden = false,
				tiers = {
					{ target = 5, tier = "bronze", ecus = 100 },
					{ target = 20, tier = "argent", ecus = 400 },
				},
			},
			{
				id = "titre",
				category = "combat",
				name = "Titre",
				description = "Vaincre des boss.",
				metric = "bosses_killed",
				hidden = false,
				title = "titre_test",
				cosmetic = "cape_test",
				tiers = {
					{ target = 1, tier = "bronze", ecus = 50 },
					{ target = 3, tier = "or", ecus = 900 },
				},
			},
		},
	}
end

-- Réputation réduite : deux villes, rangs à 100 et 300 points, plafond journalier de 30 points.
local function miniReputation()
	return {
		ranks = {
			{ id = "inconnu", name = "Inconnu", threshold = 0, discount = 0 },
			{ id = "connu", name = "Connu", threshold = 100, discount = 0.02 },
			{ id = "apprecie", name = "Apprécié", threshold = 300, discount = 0.05 },
		},
		maxPoints = 500,
		gains = { quest = 25, monster = 1 },
		losses = { thief_caught = 30 },
		dailyGainCap = 30,
		dailyLossCap = 10,
		cities = { "aureval", "cruxmont" },
		exclusiveOffers = {},
	}
end

return function()
	describe("claimDaily", function()
		it("accorde la première récompense et met la série à 1", function()
			local outcome = RewardFlow.claimDaily(fresh(), noon(D))
			expect(outcome.ok).to.equal(true)
			expect(outcome.reason).to.equal(nil)
			expect(outcome.reward.ecus).to.equal(100)
			expect(outcome.state.lastClaimDay).to.equal(D)
			expect(outcome.streak).to.equal(1)
		end)

		it("refuse une seconde réclamation le même jour sans rien modifier", function()
			local first = RewardFlow.claimDaily(fresh(), noon(D))
			local second = RewardFlow.claimDaily(first.state, noon(D) + 3600 * 10)
			expect(second.ok).to.equal(false)
			expect(second.reason).to.equal("alreadyClaimed")
			expect(second.reward).to.equal(nil)
			expect(second.state.lastClaimDay).to.equal(D)
			expect(second.state.streak).to.equal(1)
		end)

		it("prolonge la série le lendemain et donne la récompense suivante", function()
			local first = RewardFlow.claimDaily(fresh(), noon(D))
			local second = RewardFlow.claimDaily(first.state, noon(D + 1))
			expect(second.ok).to.equal(true)
			expect(second.streak).to.equal(2)
			expect(second.reward.ecus).to.equal(150)
		end)

		it(
			"recule la série d'un cran après un jour manqué, sans la remettre à zéro",
			function()
				local outcome = RewardFlow.claimDaily({ lastClaimDay = D, streak = 3 }, noon(D + 2))
				expect(outcome.ok).to.equal(true)
				expect(outcome.streak).to.equal(2)
				expect(outcome.reward.ecus).to.equal(150)
			end
		)

		it("garde une série d'au moins 1 après une longue absence", function()
			local outcome = RewardFlow.claimDaily({ lastClaimDay = D, streak = 1 }, noon(D + 10))
			expect(outcome.ok).to.equal(true)
			expect(outcome.streak).to.equal(1)
			expect(outcome.reward.ecus).to.equal(100)
		end)

		it("ne casse pas une longue série pour un jour manqué", function()
			local outcome = RewardFlow.claimDaily({ lastClaimDay = D, streak = 5 }, noon(D + 2))
			expect(outcome.streak).to.equal(4)
			expect(outcome.reward.ecus).to.equal(250)
		end)

		it("accepte une réclamation juste avant puis juste après minuit UTC", function()
			local before = RewardFlow.claimDaily(fresh(), D * DAY + DAY - 1)
			expect(before.ok).to.equal(true)
			local after = RewardFlow.claimDaily(before.state, (D + 1) * DAY)
			expect(after.ok).to.equal(true)
			expect(after.streak).to.equal(2)
		end)

		it("refuse une horloge qui recule, sans rien modifier", function()
			local state = { lastClaimDay = D, streak = 4 }
			local outcome = RewardFlow.claimDaily(state, noon(D - 1))
			expect(outcome.ok).to.equal(false)
			expect(outcome.reason).to.equal("clockBackwards")
			expect(outcome.state.lastClaimDay).to.equal(D)
			expect(outcome.state.streak).to.equal(4)
		end)

		it("refuse un instant invalide (NaN, négatif, infini)", function()
			for _, bad in { 0 / 0, -1, math.huge } do
				local outcome = RewardFlow.claimDaily(fresh(), bad)
				expect(outcome.ok).to.equal(false)
				expect(outcome.reason).to.equal("invalidTime")
				expect(outcome.reward).to.equal(nil)
			end
		end)

		it("reboucle le cycle de récompenses après 7 jours", function()
			local state = fresh()
			local ecus = {}
			for i = 1, 8 do
				local outcome = RewardFlow.claimDaily(state, noon(D + i - 1))
				expect(outcome.ok).to.equal(true)
				ecus[i] = outcome.reward.ecus
				state = outcome.state
			end
			expect(ecus[7]).to.equal(600)
			expect(ecus[8]).to.equal(100)
		end)

		it("ne modifie jamais l'état reçu", function()
			local state = { lastClaimDay = D, streak = 2 }
			RewardFlow.claimDaily(state, noon(D + 1))
			expect(state.lastClaimDay).to.equal(D)
			expect(state.streak).to.equal(2)
		end)

		it("renvoie une copie de la récompense, qui ne touche pas la table par défaut", function()
			local outcome = RewardFlow.claimDaily(fresh(), noon(D + 1))
			outcome.reward.materials.bois_bois_de_chene_des_rives = 99
			local original = DailyReward.DEFAULT_REWARDS[2].materials.bois_bois_de_chene_des_rives
			expect(original).to.equal(3)
		end)

		it(
			"utilise la table de récompenses injectée, et la table par défaut si elle est vide",
			function()
				local custom = { { ecus = 5, materials = {} } }
				expect(RewardFlow.claimDaily(fresh(), noon(D), custom).reward.ecus).to.equal(5)
				expect(RewardFlow.claimDaily(fresh(), noon(D), {}).reward.ecus).to.equal(100)
			end
		)

		it("est déterministe : mêmes entrées, mêmes sorties", function()
			local a = RewardFlow.claimDaily({ lastClaimDay = D, streak = 3 }, noon(D + 1))
			local b = RewardFlow.claimDaily({ lastClaimDay = D, streak = 3 }, noon(D + 1))
			expect(a.streak).to.equal(b.streak)
			expect(a.reward.ecus).to.equal(b.reward.ecus)
			expect(a.secondsUntilNext).to.equal(b.secondsUntilNext)
		end)
	end)

	describe("snapshot", function()
		it("annonce une récompense disponible avec son aperçu", function()
			local snap = RewardFlow.snapshot(fresh(), noon(D))
			expect(snap.claimable).to.equal(true)
			expect(snap.secondsUntilNext).to.equal(0)
			expect(snap.reward.ecus).to.equal(100)
		end)

		it("annonce le délai jusqu'à minuit UTC après une réclamation du jour", function()
			local claimed = RewardFlow.claimDaily(fresh(), noon(D))
			local snap = RewardFlow.snapshot(claimed.state, noon(D))
			expect(snap.claimable).to.equal(false)
			expect(snap.secondsUntilNext).to.equal(DAY / 2)
			expect(snap.reward).to.equal(nil)
		end)

		it("donne l'aperçu exact de la réclamation suivante", function()
			local state = { lastClaimDay = D, streak = 2 }
			local snap = RewardFlow.snapshot(state, noon(D + 1))
			local claim = RewardFlow.claimDaily(state, noon(D + 1))
			expect(snap.reward.ecus).to.equal(claim.reward.ecus)
			expect(snap.streak).to.equal(2)
			expect(snap.lastClaimDay).to.equal(D)
		end)
	end)

	describe("achievementGrant", function()
		it("additionne les écus d'un palier franchi", function()
			local a = Achievements.new(miniAchievements())
			local unlocks = a:record("monsters_killed", 5)
			local grant = RewardFlow.achievementGrant(unlocks)
			expect(grant.ecus).to.equal(100)
			expect(#grant.titles).to.equal(0)
		end)

		it("additionne plusieurs paliers franchis d'un coup", function()
			local a = Achievements.new(miniAchievements())
			local unlocks = a:record("monsters_killed", 25)
			expect(#unlocks).to.equal(2)
			expect(RewardFlow.achievementGrant(unlocks).ecus).to.equal(500)
		end)

		it("ne redonne pas un palier déjà obtenu", function()
			local a = Achievements.new(miniAchievements())
			a:record("monsters_killed", 5)
			local unlocks = a:record("monsters_killed", 1)
			expect(#unlocks).to.equal(0)
			expect(RewardFlow.achievementGrant(unlocks).ecus).to.equal(0)
		end)

		it("ne redonne rien après rechargement de la sauvegarde", function()
			local a = Achievements.new(miniAchievements())
			a:record("monsters_killed", 5)
			local b = Achievements.new(miniAchievements(), a:serialize())
			local unlocks = b:record("monsters_killed", 2)
			expect(#unlocks).to.equal(0)
		end)

		it("n'accorde titre et cosmétique qu'au dernier palier", function()
			local a = Achievements.new(miniAchievements())
			local bronze = RewardFlow.achievementGrant(a:record("bosses_killed", 1))
			expect(bronze.ecus).to.equal(50)
			expect(#bronze.titles).to.equal(0)
			expect(#bronze.cosmetics).to.equal(0)
			local last = RewardFlow.achievementGrant(a:record("bosses_killed", 2))
			expect(last.titles[1]).to.equal("titre_test")
			expect(last.cosmetics[1]).to.equal("cape_test")
			expect(last.ecus).to.equal(900)
		end)
	end)

	describe("succès : garde-fous", function()
		it("refuse une métrique inconnue sans rien accorder", function()
			local a = Achievements.new(miniAchievements())
			local unlocks, reason = a:record("metrique_inexistante", 10)
			expect(#unlocks).to.equal(0)
			expect(reason).to.equal("unknown_metric")
		end)

		it("refuse un montant négatif, décimal ou NaN", function()
			local a = Achievements.new(miniAchievements())
			for _, bad in { -1, 2.5, 0 / 0 } do
				local unlocks, reason = a:record("monsters_killed", bad)
				expect(#unlocks).to.equal(0)
				expect(reason).to.equal("amount_invalid")
			end
		end)

		it("ignore un montant nul sans signaler d'erreur", function()
			local a = Achievements.new(miniAchievements())
			local unlocks, reason = a:record("monsters_killed", 0)
			expect(#unlocks).to.equal(0)
			expect(reason).to.equal(nil)
		end)

		it("plafonne le montant d'un seul événement", function()
			local a = Achievements.new(miniAchievements(), nil, { maxPerEvent = 3 })
			expect(#a:record("monsters_killed", 100)).to.equal(0)
			expect(#a:record("monsters_killed", 100)).to.equal(1)
		end)
	end)

	describe("reputationGain", function()
		it("accorde le gain de la source dans la ville", function()
			local out = RewardFlow.reputationGain(miniReputation(), {}, "aureval", "quest", noon(D))
			expect(out.applied).to.equal(25)
			expect(out.reason).to.equal(nil)
			expect(out.state.aureval.points).to.equal(25)
		end)

		it("plafonne les gains d'une même ville sur un même jour", function()
			local data = miniReputation()
			local first = RewardFlow.reputationGain(data, {}, "aureval", "quest", noon(D))
			local second = RewardFlow.reputationGain(data, first.state, "aureval", "quest", noon(D))
			expect(second.applied).to.equal(5)
			local third = RewardFlow.reputationGain(data, second.state, "aureval", "quest", noon(D))
			expect(third.applied).to.equal(0)
			expect(third.reason).to.equal("daily_cap")
		end)

		it("remet le plafond à zéro le lendemain", function()
			local data = miniReputation()
			local first = RewardFlow.reputationGain(data, {}, "aureval", "quest", noon(D))
			local second = RewardFlow.reputationGain(data, first.state, "aureval", "quest", noon(D))
			local nextDay =
				RewardFlow.reputationGain(data, second.state, "aureval", "quest", noon(D + 1))
			expect(nextDay.applied).to.equal(25)
		end)

		it("ne dépasse jamais le maximum de points", function()
			local state = { aureval = { points = 490, day = D, gained = 0, lost = 0 } }
			local out =
				RewardFlow.reputationGain(miniReputation(), state, "aureval", "quest", noon(D))
			expect(out.state.aureval.points).to.equal(500)
			expect(out.applied).to.equal(10)
		end)

		it("refuse une ville, une source ou un instant inconnus", function()
			local data = miniReputation()
			expect(RewardFlow.reputationGain(data, {}, "ville_fantome", "quest", noon(D)).reason).to.equal(
				"city_unknown"
			)
			expect(RewardFlow.reputationGain(data, {}, "aureval", "inconnue", noon(D)).reason).to.equal(
				"source_unknown"
			)
			expect(RewardFlow.reputationGain(data, {}, "aureval", "quest", 0 / 0).reason).to.equal(
				"time_invalid"
			)
		end)

		it("signale le passage à un rang supérieur", function()
			local state = { aureval = { points = 90, day = D, gained = 0, lost = 0 } }
			local out =
				RewardFlow.reputationGain(miniReputation(), state, "aureval", "quest", noon(D))
			expect(out.rankBefore).to.equal("inconnu")
			expect(out.rankAfter).to.equal("connu")
			expect(out.rankUp).to.equal(true)
		end)

		it("ne signale pas de changement de rang sans passage de seuil", function()
			local out =
				RewardFlow.reputationGain(miniReputation(), {}, "aureval", "monster", noon(D))
			expect(out.rankUp).to.equal(false)
		end)

		it("ne modifie jamais l'état reçu", function()
			local state = {}
			RewardFlow.reputationGain(miniReputation(), state, "aureval", "quest", noon(D))
			expect(next(state)).to.equal(nil)
		end)
	end)
	-- Correctif W15 (M1) : les consommables d'une quête entrent réellement dans le stock du joueur.
	describe("consommables accordés par une quête", function()
		local known = { potion_soin = true, pain_cuit = true }

		it("ajoute la quantité au stock existant", function()
			local stock, refused = RewardFlow.creditConsumables(
				{ potion_soin = 1 },
				{ potion_soin = 2 },
				known
			)
			expect(stock.potion_soin).to.equal(3)
			expect(#refused).to.equal(0)
		end)

		it("crée une entrée absente du stock", function()
			local stock = RewardFlow.creditConsumables({}, { pain_cuit = 1 }, known)
			expect(stock.pain_cuit).to.equal(1)
		end)

		it("ne modifie pas le stock reçu", function()
			local before = { potion_soin = 1 }
			RewardFlow.creditConsumables(before, { potion_soin = 2 }, known)
			expect(before.potion_soin).to.equal(1)
		end)

		it("refuse un identifiant inconnu et le signale", function()
			local stock, refused = RewardFlow.creditConsumables({}, { inconnu = 1 }, known)
			expect(stock.inconnu).to.equal(nil)
			expect(refused[1]).to.equal("inconnu")
		end)

		it("refuse une quantité nulle, négative ou non entière", function()
			for _, count in { 0, -1, 1.5, 0 / 0 } do
				local stock, refused = RewardFlow.creditConsumables(
					{},
					{ potion_soin = count },
					known
				)
				expect(stock.potion_soin).to.equal(nil)
				expect(#refused).to.equal(1)
			end
		end)

		it("plafonne le stock au maximum du profil", function()
			local stock = RewardFlow.creditConsumables(
				{ potion_soin = RewardFlow.MAX_STOCK },
				{ potion_soin = 5 },
				known
			)
			expect(stock.potion_soin).to.equal(RewardFlow.MAX_STOCK)
		end)

		it("accepte une liste de gains vide et un stock absent", function()
			local stock, refused = RewardFlow.creditConsumables(nil, {}, known)
			expect(next(stock)).to.equal(nil)
			expect(#refused).to.equal(0)
		end)
	end)
end
