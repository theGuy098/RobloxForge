--!nocheck
-- Chapitre 5 : structure, monde, textes, secret, et parcours simulé de c5_01 à c5_08 dans toutes les branches.
-- Le récit est assemblé ici, sans attendre le branchement : chapitres écrits, puis quêtes rangées par chapitre
-- (le chapitre 4, écrit ou non, passe avant le 5).
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local function part(folder, name)
	if game ~= nil then
		local data =
			game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("data")
		return require(data[folder][name])
	end
	return Loader.load("data", folder .. "/" .. name)
end
local function serverPart(name)
	if game ~= nil then
		local server = game:GetService("ServerScriptService"):WaitForChild("Server")
		return require(server:WaitForChild("histoire")[name])
	end
	return (require :: any)("../src/server/histoire/" .. name)
end

local Chapitre2 = serverPart("Chapitre2")
local Chapitre3 = serverPart("Chapitre3")
local Chapitre5 = serverPart("Chapitre5")
local RecitComplet = serverPart("RecitComplet")
local Drapeaux = serverPart("Drapeaux")
local Suite = serverPart("Suite")
local Prologue = part("histoire", "Prologue")
local Chapitre1 = part("histoire", "Chapitre1")
local Base = part("histoire", "Recit")
local Lieux = part("histoire", "Lieux")
local Histoire = part("textes", "Histoire")
local StoryFlow = Loader.load("logic", "StoryFlow")
local DialogueFlow = Loader.load("logic", "DialogueFlow")
local DialogueTree = Loader.load("logic", "DialogueTree")
local GameEventMap = Loader.load("logic", "GameEventMap")
local DataSchema = Loader.load("logic", "DataSchema")
local CarteRelief = Loader.load("logic", "CarteRelief")
local Carte = Loader.load("data", "carte")
local PlayerDefaults = Loader.load("data", "PlayerDefaults")
local NpcData = Loader.load("data", "NpcData")

for _, chapitre in { Chapitre2, Chapitre3, Chapitre5 } do
	for id, centre in chapitre.centres do
		Lieux.centres[id] = centre
	end
end
local Recit =
	RecitComplet.complete(Base.build({ Prologue, Chapitre1, Chapitre2, Chapitre3, Chapitre5 }))
do
	local position = {}
	for index, quest in Recit.quests do
		position[quest] = tonumber(string.sub(quest.chapter, 2)) * 1000 + index
	end
	table.sort(Recit.quests, function(a, b)
		return position[a] < position[b]
	end)
	for index, quest in Recit.quests do
		Recit.order[quest.id] = index
	end
end

local CLASSES = {
	"epeiste",
	"pyromancien",
	"forgeron",
	"rempart",
	"assassin",
	"lancier",
	"marchand",
	"tailleur",
	"archer",
	"clerc",
	"alchimiste",
	"eclaireur",
}
local NOW = 1800000000
local schema = DataSchema.new(PlayerDefaults)

local function none(problems)
	table.sort(problems)
	if #problems > 0 then
		error(table.concat(problems, "\n"))
	end
end

local written, before = {}, {}
for _, quest in Recit.quests do
	if quest.chapter == "c5" then
		table.insert(written, quest)
	elseif #written == 0 then
		table.insert(before, quest.id)
	end
end

local watched = {}
for id, spot in Recit.reperes do
	local x, z = Lieux.position(spot)
	if x ~= nil then
		table.insert(watched, { id = id, x = x, z = z, radius = spot.radius })
	end
end

local function deepCopy(value)
	if type(value) ~= "table" then
		return value
	end
	local result = {}
	for key, item in value do
		result[key] = deepCopy(item)
	end
	return result
end

local function dice(seed)
	local state = seed * 48271 % 2147483647 + 1
	return function(limit)
		state = state * 48271 % 2147483647
		return state % limit + 1
	end
end

