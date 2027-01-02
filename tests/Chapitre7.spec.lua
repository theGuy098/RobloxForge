--!nocheck
-- Chapitre 7 : joué de bout en bout, dans les deux branches de la lame et avec les 12 classes, sans aucun service.
-- Les chapitres 4 à 6 sont tenus pour faits : la partie commence à c7_01. Le déplacement, l'affichage et les combats
-- sont remplacés par leurs faits ; les conversations et l'avancement sont ceux du serveur.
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

serverPart("Chapitre2Recit") -- pose les centres des chapitres 2 et 3
local RecitComplet = serverPart("RecitComplet")
local Chapitre7 = serverPart("Chapitre7")
local Drapeaux = serverPart("Drapeaux")
local Suite = serverPart("Suite")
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
local MaterialData = Loader.load("data", "MaterialData")
local ContinentData = Loader.load("data", "ContinentData")
local NpcData = Loader.load("data", "NpcData")
local Bestiary = Loader.load("data", "Bestiary")

for id, centre in Chapitre7.centres do
	Lieux.centres[id] = centre
end

local function assemble()
	local built = part("histoire", "Recit").build({
		part("histoire", "Prologue"),
		part("histoire", "Chapitre1"),
		serverPart("Chapitre2"),
		serverPart("Chapitre3"),
		Chapitre7,
	})
	local whole = RecitComplet.complete(built)
	-- Même tri que celui demandé à RecitComplet (docs/reprise/branchement/chapitre7.md).
	local function byId(a, b)
		return a.id < b.id
	end
	table.sort(whole.chapters, byId)
	table.sort(whole.quests, byId)
	for index, quest in whole.quests do
		whole.order[quest.id] = index
	end
	return whole
end

local Recit = assemble()
local schema = DataSchema.new(PlayerDefaults)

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

local known = {}
for _, material in MaterialData.materials do
	known[material.id] = true
end

local watched = table.clone(ContinentData.cities)
for id, spot in Recit.reperes do
	local x, z = Lieux.position(spot)
	table.insert(watched, { id = id, x = x, z = z, radius = spot.radius })
end

local WORLDS = {
	-- Aucun `ready` : tout est accepté, remplaçants compris.
	libre = nil,
	-- Aucun service ne tourne, aucune bête à chasser.
	vide = StoryFlow.readiness({}, { services = {} }),
	-- Tout tourne.
	plein = StoryFlow.readiness(
		{ monstresVal = true, dungeons = true, forgeGestes = true },
		{ services = { "ForgeService" } }
	),
}

local function dice(seed)
	local state = seed * 48271 % 2147483647 + 1
	return function(limit)
		state = state * 48271 % 2147483647
		return state % limit + 1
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

local seen = {}

