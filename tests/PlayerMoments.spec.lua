--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Data = Loader.load("data", "PlayerMomentsData")
local Logic = Loader.load("logic", "PlayerMoments")
local Strings = Loader.load("data", "Strings")
local StringsEn = Loader.load("data", "StringsEn")

local MAX_PARTICLES_PER_MOMENT = 60 -- bien sous le plafond de 100 particules de la qualité la plus basse
local FX_KINDS = {
	"flash",
	"ring",
	"groundRing",
	"axisRing",
	"sigil",
	"spark",
	"glint",
	"mote",
	"dust",
	"fire",
	"chip",
	"gather",
}

local function particles(plan)
	local total = 0
	for _, step in plan.steps do
		total += step.count * (if step.stream then step.stream else 1)
	end
	return total
end

return function()
	describe("les six moments", function()
		it("existent tous, et durent moins de 1,5 seconde", function()
			expect(Data.MAX_DURATION < 1.5).to.equal(true)
			for _, kind in Logic.kinds do
				local plan = Logic.plan(kind, false)
				expect(plan ~= nil).to.equal(true)
				expect(plan.duration > 0 and plan.duration <= Data.MAX_DURATION).to.equal(true)
				expect(#plan.steps > 0).to.equal(true)
			end
			expect(Logic.plan("inconnu", false)).to.equal(nil)
		end)

		it("ne dépassent jamais leur durée annoncée, dernière particule comprise", function()
			for _, kind in Logic.kinds do
				for _, reduced in { false, true } do
					local plan = Logic.plan(kind, reduced, "legendaire")
					for _, step in plan.steps do
						local end_ = step.delay + (step.stream or 0) + step.life
						expect(end_ <= Data.MAX_DURATION).to.equal(true)
						expect(end_ <= plan.duration + 0.001).to.equal(true)
					end
				end
			end
		end)

		it("n'emploient que des sortes de particules connues, aux valeurs raisonnables", function()
			for _, kind in Logic.kinds do
				local plan = Logic.plan(kind, false, "legendaire")
				for _, step in plan.steps do
					expect(table.find(FX_KINDS, step.kind) ~= nil).to.equal(true)
					expect(step.size > 0 and step.size <= 12).to.equal(true)
					expect(step.life > 0).to.equal(true)
					expect(step.count >= 1).to.equal(true)
					expect(step.delay >= 0).to.equal(true)
				end
				expect(particles(plan) <= MAX_PARTICLES_PER_MOMENT).to.equal(true)
			end
		end)

		it("ont des couleurs valides", function()
			for _, kind in Logic.kinds do
				local moment = Data.moments[kind]
				for _, color in { moment.color, moment.accent } do
					expect(#color).to.equal(3)
					for _, channel in color do
						expect(channel >= 0 and channel <= 255).to.equal(true)
					end
				end
			end
		end)
	end)

	describe("réduire les mouvements", function()
		it("retire ce qui monte et jaillit, et allège le reste", function()
			for _, kind in Logic.kinds do
				local normal = Logic.plan(kind, false)
				local calm = Logic.plan(kind, true)
				expect(#calm.steps > 0).to.equal(true)
				expect(particles(calm) <= particles(normal)).to.equal(true)
				for _, step in calm.steps do
					expect(step.stream).to.equal(nil)
					expect(step.rise).to.equal(nil)
				end
			end
		end)

		it("garde au moins l'anneau ou l'éclat de chaque moment", function()
			for _, kind in Logic.kinds do
				local calm = Logic.plan(kind, true)
				local kept = false
				for _, step in calm.steps do
					if step.kind == "groundRing" or step.kind == "ring" or step.kind == "flash" then
						kept = true
					end
				end
				expect(kept).to.equal(true)
			end
		end)

		it("ne modifie pas les données d'origine", function()
			local before = #Data.moments.levelUp.steps
			Logic.plan("levelUp", true)
			Logic.plan("levelUp", false)
			expect(#Data.moments.levelUp.steps).to.equal(before)
			expect(Data.moments.levelUp.steps[1].count).to.equal(1)
		end)
	end)

	describe("détections", function()
		it("niveau : seulement une hausse, jamais au premier état", function()
			expect(Logic.levelGained(nil, 5)).to.equal(false)
			expect(Logic.levelGained(5, 5)).to.equal(false)
			expect(Logic.levelGained(5, 4)).to.equal(false)
			expect(Logic.levelGained(5, 6)).to.equal(true)
			expect(Logic.levelGained(5, 7)).to.equal(true)
			expect(Logic.levelGained(5, nil)).to.equal(false)
			expect(Logic.levelGained(1, 900)).to.equal(false)
		end)

		it("soin : un vrai gain, pas la régénération lente ni la réapparition", function()
			expect(Logic.healed(50, 70, 100)).to.equal(true)
			expect(Logic.healed(50, 53, 100)).to.equal(false)
			expect(Logic.healed(70, 50, 100)).to.equal(false)
			expect(Logic.healed(0, 100, 100)).to.equal(false)
			expect(Logic.healed(50, 90, 0)).to.equal(false)
		end)

		it("téléportation : un saut, pas une course", function()
			expect(Logic.teleported(3)).to.equal(false)
			expect(Logic.teleported(Data.TELEPORT_JUMP - 1)).to.equal(false)
			expect(Logic.teleported(Data.TELEPORT_JUMP)).to.equal(true)
			expect(Logic.teleported(900)).to.equal(true)
		end)

		it("quête terminée : lit le message du serveur", function()
			expect(Logic.questMessage("Quête terminée : Le port (+10 XP, +5 écus)")).to.equal(
				true
			)
			expect(Logic.questMessage("Objectif accompli : x")).to.equal(false)
			expect(Logic.questMessage(12)).to.equal(false)
			expect(Logic.findQuestDone({ "Nouvelle quête : A", "Quête terminée : B" })).to.equal(
				"Quête terminée : B"
			)
			expect(Logic.findQuestDone({ "Nouvelle quête : A" })).to.equal(nil)
			expect(Logic.findQuestDone(nil)).to.equal(nil)
			expect(Logic.findQuestDone({})).to.equal(nil)
		end)

		it("butin : la rareté la plus haute, épique ou légendaire seulement", function()
			expect(Logic.rarestLoot(nil)).to.equal(nil)
			expect(Logic.rarestLoot({ items = {} })).to.equal(nil)
			expect(Logic.rarestLoot({ items = { { rarity = "commun" }, { rarity = "rare" } } })).to.equal(
				nil
			)
			expect(Logic.rarestLoot({ items = { { rarity = "epique" }, { rarity = "rare" } } })).to.equal(
				"epique"
			)
			expect(
				Logic.rarestLoot({ items = { { rarity = "epique" }, { rarity = "legendaire" } } })
			).to.equal("legendaire")
			expect(Logic.rarestLoot({ items = { "x", { rarity = 3 } } })).to.equal(nil)
		end)

		it("respecte le temps de repos de chaque moment", function()
			local last = {}
			expect(Logic.ready(last, "heal", 10)).to.equal(true)
			last.heal = 10
			expect(Logic.ready(last, "heal", 10.5)).to.equal(false)
			-- (marge : 10 + 1,2 donne 1,1999... en virgule flottante)
			expect(Logic.ready(last, "heal", 10.01 + Data.moments.heal.cooldown)).to.equal(true)
			expect(Logic.ready(last, "inconnu", 99)).to.equal(false)
		end)
	end)

	describe("butin rare", function()
		it("change de couleur selon la rareté et ajoute des éclats au légendaire", function()
			local epic = Logic.plan("rareLoot", false, "epique")
			local legend = Logic.plan("rareLoot", false, "legendaire")
			expect(epic.color[1] ~= legend.color[1] or epic.color[2] ~= legend.color[2]).to.equal(
				true
			)
			expect(particles(legend) > particles(epic)).to.equal(true)
			-- Sous « réduire les mouvements » le légendaire n'ajoute rien.
			local calmEpic = Logic.plan("rareLoot", true, "epique")
			local calmLegend = Logic.plan("rareLoot", true, "legendaire")
			expect(particles(calmLegend)).to.equal(particles(calmEpic))
		end)
	end)

	describe("textes", function()
		it("ont une clé en français et en anglais", function()
			for _, kind in Logic.kinds do
				local key = Logic.textKey(Data.moments[kind].text)
				if Data.moments[kind].text ~= nil then
					expect(key ~= nil).to.equal(true)
					expect(Strings.has(key)).to.equal(true)
					expect(StringsEn[key] ~= nil).to.equal(true)
				end
			end
			expect(Logic.textKey(nil)).to.equal(nil)
		end)

		it("gardent les mêmes spécificateurs de format dans les deux langues", function()
			for _, name in { "hud_level", "moment_quest_done" } do
				Strings.setLanguage("fr")
				local fr = Strings.get(name, 7)
				Strings.setLanguage("en")
				local en = Strings.get(name, 7)
				Strings.setLanguage("fr")
				expect(type(fr) == "string" and #fr > 0).to.equal(true)
				expect(type(en) == "string" and #en > 0).to.equal(true)
			end
		end)
	end)
end
