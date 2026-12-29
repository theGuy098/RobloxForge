--!nocheck
-- Moteur de l'histoire sur un petit récit d'essai : objectifs, embranchements, reprise, abus.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local StoryFlow = Loader.load("logic", "StoryFlow")

local function quest(id, level, objectives, more)
	local result = {
		id = id,
		chapter = string.sub(id, 1, 2),
		title = "t_" .. id,
		level = level,
		objectives = objectives,
		reward = { xp = 10, ecus = 1 },
	}
	for key, value in more or {} do
		result[key] = value
	end
	return result
end

local function storyOf(quests, scenes, points)
	local story =
		{ quests = quests, byId = {}, order = {}, scenes = scenes or {}, points = points or {} }
	for index, item in quests do
		story.byId[item.id] = item
		story.order[item.id] = index
	end
	return story
end

local POINTS = { p1 = {}, p2 = {}, p3 = {}, autel = {} }

local function small()
	return storyOf({
		quest("c0_a", 1, {
			{ type = "kill", target = "rives", also = { "gelatin" }, count = 2, label = "l" },
			{ type = "interact", target = "p1", path = { "p1", "p2", "p3" }, label = "l" },
			{ type = "escort", target = "char", path = { "p1", "p2" }, label = "l" },
		}),
		quest("c0_b", 1, {
			{ type = "choose", target = "choix", scene = "s", at = "pnj", label = "l" },
			{ type = "talk", target = "x", when = { "flag:choix=a" }, label = "l" },
			{ type = "talk", target = "y", when = { "flag:choix=b" }, label = "l" },
		}),
		quest("c0_c", 1, { { type = "reach", target = "z", label = "l" } }, {
			when = { "flag:choix=b" },
		}),
		quest("c1_a", 5, {
			{
				type = "dungeon",
				target = "cave",
				standIn = { type = "kill", target = "*", count = 3 },
				label = "l",
			},
		}),
		quest("c2_a", 6, { { type = "talk", target = "x", label = "l" } }, { coming = true }),
	}, { s = { npcId = "pnj" } }, POINTS)
end

local function kinds(changes)
	local list = {}
	for _, change in changes do
		table.insert(list, change.kind)
	end
	return table.concat(list, ",")
end

