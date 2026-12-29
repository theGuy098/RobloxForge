--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local ChantierData = Loader.load("data", "ChantierData")
local Chantier = Loader.load("logic", "Chantier")
local Transaction = Loader.load("logic", "Transaction")
local Seeded = Loader.load("logic", "Seeded")

local ID = "pas_des_roseaux"

local function progressOf(totals)
	return Chantier.progress(ID, function(key)
		return totals[key] or 0
	end)
end

return function()
	describe("Chantier", function()
		it("compte les quatre chantiers du plan", function()
			expect(#ChantierData.list).to.equal(4)
			for _, chantier in ChantierData.list do
				assert(Chantier.get(chantier.id) == chantier, "donnée attendue absente ou fausse")
				for _, need in chantier.needs do
					assert(
						need.target > 0 and need.points > 0,
						"donnée attendue absente ou fausse"
					)
				end
			end
		end)

		it("monte par paliers et n'ouvre que si tout est apporté", function()
			expect(progressOf({}).tier).to.equal(0)
			local almost = {}
			for _, need in Chantier.get(ID).needs do
				almost[need.key] = need.target
			end
			expect(progressOf(almost).tier).to.equal(3)
			expect(progressOf(almost).done).to.equal(true)
			almost.repas -= 1
			expect(progressOf(almost).tier).to.equal(2)
			expect(progressOf({ pierre = 1e9 }).got.pierre).to.equal(30000)
			expect(progressOf({ pierre = 1e9 }).tier).to.equal(0)
			expect(progressOf({ pierre = 30000, bois = 40000 }).tier).to.equal(1)
		end)

		it("refuse les dons truqués sans rien toucher", function()
			local bag = { pierre_granit = 10, bois_chene = 3, plat_ragout = 2 }
			local empty = progressOf({})
			local cases = {
				{ "x", "pierre_granit", 1, "unknown" },
				{ "travail", "pierre_granit", 1, "wrong_item" },
				{ "pierre", "bois_chene", 1, "wrong_item" },
				{ "pierre", "pierre_granit", 0, "amount" },
				{ "pierre", "pierre_granit", -5, "amount" },
				{ "pierre", "pierre_granit", 1.5, "amount" },
				{ "pierre", "pierre_granit", 0 / 0, "amount" },
				{ "pierre", "pierre_granit", 501, "amount" },
				{ "pierre", "pierre_granit", 11, "not_enough" },
			}
			for _, case in cases do
				local gift, reason = Chantier.planGift(ID, case[1], case[2], case[3], bag, empty)
				expect(gift).to.equal(nil)
				expect(reason).to.equal(case[4])
			end
			expect(bag.pierre_granit).to.equal(10)
			local _, full = Chantier.planGift(
				ID,
				"pierre",
				"pierre_granit",
				1,
				bag,
				progressOf({ pierre = 30000 })
			)
			expect(full).to.equal("complete")
			local last = Chantier.planGift(
				ID,
				"pierre",
				"pierre_granit",
				8,
				bag,
				progressOf({ pierre = 29997 })
			)
			expect(last.accepted).to.equal(3)
			expect(Chantier.planEffort(ID, "pierre", 1, empty)).to.equal(nil)
			expect(Chantier.planEffort(ID, "travail", 1, empty).points).to.equal(2)
		end)

		it("paie le transport à la distance", function()
			expect(Chantier.transportUnits(-250, 7150, ID)).to.equal(4)
			expect(Chantier.transportUnits(900, 11300, ID)).to.equal(0)
			expect(Chantier.transportUnits(0 / 0, 0, ID)).to.equal(0)
		end)

		it("garde tous les noms sur la plaque", function()
			local points = {}
			for i = 1, 50 do
				points[tostring(i)] = i
			end
			local top, others = Chantier.plaque(points)
			expect(#top).to.equal(20)
			expect(top[1].userId).to.equal("50")
			expect(#others).to.equal(30)
		end)

		it("simulation : des milliers de dons, rien de créé ni de perdu", function()
			local random = Seeded.new("chantier")
			local bags, totals, taken, given = {}, {}, 0, 0
			for i = 1, 40 do
				bags[i] = { pierre_granit = 2000, bois_chene = 2000, plat_ragout = 500 }
			end
			local choices = {
				{ "pierre", "pierre_granit" },
				{ "bois", "bois_chene" },
				{ "repas", "plat_ragout" },
			}
			local tier = 0
			for _ = 1, 4000 do
				local player = 1 + math.floor(random() * 40)
				local choice = choices[1 + math.floor(random() * 3)]
				local gift = Chantier.planGift(
					ID,
					choice[1],
					choice[2],
					1 + math.floor(random() * 60),
					bags[player],
					progressOf(totals)
				)
				if gift then
					local before = bags[player][choice[2]]
					local ok, after = Transaction.apply(bags[player], gift.ops)
					assert(ok, "donnée attendue absente ou fausse")
					bags[player] = after
					totals[choice[1]] = (totals[choice[1]] or 0) + gift.accepted
					taken += before - after[choice[2]]
					given += gift.accepted
				end
				local now = progressOf(totals)
				assert(now.tier >= tier, "un palier ne recule jamais")
				tier = now.tier
			end
			expect(taken).to.equal(given)
			for _, bag in bags do
				for _, count in bag do
					assert(count >= 0, "donnée attendue absente ou fausse")
				end
			end
			for _, need in Chantier.get(ID).needs do
				assert((totals[need.key] or 0) <= need.target, "donnée attendue absente ou fausse")
			end
		end)
	end)
end
