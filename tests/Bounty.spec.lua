--!nocheck
-- Chasseurs de primes : payés une fois, sans argent créé, protégés contre les comptes doubles.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Bounty = Loader.load("logic", "Bounty")
local CrimeData = Loader.load("data", "CrimeData")

local function person(id, level, extra)
	local p = { userId = id, level = level or 60 }
	for key, value in extra or {} do
		p[key] = value
	end
	return p
end

local function criminal(bounty, deposit, ecus)
	return {
		ecus = ecus or 10000,
		crime = {
			state = "criminel",
			bounty = bounty or 600,
			sentence = 0,
			deposit = deposit or 0,
			level = 60,
		},
	}
end

local hunter, target = person(1), person(2)

local function hunt(hunterData, targetData, day, h, t)
	day, h, t = day or 1, h or hunter, t or target
	local ok, why = Bounty.take(hunterData, h, targetData, t, 0, day)
	if not ok then
		return nil, why
	end
	return Bounty.claim(hunterData, h, targetData, t, 10, day)
end

return function()
	describe("Bounty", function()
		it("verse la prime une seule fois, sans créer d'écu", function()
			local mine, theirs = { ecus = 0 }, criminal(600, 200, 1000)
			local claim = hunt(mine, theirs)
			expect(claim.paid).to.equal(600)
			expect(mine.ecus).to.equal(600)
			-- 200 venaient de la victime (déjà mis de côté), 400 sont saisis.
			expect(theirs.ecus).to.equal(600)
			expect(theirs.crime.state).to.equal("prison")
			local again, why = Bounty.claim(mine, hunter, theirs, target, 11, 1)
			expect(again).to.equal(nil)
			expect(why).to.equal("no_contract")
			expect(mine.ecus).to.equal(600)
		end)
		it("deux chasseurs sous contrat : un seul payé", function()
			local first, second, theirs = { ecus = 0 }, { ecus = 0 }, criminal()
			Bounty.take(first, hunter, theirs, target, 0, 1)
			Bounty.take(second, person(3), theirs, target, 0, 1)
			Bounty.claim(first, hunter, theirs, target, 1, 1)
			local claim, why = Bounty.claim(second, person(3), theirs, target, 2, 1)
			expect(claim).to.equal(nil)
			expect(why).to.equal("not_criminal")
			expect(second.ecus).to.equal(0)
		end)
		it("ne saisit pas plus que ce que le criminel possède", function()
			local mine, theirs = { ecus = 0 }, criminal(600, 100, 30)
			expect(hunt(mine, theirs).paid).to.equal(130)
			expect(theirs.ecus).to.equal(0)
		end)
		it("refuse la paie : même cible trop tôt", function()
			local mine = { ecus = 0 }
			hunt(mine, criminal(), 1)
			local theirs = criminal()
			local claim = hunt(mine, theirs, CrimeData.samePairDays)
			expect(claim.refusal).to.equal("pair")
			expect(claim.paid).to.equal(0)
			expect(theirs.ecus).to.equal(10000)
			expect(theirs.crime.state).to.equal("prison")
			expect(hunt(mine, criminal(), 1 + CrimeData.samePairDays).paid).to.equal(600)
		end)
		it("refuse la paie : écart de niveau", function()
			expect(hunt({ ecus = 0 }, criminal(), 1, person(1, 91)).refusal).to.equal("level_gap")
			expect(hunt({ ecus = 0 }, criminal(), 1, person(1, 90)).refusal).to.equal(nil)
		end)
		it("plafonne le nombre de paies et les écus du jour", function()
			local mine = { ecus = 0 }
			for n = 1, CrimeData.paidPerDay do
				hunt(mine, criminal(100), 1, hunter, person(10 + n))
			end
			expect(hunt(mine, criminal(100), 1, hunter, person(50)).refusal).to.equal("daily_count")
			-- Un autre jour, le compte repart ; une horloge qui recule ne le rouvre pas.
			expect(hunt(mine, criminal(100), 2, hunter, person(51)).paid).to.equal(100)
			local rich = { ecus = 0 }
			expect(hunt(rich, criminal(100000, 0, 100000), 1).paid).to.equal(2400)
			expect(hunt(rich, criminal(), 1, hunter, person(3)).refusal).to.equal("daily_ecus")
			expect(hunt(rich, criminal(), 0, hunter, person(4)).refusal).to.equal("daily_ecus")
		end)
		it("refuse soi-même, les complices, les non-innocents et les innocents", function()
			local theirs = criminal()
			local _, why = hunt(theirs, theirs)
			expect(why).to.equal("self")
			_, why = hunt({ ecus = 0 }, theirs, 1, person(2))
			expect(why).to.equal("self")
			_, why = hunt(
				{ ecus = 0 },
				theirs,
				1,
				person(1, 60, { partyId = 4 }),
				person(2, 60, { partyId = 4 })
			)
			expect(why).to.equal("accomplice")
			_, why = hunt(
				{ ecus = 0 },
				theirs,
				1,
				person(1, 60, { guildId = "g" }),
				person(2, 60, { guildId = "g" })
			)
			expect(why).to.equal("accomplice")
			_, why = hunt(criminal(), theirs)
			expect(why).to.equal("not_innocent")
			_, why = hunt({ ecus = 0 }, {})
			expect(why).to.equal("not_criminal")
		end)
		it("laisse le contrat expirer", function()
			local mine, theirs = { ecus = 0 }, criminal()
			Bounty.take(mine, hunter, theirs, target, 0, 1)
			local claim, why =
				Bounty.claim(mine, hunter, theirs, target, CrimeData.contractSeconds, 1)
			expect(claim).to.equal(nil)
			expect(why).to.equal("no_contract")
		end)
		it("n'écrit rien quand une bourse est illisible", function()
			local mine, theirs = { ecus = 0 / 0 }, criminal()
			local claim = hunt(mine, theirs)
			expect(claim).to.equal(nil)
			expect(theirs.crime.state).to.equal("criminel")
			expect(theirs.ecus).to.equal(10000)
		end)
		it("supporte une mémoire de chasseur abîmée", function()
			local mine = {
				ecus = 0,
				crime = { state = "innocent", hunt = { day = 1e18, count = "x", paid = 5 } },
			}
			expect(hunt(mine, criminal(), 3).paid).to.equal(600)
		end)
		it("affiche les criminels, la plus grosse prime d'abord, en nombre borné", function()
			local list = { { userId = 99, level = 5, data = {} } }
			for n = 1, 30 do
				table.insert(list, { userId = n, level = 10, data = criminal(n * 10) })
			end
			local board = Bounty.board(list)
			expect(#board).to.equal(CrimeData.boardSize)
			expect(board[1].userId).to.equal(30)
			expect(board[2].bounty).to.equal(290)
		end)
	end)
end
