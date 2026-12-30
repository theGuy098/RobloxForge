--!nocheck
-- Chapitre 6 : un joueur simulé le joue de c6_01 à c6_08, dans toutes les branches de choix et avec les 12 classes,
-- sans aucun service (faits de jeu, DialogueFlow, effets sur un vrai profil, StoryFlow.apply). Le récit est assemblé
-- ici (chapitres 1 à 3 et 6) : le test ne dépend ni des chapitres 4 et 5, ni du branchement.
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
local RecitComplet = serverPart("RecitComplet")
local Drapeaux = serverPart("Drapeaux")
local Suite = serverPart("Suite")
local Chapitre6 = serverPart("Chapitre6")
local StoryFlow = Loader.load("logic", "StoryFlow")
local DialogueFlow = Loader.load("logic", "DialogueFlow")
local DialogueTree = Loader.load("logic", "DialogueTree")
local GameEventMap = Loader.load("logic", "GameEventMap")
local DataSchema = Loader.load("logic", "DataSchema")
local CarteRelief = Loader.load("logic", "CarteRelief")
local Carte = Loader.load("data", "carte")
local PlayerDefaults = Loader.load("data", "PlayerDefaults")
local MaterialData = Loader.load("data", "MaterialData")
local ConsumableData = Loader.load("data", "ConsumableData")
local CraftRecipeData = Loader.load("data", "CraftRecipeData")
local NpcData = Loader.load("data", "NpcData")
local Bestiary = Loader.load("data", "Bestiary")

local earlier = {
	part("histoire", "Prologue"),
	part("histoire", "Chapitre1"),
	serverPart("Chapitre2"),
	serverPart("Chapitre3"),
}
local modules = table.clone(earlier)
table.insert(modules, Chapitre6)
for _, module in modules do
	for id, centre in module.centres or {} do
		Lieux.centres[id] = centre
	end
end
local Recit = RecitComplet.complete(Base.build(modules))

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

local known = { materials = {}, consumables = {} }
for _, material in MaterialData.materials do
	known.materials[material.id] = true
end
for _, consumable in ConsumableData.consumables do
	known.consumables[consumable.id] = true
end

