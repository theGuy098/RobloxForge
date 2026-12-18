--!nocheck
-- Tests d'intégration « progression » : un joueur simulé monte du niveau 1 au niveau 30 en chaînant les
-- VRAIS modules purs (CharacterCreation, TutorialPlan, MainQuest, Progression, Stats, Achievements,
-- Reputation, DailyReward). Horloge injectée, aucune donnée inventée : seules les données réelles
-- (ProgressionData, TutorialData, MainQuestData, AchievementData, ReputationData, Bestiary) sont lues.

local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local CharacterCreation = Loader.load("logic", "CharacterCreation")
local TutorialPlan = Loader.load("logic", "TutorialPlan")
local MainQuest = Loader.load("logic", "MainQuest")
local Progression = Loader.load("logic", "Progression")
local Stats = Loader.load("logic", "Stats")
local Achievements = Loader.load("logic", "Achievements")
local Reputation = Loader.load("logic", "Reputation")
local DailyReward = Loader.load("logic", "DailyReward")
local ProgressionData = Loader.load("data", "ProgressionData")
local PlayerDefaults = Loader.load("data", "PlayerDefaults")
local TutorialData = Loader.load("data", "TutorialData")
local MainQuestData = Loader.load("data", "MainQuestData")
local AchievementData = Loader.load("data", "AchievementData")
local ReputationData = Loader.load("data", "ReputationData")
local ClassData = Loader.load("data", "ClassData")
local Bestiary = Loader.load("data", "Bestiary")
local GatherData = Loader.load("data", "GatherData")

local DAY = DailyReward.SECONDS_PER_DAY
local STAT_NAMES = ProgressionData.stats.names

-- Catalogue de références réelles pour valider les succès (boss, zones, sources de matériaux).
local function realCatalog()
	local bossIds, zoneIds, sources = {}, {}, {}
	for _, zone in Bestiary.zones do
		zoneIds[zone.id] = true
		for _, boss in zone.bosses or {} do
			bossIds[boss.id] = true
		end
	end
	for _, kind in GatherData.kinds do
		sources[kind.source] = true
	end
	return { bossIds = bossIds, zoneIds = zoneIds, sources = sources }
end

-- Profil de départ réel : valeurs de PlayerDefaults, stats à leur point de départ.
local function newPlayer()
	local stats = {}
	for _, name in STAT_NAMES do
		stats[name] = ProgressionData.stats.startingPointsPerStat
	end
	return {
		level = PlayerDefaults.startingLevel,
		xp = 0,
		-- Points libres au niveau de départ : pointsPerLevel x niveau (les points de stat de départ sont déjà dans stats).
		unspentPoints = ProgressionData.stats.pointsPerLevel * PlayerDefaults.startingLevel,
		stats = stats,
		ecus = 500,
	}
end

local function copy(value)
	if type(value) ~= "table" then
		return value
	end
	local result = {}
	for key, inner in value do
		result[key] = copy(inner)
	end
	return result
end

local curve = Progression.new(ProgressionData.xp)
local stats =
	Stats.new(ProgressionData.stats, ProgressionData.advancements, ProgressionData.economy)

-- Répartit les points libres sur la stat la plus basse qui n'a pas atteint son plafond.
local function spendPoints(player)
	while player.unspentPoints > 0 do
		local cap = stats.maxPointsPerStat(player.level)
		local best = nil
		for _, name in STAT_NAMES do
			if
				player.stats[name] < cap
				and (best == nil or player.stats[name] < player.stats[best])
			then
				best = name
			end
		end
		if best == nil then
			break
		end
		local ok = stats.allocate(player, best, 1)
		assert(ok, "allocation refusée alors que le plafond n'est pas atteint")
	end
end

local function sumStats(player)
	local total = 0
	for _, name in STAT_NAMES do
		total += player.stats[name]
	end
	return total
end

-- Données de tutoriel réelles, avec une horloge contrôlable.
local function tutorialClock(start)
	local clock = { now = start }
	return clock, function()
		return clock.now
	end
end

