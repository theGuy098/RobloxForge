--!nocheck
-- Du prologue à la dernière quête du chapitre 8 avec tous les choix, les 12 classes et chaque monde de services
-- (tests/support/JoueurComplet). Les reprises (services changeants, départs, déconnexions) sont dans
-- HistoireCompleteReprises : deux fichiers pour les lancer en même temps.
local J = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.JoueurComplet else "./support/JoueurComplet"
)
local StoryFlow = J.StoryFlow
local Recit = J.Recit
local Drapeaux = J.Drapeaux
local SUITE = J.SUITE
local FIN = J.FIN
local EARLY = J.EARLY
local LATE = J.LATE
local earlyChoices = J.earlyChoices
local lateChoices = J.lateChoices
local planOf = J.planOf

return function()
	describe("l'histoire entière, du prologue à la fin du chapitre 8", function()
		it("assemble les neuf chapitres sans défaut ni quête à écrire", function()
			expect(table.concat(StoryFlow.validate(Recit), "\n")).to.equal("")
			expect(#Recit.chapters).to.equal(9)
			for _, quest in Recit.quests do
				expect(quest.coming).to.never.be.ok()
			end
			for _, group in { SUITE, FIN } do
				for _, def in group do
					local found = 0
					for _, quest in Recit.quests do
						for _, objective in quest.objectives do
							if objective.type == "dungeon" and objective.target == def.id then
								found += 1
								expect(objective.standIn).to.be.ok()
								expect(def.levelMin <= quest.level).to.equal(true)
							end
						end
					end
					expect(found).to.equal(1)
				end
			end
		end)

		it(
			"finit avec toutes les fins de choix, les 12 classes et chaque monde de services",
			function()
				-- Les 216 combinaisons des choix des chapitres 4 à 8, croisées avec les 64 d'avant.
				local seen, cleared, replaced = {}, {}, {}
				expect(#earlyChoices).to.equal(64)
				expect(#lateChoices).to.equal(216)
				for index = 1, #lateChoices do
					local plan = planOf(index)
					local run = J.play(plan, expect)
					for _, early in EARLY do
						for _, late in LATE do
							seen[early .. plan.flags[early] .. late .. plan.flags[late]] = true
						end
					end
					for id in run.cleared do
						cleared[id] = true
					end
					for id in run.replaced do
						replaced[id] = true
					end
				end
				for _, early in EARLY do
					for _, late in LATE do
						for _, a in Drapeaux[early].values do
							for _, b in Drapeaux[late].values do
								expect(seen[early .. a .. late .. b]).to.equal(true)
							end
						end
					end
				end
				for _, group in { SUITE, FIN } do
					for _, def in group do
						expect(cleared[def.id]).to.equal(true)
						expect(replaced[def.id]).to.equal(true)
					end
				end
			end
		)
	end)
end
