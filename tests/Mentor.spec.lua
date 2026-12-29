--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Mentor = Loader.load("logic", "Mentor")
local MentorData = Loader.load("data", "MentorData")
local DataSchema = Loader.load("logic", "DataSchema")
local PlayerDefaults = Loader.load("data", "PlayerDefaults")

local schema = DataSchema.new(PlayerDefaults)

local function profile(forgeLevel, techniques)
	local data = schema.default(1000)
	data.forgeLevel = forgeLevel
	data.mentor.techniques = techniques or {}
	return data
end

return function()
	describe("maître et apprenti", function()
		it("signe et garde un profil valide", function()
			local master, apprentice = profile(60), profile(5)
			expect(Mentor.sign(master, 1, apprentice, 2)).to.equal(true)
			expect(apprentice.mentor.master).to.equal(1)
			expect(master.mentor.apprentices[1]).to.equal(2)
			expect(schema.validate(master)).to.equal(true)
			expect(schema.validate(apprentice)).to.equal(true)
		end)

		it("deux apprentis au plus, et les refus ne changent rien", function()
			expect(MentorData.maxApprentices).to.equal(DataSchema.LIMITS.apprentices)
			local master = profile(60)
			Mentor.sign(master, 1, profile(5), 2)
			Mentor.sign(master, 1, profile(5), 3)
			expect(select(2, Mentor.sign(master, 1, profile(5), 4))).to.equal("no_place")
			expect(#master.mentor.apprentices).to.equal(2)
			expect(select(2, Mentor.sign(profile(40), 5, profile(5), 6))).to.equal("not_master_yet")
			expect(select(2, Mentor.sign(profile(60), 5, profile(55), 6))).to.equal("gap_too_small")
			expect(select(2, Mentor.sign(profile(60), 5, profile(5), 5))).to.equal("self")
			local taken = profile(5)
			taken.mentor.master = 9
			expect(select(2, Mentor.sign(profile(60), 5, taken, 6))).to.equal("has_master")
		end)

		it("une seule technique par maître, même après avoir resigné", function()
			local master = profile(60, { "feu_seve", "feu_mer" })
			local apprentice = profile(5)
			expect(select(2, Mentor.teach(master, 1, apprentice, 2, "feu_seve"))).to.equal(
				"not_bound"
			)
			Mentor.sign(master, 1, apprentice, 2)
			expect(select(2, Mentor.teach(master, 1, apprentice, 2, "feu_neige"))).to.equal(
				"unknown_technique"
			)
			expect(Mentor.teach(master, 1, apprentice, 2, "feu_seve")).to.equal(true)
			Mentor.forget(master, 2)
			Mentor.forget(apprentice, 1)
			Mentor.sign(master, 1, apprentice, 2)
			expect(select(2, Mentor.teach(master, 1, apprentice, 2, "feu_mer"))).to.equal(
				"already_taught"
			)
			expect(#Mentor.teachable(master, 1, apprentice)).to.equal(0)
			expect(schema.validate(apprentice)).to.equal(true)
		end)

		it("un lien rompu en l'absence de l'autre s'efface à son retour", function()
			local master, apprentice = profile(60), profile(5)
			Mentor.sign(master, 1, apprentice, 2)
			Mentor.forget(apprentice, 1)
			expect(Mentor.reconcile(master, 1, apprentice, 2)).to.equal(true)
			expect(#master.mentor.apprentices).to.equal(0)
			Mentor.sign(master, 1, apprentice, 2)
			Mentor.forget(master, 2)
			Mentor.reconcile(master, 1, apprentice, 2)
			expect(apprentice.mentor.master).to.equal(0)
		end)
	end)
end
