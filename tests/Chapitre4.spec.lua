--!nocheck
-- Chapitre 4 : ses données, son secret, et un joueur simulé qui le joue de c4_01 à c4_08 avec les deux serments,
-- les 12 classes, avec ou sans les services. Le test assemble lui-même le chapitre : il passe avant le branchement.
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
local Chapitre4 = serverPart("Chapitre4")
local Drapeaux = serverPart("Drapeaux")
local Suite = serverPart("Suite")
local RecitComplet = serverPart("RecitComplet")
local Base = part("histoire", "Recit")
local Lieux = part("histoire", "Lieux")
local Prologue = part("histoire", "Prologue")
local Chapitre1 = part("histoire", "Chapitre1")
local Histoire = part("textes", "Histoire")
local StoryFlow = Loader.load("logic", "StoryFlow")
local DialogueFlow = Loader.load("logic", "DialogueFlow")
local DialogueTree = Loader.load("logic", "DialogueTree")
local GameEventMap = Loader.load("logic", "GameEventMap")
local DataSchema = Loader.load("logic", "DataSchema")
local CarteRelief = Loader.load("logic", "CarteRelief")
local Carte = Loader.load("data", "carte")
local PlayerDefaults = Loader.load("data", "PlayerDefaults")
local MaterialData = Loader.load("data", "MaterialData")
local NpcData = Loader.load("data", "NpcData")

-- Comme Chapitre2Recit, le chapitre 4 en plus.
for _, chapitre in { Chapitre2, Chapitre3, Chapitre4 } do
	for id, centre in chapitre.centres do
		Lieux.centres[id] = centre
	end
end
local Recit =
	RecitComplet.complete(Base.build({ Prologue, Chapitre1, Chapitre2, Chapitre3, Chapitre4 }))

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

-- « tout » : StoryService sans le secours (pas de `ready`). « rien » : aucun service. « allume » : tout tourne.
local MONDES = {
	tout = false,
	rien = StoryFlow.readiness({}, { services = {} }),
	allume = StoryFlow.readiness(
		{ monstresVal = true, dungeons = true, forgeGestes = true, recolte = true, cuisine = true },
		{ services = { "CraftingService", "ClassService" } }
	),
}

local function none(problems)
	table.sort(problems)
	if #problems > 0 then
		error(table.concat(problems, "\n"))
	end
end

local function written()
	local list = {}
	for _, quest in Recit.quests do
		if quest.chapter == "c4" then
			table.insert(list, quest)
		end
	end
	return list
end

local schema = DataSchema.new(PlayerDefaults)
local NOW = 1800000000

