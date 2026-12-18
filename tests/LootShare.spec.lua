--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local LootShare = Loader.load("logic", "LootShare")

-- Quatre joueurs : deux gros frappeurs, un petit frappeur (3 %), un soigneur sans dégât.
local function group()
	return {
		{ userId = 30, damage = 60, support = 0 },
		{ userId = 10, damage = 35, support = 0 },
		{ userId = 20, damage = 3, support = 0 },
		{ userId = 40, damage = 0, support = 4 },
	}
end

local function drops(count)
	local list = {}
	for index = 1, count do
		table.insert(list, { id = `objet{index}` })
	end
	return list
end

-- Identifiants des destinataires d'un résultat, dans l'ordre renvoyé.
local function recipients(assignments)
	local out = {}
	for _, assignment in assignments do
		table.insert(out, assignment.userId)
	end
	return out
end

local function countOf(list, value)
	local count = 0
	for _, item in list do
		if item == value then
			count += 1
		end
	end
	return count
end

return function()
	describe("LootShare", function()
		it("considère éligible un joueur qui a fait au moins 5 % des dégâts", function()
			local total = 100
			expect(LootShare.isEligible({ userId = 1, damage = 5, support = 0 }, total)).to.equal(
				true
			)
			expect(LootShare.isEligible({ userId = 1, damage = 4.9, support = 0 }, total)).to.equal(
				false
			)
		end)

		it("considère éligible un soigneur qui n'a pas frappé", function()
			expect(LootShare.isEligible({ userId = 1, damage = 0, support = 1 }, 100)).to.equal(
				true
			)
			expect(LootShare.isEligible({ userId = 1, damage = 0, support = 0 }, 100)).to.equal(
				false
			)
		end)

		it(
			"n'a aucun éligible si le boss n'a reçu aucun dégât et qu'il n'y a pas de soin",
			function()
				local assignments = LootShare.assign(drops(1), {
					{ userId = 1, damage = 0, support = 0 },
				}, "chacun", nil, 1)
				expect(assignments[1].status).to.equal("aucun_eligible")
			end
		)

		it("en mode chacun pour soi, chaque éligible reçoit une copie de chaque objet", function()
			local assignments = LootShare.assign(drops(3), group(), "chacun", nil, 7)
			-- 3 objets x 3 éligibles (30, 10, 40 ; le joueur 20 fait 3 % et n'a pas soigné).
			expect(#assignments).to.equal(9)
			expect(countOf(recipients(assignments), 30)).to.equal(3)
			expect(countOf(recipients(assignments), 20)).to.equal(0)
		end)

		it("en mode chacun pour soi, aucune réserve n'est créée", function()
			local _, nextState = LootShare.assign(drops(2), group(), "chacun", { now = 100 }, 7)
			expect(next(nextState.reservations) == nil).to.equal(true)
		end)

		it("en mode tour de rôle, les objets tournent dans l'ordre des identifiants", function()
			local assignments = LootShare.assign(drops(3), group(), "tour", nil, 0)
			-- Éligibles triés : 10, 30, 40. Le premier objet part du début (graine 0).
			expect(assignments[1].userId).to.equal(10)
			expect(assignments[2].userId).to.equal(30)
			expect(assignments[3].userId).to.equal(40)
		end)

		it("en mode tour de rôle, la répartition est équitable à un objet près", function()
			local assignments = LootShare.assign(drops(10), group(), "tour", nil, 3)
			local list = recipients(assignments)
			for _, userId in { 10, 30, 40 } do
				local count = countOf(list, userId)
				expect(count >= 3 and count <= 4).to.equal(true)
			end
		end)

		it("en mode tour de rôle, la suite reprend là où le tour s'est arrêté", function()
			local first, state = LootShare.assign(drops(2), group(), "tour", { now = 0 }, 0)
			local second = LootShare.assign(drops(1), group(), "tour", state, 0)
			expect(first[2].userId).to.equal(30)
			expect(second[1].userId).to.equal(40)
		end)

		it(
			"en mode tour de rôle, la graine choisit le premier éligible si le tour n'est pas connu",
			function()
				local a = LootShare.assign(drops(1), group(), "tour", nil, 1)
				local b = LootShare.assign(drops(1), group(), "tour", nil, 1)
				expect(a[1].userId).to.equal(b[1].userId)
				expect(a[1].userId).to.equal(30)
			end
		)

		it("réserve 30 s à son destinataire un objet attribué en tour de rôle", function()
			local assignments, state = LootShare.assign(drops(1), group(), "tour", { now = 500 }, 0)
			expect(assignments[1].reservedUntil).to.equal(530)
			expect(state.reservations.objet1.userId).to.equal(10)
			expect(state.reservations.objet1.untilTime).to.equal(530)
		end)

		it("bloque les autres joueurs pendant la réserve et l'ouvre après 30 s", function()
			local _, state = LootShare.assign(drops(1), group(), "tour", { now = 0 }, 0)
			state.now = 29
			expect(LootShare.canClaim(state, "objet1", 10)).to.equal(true)
			expect(LootShare.canClaim(state, "objet1", 30)).to.equal(false)
			state.now = 30
			expect(LootShare.canClaim(state, "objet1", 30)).to.equal(true)
		end)

		it("laisse prendre un objet sans réserve connue", function()
			expect(LootShare.canClaim({ now = 0 }, "inconnu", 99)).to.equal(true)
		end)

		it("en mode chef, un choix valide attribue l'objet au joueur désigné", function()
			local assignments = LootShare.assign(drops(1), group(), "chef", {
				now = 0,
				choices = { objet1 = 40 },
			}, 0)
			expect(assignments[1].status).to.equal("attribue")
			expect(assignments[1].userId).to.equal(40)
		end)

		it("en mode chef, un choix non éligible laisse l'objet en attente", function()
			local assignments = LootShare.assign(drops(1), group(), "chef", {
				choices = { objet1 = 20 },
			}, 0)
			expect(assignments[1].status).to.equal("en_attente")
			expect(assignments[1].userId == nil).to.equal(true)
		end)

		it("en mode chef, sans choix l'objet reste en attente", function()
			local assignments = LootShare.assign(drops(2), group(), "chef", nil, 0)
			expect(assignments[1].status).to.equal("en_attente")
			expect(assignments[2].status).to.equal("en_attente")
		end)

		it("consomme le choix du chef une fois l'objet attribué", function()
			local _, state = LootShare.assign(drops(1), group(), "chef", {
				now = 0,
				choices = { objet1 = 30 },
			}, 0)
			expect(state.choices.objet1 == nil).to.equal(true)
		end)

		it("renvoie aucun éligible en tour et en chef si personne n'a droit à l'objet", function()
			local nobody = { { userId = 5, damage = 0, support = 0 } }
			expect(LootShare.assign(drops(1), nobody, "tour", nil, 0)[1].status).to.equal(
				"aucun_eligible"
			)
			expect(LootShare.assign(drops(1), nobody, "chef", nil, 0)[1].status).to.equal(
				"aucun_eligible"
			)
			expect(LootShare.assign(drops(1), nobody, "chacun", nil, 0)[1].status).to.equal(
				"aucun_eligible"
			)
		end)

		it("rejette un mode inconnu", function()
			expect(function()
				LootShare.assign(drops(1), group(), "loterie", nil, 0)
			end).to.throw("mode")
		end)

		it("rejette des objets ou des participants en double", function()
			expect(function()
				LootShare.assign({ { id = "a" }, { id = "a" } }, group(), "chacun", nil, 0)
			end).to.throw("double")
			expect(function()
				LootShare.assign(drops(1), { group()[1], group()[1] }, "chacun", nil, 0)
			end).to.throw("double")
		end)

		it("rejette des dégâts ou un soutien négatifs", function()
			expect(function()
				LootShare.assign(
					drops(1),
					{ { userId = 1, damage = -1, support = 0 } },
					"chacun",
					nil,
					0
				)
			end).to.throw("dégâts")
			expect(function()
				LootShare.assign(
					drops(1),
					{ { userId = 1, damage = 0, support = -2 } },
					"chacun",
					nil,
					0
				)
			end).to.throw("soutien")
		end)

		it("est déterministe : mêmes entrées, mêmes sorties", function()
			local a = LootShare.assign(drops(5), group(), "tour", { now = 12 }, 9)
			local b = LootShare.assign(drops(5), group(), "tour", { now = 12 }, 9)
			expect(#a).to.equal(#b)
			for index = 1, #a do
				expect(a[index].userId).to.equal(b[index].userId)
				expect(a[index].reservedUntil).to.equal(b[index].reservedUntil)
			end
		end)

		it("ne dépend pas de l'ordre de la liste des participants", function()
			local reversed = group()
			local list = {}
			for index = #reversed, 1, -1 do
				table.insert(list, reversed[index])
			end
			local a = LootShare.assign(drops(3), group(), "tour", nil, 2)
			local b = LootShare.assign(drops(3), list, "tour", nil, 2)
			for index = 1, 3 do
				expect(a[index].userId).to.equal(b[index].userId)
			end
		end)

		it("ne modifie ni les objets ni les participants reçus", function()
			local items = drops(2)
			local people = group()
			LootShare.assign(items, people, "tour", { now = 0 }, 0)
			expect(#items).to.equal(2)
			expect(items[1].id).to.equal("objet1")
			expect(people[1].damage).to.equal(60)
		end)

		it("accepte un état absent et renvoie un état complet", function()
			local assignments, state = LootShare.assign({}, group(), "tour", nil, 0)
			expect(#assignments).to.equal(0)
			expect(state.reservations ~= nil).to.equal(true)
			expect(state.choices ~= nil).to.equal(true)
		end)

		it("supprime les réserves expirées de l'état suivant", function()
			local state = {
				now = 100,
				reservations = {
					ancien = { userId = 10, untilTime = 50 },
					actif = { userId = 30, untilTime = 200 },
				},
			}
			local _, nextState = LootShare.assign({}, group(), "chacun", state, 0)
			expect(nextState.reservations.ancien == nil).to.equal(true)
			expect(nextState.reservations.actif.userId).to.equal(30)
		end)

		it("ne réserve un objet qu'à un seul destinataire en mode tour", function()
			local assignments = LootShare.assign(drops(4), group(), "tour", { now = 0 }, 0)
			local seen = {}
			for _, assignment in assignments do
				expect(seen[assignment.dropId] == nil).to.equal(true)
				seen[assignment.dropId] = true
				expect(assignment.userId ~= nil).to.equal(true)
			end
		end)

		it("ne renvoie aucune attribution pour une liste d'objets vide", function()
			local assignments = LootShare.assign({}, group(), "chef", nil, 0)
			expect(#assignments).to.equal(0)
		end)
	end)
end
