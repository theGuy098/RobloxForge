--!nocheck
-- Accueil de Gélatin : textes présents dans les deux langues, répliques courtes, durée tenable, plans dans la place,
-- et dernière réplique qui envoie vraiment vers le donneur de la première quête.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local IntroScript = Loader.load("data", "IntroScript")
local Strings = Loader.load("data", "Strings")
local StringsEn = Loader.load("data", "StringsEn")
local MainQuestData = Loader.load("data", "MainQuestData")
local NpcData = Loader.load("data", "NpcData")
local LocalWorldData = Loader.load("data", "LocalWorldData")

return function()
	describe("accueil de Gélatin", function()
		it(
			"chaque réplique existe en français et en anglais, et tient en 110 caractères",
			function()
				local english = StringsEn.list or StringsEn.strings or StringsEn
				for _, line in IntroScript.lines do
					expect(Strings.has(line.key)).to.equal(true)
					expect(type(english[line.key])).to.equal("string")
					expect(utf8.len(Strings.get(line.key)) <= 110).to.equal(true)
				end
			end
		)
		it("dure moins de 60 secondes sans aucun appui", function()
			local seconds = IntroScript.duration(function(key)
				return utf8.len(Strings.get(key))
			end)
			expect(seconds < 60).to.equal(true)
		end)
		it("les plans de caméra restent dans la carte", function()
			for _, line in IntroScript.lines do
				if line.shot ~= nil then
					for _, spot in line.shot do
						expect(math.abs(spot.x) < LocalWorldData.span / 2).to.equal(true)
						expect(math.abs(spot.z) < LocalWorldData.span / 2).to.equal(true)
					end
				end
			end
		end)
		it("la dernière réplique nomme le donneur de la première quête", function()
			local data = MainQuestData.forWorld(false)
			local giver = NpcData.byId[data.quests[1].giver]
			local surname = string.match(giver.name, "(%S+)$")
			local last = IntroScript.lines[#IntroScript.lines]
			expect(string.find(Strings.get(last.key), surname, 1, true) ~= nil).to.equal(true)
		end)
	end)
end