-- Joue de c4_01 au bord du chapitre 5.
local function play(plan)
	local state = plan.seed * 48271 % 2147483647 + 1
	local function random(limit)
		state = state * 48271 % 2147483647
		return state % limit + 1
	end
	local run = { data = schema.default(NOW), paid = {}, answers = {}, reads = {}, chapters = {} }
	local ready = MONDES[plan.monde] or nil
	local done = {}
	for index = 1, Recit.order.c4_01 - 1 do
		done[Recit.quests[index].id] = true
	end
	-- Comme le jeu : chaque niveau apporte ses points de statistiques.
	local function raise(level)
		run.data.unspentPoints += math.max(0, level - run.data.level) * PlayerDefaults.pointsPerLevel
		run.data.level = level
	end
	raise(58)
	run.data.classId = plan.class
	run.data.books.livre = { classId = plan.class, state = "equipped" }
	run.data.mainQuest = { current = "c4_01", index = 1, count = 0, done = done }

	local function current()
		local story = StoryFlow.load(Recit, run.data.mainQuest)
		local context = StoryFlow.contextOf(story, run.data, nil, ready)
		return StoryFlow.current(Recit, story, context), story, context
	end
	run.current = current

	local function progress(event)
		local changes, moved = StoryFlow.apply(Recit, run.data, event, nil, ready)
		for _, change in changes do
			if change.kind == "questDone" then
				run.paid[change.questId] = (run.paid[change.questId] or 0) + 1
			elseif change.kind == "chapterDone" then
				table.insert(run.chapters, change.chapter)
			end
		end
		return moved
	end

	local function emit(fact, fields)
		local result, reason = GameEventMap.plan(fact, fields)
		assert(result ~= nil, fact .. " : " .. tostring(reason))
		for _, signal in result.quests do
			local event = StoryFlow.eventFrom(signal.name, signal.payload)
			if event ~= nil then
				progress(event)
			end
		end
	end

	local pending = nil
	local clock = 0
	local env = {
		now = NOW,
		isMaterial = function(id)
			for _, material in MaterialData.materials do
				if material.id == id then
					return true
				end
			end
			return false
		end,
		isConsumable = function()
			return true
		end,
	}
	local function context()
		local _, _, now = current()
		return now
	end
	local function request()
		clock += 1
		return {
			now = clock,
			context = context(),
			player = { x = 5, y = 0, z = 0 },
			npc = { x = 0, y = 2, z = 0 },
			commit = function(tree, effects)
				local applied, why = DialogueFlow.applyEffects(run.data, tree, effects, env)
				if applied == nil then
					return false, why
				end
				for flag, value in applied.flags do
					pending = { target = flag, value = value }
				end
				return true
			end,
			refresh = context,
		}
	end

	local function playScene(scene)
		local sessions = DialogueFlow.newSessions()
		local result = DialogueFlow.open(sessions, 1, scene, request())
		assert(result.ok, scene.id .. " ne s'ouvre pas : " .. tostring(result.reason))
		for _ = 1, 100 do
			local nodeId = sessions[1].state.nodeId
			local node = scene.nodes[nodeId]
			run.reads[scene.id .. "/" .. nodeId] = true
			local options = {}
			for _, option in result.view.options do
				local ok = true
				if option.index == 0 then
					ok = plan.restless == true
				else
					local choice = node.choices[option.index]
					if choice.later then
						ok = plan.restless == true
					end
					for _, effect in choice.effects or {} do
						if effect.kind == "setFlag" and effect.value ~= plan.serment then
							ok = false
						end
					end
				end
				if ok then
					table.insert(options, option.index)
				end
			end
			assert(#options > 0, scene.id .. "/" .. nodeId .. " : aucune réponse possible")
			local index = options[random(#options)]
			result = DialogueFlow.choose(sessions, 1, index, request())
			assert(result.ok, scene.id .. " : réponse refusée, " .. tostring(result.reason))
			run.answers[scene.id .. "/" .. nodeId .. "/" .. index] = true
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

	local function act()
		local now, story, ctx = current()
		if now.locked then
			raise(now.quest.level)
			progress(nil)
			return
		end
		local objective = now.objective
		if objective == nil then
			assert(progress(nil), now.quest.id .. " : bloquée sans objectif")
			return
		end
		-- La flèche a toujours un endroit où aller (sauf « n'importe où » : chasse, forge).
		if objective.type ~= "kill" and objective.type ~= "forge" then
			local known = StoryFlow.pointOf(Recit, objective, now.count)
				or Recit.reperes[objective.target]
			local person = false
			for _, candidate in Recit.people do
				person = person or candidate.id == (objective.at or objective.target)
			end
			assert(known ~= nil or person, now.quest.id .. " : nulle part où aller")
		end
		if objective.scene ~= nil then
			local at = objective.at or objective.target
			local scene = StoryFlow.sceneAt(Recit, story, ctx, at)
			assert(scene ~= nil, now.quest.id .. " : pas de scène à " .. at)
			playScene(scene)
		elseif objective.type == "escort" then
			emit("escortStep", { target = objective.target, value = objective.path[now.count + 1] })
		elseif objective.type == "interact" or objective.type == "rest" then
			local id = if objective.path then objective.path[now.count + 1] else objective.target
			emit(if objective.type == "rest" then "restTaken" else "objectUsed", { target = id })
		elseif objective.type == "reach" then
			emit("placeReached", { target = objective.target })
		elseif objective.type == "kill" then
			emit("monsterKilled", { zone = "zone", species = "bete", region = "steppes_d_ocre" })
		elseif objective.type == "dungeon" then
			if plan.dungeon then
				emit("dungeonCleared", { target = objective.target })
			else
				emit("monsterKilled", { zone = "zone", species = "bete", region = "region" })
			end
		elseif objective.type == "forge" then
			run.data.materials.fer_brut -= 3 -- le fer de la Khane sert vraiment
			assert(run.data.materials.fer_brut >= 0, "pas de quoi forger")
			emit("weaponForged", { target = "epee" })
		else
			error("objectif sans geste : " .. objective.type)
		end
	end

	for _ = 1, 200 do
		local now = current()
		if now.coming then
			return run
		end
		act()
		local ok, reason = schema.validate(run.data)
		assert(ok, "profil refusé : " .. tostring(reason))
	end
	error("bloqué en " .. current().quest.id)
end

return function()
	describe("Chapitre 4 - structure", function()
		it("garde les identifiants, niveaux et titres du squelette", function()
			local quests = written()
			local index = 0
			for _, source in Suite.quests do
				if string.match(source[1], "^c4_") then
					index += 1
					local quest = quests[index]
					expect(quest.id).to.equal(source[1])
					expect(quest.level).to.equal(source[2])
					expect(quest.coming).to.equal(nil)
					expect(Recit.textes.fr[quest.title]).to.equal(source[3])
					expect(Recit.textes.en[quest.title]).to.equal(source[4])
					-- Chaque geste annoncé par le squelette est bien là, sur la même cible.
					for _, step in source[5] do
						local found = false
						for _, objective in quest.objectives do
							found = found
								or (objective.type == step.type and objective.target == step.target)
						end
						expect(found).to.equal(true)
					end
				end
			end
			expect(#quests).to.equal(index)
			expect(Recit.quests[Recit.order.c4_08 + 1].id).to.equal("c5_01")
			expect(Recit.byId.c5_01.coming).to.equal(true)
			expect(#Recit.chapters).to.equal(9)
		end)
		it("passe le contrôle du moteur et des arbres de dialogue", function()
			local problems = StoryFlow.validate(Recit)
			for id in Chapitre4.scenes do
				for _, text in DialogueTree.validate(Recit.scenes[id]) do
					table.insert(problems, id .. " : " .. text)
				end
			end
			none(problems)
		end)
		it("utilise chaque scène, point et repère, sans prendre le nom d'un autre", function()
			local used = {}
			for _, quest in written() do
				for _, objective in quest.objectives do
					local step = objective
					while step ~= nil do
						used[step.target] = true
						used[step.at or ""] = true
						used[step.scene or ""] = true
						for _, id in step.path or {} do
							used[id] = true
						end
						step = step.standIn
					end
				end
			end
			local before = Base.build({ Prologue, Chapitre1, Chapitre2, Chapitre3 })
			local problems = {}
			for name, list in
				{
					scenes = Chapitre4.scenes,
					points = Chapitre4.points,
					reperes = Chapitre4.reperes,
				}
			do
				for id in list do
					if not used[id] then
						table.insert(problems, "jamais utilisé : " .. id)
					end
					if before[name][id] ~= nil then
						table.insert(problems, "déjà pris : " .. id)
					end
				end
			end
			for _, person in Chapitre4.gens do
				for _, other in before.people do
					if other.id == person.id then
						table.insert(problems, "déjà pris : " .. person.id)
					end
				end
				expect(NpcData.byId[person.id]).to.equal(nil)
			end
			none(problems)
		end)
		it("écrit le serment avec ses deux valeurs, en c4_07", function()
			expect(Drapeaux.serment.writtenIn).to.equal("c4_07")
			local values = {}
			for _, node in Recit.scenes.c4_serment.nodes do
				for _, choice in node.choices do
					for _, effect in choice.effects or {} do
						if effect.flag == "serment" then
							values[effect.value] = true
						end
					end
				end
			end
			for _, value in Drapeaux.serment.values do
				expect(values[value]).to.equal(true)
			end
		end)
	end)

	describe("Chapitre 4 - le monde et le secret", function()
		local reader = CarteRelief.new(Carte)
		it("pose chaque point, repère et personnage au sec", function()
			local problems = {}
			local function dry(id, x, z)
				local _, water = reader.sample(x, z)
				if water ~= nil then
					table.insert(problems, id .. " : dans l'eau")
				end
			end
			for id, point in Chapitre4.points do
				dry(id, Lieux.position(point))
			end
			for id, spot in Chapitre4.reperes do
				dry(id, spot.x, spot.z)
			end
			for _, person in Chapitre4.gens do
				dry(person.id, person.x, person.z)
				local centre = Lieux.centres[person.place]
				expect(math.abs(person.x - centre.x) < 500).to.equal(true)
				expect(math.abs(person.z - centre.z) < 500).to.equal(true)
				expect(Lieux.poste(person, NpcData.places)).to.be.ok()
			end
			none(problems)
		end)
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
			for id in Chapitre4.scenes do
				for _, node in Recit.scenes[id].nodes do
					check(node.speaker, 40)
					check(node.text, 160)
					for _, choice in node.choices do
						check(choice.text, 80)
					end
				end
			end
			for _, quest in written() do
				check(quest.title, 40)
				for _, objective in quest.objectives do
					check(objective.label, 60)
				end
			end
			for id, point in Chapitre4.points do
				check("hist_lieu_" .. id, 40)
				check("hist_geste_" .. point.geste, 30)
			end
			for _, person in Chapitre4.gens do
				check("hist_salut_" .. person.id, 160)
			end
			none(problems)
		end)
		it("ne dit rien de ce qui vient après", function()
			local problems = {}
			for key, text in Recit.textes.fr do
				if string.match(key, "^hist_c4") then
					local lower = string.lower(text)
					for _, word in
						{ "sceau", "porteur", "séverin", "ysaline", "apprentie", "cloche" }
					do
						if string.find(lower, word, 1, true) then
							table.insert(problems, key .. " : " .. word)
						end
					end
				end
			end
			none(problems)
		end)
		it("n'envoie rien du chapitre au client avant l'heure", function()
			for key in Histoire.fr do
				expect(string.match(key, "^hist_c4")).to.equal(nil)
			end
			for _, quest in Base.quests do
				expect(quest.chapter ~= "c4").to.equal(true)
			end
		end)
	end)

	describe("Chapitre 4 - parties simulées", function()
		local answers, reads = {}, {}
		local total = #Chapitre4.quests

		it("va au bout avec les deux serments, les 12 classes, avec ou sans services", function()
			local seed = 0
			for monde in MONDES do
				for _, serment in { "pacte", "clan" } do
					for _, class in CLASSES do
						seed += 1
						local run = play({
							monde = monde,
							serment = serment,
							class = class,
							seed = seed,
							dungeon = seed % 3 == 0,
							restless = seed % 4 == 0,
						})
						expect(run.current().quest.id).to.equal("c5_01")
						expect(table.concat(run.chapters, ",")).to.equal("c4")
						expect(run.data.storyFlags.serment).to.equal(serment)
						local count = 0
						for _, times in run.paid do
							expect(times).to.equal(1)
							count += 1
						end
						expect(count).to.equal(total)
						local selvent = run.data.reputation.selvent.points
						-- Selvent part de -20 (ReputationData).
						expect(selvent).to.equal(if serment == "clan" then 70 else 10)
						for key in run.answers do
							answers[key] = true
						end
						for key in run.reads do
							reads[key] = true
						end
					end
				end
			end
			expect(seed).to.equal(72)
		end)

		it("fait entendre chaque réplique et essayer chaque réponse", function()
			for seed = 100, 180 do
				local run = play({
					monde = "rien",
					serment = if seed % 2 == 0 then "pacte" else "clan",
					class = "clerc",
					seed = seed,
					restless = true,
				})
				for key in run.answers do
					answers[key] = true
				end
				for key in run.reads do
					reads[key] = true
				end
			end
			local missed = {}
			for id in Chapitre4.scenes do
				for name, node in Recit.scenes[id].nodes do
					if not reads[id .. "/" .. name] then
						table.insert(missed, id .. "/" .. name)
					end
					for index in node.choices do
						if not answers[id .. "/" .. name .. "/" .. index] then
							table.insert(missed, id .. "/" .. name .. "/" .. index)
						end
					end
				end
			end
			none(missed)
		end)
	end)
end
