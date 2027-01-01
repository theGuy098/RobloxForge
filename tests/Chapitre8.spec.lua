--!nocheck
-- Chapitre 8 : un joueur simulé le joue en entier, dans toutes les branches et avec les trois fins, sans aucun
-- service (mêmes fonctions pures que le serveur, comme HistoireSimulation). Le chapitre est assemblé ici avec le
-- prologue et les chapitres 1 à 3 ; ceux d'avant comptent comme finis et leurs choix sont posés à la main.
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

local Base = part("histoire", "Recit")
local Lieux = part("histoire", "Lieux")
local Histoire = part("textes", "Histoire")
local Chapitre2 = serverPart("Chapitre2")
local Chapitre3 = serverPart("Chapitre3")
local Chapitre8 = serverPart("Chapitre8")
local Drapeaux = serverPart("Drapeaux")
local Suite = serverPart("Suite")
local StoryFlow = Loader.load("logic", "StoryFlow")
local DialogueFlow = Loader.load("logic", "DialogueFlow")
local DialogueTree = Loader.load("logic", "DialogueTree")
local GameEventMap = Loader.load("logic", "GameEventMap")
local DataSchema = Loader.load("logic", "DataSchema")
local CarteRelief = Loader.load("logic", "CarteRelief")
local Carte = Loader.load("data", "carte")
local PlayerDefaults = Loader.load("data", "PlayerDefaults")
local NpcData = Loader.load("data", "NpcData")

for _, chapitre in { Chapitre2, Chapitre3, Chapitre8 } do
	for id, centre in chapitre.centres do
		Lieux.centres[id] = centre
	end
end
local Recit = Base.build({
	part("histoire", "Prologue"),
	part("histoire", "Chapitre1"),
	Chapitre2,
	Chapitre3,
	Chapitre8,
})

local schema = DataSchema.new(PlayerDefaults)
local NOW = 1800000000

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

local ENDINGS = {}
for _, severin in { "acheve", "livre", "adieu" } do
	for _, marques in { "rendues", "gardees", "sceau" } do
		table.insert(ENDINGS, { severin = severin, marques = marques })
	end
end

-- Toutes les combinaisons des choix d'avant que le chapitre relit. `lanterne` peut manquer (ancien profil).
local function pasts()
	local list = { {} }
	for _, flag in { "lanterne", "dormeur", "cachette", "phare", "serment", "pelerinage", "lame" } do
		local values = table.clone(Drapeaux[flag].values)
		if flag == "lanterne" then
			table.insert(values, false)
		end
		local grown = {}
		for _, flags in list do
			for _, value in values do
				local copy = table.clone(flags)
				copy[flag] = value or nil
				table.insert(grown, copy)
			end
		end
		list = grown
	end
	return list
end

local function written()
	local list = {}
	for _, quest in Recit.quests do
		if quest.chapter == "c8" then
			table.insert(list, quest)
		end
	end
	return list
end

