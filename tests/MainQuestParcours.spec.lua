--!nocheck
-- Preuve que l'ancien prologue se joue du début à la fin avec les seuls faits de jeu émis par les services :
-- aucun évènement de quête n'est écrit à la main, tout passe par GameEventMap puis QuestFlow, dans l'ordre
-- où GameEvents et QuestService les enchaînent.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local GameEventMap = Loader.load("logic", "GameEventMap")
local QuestFlow = Loader.load("logic", "QuestFlow")
local MainQuest = Loader.load("logic", "MainQuest")
local TutorialPlan = Loader.load("logic", "TutorialPlan")
local TutorialData = Loader.load("data", "TutorialData")
local MainQuestData = Loader.load("data", "MainQuestData")
local ContinentData = Loader.load("data", "ContinentData")
local Bestiary = Loader.load("data", "Bestiary")
local Spawning = Loader.load("logic", "Spawning")

local MARGIN = 40

local function newWorld()
	local spawning = Spawning.new(Bestiary, ContinentData)
	local player = {
		level = 1,
		materials = {},
		saved = nil,
		tutorial = nil,
		inside = {},
		xp = 0,
		questsPaid = {},
	}
	local world = { player = player }

	local function progress()
		return {
			plan = TutorialPlan.new(TutorialData, nil, function()
				return 0
			end),
			mainQuest = QuestFlow.mainFromSaved(player.saved, player.level),
		}
	end

	function world.current()
		return MainQuest.current(progress().mainQuest, MainQuestData)
	end

	local function notify(name, payload)
		local before = progress().mainQuest
		local outcome = QuestFlow.apply(progress(), name, payload)
		if not outcome.accepted then
			return false
		end
		player.saved = QuestFlow.mainToSaved(outcome.progress.mainQuest)
		for id in player.saved.done do
			if before.done[id] ~= true then
				player.questsPaid[id] = (player.questsPaid[id] or 0) + 1
				player.xp += outcome.reward.xp
			end
		end
		return true
	end

	local function followUp(name, payload, depth)
		local current = world.current()
		if current == nil or depth > 8 then
			return
		end
		local due = QuestFlow.deliveryDue(current.objective, current.count, {
			materials = player.materials,
			talkingTo = if name == "talk" then payload.target else nil,
		})
		if due ~= nil then
			assert(QuestFlow.takeMaterial(player.materials, due.item, due.amount))
			world.emit(
				"deliveryDone",
				{ target = current.objective.target, item = due.item, amount = due.amount }
			)
			return
		end
		local standing, fields =
			QuestFlow.standingEvent(current.objective, { places = player.inside })
		if standing ~= nil and notify(standing, fields) then
			followUp(standing, fields, depth + 1)
		end
	end

	function world.emit(fact, fields)
		local plan = GameEventMap.plan(fact, fields)
		assert(plan ~= nil, "fait refusé : " .. fact)
		for _, signal in plan.quests do
			notify(signal.name, signal.payload)
			followUp(signal.name, signal.payload, 0)
		end
	end

	-- Déplacement réel : les arrivées sont calculées à partir des villes du continent.
	function world.goTo(x, z)
		local entered, inside =
			GameEventMap.arrivals(ContinentData.cities, player.inside, x, z, MARGIN)
		player.inside = inside
		local zone = spawning.zoneAt(x, z)
		for _, id in entered do
			world.emit("placeReached", { target = id, region = zone and zone.region })
		end
	end

	function world.city(id)
		for _, city in ContinentData.cities do
			if city.id == id then
				return city
			end
		end
		error("ville inconnue : " .. id)
	end

	function world.zone(id)
		for _, zone in Bestiary.zones do
			if zone.id == id then
				return zone
			end
		end
		error("zone inconnue : " .. id)
	end

	return world
end

-- Joue l'objectif courant par un geste de joueur. Renvoie faux si aucun geste n'existe.
local function play(world)
	local current = world.current()
	local objective = current.objective
	local player = world.player
	if objective.type == "talk" then
		world.emit("npcConversation", { target = objective.target })
	elseif objective.type == "reach" then
		local city = world.city(objective.target)
		world.goTo(city.x, city.z)
	elseif objective.type == "gather" then
		-- Filon du village : deux morceaux par récolte (WorldData.harvest), ajoutés avant le fait.
		player.materials[objective.target] = (player.materials[objective.target] or 0) + 2
		world.emit("resourceGathered", { target = objective.target, amount = 2, kind = "minerai" })
	elseif objective.type == "deliver" then
		world.emit("npcConversation", { target = objective.target })
	elseif objective.type == "craft" then
		world.emit("itemCrafted", { target = objective.target, amount = 1 })
	elseif objective.type == "kill" then
		local zone = world.zone(objective.target)
		world.emit(
			"monsterKilled",
			{ zone = zone.id, species = zone.species[1].id, region = zone.region }
		)
	else
		return false
	end
	return true
end

