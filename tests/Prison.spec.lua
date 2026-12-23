--!nocheck
-- La prison : peine bornée, activités, évasion à plusieurs, sortie.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Prison = Loader.load("logic", "Prison")
local Crime = Loader.load("logic", "Crime")
local PrisonData = Loader.load("data", "PrisonData")

local function criminal(bounty)
	return { crime = { state = "criminel", bounty = bounty or 1200, sentence = 0, level = 60 } }
end

local function prisoner(bounty, how)
	local data = criminal(bounty)
	Prison.jail(data, how or "capture")
	return data
end

local function never()
	return 1
end

local function always()
	return 0
end

return function()
	describe("Prison", function()
		it("compte au moins quinze cellules, toutes différentes", function()
			local seen, n = {}, 0
			for _, cell in PrisonData.cells do
				expect(seen[cell]).to.equal(nil)
				seen[cell] = true
				n += 1
			end
			expect(n >= 15).to.equal(true)
			expect(n).to.equal(34)
		end)
		it("borne la peine, et la reddition la raccourcit", function()
			expect(Prison.sentenceFor(0, 60)).to.equal(180)
			expect(Prison.sentenceFor(1e12, 60)).to.equal(900)
			expect(Prison.sentenceFor(0 / 0, 60)).to.equal(180)
			expect(Prison.sentenceFor(1200, 60)).to.equal(600)
			expect(Prison.sentenceFor(1200, 60, true)).to.equal(300)
			expect(Prison.sentenceFor(0, 60, true)).to.equal(90)
		end)
		it("n'enferme qu'un criminel, une fois", function()
			local _, _, why = Prison.jail({}, "capture")
			expect(why).to.equal("not_criminal")
			local data = criminal()
			_, _, why = Prison.jail(data, "magie")
			expect(why).to.equal("invalid")
			local seconds, before = Prison.jail(data, "capture")
			expect(seconds).to.equal(600)
			expect(before).to.equal(1200)
			expect(data.crime.bounty).to.equal(0)
			expect(Prison.jail(data, "capture")).to.equal(nil)
		end)
		it("libère après le temps de jeu, pas avant", function()
			local data = prisoner()
			for _ = 1, 1199 do
				expect(Prison.tick(data, 0.5)).to.equal(false)
			end
			expect(Prison.tick(data, -50)).to.equal(false)
			expect(Prison.tick(data, 0 / 0)).to.equal(false)
			expect(Prison.tick(data, 0.5)).to.equal(true)
			expect(data.crime.state).to.equal("innocent")
			expect(data.crime.owed).to.equal(0)
		end)
		it("sort un profil abîmé en prison sans peine", function()
			local data = { crime = { state = "prison", sentence = -4 } }
			expect(Prison.tick(data, 1)).to.equal(true)
		end)
		it("compte un ouvrage fini, une fois, sans dépasser la moitié de la peine", function()
			local data = prisoner()
			local work = Prison.startWork(data, "casser_pierres", 0)
			local _, _, why = Prison.finishWork(data, work, 19)
			expect(why).to.equal("too_soon")
			expect(Prison.finishWork(data, work, 20)).to.equal(25)
			_, _, why = Prison.finishWork(data, work, 21)
			expect(why).to.equal("too_soon")
			local total = 25
			for n = 2, 100 do
				total += Prison.finishWork(data, work, n * 20) or 0
			end
			expect(total).to.equal(300)
			expect(data.crime.sentence).to.equal(300)
			expect(Prison.startWork(data, "dormir", 0)).to.equal(nil)
			expect(Prison.startWork({}, "casser_pierres", 0)).to.equal(nil)
			expect(Prison.finishWork(data, nil, 0)).to.equal(nil)
			expect(Prison.finishWork(data, { id = "x", startedAt = 0 }, 99)).to.equal(nil)
		end)
		it("donne l'isolement aux grosses primes et partage quand tout est plein", function()
			expect(Prison.assignCell({}, 100, 60, 1)).to.equal(PrisonData.cells[1])
			expect(Prison.assignCell({}, 5000, 60, 1)).to.equal("Isolement O1")
			local full = {}
			for _, cell in PrisonData.cells do
				full[cell] = true
			end
			expect(Prison.assignCell(full, 0, 60, -3)).to.be.ok()
		end)
		it("exige deux prisonniers ensemble à chaque étape", function()
			local a, b = prisoner(), prisoner()
			local escape = Prison.newEscape()
			expect(Prison.escapeStep(escape, 1, a, "grille", 0, never)).to.equal("waiting")
			expect(Prison.escapeStep(escape, 1, a, "grille", 1, never)).to.equal("waiting")
			expect(Prison.escapeStep(escape, 2, b, "grille", 50, never)).to.equal("waiting")
			expect(Prison.escapeStep(escape, 1, a, "grille", 51, never)).to.equal("stage")
			expect(#escape.last).to.equal(2)
			local _, why = Prison.escapeStep(escape, 1, a, "grille", 52, never)
			expect(why).to.equal("wrong_stage")
			_, why = Prison.escapeStep(escape, 3, prisoner(), "egout", 52, never)
			expect(why).to.equal("full")
			_, why = Prison.escapeStep(escape, 4, {}, "egout", 52, never)
			expect(why).to.equal("not_prisoner")
			Prison.escapeStep(escape, 1, a, "egout", 53, never)
			Prison.escapeStep(escape, 2, b, "egout", 54, never)
			Prison.escapeStep(escape, 1, a, "porte", 55, never)
			expect(Prison.escapeStep(escape, 2, b, "porte", 56, never)).to.equal("escaped")
			_, why = Prison.escapeStep(escape, 1, a, "porte", 57, never)
			expect(why).to.equal("invalid")
		end)
		it("peut se faire prendre, sans dépasser la peine maximale", function()
			local a, b = prisoner(), prisoner()
			local escape = Prison.newEscape()
			Prison.escapeStep(escape, 1, a, "grille", 0, always)
			expect(Prison.escapeStep(escape, 2, b, "grille", 1, always)).to.equal("caught")
			for _ = 1, 100 do
				Prison.caught(a)
			end
			expect(a.crime.sentence).to.equal(PrisonData.sentenceMax)
		end)
		it("l'évadé retrouve sa prime et le reste de sa peine", function()
			local data = prisoner()
			Prison.tick(data, 100)
			expect(Prison.escaped(data, 60)).to.equal(true)
			expect(data.crime.state).to.equal("criminel")
			expect(data.crime.bounty).to.equal(1500)
			expect(data.crime.owed).to.equal(500)
			expect(Prison.escaped(data, 60)).to.equal(false)
			expect(Prison.jail(data, "capture")).to.equal(900)
		end)
		it("expose l'état de crime pendant la peine", function()
			expect(Crime.read(prisoner()).state).to.equal("prison")
			expect(Crime.quoteFine(prisoner())).to.equal(nil)
			expect(Crime.murder(prisoner(), { victimId = 2, level = 60, day = 1 })).to.equal(0)
		end)
	end)
end