local schema = DataSchema.new(PlayerDefaults)
local NOW = 1800000000
local env = {
	now = NOW,
	isMaterial = function(id)
		return known.materials[id] == true
	end,
	isConsumable = function(id)
		return known.consumables[id] == true
	end,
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
		if quest.chapter == "c6" then
			table.insert(list, quest)
		end
	end
	return list
end

local function copy(value)
	if type(value) ~= "table" then
		return value
	end
	local result = {}
	for key, item in value do
		result[key] = copy(item)
	end
	return result
end

-- Choix d'avant le chapitre, « nil » compris (sauvegarde sans ce drapeau : rien ne doit bloquer).
local function combinations()
	local list = {}
	for _, lanterne in { "famille", "ami", "animal", "personne", "aucune" } do
		for _, cachette in { "dite", "tue" } do
			for _, eau in { "oasis", "steppe", "canal", "aucune" } do
				for _, oreille in { "pretee", "refusee" } do
					for _, pelerinage in { "arrete", "infiltre" } do
						table.insert(list, {
							lanterne = lanterne ~= "aucune" and lanterne or nil,
							cachette = cachette,
							eau = eau ~= "aucune" and eau or nil,
							oreille = oreille,
							pelerinage = pelerinage,
						})
					end
				end
			end
		end
	end
	return list
end

local beast
for _, zone in Bestiary.zones do
	if zone.species[1] ~= nil then
		beast = { zone = zone.id, species = zone.species[1].id, region = zone.region }
		break
	end
end

-- `plan` : { flags, class, ready, restless, dungeon }.
local function play(plan)
	local data = schema.default(NOW)
	data.level = 200 -- le niveau n'est pas l'objet de ce test
	data.unspentPoints = 200 * PlayerDefaults.pointsPerLevel
	data.classId = plan.class
	data.books.livre = { classId = plan.class, state = "equipped" }
	for flag, value in plan.flags do
		if flag ~= "pelerinage" then
			data.storyFlags[flag] = value
		end
	end
	local done = {}
	for _, quest in Recit.quests do
		if quest.id == "c6_01" then
			break
		end
		done[quest.id] = true
	end
	-- Les chapitres 4 et 5, à venir, se trouvent ici après le 6 : ils sont comptés comme faits.
	for _, quest in Recit.quests do
		if quest.chapter == "c4" or quest.chapter == "c5" then
			done[quest.id] = true
		end
	end
	data.mainQuest = { current = "c6_01", index = 1, count = 0, done = done }

	local run = { data = data, paid = {}, reads = {}, answers = {}, trail = {} }
	local function current()
		local state = StoryFlow.load(Recit, run.data.mainQuest)
		local context = StoryFlow.contextOf(state, run.data, nil, plan.ready)
		return StoryFlow.current(Recit, state, context), state, context
	end
	local function progress(event)
		local changes, moved = StoryFlow.apply(Recit, run.data, event, nil, plan.ready)
		for _, change in changes do
			if change.kind == "questDone" then
				run.paid[change.questId] = (run.paid[change.questId] or 0) + 1
			end
		end
		return moved
	end
	local function emit(fact, fields)
		local result, reason = GameEventMap.plan(fact, fields)
		if result == nil then
			error("fait refusé " .. fact .. " : " .. tostring(reason))
		end
		for _, signal in result.quests do
			local event = StoryFlow.eventFrom(signal.name, signal.payload)
			if event ~= nil then
				progress(event)
			end
		end
	end

	local turn = 0
	local function playScene(scene)
		local sessions = DialogueFlow.newSessions()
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
					local applied, why = DialogueFlow.applyEffects(run.data, tree, effects, env)
					if applied == nil then
						return false, why
					end
					for flag, value in applied.flags do
						run.pending = { target = flag, value = value }
					end
					return true
				end,
				refresh = function()
					local _, _, fresh = current()
					return fresh
				end,
			}
		end
		local result = DialogueFlow.open(sessions, 1, scene, request())
		assert(result.ok, scene.id .. " ne s'ouvre pas : " .. tostring(result.reason))
		for _ = 1, 100 do
			local nodeId = sessions[1].state.nodeId
			local node = scene.nodes[nodeId]
			run.reads[scene.id .. "/" .. nodeId] = true
			local options = {}
			for _, option in result.view.options do
				local choice = node.choices[option.index]
				local ok = choice ~= nil and (not choice.later or plan.restless == true)
				for _, effect in choice and choice.effects or {} do
					if effect.kind == "setFlag" and plan.flags[effect.flag] ~= effect.value then
						ok = false
					end
				end
				if ok then
					table.insert(options, option.index)
				end
			end
			assert(#options > 0, scene.id .. "/" .. nodeId .. " : aucune réponse")
			turn += 1
			local index = options[(turn + (plan.seed or 0)) % #options + 1]
			result = DialogueFlow.choose(sessions, 1, index, request())
			assert(result.ok, scene.id .. " : réponse refusée " .. tostring(result.reason))
			run.answers[scene.id .. "/" .. nodeId .. "/" .. index] = true
			if run.pending ~= nil then
				local fact = run.pending
				run.pending = nil
				emit("choiceMade", fact)
			end
			if result.ended then
				if result.completed then
					progress({ type = "scene", target = scene.id })
				else
					plan.restless = false
				end
				return
			end
		end
		error(scene.id .. " : conversation sans fin")
	end

	local function hunt()
		emit("monsterKilled", { zone = beast.zone, species = beast.species, region = beast.region })
	end

	for _ = 1, 400 do
		progress(nil)
		local now, state, context = current()
		if now == nil or now.quest.chapter ~= "c6" then
			return run
		end
		local objective = now.objective
		assert(not now.locked, now.quest.id .. " : verrouillée au niveau " .. run.data.level)
		assert(objective ~= nil, now.quest.id .. " : sans objectif")
		table.insert(run.trail, now.quest.id .. " " .. objective.type .. " " .. objective.target)
		if objective.scene ~= nil then
			local at = objective.at or objective.target
			local scene = StoryFlow.sceneAt(Recit, state, context, at)
			assert(scene ~= nil, now.quest.id .. " : pas de scène à " .. at)
			playScene(scene)
		elseif objective.type == "escort" then
			emit("escortStep", { target = objective.target, value = objective.path[now.count + 1] })
		elseif objective.type == "interact" then
			emit("objectUsed", { target = objective.target })
		elseif objective.type == "rest" then
			emit("restTaken", { target = objective.target })
		elseif objective.type == "reach" then
			emit("placeReached", { target = objective.target })
		elseif objective.type == "kill" then
			hunt()
		elseif objective.type == "dungeon" then
			if plan.dungeon then
				emit("dungeonCleared", { target = objective.target })
			else
				hunt()
			end
		elseif objective.type == "craft" then
			run.data.materials.herbe_pale -= 2 -- les herbes de la cache suffisent
			assert(run.data.materials.herbe_pale >= 0, "pas de quoi préparer")
			emit("itemCrafted", { target = objective.target, amount = 1, kind = "consumable" })
		elseif objective.type == "forge" then
			run.data.materials.fer_brut -= 3 -- le fer de Haldren suffit
			assert(run.data.materials.fer_brut >= 0, "pas de quoi forger")
			emit("weaponForged", { target = "epee" })
		else
			error("objectif sans geste : " .. objective.type)
		end
		run.data = copy(run.data) -- déconnexion : seul le profil survit
		local ok, reason = schema.validate(run.data)
		assert(ok, "profil refusé : " .. tostring(reason))
	end
	error("bloqué en " .. tostring(run.data.mainQuest.current))
end

return function()
	local function checkEnd(run)
		for _, quest in written() do
			expect(run.data.mainQuest.done[quest.id]).to.equal(true)
			expect(run.paid[quest.id]).to.equal(1)
		end
	end

	describe("Chapitre 6 - structure", function()
		it("reprend les quêtes, niveaux et titres du squelette", function()
			local skeleton = {}
			for _, source in Suite.quests do
				if string.match(source[1], "^c6") then
					table.insert(skeleton, source)
				end
			end
			local quests = written()
			expect(#quests).to.equal(#skeleton)
			for index, source in skeleton do
				local quest = quests[index]
				expect(quest.id).to.equal(source[1])
				expect(quest.level).to.equal(source[2])
				expect(quest.coming).to.equal(nil)
				expect(Recit.textes.fr[quest.title]).to.equal(source[3])
				expect(Recit.textes.en[quest.title]).to.equal(source[4])
				-- Chaque étape annoncée (type, cible, condition) existe dans le chapitre écrit.
				for _, step in source[5] do
					local found = false
					for _, objective in quest.objectives do
						local same = objective.type == step.type and objective.target == step.target
						local condition = step.when == nil
							or (objective.when ~= nil and objective.when[1] == step.when[1])
						found = found or (same and condition)
					end
					if not found then
						error(
							source[1] .. " : étape manquante " .. step.type .. " " .. step.target
						)
					end
				end
			end
		end)
		it("passe le contrôle du moteur et des arbres de dialogue", function()
			local problems = StoryFlow.validate(Base.build(modules))
			for id in Chapitre6.scenes do
				for _, text in DialogueTree.validate(Recit.scenes[id]) do
					table.insert(problems, id .. " : " .. text)
				end
			end
			none(problems)
		end)
		it("utilise chaque scène, point et repère, sans reprendre un identifiant", function()
			local used = {}
			for _, quest in written() do
				for _, objective in quest.objectives do
					used[objective.target] = true
					used[objective.at or ""] = true
					used[objective.scene or ""] = true
					for _, id in objective.path or {} do
						used[id] = true
					end
				end
			end
			local problems = {}
			for _, list in { Chapitre6.scenes, Chapitre6.points, Chapitre6.reperes } do
				for id in list do
					if not used[id] then
						table.insert(problems, "jamais utilisé : " .. id)
					end
				end
			end
			for _, list in { Lieux.points, earlier[2].points, earlier[3].points, earlier[4].points } do
				for id in list do
					if Chapitre6.points[id] ~= nil then
						table.insert(problems, "point déjà pris : " .. id)
					end
				end
			end
			none(problems)
		end)
		it("écrit le choix du pèlerinage avec ses deux valeurs, en c6_06", function()
			expect(Drapeaux.pelerinage.writtenIn).to.equal("c6_06")
			local values = {}
			for _, node in Recit.scenes.c6_choix.nodes do
				for _, choice in node.choices do
					for _, effect in choice.effects or {} do
						if effect.flag == "pelerinage" then
							values[effect.value] = true
						end
					end
				end
			end
			for _, value in Drapeaux.pelerinage.values do
				expect(values[value]).to.equal(true)
			end
		end)
		it("donne de quoi faire la préparation et la forge demandées", function()
			local recipe
			for _, candidate in CraftRecipeData.recipes do
				if candidate.id == "c_potion_soin" then
					recipe = candidate
				end
			end
			local herbs = Chapitre6.scenes.c6_preparation.lines.b.effects[1]
			expect(herbs.item).to.equal(recipe.inputs[1].material)
			expect(herbs.count >= recipe.inputs[1].count).to.equal(true)
			expect(known.materials[Chapitre6.scenes.c6_septieme.lines.b.effects[1].item]).to.equal(
				true
			)
		end)
	end)

	describe("Chapitre 6 - le monde", function()
		local reader = CarteRelief.new(Carte)
		it("pose chaque point, repère et personnage au sec", function()
			local problems = {}
			local function dry(id, x, z)
				local _, water = reader.sample(x, z)
				if water ~= nil then
					table.insert(problems, id .. " : dans l'eau")
				end
			end
			for id, point in Chapitre6.points do
				local x, z = Lieux.position(point)
				dry(id, x, z)
			end
			for id, spot in Chapitre6.reperes do
				dry(id, spot.x, spot.z)
			end
			for _, person in Chapitre6.gens do
				dry(person.id, person.x, person.z)
				expect(person.deplace == true).to.equal(NpcData.byId[person.id] ~= nil)
				expect(Lieux.poste(person, NpcData.places)).to.be.ok()
			end
			none(problems)
		end)
		it("ne cite que des gens et des lieux qui existent", function()
			local people = {}
			for id in NpcData.byId do
				people[id] = true
			end
			for _, person in Recit.people do
				people[person.id] = true
			end
			local problems = {}
			for _, quest in written() do
				for _, objective in quest.objectives do
					local where = objective.at or objective.target
					if objective.scene ~= nil then
						if not (people[where] or Recit.points[where]) then
							table.insert(problems, quest.id .. " : " .. where)
						end
						-- Cible sans corps (lettre) : la scène a au moins le nom de qui écrit.
						if not people[objective.target] and objective.type == "talk" then
							local speaker = Recit.scenes[objective.scene]
							expect(Recit.textes.fr[speaker.nodes[speaker.start].speaker]).to.be.ok()
						end
					elseif objective.type == "reach" then
						if not Recit.reperes[objective.target] then
							table.insert(problems, quest.id .. " : " .. objective.target)
						end
					elseif
						StoryFlow.GESTURES[objective.type] and not Recit.points[objective.target]
					then
						table.insert(problems, quest.id .. " : " .. objective.target)
					end
				end
			end
			none(problems)
		end)
	end)

	describe("Chapitre 6 - textes et secret", function()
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
			for id in Chapitre6.scenes do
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
			for id, point in Chapitre6.points do
				check("hist_lieu_" .. id, 40)
				check("hist_geste_" .. point.geste, 30)
			end
			for _, person in Chapitre6.gens do
				check("hist_salut_" .. person.id, 160)
			end
			none(problems)
		end)
		it("ne dit rien de ce que les chapitres suivants révèlent", function()
			local problems = {}
			for key, text in Recit.textes.fr do
				if string.match(key, "^hist_c6") then
					local lower = string.lower(text)
					for _, word in
						{ "sceau", "promis", "rendre ta fille", "la rendre", "crypte", "cœur" }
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
				expect(string.match(key, "^hist_c6")).to.equal(nil)
			end
			for _, quest in Base.quests do
				expect(quest.chapter ~= "c6").to.equal(true)
			end
		end)
	end)

	describe("Chapitre 6 - parcours simulé", function()
		local answers, reads = {}, {}
		local function remember(run)
			for key in run.answers do
				answers[key] = true
			end
			for key in run.reads do
				reads[key] = true
			end
		end
		local ALL_READY =
			{ monstres = true, donjons = true, forge = true, artisanat = true, niveaux = true }

		it("va au bout dans toutes les branches et avec les 12 classes", function()
			local count = 0
			for index, flags in combinations() do
				for position, class in CLASSES do
					count += 1
					local run = play({
						flags = flags,
						class = class,
						seed = count,
						ready = if (index + position) % 2 == 0 then ALL_READY else nil,
						dungeon = (index + position) % 3 == 0,
						restless = (index + position) % 5 == 0,
					})
					checkEnd(run)
					expect(run.data.classId).to.equal(class)
					expect(run.data.storyFlags.pelerinage).to.equal(flags.pelerinage)
					remember(run)
				end
			end
			expect(count).to.equal(1920)
		end)

		it("reste finissable quand aucun système ne tourne", function()
			local nothing = StoryFlow.readiness({}, nil)
			for _, flags in combinations() do
				local run = play({ flags = flags, class = "clerc", ready = nothing })
				checkEnd(run)
				for _, step in run.trail do
					local kind = string.match(step, "^c6_%d%d (%a+)")
					expect(
						kind ~= "kill" and kind ~= "craft" and kind ~= "forge" and kind ~= "dungeon"
					).to.equal(true)
				end
			end
		end)

		it("joue chaque réplique et chaque réponse au moins une fois", function()
			local missed = {}
			for id in Chapitre6.scenes do
				for name, node in Recit.scenes[id].nodes do
					if not reads[id .. "/" .. name] then
						table.insert(missed, id .. "/" .. name)
					end
					for index, choice in node.choices do
						if not choice.later and not answers[id .. "/" .. name .. "/" .. index] then
							table.insert(missed, id .. "/" .. name .. "/" .. index)
						end
					end
				end
			end
			none(missed)
		end)
	end)
end
