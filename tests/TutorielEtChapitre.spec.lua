--!nocheck
-- Tutoriel complet puis premier chapitre, déroulés avec les évènements que les services émettent vraiment :
-- les faits de jeu passent par GameEventMap.plan (comme GameEvents.emit), les gestes sans équivalent
-- (« moved », « attacked », « potionUsed »...) arrivent tels quels (GameEvents.quest, QuestService.watchPlayer,
-- remote TutorialSignal). Chaque évènement est appliqué par QuestFlow.apply, comme QuestService.notify.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local QuestFlow = Loader.load("logic", "QuestFlow")
local TutorialPlan = Loader.load("logic", "TutorialPlan")
local TutorialData = Loader.load("data", "TutorialData")
local GameEventMap = Loader.load("logic", "GameEventMap")

local function newProgress(level: number): any
	local plan = TutorialPlan.new(TutorialData, nil, function()
		return 0
	end)
	return { plan = plan, mainQuest = QuestFlow.mainFromSaved(nil, level) }
end

-- Évènement de service (fait de jeu) : une liste de signaux dans l'ordre du plan.
local function service(eventName: string, payload: any): { { any } }
	local plan, reason = GameEventMap.plan(eventName, payload)
	assert(plan ~= nil, "fait refusé : " .. eventName .. " " .. tostring(reason))
	local signals = {}
	for _, signal in plan.quests do
		table.insert(signals, { signal.name, signal.payload })
	end
	return signals
end

local function direct(eventName: string, payload: any?): { { any } }
	return { { eventName, payload } }
end

-- Évènement réel de chaque étape du tutoriel, tel qu'un service l'émet.
local function realEvent(step: any): { { any } }
	local trigger = step.trigger
	if trigger == "gathered" then
		return service("resourceGathered", { target = "fer_brut", kind = "minerai", amount = 1 })
	elseif trigger == "lootPicked" then
		return service("chestOpened", {})
	elseif trigger == "npcTalked" then
		return service("npcConversation", { target = step.target })
	elseif trigger == "crafted" then
		return service("itemCrafted", { target = "lingot_fer", amount = 1 })
	end
	return direct(trigger, if step.target ~= nil then { target = step.target } else nil)
end

local function apply(
	progress: any,
	signals: { { any } }
): (any, { xp: number, ecus: number }, number)
	local total, refused = { xp = 0, ecus = 0 }, 0
	for _, signal in signals do
		local outcome = QuestFlow.apply(progress, signal[1], signal[2])
		if outcome.accepted then
			progress = outcome.progress
			total.xp += outcome.reward.xp
			total.ecus += outcome.reward.ecus
		else
			refused += 1
		end
	end
	return progress, total, refused
end

return function()
	describe("tutoriel complet avec les évènements des services", function()
		it("chaque étape se valide par son évènement réel, dans l'ordre", function()
			local progress = newProgress(1)
			local expected = { xp = 0, ecus = 0 }
			local got = { xp = 0, ecus = 0 }
			for _, step in TutorialData.steps do
				local before = QuestFlow.view(progress).tutorial.step
				if step.optional ~= true then
					expect(before ~= nil).to.equal(true)
					expect(before.id).to.equal(step.id)
				end
				local total
				progress, total = apply(progress, realEvent(step))
				got.xp += total.xp
				got.ecus += total.ecus
				if step.reward ~= nil then
					expected.xp += step.reward.xp or 0
					expected.ecus += step.reward.ecus or 0
				end
			end
			expect(QuestFlow.view(progress).tutorial.finished).to.equal(true)
			expect(got.xp).to.equal(expected.xp)
			expect(got.ecus).to.equal(expected.ecus)
		end)

		it("rejouer les mêmes évènements n'accorde plus rien", function()
			local progress = newProgress(1)
			for _, step in TutorialData.steps do
				progress = apply(progress, realEvent(step))
			end
			local replay = { xp = 0, ecus = 0 }
			for _, step in TutorialData.steps do
				local total
				progress, total = apply(progress, realEvent(step))
				replay.xp += total.xp
				replay.ecus += total.ecus
			end
			expect(replay.xp).to.equal(0)
			expect(replay.ecus).to.equal(0)
		end)

		it(
			"les gestes d'interface du remote TutorialSignal sont des déclencheurs connus",
			function()
				for _, name in { "cameraMoved", "inventoryOpened", "mapOpened" } do
					local found = false
					for _, step in TutorialData.steps do
						found = found or step.trigger == name
					end
					expect(found).to.equal(true)
				end
			end
		)

		it("un évènement hors ordre ne valide pas l'étape en cours", function()
			local progress = newProgress(1)
			local after = apply(progress, direct("mapOpened"))
			expect(QuestFlow.view(after).tutorial.step.id).to.equal("deplacement")
		end)
	end)

	describe("premier chapitre après le tutoriel, évènements de services", function()
		it("se termine avec ses récompenses sans que le tutoriel ne les double", function()
			local progress = newProgress(1)
			for _, step in TutorialData.steps do
				progress = apply(progress, realEvent(step))
			end
			local steps = {
				service("npcConversation", { target = "anse_aux_mouettes_maitre_guilde" }),
				service("npcConversation", { target = "anse_aux_mouettes_forgeron" }),
				direct("reach", { target = "brechemoulin" }),
				direct("level", { level = 4 }),
				direct("reach", { target = "brechemoulin" }),
				service("npcConversation", { target = "brechemoulin_depart_garde" }),
				service("resourceGathered", { target = "fer_brut", kind = "minerai", amount = 6 }),
				direct(
					"deliver",
					{ target = "brechemoulin_depart_garde", item = "fer_brut", amount = 6 }
				),
				direct("level", { level = 7 }),
				service("itemCrafted", { target = "lingot_fer", amount = 2 }),
				service("monsterKilled", { target = "zone_rives" }),
				service("monsterKilled", { target = "zone_rives" }),
				service("monsterKilled", { target = "zone_rives" }),
				service("monsterKilled", { target = "zone_rives" }),
				service("monsterKilled", { target = "zone_rives" }),
				service("monsterKilled", { target = "zone_rives" }),
				service("monsterKilled", { target = "zone_rives" }),
				service("monsterKilled", { target = "zone_rives" }),
			}
			local chapterXp = 0
			for _, signals in steps do
				local outcome
				for _, signal in signals do
					outcome = QuestFlow.apply(progress, signal[1], signal[2])
					if outcome.accepted then
						progress = outcome.progress
						for _, message in outcome.messages do
							if string.find(message, "Quête terminée", 1, true) ~= nil then
								chapterXp += outcome.reward.xp
							end
						end
					end
				end
			end
			for _, id in { "prologue_port", "prologue_route", "prologue_fer", "prologue_lingots" } do
				expect(progress.mainQuest.done[id]).to.equal(true)
			end
			-- 100 + 180 + 260 + 400 : récompense de chacune des quatre quêtes.
			expect(chapterXp).to.equal(940)
		end)
	end)
end