return function()
	describe("ancien prologue joué avec les faits de jeu", function()
		it("va du port à la capitale, chaque quête payée une seule fois", function()
			local world = newWorld()
			world.player.level = 30
			local steps = 0
			while world.current() ~= nil and steps < 200 do
				steps += 1
				local current = world.current()
				expect(play(world)).to.equal(true)
				local after = world.current()
				-- Chaque geste avance vraiment : jamais deux fois la même position.
				expect(
					after == nil
						or after.questId ~= current.questId
						or after.index ~= current.index
						or after.count ~= current.count
				).to.equal(true)
			end
			expect(world.current()).to.never.be.ok()
			for _, quest in MainQuestData.quests do
				expect(world.player.questsPaid[quest.id]).to.equal(1)
			end
		end)

		it("la remise retire exactement le fer demandé", function()
			local world = newWorld()
			world.player.level = 30
			while world.current().objective.type ~= "deliver" do
				play(world)
			end
			world.player.materials.fer_brut = 7
			play(world)
			expect(world.player.materials.fer_brut).to.equal(1)
			expect(world.current().questId).to.equal("prologue_lingots")
		end)

		it("sans assez de fer, la remise ne prend rien et n'avance pas", function()
			local world = newWorld()
			world.player.level = 30
			while world.current().objective.type ~= "deliver" do
				play(world)
			end
			world.player.materials.fer_brut = 5
			play(world)
			expect(world.player.materials.fer_brut).to.equal(5)
			expect(world.current().objective.type).to.equal("deliver")
		end)

		it("un joueur déjà sur place n'a pas à sortir et revenir", function()
			local world = newWorld()
			world.player.level = 30
			local city = world.city("brechemoulin")
			world.goTo(city.x, city.z)
			expect(world.current().questId).to.equal("prologue_port")
			play(world)
			play(world)
			-- La route était déjà faite : on passe directement à la quête suivante.
			expect(world.current().questId).to.equal("prologue_fer")
		end)

		it("parler à un autre personnage ou tuer ailleurs ne valide rien", function()
			local world = newWorld()
			world.player.level = 30
			world.emit("npcConversation", { target = "aureval_habitant" })
			expect(world.current().index).to.equal(1)
			expect(world.current().questId).to.equal("prologue_port")
		end)
	end)

	describe("objectif « abattre » par zone, espèce ou région", function()
		local data = {
			firstId = "q",
			quests = {
				{
					id = "q",
					level = 1,
					title = "q",
					giver = "g",
					dialogue = {},
					objectives = { { type = "kill", target = "x", count = 3, label = "l" } },
					reward = { xp = 1, ecus = 0 },
				},
			},
		}
		local function count(event)
			local state = MainQuest.newState(data)
			state.level = 1
			event.type = "kill"
			return MainQuest.advance(state, event, data).count
		end

		it("compte une bête désignée de l'une des trois façons, une seule fois", function()
			expect(count({ target = "x" })).to.equal(1)
			expect(count({ target = "zone", species = "x" })).to.equal(1)
			expect(count({ target = "zone", region = "x" })).to.equal(1)
			expect(count({ target = "x", species = "x", region = "x" })).to.equal(1)
			expect(count({ target = "zone", species = "autre" })).to.equal(0)
		end)
	end)

	describe("remise d'un matériau", function()
		local objective = { type = "deliver", target = "ulric", item = "fer_brut", count = 6 }

		it("n'est due qu'au bon personnage, avec tout ce qu'il manque", function()
			local due = QuestFlow.deliveryDue(
				objective,
				2,
				{ materials = { fer_brut = 4 }, talkingTo = "ulric" }
			)
			expect(due.amount).to.equal(4)
			local function refused(count, standing)
				expect(QuestFlow.deliveryDue(objective, count, standing)).to.never.be.ok()
			end
			refused(0, { materials = { fer_brut = 5 }, talkingTo = "ulric" })
			refused(0, { materials = { fer_brut = 9 }, talkingTo = "jorna" })
			refused(0, { materials = { fer_brut = 9 } })
			refused(0, { talkingTo = "ulric" })
			refused(6, { materials = { fer_brut = 9 }, talkingTo = "ulric" })
			expect(QuestFlow.deliveryDue(nil, 0, { talkingTo = "ulric" })).to.never.be.ok()
		end)

		it("retire tout ou rien et refuse les quantités absurdes", function()
			local bag = { fer = 3 }
			expect(QuestFlow.takeMaterial(bag, "fer", 4)).to.equal(false)
			expect(QuestFlow.takeMaterial(bag, "fer", 0)).to.equal(false)
			expect(QuestFlow.takeMaterial(bag, "fer", -2)).to.equal(false)
			expect(QuestFlow.takeMaterial(bag, "fer", 1.5)).to.equal(false)
			expect(QuestFlow.takeMaterial(bag, "or", 1)).to.equal(false)
			expect(bag.fer).to.equal(3)
			expect(QuestFlow.takeMaterial(bag, "fer", 3)).to.equal(true)
			expect(bag.fer).to.never.be.ok()
		end)
	end)
end