-- `plan` : { oreille, eau, class, seed, known (bien vu dans les deux villes), dungeon, restless, ready }.
local function play(plan, seen)
	local random = dice(plan.seed)
	local data = schema.default(NOW)
	-- Monte de niveau comme le jeu : chaque niveau apporte ses points de statistiques.
	local function raise(level)
		data.unspentPoints += math.max(0, level - data.level) * PlayerDefaults.pointsPerLevel
		data.level = level
	end
	raise(75)
	data.books.livre = { classId = plan.class, state = "equipped" }
	data.classId = plan.class
	data.storyFlags.oreille = plan.oreille
	if plan.known then
		for _, city in { "cantelame", "selvent" } do
			data.reputation[city] = { points = 150, day = 0, gained = 0, lost = 0 }
		end
	end
	local done = {}
	for _, id in before do
		done[id] = true
	end
	data.mainQuest = { current = "c5_01", index = 1, count = 0, done = done }
	local run = { paid = {}, finished = {}, visited = {} }
	local pending = nil

	local function current()
		local state = StoryFlow.load(Recit, data.mainQuest)
		local context = StoryFlow.contextOf(state, data, nil, plan.ready)
		return StoryFlow.current(Recit, state, context), state, context
	end

	local function progress(event)
		local changes, moved = StoryFlow.apply(Recit, data, event, nil, plan.ready)
		for _, change in changes do
			if change.kind == "questDone" then
				run.paid[change.questId] = (run.paid[change.questId] or 0) + 1
			elseif change.kind == "chapterDone" then
				table.insert(run.finished, change.chapter)
			end
		end
		return moved
	end

	local function emit(fact, fields)
		local result = GameEventMap.plan(fact, fields)
		assert(result ~= nil, "fait refusé : " .. fact)
		for _, signal in result.quests do
			local event = StoryFlow.eventFrom(signal.name, signal.payload)
			if event ~= nil then
				progress(event)
			end
		end
	end

	local clock = 0
	local function request()
		clock += 1
		local _, _, context = current()
		return {
			now = clock,
			context = context,
			player = { x = 5, y = 0, z = 0 },
			npc = { x = 0, y = 2, z = 0 },
			commit = function(tree, effects)
				local applied, why = DialogueFlow.applyEffects(data, tree, effects, {
					now = NOW,
					isMaterial = function()
						return true
					end,
					isConsumable = function()
						return true
					end,
				})
				if applied == nil then
					return false, why
				end
				for flag, value in applied.flags do
					pending = { target = flag, value = value }
				end
				return true
			end,
			refresh = function()
				local _, _, fresh = current()
				return fresh
			end,
		}
	end

	local function playScene(scene)
		local sessions = DialogueFlow.newSessions()
		local result = DialogueFlow.open(sessions, 1, scene, request())
		assert(result.ok, scene.id .. " ne s'ouvre pas : " .. tostring(result.reason))
		for _ = 1, 100 do
			local nodeId = sessions[1].state.nodeId
			local node = scene.nodes[nodeId]
			seen[scene.id .. "/" .. nodeId] = true
			local options = {}
			for _, option in result.view.options do
				if option.index == 0 then
					continue
				end
				local choice = node.choices[option.index]
				if choice.later and not plan.restless then
					continue
				end
				local fits = true
				for _, effect in choice.effects or {} do
					if effect.kind == "setFlag" and effect.value ~= plan.eau then
						fits = false
					end
				end
				if fits then
					table.insert(options, option.index)
				end
			end
			assert(#options > 0, scene.id .. "/" .. nodeId .. " : aucune réponse possible")
			local index = options[random(#options)]
			result = DialogueFlow.choose(sessions, 1, index, request())
			assert(result.ok, scene.id .. "/" .. nodeId .. " : " .. tostring(result.reason))
			seen[scene.id .. "/" .. nodeId .. "/" .. index] = true
			if pending ~= nil then
				local fact = pending
				pending = nil
				emit("choiceMade", fact)
			end
			if result.ended then
				if result.completed then
					progress({ type = "scene", target = scene.id })
				end
				return
			end
		end
		error(scene.id .. " : conversation sans fin")
	end

	for _ = 1, 300 do
		local now, state, context = current()
		if now == nil or now.quest.chapter ~= "c5" then
			run.data = data
			return run
		end
		assert(not now.locked, now.quest.id .. " : verrouillée au niveau " .. data.level)
		run.visited[now.quest.id .. "/" .. state.index] = true
		local objective = now.objective
		if objective == nil then
			assert(progress(nil), now.quest.id .. " : bloquée sans objectif")
		elseif objective.scene ~= nil then
			local scene = StoryFlow.sceneAt(Recit, state, context, objective.at or objective.target)
			assert(scene ~= nil, now.quest.id .. " : pas de scène")
			playScene(scene)
		elseif StoryFlow.GESTURES[objective.type] then
			local fact = if objective.type == "rest" then "restTaken" else "objectUsed"
			emit(fact, { target = objective.target })
		elseif objective.type == "reach" then
			local x, z = Lieux.position(Recit.reperes[objective.target])
			for _, id in GameEventMap.arrivals(watched, {}, x, z, 20) do
				emit("placeReached", { target = id })
			end
		elseif objective.type == "dungeon" and plan.dungeon then
			emit("dungeonCleared", { target = objective.target })
		elseif objective.type == "dungeon" or objective.type == "kill" then
			emit(
				"monsterKilled",
				{ zone = "une_zone", species = "une_bete", region = "une_region" }
			)
		else
			error("objectif sans geste : " .. objective.type)
		end
		-- Palier du jeu : le niveau de la quête suivante vient de la vie dans le monde.
		local following = current()
		if following ~= nil and following.locked then
			raise(following.quest.level)
			progress(nil)
		end
		data = deepCopy(data)
		local ok, reason = schema.validate(data)
		assert(ok, "profil refusé : " .. tostring(reason))
	end
	error("bloqué en " .. tostring(data.mainQuest.current))
end

return function()
	describe("Chapitre 5 - structure", function()
		it("remplace le squelette : mêmes identifiants, niveaux et choix", function()
			local skeleton = {}
			for _, source in Suite.quests do
				if string.match(source[1], "^c5_") then
					table.insert(skeleton, source)
				end
			end
			expect(#written).to.equal(#skeleton)
			for index, quest in written do
				expect(quest.id).to.equal(skeleton[index][1])
				expect(quest.level).to.equal(skeleton[index][2])
				expect(quest.coming).to.equal(nil)
				-- Chaque étape annoncée (parler, toucher, donjon, choix) se retrouve.
				for _, step in skeleton[index][5] do
					local found = false
					for _, objective in quest.objectives do
						-- « reach » au squelette : gardé ; les points renommés gardent leur quête.
						if objective.target == step.target then
							found = true
						end
					end
					expect(found).to.equal(true)
				end
			end
		end)
		it("passe le contrôle du moteur et des arbres de dialogue", function()
			local problems = StoryFlow.validate(Recit)
			for id, scene in Recit.scenes do
				for _, text in DialogueTree.validate(scene) do
					table.insert(problems, id .. " : " .. text)
				end
			end
			none(problems)
		end)
		it("utilise chaque scène, point et repère", function()
			local used = {}
			for _, quest in written do
				for _, objective in quest.objectives do
					used[objective.target] = true
					used[objective.at or ""] = true
					used[objective.scene or ""] = true
				end
			end
			local problems = {}
			for _, list in { Chapitre5.scenes, Chapitre5.points, Chapitre5.reperes } do
				for id in list do
					if not used[id] then
						table.insert(problems, "jamais utilisé : " .. id)
					end
				end
			end
			none(problems)
		end)
		it("écrit le choix de l'eau avec ses trois valeurs, en c5_08", function()
			expect(Drapeaux.eau.writtenIn).to.equal("c5_08")
			local values = {}
			for _, node in Recit.scenes.c5_eau.nodes do
				for _, choice in node.choices do
					for _, effect in choice.effects or {} do
						if effect.flag == "eau" then
							values[effect.value] = true
						end
					end
				end
			end
			for _, value in Drapeaux.eau.values do
				expect(values[value]).to.equal(true)
			end
		end)
	end)

	describe("Chapitre 5 - le monde", function()
		local reader = CarteRelief.new(Carte)
		local function dry(problems, id, x, z)
			local _, water = reader.sample(x, z)
			if water ~= nil then
				table.insert(problems, id .. " : dans l'eau")
			end
		end
		it("pose chaque point, repère et personnage au sec", function()
			local problems = {}
			for id, point in Chapitre5.points do
				dry(problems, id, point.x, point.z)
			end
			for id, spot in Chapitre5.reperes do
				dry(problems, id, spot.x, spot.z)
			end
			for _, person in Chapitre5.gens do
				dry(problems, person.id, person.x, person.z)
				local centre = Lieux.centres[person.place]
				expect(math.abs(person.x - centre.x) < 500).to.equal(true)
				expect(math.abs(person.z - centre.z) < 500).to.equal(true)
				expect(Lieux.poste(person, NpcData.places)).to.be.ok()
				expect(person.deplace == true).to.equal(NpcData.byId[person.id] ~= nil)
			end
			none(problems)
		end)
		it("ne parle qu'à des gens et des objets qui existent", function()
			local known = {}
			for id in NpcData.byId do
				known[id] = true
			end
			for _, person in Recit.people do
				known[person.id] = true
			end
			for id in Recit.points do
				known[id] = true
			end
			for _, scene in Chapitre5.scenes do
				expect(known[scene.at]).to.equal(true)
			end
		end)
	end)

	describe("Chapitre 5 - textes et secret", function()
		it("tient dans le panneau, en français et en anglais", function()
			local problems = {}
			local function check(key, limit)
				for _, lang in { "fr", "en" } do
					local text = Recit.textes[lang][key] or Histoire[lang][key]
					local length = if text ~= nil then utf8.len(text) else 0
					if length == nil or length == 0 or length > limit then
						table.insert(problems, lang .. " " .. key .. " : " .. tostring(length))
					end
				end
			end
			for id in Chapitre5.scenes do
				for _, node in Recit.scenes[id].nodes do
					check(node.speaker, 40)
					check(node.text, 160)
					for _, choice in node.choices do
						check(choice.text, 80)
					end
				end
			end
			for _, quest in written do
				check(quest.title, 40)
				for _, objective in quest.objectives do
					check(objective.label, 60)
				end
			end
			for id, point in Chapitre5.points do
				check("hist_lieu_" .. id, 40)
				check("hist_geste_" .. point.geste, 30)
			end
			for _, person in Chapitre5.gens do
				check("hist_salut_" .. person.id, 160)
			end
			none(problems)
		end)
		it("ne dit ni qui a écrit le registre, ni rien des chapitres suivants", function()
			local problems = {}
			for key, text in Recit.textes.fr do
				if string.match(key, "^hist_c5") then
					local lower = string.lower(text)
					for _, word in
						{ "ysaline", "séverin", "sceau", "apprentie", "cloche", "haldren" }
					do
						if string.find(lower, word, 1, true) then
							table.insert(problems, key .. " : " .. word)
						end
					end
				end
			end
			none(problems)
		end)
		it("garde le chapitre au serveur", function()
			for key in Histoire.fr do
				expect(string.match(key, "^hist_c5")).to.equal(nil)
			end
			for _, quest in Base.quests do
				expect(quest.chapter ~= "c5").to.equal(true)
			end
		end)
	end)

	describe("Chapitre 5 - parcours", function()
		local function checkEnd(run, plan)
			expect(run.data.mainQuest.current).to.equal("c6_01")
			expect(table.concat(run.finished, ",")).to.equal("c5")
			for _, quest in written do
				expect(run.paid[quest.id]).to.equal(1)
			end
			expect(run.data.storyFlags.eau).to.equal(plan.eau)
		end

		it("va au bout dans toutes les branches, avec les 12 classes", function()
			local seed, seen, visited = 0, {}, {}
			for _, oreille in { "pretee", "refusee" } do
				for _, eau in { "oasis", "steppe", "canal" } do
					for _, class in CLASSES do
						for _, dungeon in { true, false } do
							seed += 1
							local plan = {
								oreille = oreille,
								eau = eau,
								class = class,
								seed = seed,
								dungeon = dungeon,
								known = eau == "canal" or seed % 4 < 2,
								restless = seed % 3 == 0,
							}
							local run = play(plan, seen)
							checkEnd(run, plan)
							for key in run.visited do
								visited[key] = true
							end
						end
					end
				end
			end
			expect(seed).to.equal(144)
			local missed = {}
			for id in Chapitre5.scenes do
				for name, node in Recit.scenes[id].nodes do
					if not seen[id .. "/" .. name] then
						table.insert(missed, id .. "/" .. name)
					end
					for index in node.choices do
						if not seen[id .. "/" .. name .. "/" .. index] then
							table.insert(missed, id .. "/" .. name .. "/" .. index)
						end
					end
				end
			end
			for _, quest in written do
				for index in quest.objectives do
					if not visited[quest.id .. "/" .. index] then
						table.insert(missed, quest.id .. " objectif " .. index)
					end
				end
			end
			none(missed)
		end)

		it("se termine sans aucun service (ni monstres, ni donjons, ni forge)", function()
			for index, eau in { "oasis", "steppe", "canal" } do
				local plan = {
					oreille = "refusee",
					eau = eau,
					class = "clerc",
					seed = 500 + index,
					known = true,
					ready = StoryFlow.readiness({}, nil),
				}
				checkEnd(play(plan, {}), plan)
			end
		end)

		it("cache le canal à qui n'est pas connu des deux villes", function()
			local choice
			for _, candidate in Recit.scenes.c5_eau.nodes.c.choices do
				for _, effect in candidate.effects or {} do
					if effect.value == "canal" then
						choice = candidate
					end
				end
			end
			expect(DialogueTree.meets(choice.requires, { reputation = {} })).to.equal(false)
			expect(DialogueTree.meets(choice.requires, { reputation = { cantelame = 150 } })).to.equal(
				false
			)
			expect(
				DialogueTree.meets(
					choice.requires,
					{ reputation = { cantelame = 100, selvent = 100 } }
				)
			).to.equal(true)
		end)
	end)
end