local function play(plan)
	local random = dice(plan.seed)
	local data = schema.default(1800000000)
	local ready = WORLDS[plan.world]
	local run = { paid = {}, xp = 0, scenes = {} }
	local done = {}
	for _, quest in Recit.quests do
		if quest.id < "c7_01" then
			done[quest.id] = true
		end
	end
	-- Monte de niveau comme le jeu : chaque niveau apporte ses points de statistiques.
	local function raise(level)
		data.unspentPoints += math.max(0, level - data.level) * PlayerDefaults.pointsPerLevel
		data.level = level
	end
	raise(125)
	data.books.livre = { classId = plan.class, state = "equipped" }
	data.classId = plan.class
	data.mainQuest = { current = "c7_01", index = 1, count = 0, done = done }

	local function current()
		local state = StoryFlow.load(Recit, data.mainQuest)
		local context = StoryFlow.contextOf(state, data, {}, ready)
		return StoryFlow.current(Recit, state, context), state, context
	end

	local function progress(event)
		local changes, moved = StoryFlow.apply(Recit, data, event, {}, ready)
		for _, change in changes do
			if change.kind == "questDone" then
				run.paid[change.questId] = (run.paid[change.questId] or 0) + 1
				run.xp += change.reward.xp
			end
		end
		return moved
	end

	local function emit(fact, fields)
		local result, reason = GameEventMap.plan(fact, fields)
		assert(result, "fait refusé : " .. fact .. " " .. tostring(reason))
		local moved = false
		for _, signal in result.quests do
			local event = StoryFlow.eventFrom(signal.name, signal.payload)
			if event ~= nil then
				moved = progress(event) or moved
			end
		end
		return moved
	end

	local clock, pending = 0, nil
	local function request()
		clock += 1
		local function context()
			local _, _, now = current()
			return now
		end
		return {
			now = clock,
			context = context(),
			player = { x = 5, y = 0, z = 0 },
			npc = { x = 0, y = 2, z = 0 },
			commit = function(tree, effects)
				local applied, why = DialogueFlow.applyEffects(data, tree, effects, {
					now = 1800000000,
					isMaterial = function(id)
						return known[id] == true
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
			seen[scene.id .. "/" .. nodeId] = true
			local options = {}
			for _, option in result.view.options do
				local choice = node.choices[option.index]
				local allowed = if choice == nil then plan.restless == true else true
				if choice ~= nil then
					allowed = not choice.later or plan.restless == true
					for _, effect in choice.effects or {} do
						if effect.kind == "setFlag" and effect.value ~= plan.lame then
							allowed = false
						end
					end
				end
				if allowed then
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
					run.scenes[scene.id] = true
					progress({ type = "scene", target = scene.id })
				end
				return
			end
		end
		error(scene.id .. " : conversation sans fin")
	end

	local function hunt()
		local zone = Bestiary.zones[1]
		emit(
			"monsterKilled",
			{ zone = zone.id, species = zone.species[1].id, region = zone.region }
		)
	end

	local function act()
		local now, state, context = current()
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
		if objective.scene ~= nil then
			local at = objective.at or objective.target
			local scene = StoryFlow.sceneAt(Recit, state, context, at)
			assert(scene, now.quest.id .. " : pas de scène à " .. at)
			playScene(scene)
		elseif StoryFlow.GESTURES[objective.type] then
			local facts = { interact = "objectUsed", useMark = "markUsed", rest = "restTaken" }
			emit(facts[objective.type], { target = objective.target })
		elseif objective.type == "reach" then
			local place
			for _, candidate in watched do
				if candidate.id == objective.target then
					place = candidate
				end
			end
			assert(place, "lieu jamais signalé : " .. objective.target)
			for _, id in GameEventMap.arrivals(watched, {}, place.x, place.z, 20) do
				emit("placeReached", { target = id })
			end
		elseif objective.type == "kill" then
			hunt()
		elseif objective.type == "dungeon" then
			if plan.cleared then
				emit("dungeonCleared", { target = objective.target })
			else
				hunt()
			end
		elseif objective.type == "forge" then
			assert((data.materials.fer_brut or 0) >= 3, "pas de quoi forger")
			emit("weaponForged", { target = "epee" })
		else
			error("objectif sans geste : " .. objective.type)
		end
	end

	for _ = 1, 400 do
		local now = current()
		if now == nil or now.coming then
			run.current, run.data = now, data
			return run
		end
		if plan.restless then
			-- Faits sans rapport : ils ne doivent rien faire bouger.
			assert(
				not emit("objectUsed", { target = "objet_inconnu" }),
				"un fait sans rapport a compté"
			)
		end
		act()
		-- Déconnexion à chaque pas : seul le profil survit, et il reste valide.
		data = deepCopy(data)
		assert(schema.validate(data))
	end
	error("bloqué en " .. current().quest.id)
end

local function written()
	local list = {}
	for _, quest in Recit.quests do
		if quest.chapter == "c7" then
			table.insert(list, quest)
		end
	end
	return list
end

local function none(problems)
	table.sort(problems)
	if #problems > 0 then
		error(table.concat(problems, "\n"))
	end
end

return function()
	describe("Chapitre 7 - structure", function()
		it("reprend les quêtes, niveaux, titres et cibles du squelette", function()
			local quests = written()
			local index = 0
			for _, source in Suite.quests do
				if string.match(source[1], "^c7_") then
					index += 1
					local quest = quests[index]
					expect(quest.id).to.equal(source[1])
					expect(quest.level).to.equal(source[2])
					expect(quest.coming).to.equal(nil)
					expect(Recit.textes.fr[quest.title]).to.equal(source[3])
					expect(Recit.textes.en[quest.title]).to.equal(source[4])
					-- Les étapes du squelette, dans le même ordre, parmi les étapes écrites.
					local at = 1
					for _, step in source[5] do
						while
							quest.objectives[at] ~= nil
							and (
								quest.objectives[at].type ~= step.type
								or quest.objectives[at].target ~= step.target
							)
						do
							at += 1
						end
						if quest.objectives[at] == nil then
							error(quest.id .. " : étape absente " .. step.target)
						end
						at += 1
					end
				end
			end
			expect(index).to.equal(10)
			expect(#quests).to.equal(10)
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
		it("utilise chaque scène, point et repère, sans deux chasses de suite", function()
			local used, last = {}, false
			for _, quest in written() do
				for _, objective in quest.objectives do
					local step = objective
					while step ~= nil do
						used[step.target] = true
						used[step.at or ""] = true
						used[step.scene or ""] = true
						step = step.standIn
					end
					local hunting = objective.type == "kill"
						or (objective.standIn ~= nil and objective.standIn.type == "kill")
					expect(hunting and last).to.equal(false)
					last = hunting
				end
			end
			local problems = {}
			for _, list in { Chapitre7.scenes, Chapitre7.points, Chapitre7.reperes } do
				for id in list do
					if not used[id] then
						table.insert(problems, "jamais utilisé : " .. id)
					end
				end
			end
			none(problems)
		end)
		it("écrit le choix de la lame avec ses deux valeurs, en c7_07", function()
			expect(Drapeaux.lame.writtenIn).to.equal("c7_07")
			local values = {}
			for _, node in Recit.scenes.c7_lame.nodes do
				for _, choice in node.choices do
					for _, effect in choice.effects or {} do
						if effect.flag == "lame" then
							values[effect.value] = true
						end
					end
				end
			end
			for _, value in Drapeaux.lame.values do
				expect(values[value]).to.equal(true)
			end
		end)
	end)

	describe("Chapitre 7 - le monde", function()
		local reader = CarteRelief.new(Carte)
		local function dry(problems, id, x, z)
			local _, water = reader.sample(x, z)
			if water ~= nil then
				table.insert(problems, id .. " : dans l'eau")
			end
		end
		it("pose chaque point, repère et personnage au sec", function()
			local problems = {}
			for id, point in Chapitre7.points do
				local x, z = Lieux.position(point)
				dry(problems, id, x, z)
			end
			for id, spot in Chapitre7.reperes do
				dry(problems, id, spot.x, spot.z)
			end
			for _, person in Chapitre7.gens do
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
			local exists = {}
			for id in NpcData.byId do
				exists[id] = true
			end
			for _, person in Recit.people do
				exists[person.id] = true
			end
			for id in Recit.points do
				exists[id] = true
			end
			for _, scene in Chapitre7.scenes do
				expect(exists[scene.at]).to.equal(true)
			end
		end)
	end)

	describe("Chapitre 7 - textes et secret", function()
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
			for id in Chapitre7.scenes do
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
			for id, point in Chapitre7.points do
				check("hist_lieu_" .. id, 40)
				check("hist_geste_" .. point.geste, 30)
			end
			for _, person in Chapitre7.gens do
				check("hist_salut_" .. person.id, 160)
			end
			none(problems)
		end)
		it("ne dit pas ce qu'est la voix, et n'est pas dans shared/", function()
			local problems = {}
			for key, text in Recit.textes.fr do
				if string.match(key, "^hist_c7") then
					local lower = string.lower(text)
					for _, word in { "sceau", "premier forgeron", "cœur", "rends-nous", "promis" } do
						if string.find(lower, word, 1, true) then
							table.insert(problems, key .. " : " .. word)
						end
					end
				end
			end
			none(problems)
			for _, quest in part("histoire", "Recit").quests do
				expect(quest.chapter ~= "c7").to.equal(true)
			end
		end)
	end)

	describe("Chapitre 7 - parcours", function()
		it("va au bout dans les deux branches, 12 classes, avec ou sans services", function()
			local seed, xp = 0, nil
			for _, world in { "libre", "vide", "plein" } do
				for _, lame in { "eclats", "enfant" } do
					for _, class in CLASSES do
						seed += 1
						local run = play({
							lame = lame,
							class = class,
							seed = seed,
							world = world,
							cleared = seed % 2 == 0,
							restless = seed % 3 == 0,
						})
						expect(run.current.quest.id).to.equal("c8_01")
						expect(run.data.storyFlags.lame).to.equal(lame)
						local count = 0
						for id, times in run.paid do
							expect(times).to.equal(1)
							expect(string.match(id, "^c7_")).to.be.ok()
							count += 1
						end
						expect(count).to.equal(10)
						xp = xp or run.xp
						expect(run.xp).to.equal(xp)
						-- Aucune scène sautée : la forge sans service passe par son remplaçant.
						for id in Chapitre7.scenes do
							expect(run.scenes[id]).to.equal(true)
						end
					end
				end
			end
			expect(seed).to.equal(72)
		end)
		it("fait entendre chaque réplique et essayer chaque réponse", function()
			for seed = 1, 40 do
				play({
					lame = if seed % 2 == 0 then "eclats" else "enfant",
					class = CLASSES[seed % 12 + 1],
					seed = 500 + seed,
					world = "libre",
					restless = true,
				})
			end
			local missed = {}
			for id in Chapitre7.scenes do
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
			none(missed)
		end)
	end)
end
