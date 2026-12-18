--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Reputation = Loader.load("logic", "Reputation")
local ReputationData = Loader.load("data", "ReputationData")
local ConsumableData = Loader.load("data", "ConsumableData")

local DAY = 86400
local NOON_DAY_0 = 43200
local CITY = "brechemoulin"

-- Données de test indépendantes du contenu réel : petits plafonds pour rendre les cas lisibles.
local function miniData()
	return {
		cities = { "ville_a", "ville_b" },
		ranks = {
			{ id = "inconnu", name = "Inconnu", threshold = 0, discount = 0 },
			{ id = "connu", name = "Connu", threshold = 100, discount = 0.02 },
			{ id = "allie", name = "Allié", threshold = 500, discount = 0.12 },
		},
		maxPoints = 1000,
		gains = { quest = 60, monster = 1 },
		losses = { quest_abandoned = 40 },
		dailyGainCap = 100,
		dailyLossCap = 50,
		exclusiveOffers = { connu = { "offre_connu" }, allie = { "offre_allie" } },
	}
end

return function()
	describe("données réelles", function()
		it("ont des seuils de rang strictement croissants et commençant à zéro", function()
			expect(ReputationData.ranks[1].threshold).to.equal(0)
			for i = 2, #ReputationData.ranks do
				expect(ReputationData.ranks[i].threshold > ReputationData.ranks[i - 1].threshold).to.equal(
					true
				)
			end
		end)

		it("plafonnent la remise à 12 %", function()
			for _, rank in ReputationData.ranks do
				expect(rank.discount >= 0).to.equal(true)
				expect(rank.discount <= 0.12).to.equal(true)
			end
			expect(ReputationData.ranks[#ReputationData.ranks].discount).to.equal(0.12)
		end)

		it("ont des villes uniques", function()
			local seen = {}
			for _, id in ReputationData.cities do
				expect(seen[id]).to.never.equal(true)
				seen[id] = true
			end
			expect(#ReputationData.cities > 0).to.equal(true)
		end)

		it("proposent des offres qui existent dans ConsumableData", function()
			local known = {}
			for _, row in ConsumableData.consumables do
				known[row.id] = true
			end
			for _, offers in ReputationData.exclusiveOffers do
				for _, offer in offers do
					expect(known[offer]).to.equal(true)
				end
			end
		end)

		it("gardent les gains journaliers sous le plafond", function()
			for _, amount in ReputationData.gains do
				expect(amount <= ReputationData.dailyGainCap).to.equal(true)
			end
		end)
	end)

	describe("rank et discount", function()
		it("donne le rang le plus bas à zéro point", function()
			expect(Reputation.rank(miniData(), 0).id).to.equal("inconnu")
		end)

		it("passe au rang suivant exactement au seuil", function()
			expect(Reputation.rank(miniData(), 99).id).to.equal("inconnu")
			expect(Reputation.rank(miniData(), 100).id).to.equal("connu")
		end)

		it("donne le rang maximal au-delà du dernier seuil", function()
			expect(Reputation.rank(miniData(), 99999).id).to.equal("allie")
		end)

		it("revient au rang le plus bas pour une valeur invalide", function()
			expect(Reputation.rank(miniData(), -5).id).to.equal("inconnu")
			expect(Reputation.rank(miniData(), 0 / 0).id).to.equal("inconnu")
		end)

		it("donne une remise croissante avec la réputation", function()
			local data = ReputationData
			local previous = -1
			for points = 0, 1600, 50 do
				local d = Reputation.discount(data, points)
				expect(d >= previous).to.equal(true)
				previous = d
			end
		end)

		it("donne 0 de remise au rang le plus bas", function()
			expect(Reputation.discount(miniData(), 10)).to.equal(0)
		end)
	end)

	describe("exclusiveOffers", function()
		it("n'ouvre aucune offre au rang inconnu", function()
			expect(#Reputation.exclusiveOffers(miniData(), 0)).to.equal(0)
		end)

		it("cumule les offres des rangs déjà atteints", function()
			local offers = Reputation.exclusiveOffers(miniData(), 600)
			expect(#offers).to.equal(2)
			expect(offers[1]).to.equal("offre_connu")
			expect(offers[2]).to.equal("offre_allie")
		end)
	end)

	describe("gain", function()
		it("accorde le gain de la source", function()
			local state, applied, reason =
				Reputation.gain(miniData(), {}, "ville_a", "quest", NOON_DAY_0)
			expect(applied).to.equal(60)
			expect(reason).to.equal(nil)
			expect(Reputation.points(state, "ville_a")).to.equal(60)
		end)

		it("plafonne le gain journalier par ville", function()
			local data = miniData()
			local state = Reputation.gain(data, {}, "ville_a", "quest", NOON_DAY_0)
			local second, applied =
				Reputation.gain(data, state, "ville_a", "quest", NOON_DAY_0 + 60)
			expect(applied).to.equal(40)
			expect(Reputation.points(second, "ville_a")).to.equal(100)
		end)

		it("refuse un gain une fois le plafond du jour atteint", function()
			local data = miniData()
			local state = Reputation.gain(data, {}, "ville_a", "quest", NOON_DAY_0)
			state = Reputation.gain(data, state, "ville_a", "quest", NOON_DAY_0 + 60)
			local _, applied, reason =
				Reputation.gain(data, state, "ville_a", "quest", NOON_DAY_0 + 120)
			expect(applied).to.equal(0)
			expect(reason).to.equal("daily_cap")
		end)

		it("remet le plafond à zéro le jour suivant", function()
			local data = miniData()
			local state = Reputation.gain(data, {}, "ville_a", "quest", NOON_DAY_0)
			state = Reputation.gain(data, state, "ville_a", "quest", NOON_DAY_0 + 60)
			local _, applied = Reputation.gain(data, state, "ville_a", "quest", NOON_DAY_0 + DAY)
			expect(applied).to.equal(60)
		end)

		it("ne dépasse jamais le plafond de points", function()
			local data = miniData()
			data.dailyGainCap = 10000
			data.gains.quest = 900
			local state = { ville_a = { points = 950, day = 0, gained = 0, lost = 0 } }
			local next, applied = Reputation.gain(data, state, "ville_a", "quest", NOON_DAY_0)
			expect(applied).to.equal(50)
			expect(Reputation.points(next, "ville_a")).to.equal(1000)
		end)

		it("refuse une ville inconnue sans modifier l'état", function()
			local state = {}
			local next, applied, reason =
				Reputation.gain(miniData(), state, "ville_fantome", "quest", NOON_DAY_0)
			expect(applied).to.equal(0)
			expect(reason).to.equal("city_unknown")
			expect(next).to.equal(state)
		end)

		it("refuse une source inconnue", function()
			local _, applied, reason =
				Reputation.gain(miniData(), {}, "ville_a", "inventee", NOON_DAY_0)
			expect(applied).to.equal(0)
			expect(reason).to.equal("source_unknown")
		end)

		it("refuse un instant invalide", function()
			local _, _, reason = Reputation.gain(miniData(), {}, "ville_a", "quest", -1)
			expect(reason).to.equal("time_invalid")
		end)

		it("ne modifie jamais l'état reçu", function()
			local data = miniData()
			local state = { ville_a = { points = 10, day = 0, gained = 0, lost = 0 } }
			Reputation.gain(data, state, "ville_a", "quest", NOON_DAY_0)
			expect(state.ville_a.points).to.equal(10)
		end)
	end)

	describe("loss", function()
		it("retire les points de la source", function()
			local data = miniData()
			local state = { ville_a = { points = 200, day = 0, gained = 0, lost = 0 } }
			local next, applied =
				Reputation.loss(data, state, "ville_a", "quest_abandoned", NOON_DAY_0)
			expect(applied).to.equal(40)
			expect(Reputation.points(next, "ville_a")).to.equal(160)
		end)

		it("ne descend jamais sous zéro", function()
			local data = miniData()
			local state = { ville_a = { points = 10, day = 0, gained = 0, lost = 0 } }
			local next, applied =
				Reputation.loss(data, state, "ville_a", "quest_abandoned", NOON_DAY_0)
			expect(applied).to.equal(10)
			expect(Reputation.points(next, "ville_a")).to.equal(0)
		end)

		it("plafonne les pertes journalières", function()
			local data = miniData()
			local state = { ville_a = { points = 500, day = 0, gained = 0, lost = 0 } }
			state = Reputation.loss(data, state, "ville_a", "quest_abandoned", NOON_DAY_0)
			local afterSecond, applied, reason =
				Reputation.loss(data, state, "ville_a", "quest_abandoned", NOON_DAY_0 + 60)
			expect(applied).to.equal(10)
			expect(reason).to.equal(nil)
			local _, again, reason2 =
				Reputation.loss(data, afterSecond, "ville_a", "quest_abandoned", NOON_DAY_0 + 90)
			expect(again).to.equal(0)
			expect(reason2).to.equal("daily_cap")
		end)

		it("refuse une source ou une ville inconnue", function()
			local _, _, reason = Reputation.loss(miniData(), {}, "ville_a", "inventee", NOON_DAY_0)
			expect(reason).to.equal("source_unknown")
			local _, _, reason2 =
				Reputation.loss(miniData(), {}, "ville_fantome", "quest_abandoned", NOON_DAY_0)
			expect(reason2).to.equal("city_unknown")
		end)
	end)

	describe("état", function()
		it("ne touche qu'à la ville concernée", function()
			local data = miniData()
			local state = Reputation.gain(data, {}, "ville_a", "quest", NOON_DAY_0)
			local next = Reputation.gain(data, state, "ville_b", "monster", NOON_DAY_0)
			expect(Reputation.points(next, "ville_a")).to.equal(60)
			expect(Reputation.points(next, "ville_b")).to.equal(1)
		end)

		it("donne 0 points à une ville jamais touchée", function()
			expect(Reputation.points({}, "ville_a")).to.equal(0)
		end)

		it("repart de zéro quand une entrée stockée est corrompue", function()
			local data = miniData()
			local state = { ville_a = { points = -4, day = 0, gained = 0, lost = 0 } }
			local next, applied = Reputation.gain(data, state, "ville_a", "quest", NOON_DAY_0)
			expect(applied).to.equal(60)
			expect(Reputation.points(next, "ville_a")).to.equal(60)
		end)

		it("reconnaît la ville par son identifiant exact", function()
			local _, _, reason = Reputation.gain(miniData(), {}, "VILLE_A", "quest", NOON_DAY_0)
			expect(reason).to.equal("city_unknown")
		end)

		it("utilise les villes réelles de la donnée", function()
			local state, applied = Reputation.gain(ReputationData, {}, CITY, "quest", NOON_DAY_0)
			expect(applied).to.equal(25)
			expect(Reputation.points(state, CITY)).to.equal(25)
		end)
	end)
end