return function()
	describe("Création de personnage -> tutoriel -> quête principale", function()
		it(
			"chaque personnage de départ (défaut ou aléatoire) passe la validation, pour 200 graines",
			function()
				for seed = 1, 200 do
					local defaults = CharacterCreation.defaults(seed)
					local randomized = CharacterCreation.randomize(seed)
					local okDefault, errorsDefault = CharacterCreation.validate(defaults)
					local okRandom, errorsRandom = CharacterCreation.validate(randomized)
					expect(okDefault).to.equal(true)
					expect(#errorsDefault).to.equal(0)
					expect(okRandom).to.equal(true)
					expect(#errorsRandom).to.equal(0)
				end
				-- Déterminisme : une même graine redonne exactement le même personnage.
				expect(CharacterCreation.randomize(77).classId).to.equal(
					CharacterCreation.randomize(77).classId
				)
				expect(CharacterCreation.randomize(77).look.theme).to.equal(
					CharacterCreation.randomize(77).look.theme
				)
			end
		)

		it("refuse une classe rare à la création et un nom réservé ou trop court", function()
			local rareClass = nil
			for _, def in ClassData.classes do
				if def.rarity ~= "commune" then
					rareClass = def.id
					break
				end
			end
			expect(rareClass ~= nil).to.equal(true)
			local choices = CharacterCreation.defaults(3)
			choices.classId = rareClass
			local okRare, problems = CharacterCreation.validate(choices)
			expect(okRare).to.equal(false)
			expect(problems[1].code).to.equal("class_not_startable")

			local short = CharacterCreation.defaults(3)
			short.name = "Al"
			local okShort, shortProblems = CharacterCreation.validate(short)
			expect(okShort).to.equal(false)
			expect(shortProblems[1].field).to.equal("name")
		end)

		it(
			"le tutoriel réel est valide et se termine quand chaque événement attendu arrive",
			function()
				expect(#TutorialPlan.validate(TutorialData)).to.equal(0)
				local clock, now = tutorialClock(0)
				local plan = TutorialPlan.new(TutorialData, nil, now)
				local totalXp, totalEcus = 0, 0
				local expectedXp = 0
				for _, step in TutorialData.steps do
					expectedXp += step.reward.xp
					clock.now += 5
					local result = plan:onEvent(step.trigger, { target = step.target })
					if result.reward ~= nil then
						totalXp += result.reward.xp
						totalEcus += result.reward.ecus
					end
				end
				expect(plan:isFinished()).to.equal(true)
				expect(plan:current()).to.equal(nil)
				-- Chaque étape n'est récompensée qu'une fois : la somme correspond aux données.
				expect(totalXp).to.equal(expectedXp)
				expect(totalEcus > 0).to.equal(true)
			end
		)

		it(
			"indice après 90 s, bouton « passer » après 180 s, et saut permanent du tutoriel",
			function()
				local clock, now = tutorialClock(1000)
				local plan = TutorialPlan.new(TutorialData, nil, now)
				expect(plan:status().stage).to.equal(0)
				clock.now += TutorialData.hintAfterSeconds
				local hinted = plan:status()
				expect(hinted.stage).to.equal(1)
				expect(hinted.hint).to.equal(plan:current().hint)
				expect(hinted.canSkipStep).to.equal(false)
				local refused, reason = plan:skipStep()
				expect(refused).to.equal(false)
				expect(reason).to.equal("not_yet")

				clock.now += TutorialData.skipAfterSeconds - TutorialData.hintAfterSeconds
				local skippable = plan:status()
				expect(skippable.stage).to.equal(2)
				expect(skippable.canSkipStep).to.equal(true)
				local firstId = plan:current().id
				expect(plan:skipStep()).to.equal(true)
				expect(plan:current().id ~= firstId).to.equal(true)

				plan:skip()
				expect(plan:isSkipped()).to.equal(true)
				expect(plan:isFinished()).to.equal(true)
				-- Un événement arrivé après le saut ne relance pas le tutoriel.
				local after = plan:onEvent("moved", nil)
				expect(after.finished).to.equal(true)
				expect(after.nextStep).to.equal(nil)
			end
		)

		it(
			"l'état sauvegardé reprend exactement la même étape, et une étape retirée ne bloque rien",
			function()
				local _, now = tutorialClock(0)
				local plan = TutorialPlan.new(TutorialData, nil, now)
				local half = math.floor(#TutorialData.steps / 2)
				for index = 1, half do
					local step = TutorialData.steps[index]
					plan:onEvent(step.trigger, { target = step.target })
				end
				local saved = plan:serialize()
				local restored = TutorialPlan.new(TutorialData, saved, now)
				expect(restored:current().id).to.equal(plan:current().id)
				expect(restored:isFinished()).to.equal(plan:isFinished())
				-- Une étape inconnue des données, dans la sauvegarde, est ignorée sans erreur.
				local polluted = copy(saved)
				polluted.done.etape_supprimee = true
				local tolerant = TutorialPlan.new(TutorialData, polluted, now)
				expect(tolerant:current().id).to.equal(plan:current().id)
			end
		)

		it(
			"la chaîne de la quête principale mène au bout du prologue avec les bons événements",
			function()
				expect(#MainQuest.validate(MainQuestData, nil)).to.equal(0)
				local state = MainQuest.newState(MainQuestData)
				local questsDone = {}
				local guard = 0
				while state.current ~= nil do
					guard += 1
					expect(guard < 500).to.equal(true)
					local current = MainQuest.current(state, MainQuestData)
					expect(current ~= nil).to.equal(true)
					-- Le joueur atteint le niveau requis avant de commencer la quête.
					local quest = MainQuest.find(current.questId, MainQuestData)
					local _levelChanges
					state, _levelChanges = MainQuest.advance(
						state,
						{ type = "level", level = quest.level },
						MainQuestData
					)
					local objective = current.objective
					local event = {
						type = objective.type,
						target = objective.target,
						item = objective.item,
						amount = current.required - current.count,
					}
					local changes
					state, changes = MainQuest.advance(state, event, MainQuestData)
					-- Dernier objectif de la quête : la quête se termine ; sinon l'objectif suivant commence.
					local last = changes[#changes]
					if current.index == current.total then
						expect(changes[#changes - 1].kind).to.equal("questDone")
						expect(last.kind == "questStarted" or last.kind == "chapterDone").to.equal(
							true
						)
						table.insert(questsDone, current.questId)
						expect(changes[#changes - 1].reward.xp > 0).to.equal(true)
					else
						expect(last.kind).to.equal("objectiveDone")
					end
				end
				expect(#questsDone).to.equal(#MainQuestData.quests)
				for _, quest in MainQuestData.quests do
					expect(MainQuest.isDone(state, quest.id)).to.equal(true)
				end
				expect(MainQuest.current(state, MainQuestData)).to.equal(nil)
			end
		)

		it(
			"un objectif ne progresse pas tant que le niveau du joueur est sous celui de la quête",
			function()
				local locked = nil
				for _, quest in MainQuestData.quests do
					if quest.level > 1 then
						locked = quest
						break
					end
				end
				if locked == nil then
					-- Toutes les quêtes du prologue sont de niveau 1 : rien à verrouiller, le test est sans objet.
					return
				end
				local state = MainQuest.newState(MainQuestData)
				state.current = locked.id
				state.index = 1
				local objective = locked.objectives[1]
				local nextState, changes = MainQuest.advance(state, {
					type = objective.type,
					target = objective.target,
					item = objective.item,
				}, MainQuestData)
				expect(changes[1].kind).to.equal("locked")
				expect(nextState.count).to.equal(0)
			end
		)
	end)

	describe("Progression : niveau 1 -> 30 sur données réelles", function()
		it("la courbe d'XP est strictement croissante de niveau en niveau", function()
			local previous = 0
			for level = 1, 30 do
				local required = curve.xpRequired(level)
				expect(required > previous).to.equal(true)
				previous = required
			end
		end)

		it(
			"un joueur qui tue des monstres de son niveau monte jusqu'au niveau 30 sans incohérence",
			function()
				local player = newPlayer()
				spendPoints(player)
				expect(player.unspentPoints).to.equal(0)
				local kills = 0
				while player.level < 30 do
					kills += 1
					expect(kills < 20000).to.equal(true)
					local before = { level = player.level, xp = player.xp }
					local gained = curve.monsterXp(player.level, player.level)
					expect(gained >= 1).to.equal(true)
					local result = curve.applyXp(player.level, player.xp, gained)
					-- L'XP ne recule jamais : niveau puis XP sont croissants.
					expect(result.level >= before.level).to.equal(true)
					if result.level == before.level then
						expect(result.xp >= before.xp).to.equal(true)
					end
					expect(result.levelsGained).to.equal(result.level - before.level)
					expect(result.xp >= 0).to.equal(true)
					expect(result.xp < curve.xpRequired(result.level)).to.equal(true)
					player.level = result.level
					player.xp = result.xp
					if result.levelsGained > 0 then
						player.unspentPoints += ProgressionData.stats.pointsPerLevel * result.levelsGained
						spendPoints(player)
					end
					-- Invariant : points dépensés + points libres = points totaux du niveau.
					expect(sumStats(player) + player.unspentPoints).to.equal(
						stats.totalPoints(player.level)
					)
					for _, name in STAT_NAMES do
						expect(player.stats[name] <= stats.maxPointsPerStat(player.level)).to.equal(
							true
						)
					end
				end
				expect(player.level).to.equal(30)
				expect(kills > 100).to.equal(true)
			end
		)

		it(
			"une seule récompense d'XP énorme ne fait monter qu'un nombre borné de niveaux",
			function()
				local result = curve.applyXp(1, 0, 1e15)
				expect(result.levelsGained <= 500).to.equal(true)
				expect(result.xp >= 0).to.equal(true)
				expect(result.xp < curve.xpRequired(result.level)).to.equal(true)
			end
		)

		it("la réattribution coûte des écus et rend exactement les points dépensés", function()
			local player = newPlayer()
			player.level = 10
			player.unspentPoints = stats.totalPoints(10) - sumStats(player)
			spendPoints(player)
			local before = sumStats(player) + player.unspentPoints
			local cost = stats.respecCost(player.level, false)
			expect(cost > 0).to.equal(true)
			-- Pas assez d'écus : refus, aucun changement.
			player.ecus = cost - 1
			local ok, reason = stats.respec(player, nil)
			expect(ok).to.equal(false)
			expect(reason).to.equal("not_enough_ecus")
			expect(player.ecus).to.equal(cost - 1)

			player.ecus = cost + 10
			local done, _, paid = stats.respec(player, nil)
			expect(done).to.equal(true)
			expect(paid).to.equal(cost)
			expect(player.ecus).to.equal(10)
			-- Les points de départ restent acquis ; les autres reviennent en points libres.
			for _, name in STAT_NAMES do
				expect(player.stats[name]).to.equal(ProgressionData.stats.startingPointsPerStat)
			end
			expect(sumStats(player) + player.unspentPoints).to.equal(before)
			-- Rien à réattribuer une seconde fois : même avec des écus, aucun coût n'est prélevé.
			player.ecus = cost + 10
			local again, nothing = stats.respec(player, nil)
			expect(player.ecus).to.equal(cost + 10)
			expect(again).to.equal(false)
			expect(nothing).to.equal("nothing_to_reset")
		end)

		it(
			"un avancement tous les 100 niveaux renforce la stat de sa rotation, sans toucher les autres",
			function()
				expect(stats.advancementCount(99)).to.equal(0)
				expect(stats.advancementCount(100)).to.equal(1)
				expect(stats.advancementCount(200)).to.equal(2)
				expect(stats.advancementStat(1)).to.equal(ProgressionData.advancements.rotation[1])
				expect(stats.advancementBonus(1)).to.equal(ProgressionData.advancements.startBonus)
				local boosted = stats.advancementStat(1)
				local other = stats.advancementStat(2)
				expect(stats.advancementMultiplier(100, boosted) > 1).to.equal(true)
				expect(stats.advancementMultiplier(100, other)).to.equal(1)
				expect(stats.effectiveValue(100, boosted, 10) > stats.statValue(100, 10)).to.equal(
					true
				)
			end
		)
	end)

	describe("Succès, réputation et récompense quotidienne", function()
		it(
			"un succès se débloque une seule fois, et son palier de bronze rapporte ses écus",
			function()
				local ach = Achievements.new(AchievementData, nil)
				local firstUnlocks = nil
				for _ = 1, 10 do
					local unlocks, reason = ach:record("monsters_killed", 1)
					expect(reason).to.equal(nil)
					if #unlocks > 0 then
						firstUnlocks = unlocks
					end
				end
				expect(firstUnlocks ~= nil).to.equal(true)
				expect(firstUnlocks[1].id).to.equal("premier_sang")
				expect(firstUnlocks[1].tier).to.equal("bronze")
				expect(firstUnlocks[1].ecus).to.equal(100)
				local again = ach:record("monsters_killed", 1)
				expect(#again).to.equal(0)
				expect(ach:progress("premier_sang").tiersUnlocked).to.equal(1)
			end
		)

		it(
			"un montant est plafonné par événement, et une métrique inconnue est signalée",
			function()
				local ach = Achievements.new(AchievementData, nil, { maxPerEvent = 5 })
				local unlocks = ach:record("monsters_killed", 1000)
				expect(#unlocks).to.equal(0)
				expect(ach:progress("premier_sang").current).to.equal(5)
				unlocks = ach:record("monsters_killed", 5)
				expect(unlocks[1].id).to.equal("premier_sang")
				local _, reason = ach:record("metrique_fantome", 1)
				expect(reason).to.equal("unknown_metric")
				local _, badAmount = ach:record("monsters_killed", 1.5)
				expect(badAmount).to.equal("amount_invalid")
			end
		)

		it(
			"la sauvegarde des succès reprend la même progression, et les cases corrompues repartent à 0",
			function()
				local ach = Achievements.new(AchievementData, nil)
				ach:record("monsters_killed", 42)
				ach:record("boss_killed", 1, "vieux_crabe_roi")
				local saved = ach:serialize()
				local restored = Achievements.new(AchievementData, saved)
				for _, def in AchievementData.achievements do
					local a = ach:progress(def.id)
					local b = restored:progress(def.id)
					expect(b.current).to.equal(a.current)
					expect(b.tiersUnlocked).to.equal(a.tiersUnlocked)
				end
				-- Sauvegarde abîmée : négatif, décimal, texte, ou absent : tout revient à zéro sans erreur.
				local corrupted = Achievements.new(AchievementData, { -5, 1.5, "x" })
				expect(corrupted:progress(AchievementData.achievements[1].id).current).to.equal(0)
				expect(corrupted:progress(AchievementData.achievements[2].id).current).to.equal(0)
				expect(corrupted:progress(AchievementData.achievements[3].id).current).to.equal(0)
				-- Les données réelles référencent des boss et des zones existants.
				expect(#Achievements.validate(AchievementData, realCatalog())).to.equal(0)
			end
		)

		it(
			"la réputation plafonne les gains par jour et se remet à zéro le lendemain",
			function()
				local state = {}
				local now = 10 * DAY + 100
				local total = 0
				for _ = 1, 6 do
					local nextState, applied =
						Reputation.gain(ReputationData, state, "brechemoulin", "quest", now)
					expect(applied).to.equal(ReputationData.gains.quest)
					total += applied
					state = nextState
				end
				expect(total).to.equal(ReputationData.dailyGainCap)
				local capped, appliedCap, reason =
					Reputation.gain(ReputationData, state, "brechemoulin", "quest", now)
				expect(appliedCap).to.equal(0)
				expect(reason).to.equal("daily_cap")
				expect(capped).to.equal(state)
				-- Une autre ville a son propre plafond.
				local _, appliedOther =
					Reputation.gain(ReputationData, state, "hautepine", "quest", now)
				expect(appliedOther).to.equal(ReputationData.gains.quest)
				-- Le lendemain, le compteur repart.
				local tomorrow, appliedTomorrow =
					Reputation.gain(ReputationData, state, "brechemoulin", "quest", now + DAY)
				expect(appliedTomorrow).to.equal(ReputationData.gains.quest)
				expect(Reputation.points(tomorrow, "brechemoulin")).to.equal(
					Reputation.points(state, "brechemoulin") + 25
				)
			end
		)

		it(
			"les rangs, remises et offres exclusives suivent les seuils, et les points ne dépassent jamais le maximum",
			function()
				expect(Reputation.rank(ReputationData, 0).id).to.equal("inconnu")
				expect(Reputation.rank(ReputationData, 99).id).to.equal("inconnu")
				expect(Reputation.rank(ReputationData, 100).id).to.equal("connu")
				expect(Reputation.discount(ReputationData, 300)).to.equal(0.05)
				expect(table.find(Reputation.exclusiveOffers(ReputationData, 300), "festin") ~= nil).to.equal(
					true
				)
				expect(table.find(Reputation.exclusiveOffers(ReputationData, 99), "festin") == nil).to.equal(
					true
				)

				-- Des dizaines de jours de gains maximaux : les points saturent exactement au plafond.
				local state = {}
				for day = 0, 40 do
					for _ = 1, 10 do
						state = Reputation.gain(
							ReputationData,
							state,
							"cruxmont",
							"quest",
							day * DAY + 1
						)
					end
				end
				expect(Reputation.points(state, "cruxmont")).to.equal(ReputationData.maxPoints)
				expect(Reputation.rank(ReputationData, Reputation.points(state, "cruxmont")).id).to.equal(
					"allie"
				)
			end
		)

		it(
			"une perte ne fait jamais passer la réputation sous zéro, et reste plafonnée par jour",
			function()
				-- 10 points seulement : la perte de 30 est ramenée à 10, et le solde reste à zéro.
				local poor = Reputation.gain(ReputationData, {}, "aureval", "delivery", 0)
				local floored, appliedFloor =
					Reputation.loss(ReputationData, poor, "aureval", "thief_caught", 0)
				expect(appliedFloor).to.equal(10)
				expect(Reputation.points(floored, "aureval")).to.equal(0)

				-- Solde de 150 (plafond quotidien de gain) : deux pertes de 30 passent, la troisième est plafonnée.
				local rich = {}
				for _ = 1, 6 do
					rich = Reputation.gain(ReputationData, rich, "aureval", "quest", 0)
				end
				local afterOne, first =
					Reputation.loss(ReputationData, rich, "aureval", "thief_caught", 0)
				local afterTwo, second =
					Reputation.loss(ReputationData, afterOne, "aureval", "thief_caught", 0)
				expect(first).to.equal(30)
				expect(second).to.equal(30)
				local _, third, reason =
					Reputation.loss(ReputationData, afterTwo, "aureval", "thief_caught", 0)
				expect(third).to.equal(0)
				expect(reason).to.equal("daily_cap")
				local _, _, unknown =
					Reputation.loss(ReputationData, afterTwo, "aureval", "source_inventee", 0)
				expect(unknown).to.equal("source_unknown")
				local _, _, badTime =
					Reputation.gain(ReputationData, afterTwo, "aureval", "quest", -1)
				expect(badTime).to.equal("time_invalid")
			end
		)

		it(
			"sur 30 jours de connexion régulière, la récompense quotidienne suit le cycle de 7 jours",
			function()
				local state = DailyReward.initialState()
				local defaults = DailyReward.DEFAULT_REWARDS
				for day = 0, 29 do
					local reward, nextState, info = DailyReward.claim(state, day * DAY + 60, nil)
					expect(info.status).to.equal("claimed")
					expect(info.streak).to.equal(day + 1)
					expect(reward ~= nil).to.equal(true)
					expect(reward.ecus).to.equal(defaults[(day % 7) + 1].ecus)
					state = nextState
				end
			end
		)

		it(
			"un jour manqué recule la série d'un cran, une horloge qui recule est refusée sans rien changer",
			function()
				local state = DailyReward.initialState()
				local _, s1 = DailyReward.claim(state, 0, nil)
				local _, s2 = DailyReward.claim(s1, DAY, nil)
				local _, s3 = DailyReward.claim(s2, 2 * DAY, nil)
				expect(s3.streak).to.equal(3)
				-- Deux jours sautés : la série recule d'un cran seulement, elle ne retombe pas à zéro.
				local _, afterGap, gapInfo = DailyReward.claim(s3, 5 * DAY, nil)
				expect(gapInfo.streak).to.equal(2)
				-- Une réclamation le même jour ne donne rien.
				local none, sameState, same = DailyReward.claim(afterGap, 5 * DAY + 10, nil)
				expect(none).to.equal(nil)
				expect(same.status).to.equal("alreadyClaimed")
				expect(sameState.lastClaimDay).to.equal(afterGap.lastClaimDay)
				expect(sameState.streak).to.equal(afterGap.streak)
				-- Horloge reculée : refus, état intact.
				local back, backState, backInfo = DailyReward.claim(afterGap, 1 * DAY, nil)
				expect(back).to.equal(nil)
				expect(backInfo.status).to.equal("clockBackwards")
				expect(backState.lastClaimDay).to.equal(afterGap.lastClaimDay)
				local _, _, invalid = DailyReward.claim(afterGap, -10, nil)
				expect(invalid.status).to.equal("invalidTime")
			end
		)
	end)

	describe("Joueur complet : création, tutoriel, quête et succès en une chaîne", function()
		it(
			"un personnage créé, tutorialisé et ayant fini la première quête garde des succès cohérents",
			function()
				local choices = CharacterCreation.randomize(12)
				expect(CharacterCreation.validate(choices)).to.equal(true)
				local _, now = tutorialClock(0)
				local plan = TutorialPlan.new(TutorialData, nil, now)
				for _, step in TutorialData.steps do
					plan:onEvent(step.trigger, { target = step.target })
				end
				expect(plan:isFinished()).to.equal(true)
				local ach = Achievements.new(AchievementData, nil)
				local unlocked = 0
				for _ = 1, 10 do
					local unlocks = ach:record("monsters_killed", 1)
					unlocked += #unlocks
				end
				expect(unlocked).to.equal(1)
				local summary = ach:summary()
				expect(summary.total).to.equal(#AchievementData.achievements)
				expect(summary.tiersUnlocked >= 1).to.equal(true)
			end
		)
	end)
end
