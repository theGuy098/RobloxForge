--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local NpcVoice = Loader.load("logic", "NpcVoice")

local library = {
	marchand = {
		{
			name = "A",
			lines = { salut = { { file = "a", text = "Hi", asset = "" } }, marchand = {} },
		},
		{ name = "B", lines = { salut = { { file = "b", text = "Hello", asset = "1" } } } },
	},
}

return function()
	describe("Voix des PNJ", function()
		it("donne toujours le même type et la même voix à un PNJ", function()
			local a = NpcVoice.archetype("aureval_habitant_3", "habitant", false, false)
			expect(NpcVoice.archetype("aureval_habitant_3", "habitant", false, false)).to.equal(a)
			local v1 = NpcVoice.voiceOf(library, "marchand", "x")
			local v2 = NpcVoice.voiceOf(library, "marchand", "x")
			expect(v1.name).to.equal(v2.name)
		end)

		it("respecte le rôle : marchand, forgeron, femmes", function()
			expect(NpcVoice.archetype("m", "marchand", false, false)).to.equal("marchand")
			expect(NpcVoice.archetype("f", "donneur", true, false)).to.equal("forgeron")
			local type = NpcVoice.archetype("w", "habitant", false, true)
			expect(type == "jeune_fille" or type == "femme_adulte" or type == "vieille_femme").to.equal(
				true
			)
		end)

		it("choisit une réplique de la catégorie ou rien", function()
			local voice = library.marchand[1]
			expect(NpcVoice.pick(voice, "salut", 0.9).text).to.equal("Hi")
			expect(NpcVoice.pick(voice, "marchand", 0.5)).to.equal(nil)
			expect(NpcVoice.pick(voice, "inconnu", 0.5)).to.equal(nil)
		end)

		it("couvre les types de voix attendus", function()
			local seen = {}
			for i = 1, 200 do
				seen[NpcVoice.archetype("npc" .. i, "habitant", false, i % 2 == 0)] = true
			end
			for _, name in
				{
					"jeune_fille",
					"femme_adulte",
					"vieille_femme",
					"jeune_homme",
					"homme_adulte",
					"vieil_homme",
				}
			do
				expect(seen[name]).to.equal(true)
			end
		end)
	end)
end
