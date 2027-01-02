--!nocheck
-- Rythme des chapitres 4 à 8 (drapeau `rythmeHistoire`) : le récit d'origine intact, trois réglages valides et
-- finissables, rien de changé avant le chapitre 4.
local Joueur = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.JoueurComplet else "./support/JoueurComplet"
)

return function()
	if game ~= nil then
		return
	end
	local Rythme = (require :: any)("../src/server/histoire/Rythme")
	local StoryFlow = Joueur.StoryFlow
	local recit = Joueur.Recit

	local function avant()
		local out = {}
		for _, quest in recit.quests do
			table.insert(out, `{quest.id}:{quest.level}:{quest.reward.xp}`)
		end
		return table.concat(out, ",")
	end

	describe("rythme de l'histoire", function()
		for nom in Rythme.reglages do
			it(
				nom .. " : récit d'origine intact, chapitres 0 à 3 inchangés, niveaux croissants",
				function()
					local reference = avant()
					local copie = Rythme.appliquer(recit, nom)
					expect(avant()).to.equal(reference)
					expect(#copie.quests).to.equal(#recit.quests)
					expect(table.concat(StoryFlow.validate(copie), "\n")).to.equal(
						table.concat(StoryFlow.validate(recit), "\n")
					)
					for index, quest in copie.quests do
						local origine = recit.quests[index]
						expect(copie.byId[quest.id]).to.equal(quest)
						expect(quest.level <= origine.level).to.equal(true)
						expect(quest.reward.xp >= origine.reward.xp).to.equal(true)
						expect(quest.reward.ecus).to.equal(origine.reward.ecus)
						local suivante = recit.quests[index + 1]
						if quest.chapter < "c4" then
							expect(quest.level).to.equal(origine.level)
							if suivante and suivante.chapter < "c4" then
								expect(quest.reward.xp).to.equal(origine.reward.xp)
							end
						end
					end
				end
			)

			it(nom .. " : le récit reste finissable", function()
				local copie = Rythme.appliquer(recit, nom)
				for index = 1, 3 do
					local plan = Joueur.planOf(index, { recit = copie, restless = index == 2 })
					local run = Joueur.play(plan, expect)
					expect(run.paid[copie.quests[#copie.quests].id]).to.equal(1)
				end
			end)
		end

		it("le réglage choisi existe", function()
			expect(Rythme.reglages[Rythme.choisi]).to.be.ok()
		end)
	end)
end