return function()
	local story = small()
	local ctx = { level = 1, flags = {} }
	local function feed(state, event, context)
		return StoryFlow.advance(story, state, event, context or ctx)
	end
	local function at(id, index, count, done)
		return StoryFlow.load(
			story,
			{ current = id, index = index or 1, count = count or 0, done = done or {} }
		)
	end

	describe("StoryFlow - objectifs", function()
		it("part de la première quête quand le profil est vide", function()
			for _, saved in { false, {}, { index = 0, count = 0, done = {} } } do
				local state = StoryFlow.load(story, saved or nil)
				expect(state.current).to.equal("c0_a")
				expect(state.index).to.equal(1)
			end
		end)
		it("compte une bête par zone, espèce ou région, une seule fois", function()
			local state = at("c0_a")
			state = feed(state, { type = "kill", target = "rives", species = "gelatin" })
			expect(state.count).to.equal(1)
			state = feed(state, { type = "kill", target = "foret", species = "loup" })
			expect(state.count).to.equal(1)
			state = feed(state, { type = "kill", species = "gelatin", amount = 50 })
			expect(state.index).to.equal(2)
		end)
		it("fait toucher les points dans l'ordre", function()
			local state = at("c0_a", 2)
			local same, _, moved = feed(state, { type = "interact", target = "p2" })
			expect(moved).to.equal(false)
			expect(same.count).to.equal(0)
			for _, id in { "p1", "p2", "p3" } do
				state = feed(state, { type = "interact", target = id })
			end
			expect(state.index).to.equal(3)
		end)
		it("fait franchir les étapes d'une escorte dans l'ordre", function()
			local state = at("c0_a", 3)
			expect(StoryFlow.required(story.quests[1].objectives[3])).to.equal(2)
			state = feed(state, { type = "escort", target = "char", value = "p2" })
			expect(state.count).to.equal(0)
			state = feed(state, { type = "escort", target = "char", value = "p1" })
			local ended, changes = feed(state, { type = "escort", target = "char", value = "p2" })
			expect(ended.current).to.equal("c0_b")
			expect(kinds(changes)).to.equal("objectiveDone,questDone,questStarted")
		end)
		it("remplace un donjon absent par une chasse, ou l'accepte d'un coup", function()
			local high = { level = 9, flags = {} }
			local state = at("c1_a")
			local once = feed(state, { type = "kill", target = "nimporte" }, high)
			expect(once.count).to.equal(1)
			local ended = feed(state, { type = "dungeon", target = "cave" }, high)
			expect(ended.done.c1_a).to.equal(true)
			local other = feed(state, { type = "dungeon", target = "autre" }, high)
			expect(other.done.c1_a).to.equal(nil)
		end)
		it("n'écrit jamais dans l'état reçu", function()
			local state = at("c0_a")
			feed(state, { type = "kill", target = "rives" })
			expect(state.count).to.equal(0)
		end)
	end)

	describe("StoryFlow - choix et embranchements", function()
		it("ne rejoue pas l'objectif de choix quand le drapeau est posé", function()
			local state = at("c0_b")
			local result = feed(state, { type = "choose", target = "choix" })
			expect(result.index).to.equal(1) -- l'évènement seul ne suffit pas : il faut le drapeau
			result = feed(state, nil, { level = 1, flags = { choix = "a" } })
			expect(result.index).to.equal(2)
		end)
		it("prend la bonne branche et rejoint le tronc", function()
			local a = { level = 9, flags = { choix = "a" } }
			local state = feed(at("c0_b"), nil, a)
			local _changes
			state, changes = feed(state, { type = "talk", target = "x" }, a)
			expect(state.current).to.equal("c1_a") -- c0_c est réservée à « b »
			expect(state.done.c0_c).to.equal(nil)
			local b = { level = 9, flags = { choix = "b" } }
			state = feed(at("c0_b"), nil, b)
			expect(state.index).to.equal(3)
			state = feed(state, { type = "talk", target = "y" }, b)
			expect(state.current).to.equal("c0_c")
		end)
		it("signale la fin du chapitre", function()
			local high = { level = 9, flags = {} }
			local _, changes = feed(at("c1_a"), { type = "dungeon", target = "cave" }, high)
			expect(kinds(changes)).to.equal("objectiveDone,questDone,chapterDone,questStarted")
		end)
	end)

	describe("StoryFlow - verrous et abus", function()
		it("n'avance pas sous le niveau demandé", function()
			local state, _, moved = feed(at("c1_a"), { type = "dungeon", target = "cave" })
			expect(moved).to.equal(false)
			local now = StoryFlow.current(story, state, ctx)
			expect(now.locked).to.equal(true)
			expect(now.objective).to.equal(nil)
		end)
		it("s'arrête devant une quête pas encore écrite", function()
			local high = { level = 50, flags = {} }
			local state, changes, moved = feed(at("c2_a"), { type = "talk", target = "x" }, high)
			expect(moved).to.equal(false)
			expect(#changes).to.equal(0)
			expect(StoryFlow.current(story, state, high).coming).to.equal(true)
		end)
		it("répare un avancement abîmé", function()
			for _, saved in
				{
					{ current = "inconnue", index = 7, count = 3, done = {} },
					{ current = 12, index = "x", count = 0 / 0, done = 4 },
					{ current = "c0_a", index = 0 / 0, count = -5, done = { [3] = true, x = 2 } },
				}
			do
				local state = StoryFlow.load(story, saved)
				expect(state.current).to.equal("c0_a")
				expect(state.index).to.equal(1)
				expect(state.count).to.equal(0)
			end
			expect(StoryFlow.load(story, { current = "c0_a", index = 99 }).index).to.equal(4)
			expect(StoryFlow.load(story, { current = "c0_a", index = 1, count = 99 }).count).to.equal(
				1
			)
		end)
		it("ne refait jamais une quête finie et garde celles de l'ancien prologue", function()
			local state = StoryFlow.load(
				story,
				{ current = "c0_a", index = 1, count = 0, done = { c0_a = true, ancienne = true } }
			)
			expect(state.current).to.equal("c0_b")
			expect(state.done.ancienne).to.equal(true)
		end)
		it("ignore une quantité folle", function()
			for _, amount in { -3, 0 / 0, math.huge } do
				local state = feed(at("c0_a"), { type = "kill", target = "rives", amount = amount })
				expect(state.count <= 1).to.equal(true)
			end
		end)
	end)

	describe("StoryFlow - profil et affichage", function()
		it("écrit le profil seulement quand quelque chose bouge", function()
			local data = { level = 1, mainQuest = { index = 0, count = 0, done = {} } }
			local before = data.mainQuest
			local _, moved = StoryFlow.apply(story, data, { type = "talk", target = "zz" })
			-- Premier passage : l'histoire s'installe dans le profil.
			expect(moved).to.equal(false)
			expect(data.mainQuest).to.equal(before)
			_, moved = StoryFlow.apply(story, data, { type = "kill", target = "rives" })
			expect(moved).to.equal(true)
			expect(data.mainQuest.current).to.equal("c0_a")
			expect(data.mainQuest.count).to.equal(1)
		end)
		it("ouvre la scène au bon endroit seulement", function()
			local state = at("c0_b")
			expect(StoryFlow.sceneAt(story, state, ctx, "pnj")).to.equal(story.scenes.s)
			expect(StoryFlow.sceneAt(story, state, ctx, "autre")).to.equal(nil)
		end)
		it("donne le point suivant du trajet", function()
			local objective = story.quests[1].objectives[3]
			expect(StoryFlow.pointOf(story, objective, 1)).to.equal(POINTS.p2)
			expect(StoryFlow.pointOf(story, objective, 9)).to.equal(nil)
		end)
		it("ne montre au journal ni la suite ni les titres à venir", function()
			local state = at("c0_b", 1, 0, { c0_a = true })
			local entries = StoryFlow.journalEntries(story, state, ctx, function(key)
				return key
			end)
			expect(#entries).to.equal(2)
			expect(entries[1].status).to.equal("done")
			expect(entries[2].status).to.equal("active")
			local last = at("c2_a", 1, 0, {})
			expect(#StoryFlow.journalEntries(story, last, ctx, tostring)).to.equal(0)
		end)
		it("donne toujours le même secret au même joueur, et les partage bien", function()
			local seen = {}
			for id = 1000000, 1006000 do
				local value = StoryFlow.variant(id, 6)
				expect(value).to.equal(StoryFlow.variant(id, 6))
				seen[value] = (seen[value] or 0) + 1
			end
			for value = 1, 6 do
				expect((seen[value] or 0) > 700).to.equal(true)
			end
			expect(StoryFlow.variant(-5, 6) >= 1).to.equal(true)
		end)
	end)

	describe("StoryFlow - contrôle des données", function()
		it("accepte le petit récit", function()
			expect(table.concat(StoryFlow.validate(story), " ; ")).to.equal("")
		end)
		it("signale chaque défaut", function()
			local bad = storyOf({
				quest("c0_x", 3, {
					{ type = "danser", target = "x", label = "l" },
					{ type = "talk", target = "x", scene = "absente", label = "l" },
					{ type = "choose", target = "f", label = "l" },
					{ type = "interact", target = "nulle_part", label = "l" },
					{ type = "escort", target = "x", label = "l" },
					{ type = "interact", target = "p1", path = { "p1", "vide" }, label = "l" },
					{ type = "talk", target = "ailleurs", scene = "s", label = "l" },
				}, { when = { "!flag:f" } }),
				quest("c0_y", 1, {}),
			}, { s = { npcId = "pnj" } }, POINTS)
			local text = table.concat(StoryFlow.validate(bad), "\n")
			for _, expected in
				{
					"type inconnu",
					"scène absente",
					"un choix se fait",
					"point absent",
					"trajet absent",
					"étape absente",
					"se joue ailleurs",
					"son propre choix",
					"niveau plus bas",
					"aucun objectif",
				}
			do
				if string.find(text, expected, 1, true) == nil then
					error("défaut non signalé : " .. expected .. "\n" .. text)
				end
			end
		end)
	end)
end