-- Joue le chapitre et renvoie ce qui s'est passé. `plan` : { past, ending, class, ready, restless, seed }.
local function play(plan)
	local data = schema.default(NOW)
	-- Chaque niveau apporte ses points, sinon le profil est refusé.
	local function raise(level)
		data.unspentPoints += math.max(0, level - data.level) * PlayerDefaults.pointsPerLevel
		data.level = level
	end
	raise(165)
	data.books.livre = { classId = plan.class, state = "equipped" }
	data.classId = plan.class
	for flag, value in plan.past do
		data.storyFlags[flag] = value
	end
	local done = {}
	for _, quest in Recit.quests do
		if quest.chapter ~= "c8" then
			done[quest.id] = true
		end
	end
	data.mainQuest = { current = "c8_01", index = 1, count = 0, done = done }

	local run = { data = data, paid = {}, visited = {}, reads = {}, answers = {}, chapters = {} }
	local state = plan.seed or 1
	local function random(limit)
		state = state * 48271 % 2147483647
		return state % limit + 1
	end

	local function current()
		local loaded = StoryFlow.load(Recit, run.data.mainQuest)
		local context = StoryFlow.contextOf(loaded, run.data, {}, plan.ready)
		return StoryFlow.current(Recit, loaded, context), loaded, context
	end

	local function progress(event)
		local changes, moved = StoryFlow.apply(Recit, run.data, event, {}, plan.ready)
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
		assert(result ~= nil, "fait refusé : " .. fact .. " " .. tostring(reason))
		for _, signal in result.quests do
			local event = StoryFlow.eventFrom(signal.name, signal.payload)
			if event ~= nil then
				progress(event)
			end
		end
	end

	local clock = 0
	local function playScene(scene)
		local function request()
			clock += 1
			local _, _, context = current()
			return {
				now = clock,
				context = context,
				player = { x = 0, y = 0, z = 0 },
				npc = { x = 0, y = 0, z = 0 },
				commit = function(tree, effects)
					local applied, why =
						DialogueFlow.applyEffects(run.data, tree, effects, { now = NOW })
					if applied == nil then
						return false, why
					end
					for flag, value in applied.flags do
						run.pending = { target = flag, value = value }
					end
					return true
				end,
				refresh = function()
					local _, _, refreshed = current()
					return refreshed
				end,
			}
		end
		local sessions = DialogueFlow.newSessions()
		local result = DialogueFlow.open(sessions, 1, scene, request())
		assert(result.ok, scene.id .. " ne s'ouvre pas")
		for _ = 1, 40 do
			local nodeId = sessions[1].state.nodeId
			local node = scene.nodes[nodeId]
			run.reads[scene.id .. "/" .. nodeId] = true
			local options = {}
			for _, option in result.view.options do
				local choice = node.choices[option.index]
				local fine = choice ~= nil and (not choice.later or plan.restless)
				for _, effect in (choice and choice.effects) or {} do
					fine = fine and plan.ending[effect.flag] == effect.value
				end
				if fine then
					table.insert(options, option.index)
				end
			end
			assert(#options > 0, scene.id .. "/" .. nodeId .. " : aucune réponse possible")
			local index = options[random(#options)]
			result = DialogueFlow.choose(sessions, 1, index, request())
			assert(result.ok, scene.id .. "/" .. nodeId .. " : " .. tostring(result.reason))
			run.answers[scene.id .. "/" .. nodeId .. "/" .. index] = true
			if run.pending ~= nil then
				local fact = run.pending
				run.pending = nil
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

	for _ = 1, 200 do
		local now, loaded, context = current()
		if now == nil then
			return run
		end
		if now.locked then
			raise(now.quest.level)
			progress(nil)
			continue
		end
		-- Sans le secours (`plan.ready` nil), un donjon fermé se remplace par le geste que le serveur montre.
		local objective = now.objective and StoryFlow.touchable(now.objective)
		if objective == nil then
			assert(progress(nil), now.quest.id .. " : bloquée sans objectif")
			continue
		end
		table.insert(run.visited, now.quest.id .. ":" .. (objective.scene or objective.target))
		if objective.scene ~= nil then
			local scene =
				StoryFlow.sceneAt(Recit, loaded, context, objective.at or objective.target)
			assert(scene ~= nil, now.quest.id .. " : pas de scène à " .. objective.target)
			playScene(scene)
		elseif StoryFlow.GESTURES[objective.type] then
			local id = if objective.path then objective.path[now.count + 1] else objective.target
			assert(Recit.points[id] ~= nil, "point absent : " .. id)
			emit("objectUsed", { target = id })
		elseif objective.type == "reach" then
			local spot = Recit.reperes[objective.target]
			assert(spot ~= nil, "lieu jamais signalé : " .. objective.target)
			emit("placeReached", { target = objective.target })
		else
			-- Aucune étape du chapitre ne doit dépendre d'une chasse, d'un donjon ou d'un métier.
			error(now.quest.id .. " : étape qui demande un service, " .. objective.type)
		end
		-- Le profil survit à une déconnexion.
		local ok, reason = schema.validate(run.data)
		assert(ok, "profil refusé : " .. tostring(reason))
	end
	error("bloqué en " .. tostring(run.data.mainQuest.current))
end

return function()
	local function checkEnd(run, plan)
		expect(run.data.mainQuest.current).to.never.be.ok()
		expect(table.concat(run.chapters, ",")).to.equal("c8")
		for _, quest in written() do
			expect(run.paid[quest.id]).to.equal(1)
		end
		expect(run.data.storyFlags.severin).to.equal(plan.ending.severin)
		expect(run.data.storyFlags.marques).to.equal(plan.ending.marques)
	end

	describe("Chapitre 8 - parcours simulé", function()
		it("finit les douze quêtes dans toutes les branches et avec toutes les fins", function()
			local count = 0
			local reads, answers = {}, {}
			local all = pasts()
			expect(#all).to.equal(320)
			for index, past in all do
				for offset = 0, 2 do
					local plan = {
						past = past,
						ending = ENDINGS[(index * 3 + offset) % 9 + 1],
						class = CLASSES[(index + offset) % 12 + 1],
						restless = offset == 1,
						seed = index * 3 + offset,
					}
					local run = play(plan)
					checkEnd(run, plan)
					count += 1
					for key in run.reads do
						reads[key] = true
					end
					for key in run.answers do
						answers[key] = true
					end
				end
			end
			expect(count).to.equal(960)
			local missed = {}
			for id in Chapitre8.scenes do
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
			table.sort(missed)
			expect(table.concat(missed, ", ")).to.equal("")
		end)

		it("joue les neuf fins avec les douze classes, services éteints ou allumés", function()
			local off = StoryFlow.readiness({}, nil)
			local on = StoryFlow.readiness({
				monstresVal = true,
				dungeons = true,
				forgeGestes = true,
				recolte = true,
				cuisine = true,
			}, { services = { "CraftingService", "ClassService" } })
			local all = pasts()
			local seed = 0
			for _, ready in { off, on } do
				for _, ending in ENDINGS do
					for _, class in CLASSES do
						seed += 1
						local plan = {
							past = all[seed % #all + 1],
							ending = ending,
							class = class,
							ready = ready,
							seed = seed,
						}
						checkEnd(play(plan), plan)
					end
				end
			end
			expect(seed).to.equal(216)
		end)

		it("garde un remplaçant sans service à chaque étape de donjon", function()
			local off = StoryFlow.readiness({}, nil)
			local dungeons = {}
			for _, quest in written() do
				for _, objective in quest.objectives do
					if objective.type == "dungeon" then
						table.insert(dungeons, objective.target)
						local alone = StoryFlow.effective(objective, { ready = off, level = 200 })
						expect(StoryFlow.GESTURES[alone.type]).to.equal(true)
						expect(StoryFlow.touchable(objective).path).to.equal(objective.standIn.path)
						expect(StoryFlow.required(objective)).to.equal(#objective.standIn.path)
						for _, id in alone.path do
							expect(Recit.points[id]).to.be.ok()
						end
					end
				end
			end
			expect(table.concat(dungeons, " ")).to.equal(
				"enclume_fendue crypte_des_trois_couronnes"
			)
		end)

		it("relit chaque choix des chapitres d'avant", function()
			local past = {
				lanterne = "ami",
				dormeur = "libre",
				cachette = "tue",
				phare = "noir",
				serment = "clan",
				pelerinage = "arrete",
				lame = "eclats",
			}
			local ending = { severin = "adieu", marques = "sceau" }
			local function steps(changes)
				local plan =
					{ past = table.clone(past), ending = ending, class = "clerc", seed = 3 }
				for flag, value in changes do
					plan.past[flag] = value
				end
				return table.concat(play(plan).visited, " ") .. " "
			end
			local first = steps({})
			for _, expected in
				{
					"c8_05:c8_tunnel ",
					"c8_07:c8_lison ",
					"c8_07:c8_orsa ",
					"c8_07:c8_khane ",
					"c8_09:c8_lame_eclats ",
					"c8_11:c8_voix ",
					"c8_12:c8_an_adieu ",
					"c8_12:c8_ciel_sceau ",
				}
			do
				expect(string.find(first, expected, 1, true)).to.be.ok()
			end
			expect(string.find(first, "c8_thessa", 1, true)).to.never.be.ok()
			local other = steps({
				dormeur = "tue",
				cachette = "dite",
				phare = "rallume",
				serment = "pacte",
				lame = "enfant",
			})
			for _, expected in
				{
					"c8_05:c8_thessa ",
					"c8_07:c8_joss ",
					"c8_09:c8_lame_enfant ",
					"c8_09:c8_credit ",
				}
			do
				expect(string.find(other, expected, 1, true)).to.be.ok()
			end
			expect(string.find(other, "c8_lison", 1, true)).to.never.be.ok()
			local infiltre = steps({ dormeur = "tue", pelerinage = "infiltre" })
			expect(string.find(infiltre, "c8_05:c8_cellule ", 1, true)).to.be.ok()
		end)

		it("garde les identifiants, niveaux et choix du squelette et du catalogue", function()
			local skeleton = {}
			for _, source in Suite.quests do
				if string.match(source[1], "^c8") then
					table.insert(skeleton, source)
				end
			end
			local quests = written()
			expect(#quests).to.equal(#skeleton)
			for index, source in skeleton do
				expect(quests[index].id).to.equal(source[1])
				expect(quests[index].level).to.equal(source[2])
			end
			expect(Drapeaux.severin.writtenIn).to.equal("c8_10")
			expect(Drapeaux.marques.writtenIn).to.equal("c8_11")
			for _, flag in { "severin", "marques" } do
				local values = {}
				for _, scene in Chapitre8.scenes do
					for _, line in scene.lines do
						for _, choice in line.choices or {} do
							for _, effect in choice.effects or {} do
								if effect.flag == flag then
									values[effect.value] = true
								end
							end
						end
					end
				end
				for _, value in Drapeaux[flag].values do
					expect(values[value]).to.equal(true)
				end
			end
		end)
	end)

	describe("Chapitre 8 - données", function()
		it("passe le contrôle du moteur et des arbres de dialogue", function()
			local problems = StoryFlow.validate(Recit)
			for id, scene in Recit.scenes do
				for _, text in DialogueTree.validate(scene) do
					table.insert(problems, id .. " : " .. text)
				end
			end
			expect(table.concat(problems, "\n")).to.equal("")
		end)

		it("ne parle qu'à des gens et des points qui existent, et les utilise tous", function()
			local people = {}
			for id in NpcData.byId do
				people[id] = true
			end
			for _, person in Recit.people do
				people[person.id] = true
			end
			local used = {}
			for _, quest in written() do
				for _, objective in quest.objectives do
					-- Le remplaçant d'un donjon fermé se joue aussi : ses points comptent.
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
			for id, scene in Chapitre8.scenes do
				expect(people[scene.at] or Recit.points[scene.at] ~= nil).to.be.ok()
				expect(used[id]).to.equal(true)
			end
			for id in Chapitre8.points do
				expect(used[id]).to.equal(true)
				expect(people[id]).to.never.be.ok()
			end
			for id in Chapitre8.reperes do
				expect(used[id]).to.equal(true)
			end
		end)

		it("pose chaque point, repère et personnage au sec, sans points confondus", function()
			local reader = CarteRelief.new(Carte)
			local problems = {}
			local function dry(id, x, z)
				local _, water = reader.sample(x, z)
				if water ~= nil then
					table.insert(problems, id .. " : dans l'eau")
				end
			end
			for id, point in Chapitre8.points do
				dry(id, point.x, point.z)
				for other, spot in Recit.points do
					local x, z = Lieux.position(spot)
					if other ~= id and x ~= nil and (x - point.x) ^ 2 + (z - point.z) ^ 2 < 25 then
						table.insert(problems, id .. " : sur " .. other)
					end
				end
			end
			for id, spot in Chapitre8.reperes do
				dry(id, spot.x, spot.z)
			end
			for _, person in Chapitre8.gens do
				dry(person.id, person.x, person.z)
				expect(Lieux.poste(person, NpcData.places)).to.be.ok()
			end
			table.sort(problems)
			expect(table.concat(problems, "\n")).to.equal("")
		end)

		it("tient dans le panneau, en français et en anglais", function()
			local problems = {}
			local function check(key, limit)
				for _, lang in { "fr", "en" } do
					local text = Recit.textes[lang][key] or Histoire[lang][key]
					local length = if text ~= nil then utf8.len(text) else 0
					if length == 0 or length > limit then
						table.insert(problems, lang .. " " .. key .. " : " .. tostring(length))
					end
				end
			end
			for id in Chapitre8.scenes do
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
			for id, point in Chapitre8.points do
				check("hist_lieu_" .. id, 40)
				check("hist_geste_" .. point.geste, 30)
			end
			for _, person in Chapitre8.gens do
				check("hist_salut_" .. person.id, 160)
			end
			table.sort(problems)
			expect(table.concat(problems, "\n")).to.equal("")
		end)

		it("fait parler la voix sans jamais dire « sceau » ni se nommer", function()
			for _, scene in Chapitre8.scenes do
				for _, line in scene.lines do
					if (line.who or scene.who) == "voix" then
						expect(string.find(string.lower(line.fr), "sceau", 1, true)).to.never.be.ok()
						expect(string.find(string.lower(line.en), "seal", 1, true)).to.never.be.ok()
					end
				end
			end
		end)

		it("n'envoie rien du chapitre au client", function()
			for key in Histoire.fr do
				expect(string.match(key, "^hist_c8")).to.equal(nil)
			end
			for _, quest in Base.quests do
				expect(quest.chapter ~= "c8").to.equal(true)
			end
		end)
	end)
end
