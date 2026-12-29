--!nocheck
-- Le vrai prologue et les chapitres 1 à 3, quel que soit ce qui tourne : un joueur qui n'a que les gestes que les
-- systèmes allumés permettent va au bout. À chaque étape, le guidage a un endroit à montrer.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local function module(shared, server, path)
	if game ~= nil then
		local root = if server
			then game:GetService("ServerScriptService"):WaitForChild("Server")
			else game:GetService("ReplicatedStorage"):WaitForChild("Shared")
		for name in string.gmatch(shared, "[^/]+") do
			root = root:WaitForChild(name)
		end
		return require(root)
	end
	return (require :: any)(path)
end
local Recit = module("histoire/Chapitre2Recit", true, "../src/server/histoire/Chapitre2Recit")
local Lieux = module("data/histoire/Lieux", false, "../src/shared/data/histoire/Lieux")
local ServerConfig = module("data/ServerConfig", false, "../src/shared/data/ServerConfig")
local ValDAube = module("data/NpcValDAube", false, "../src/shared/data/NpcValDAube")
local StoryFlow = Loader.load("logic", "StoryFlow")
local DialogueFlow = Loader.load("logic", "DialogueFlow")
local DataSchema = Loader.load("logic", "DataSchema")
local Progression = Loader.load("logic", "Progression")
local PlayerDefaults = Loader.load("data", "PlayerDefaults")
local ProgressionData = Loader.load("data", "ProgressionData")
local NpcData = Loader.load("data", "NpcData")
local Books = Loader.load("logic", "Books")
local Classes = Loader.load("logic", "Classes")
local ClassData = Loader.load("data", "ClassData")

local schema = DataSchema.new(PlayerDefaults)
local progression = Progression.new(ProgressionData.xp)
local NOW = 1800000000

local SYSTEMS = { "monstres", "donjons", "forge", "recolte", "cuisine", "artisanat", "livres" }

local function only(off)
	local ready = {}
	for _, name in SYSTEMS do
		ready[name] = name ~= off
	end
	ready.niveaux = ready.monstres
	return ready
end

-- Position d'un personnage : le récit d'abord, puis la carte (postes du récit).
local function npcAt(id)
	for _, person in Recit.people do
		if person.id == id then
			local x, z = Lieux.position(person)
			return { x = x, z = z }
		end
	end
	local poste = Recit.postes[id]
	if poste ~= nil then
		return { x = poste.x, z = poste.z }
	end
	return nil
end

local function placeAt(spot)
	local x, z = Lieux.position(spot)
	return x, z
end

-- Joue jusqu'au bout du chapitre 3. Renvoie la liste des problèmes (vide : rien ne bloque).
local function play(ready, saved)
	local data = schema.default(NOW)
	if saved then
		saved(data)
	end
	local extra = { secret = "1" }
	local problems, chapters, books = {}, {}, 0
	local function earn(amount)
		local result = progression.applyXp(data.level, data.xp, amount)
		data.unspentPoints += math.max(0, result.level - data.level) * PlayerDefaults.pointsPerLevel
		data.level, data.xp = result.level, result.xp
	end
	local function current()
		local state = StoryFlow.load(Recit, data.mainQuest)
		local context = StoryFlow.contextOf(state, data, extra, ready)
		return StoryFlow.current(Recit, state, context), state, context
	end
	local function progress(event)
		local changes, moved = StoryFlow.apply(Recit, data, event, extra, ready)
		for _, change in changes do
			if change.kind == "questDone" then
				earn(change.reward.xp)
			elseif change.kind == "chapterDone" then
				table.insert(chapters, change.chapter)
			end
		end
		return moved
	end

	local env = {
		now = NOW,
		isMaterial = function()
			return true
		end,
		isConsumable = function()
			return true
		end,
		books = Books.new({
			changeCooldownSeconds = ClassData.changeCooldownSeconds,
			commonBookPrice = ClassData.commonBookPrice,
			maxBooksPerPlayer = ClassData.maxBooksPerPlayer,
		}, Classes.new(ClassData, ProgressionData.stats.affinity)),
		newId = function()
			books += 1
			return "livre_" .. books
		end,
	}

	local function playScene(scene)
		local sessions = DialogueFlow.newSessions()
		local clock = 0
		local chosen = {}
		local function request()
			clock += 1
			local _, _, context = current()
			return {
				now = clock,
				context = context,
				player = { x = 0, y = 0, z = 0 },
				npc = { x = 0, y = 0, z = 0 },
				commit = function(tree, effects)
					local applied = DialogueFlow.applyEffects(data, tree, effects, env)
					if applied == nil then
						return false
					end
					earn(applied.xp)
					for flag in applied.flags do
						table.insert(chosen, flag)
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
		for _ = 1, 100 do
			local node = scene.nodes[sessions[1].state.nodeId]
			local index
			for _, option in result.view.options do
				if option.index > 0 and not node.choices[option.index].later then
					index = option.index
					break
				end
			end
			result = DialogueFlow.choose(sessions, 1, index, request())
			for _, flag in chosen do
				progress({ type = "choose", target = flag })
			end
			table.clear(chosen)
			if result.ended then
				progress({ type = "scene", target = scene.id })
				return
			end
		end
		error(scene.id .. " : conversation sans fin")
	end

	for _ = 1, 900 do
		progress(nil)
		local now, state, context = current()
		if now == nil or now.coming then
			break
		end
		local where = now.quest.id .. " étape " .. state.index
		if now.locked then
			if not ready.monstres then
				table.insert(problems, where .. " : verrou de niveau sans rien à chasser")
				break
			end
			earn(500) -- il chasse
			continue
		end
		local o = now.objective
		if o == nil then
			table.insert(problems, where .. " : aucun objectif")
			break
		end
		local spot = StoryFlow.guideSpot(
			Recit,
			now.quest,
			state.index,
			now.count,
			context,
			npcAt,
			placeAt,
			Lieux.centres
		)
		if spot == nil then
			table.insert(
				problems,
				where .. " : rien à montrer (" .. o.type .. " " .. o.target .. ")"
			)
		end
		local needs = {
			kill = "monstres",
			gather = "recolte",
			forge = "forge",
			craft = "artisanat",
			dungeon = "donjons",
			class = "livres",
		}
		if needs[o.type] and not ready[needs[o.type]] then
			table.insert(problems, where .. " : demande le système absent " .. needs[o.type])
			break
		end
		local before = state.index .. "/" .. state.count .. "/" .. state.current
		if o.scene ~= nil then
			local at = o.at or o.target
			if Recit.points[at] == nil and npcAt(at) == nil then
				table.insert(problems, where .. " : personne à " .. at)
				break
			end
			playScene(StoryFlow.sceneAt(Recit, state, context, at))
		elseif o.type == "escort" then
			progress({ type = "escort", target = o.target, value = o.path[now.count + 1] })
		elseif o.type == "kill" then
			local target = if o.target == "*" then "loup_gris" else o.target
			progress({ type = "kill", target = target })
		elseif o.type == "gather" then
			progress({ type = "gather", target = o.target, amount = 2, kind = o.kind })
		elseif o.type == "forge" then
			progress({ type = "forge", target = "epee" })
		elseif o.type == "craft" then
			progress({ type = "craft", target = o.target })
		elseif o.type == "class" then
			data.classId = "clerc"
			progress(nil)
		else
			progress({
				type = o.type,
				target = if o.path then o.path[now.count + 1] else o.target,
			})
		end
		local after = StoryFlow.load(Recit, data.mainQuest)
		if before == after.index .. "/" .. after.count .. "/" .. tostring(after.current) then
			table.insert(problems, where .. " : n'avance pas (" .. o.type .. " " .. o.target .. ")")
			break
		end
	end
	local now = current()
	if now ~= nil and not now.coming and #problems == 0 then
		table.insert(problems, "pas fini : " .. now.quest.id)
	end
	return problems, chapters, data
end

local function finishes(ready, saved)
	local problems, chapters = play(ready, saved)
	if #problems > 0 then
		error(table.concat(problems, " | "))
	end
	return chapters
end

return function()
	describe("Histoire sans blocage", function()
		it("finit avec tous les drapeaux éteints", function()
			local features = {}
			for flag in ServerConfig.features do
				features[flag] = false
			end
			local ready = StoryFlow.readiness(features, { services = {} })
			local chapters = finishes(ready)
			expect(table.concat(chapters, ",")).to.equal("c0,c1,c2,c3")
		end)

		it("finit avec les profils val_daube et tranche", function()
			for _, name in { "val_daube", "tranche" } do
				local profile = ServerConfig.profiles[name]
				local features = {}
				for _, flag in profile.features do
					features[flag] = true
				end
				finishes(StoryFlow.readiness(features, profile))
			end
		end)

		it("finit avec tout allumé, puis avec un seul système coupé à la fois", function()
			finishes(only(nil))
			for _, off in SYSTEMS do
				finishes(only(off))
			end
		end)

		it("traduit les drapeaux et les services en « prêt »", function()
			local ready = StoryFlow.readiness(
				{ monstresVal = true, cuisine = true },
				{ services = { "ForgeService" } }
			)
			expect(ready.monstres).to.equal(true)
			expect(ready.niveaux).to.equal(true)
			expect(ready.cuisine).to.equal(true)
			expect(ready.forge).to.equal(true)
			expect(ready.recolte).to.equal(false)
			expect(ready.donjons).to.equal(false)
		end)

		it("garde le vrai objectif quand le système tourne", function()
			local hunt = Recit.byId.c0_02.objectives[3]
			expect(StoryFlow.effective(hunt, { ready = only(nil) }).type).to.equal("kill")
			expect(StoryFlow.effective(hunt, { ready = only("monstres") }).type).to.equal(
				"interact"
			)
		end)

		it("sans « prêt », reste comme avant : la chasse bloque au niveau 1", function()
			local data = { level = 1, storyFlags = {}, materials = {}, consumables = {} }
			data.mainQuest = { current = "c0_02", index = 3, count = 0, done = {} }
			local state = StoryFlow.load(Recit, data.mainQuest)
			local context = StoryFlow.contextOf(state, data, {})
			expect(StoryFlow.current(Recit, state, context).locked).to.equal(true)
		end)

		it("fait repartir une ancienne sauvegarde bloquée", function()
			for _, saved in
				{
					{ current = "c0_02", index = 3, count = 4 },
					{ current = "c0_03", index = 2, count = 5 },
					{ current = "c0_06", index = 3, count = 7 },
					{ current = "c1_06", index = 2, count = 0 },
					{ current = "c3_06", index = 2, count = 0 },
				}
			do
				for _, off in { "monstres", "recolte", "donjons" } do
					finishes(only(off), function(data)
						data.level, data.unspentPoints = 1, 0
						data.mainQuest = table.clone(saved)
						data.mainQuest.done = {}
						for _, quest in Recit.quests do
							if quest.id == saved.current then
								break
							end
							data.mainQuest.done[quest.id] = true
						end
					end)
				end
			end
		end)

		it("ne laisse pas un donjon que le serveur n'ouvre pas", function()
			local marais = Recit.byId.c3_06.objectives[2]
			expect(StoryFlow.DUNGEONS[marais.target]).to.never.be.ok()
			expect(StoryFlow.effective(marais, { ready = only(nil) }).type).to.equal("kill")
			local phare = Recit.byId.c2_06.objectives[2]
			expect(StoryFlow.effective(phare, { ready = only(nil) }).type).to.equal("dungeon")
		end)

		it("trouve au Val d'Aube chaque habitant que le prologue vise", function()
			local habitants = {}
			for _, person in ValDAube.habitants do
				habitants[person.id] = true
			end
			local missing = {}
			for _, quest in Recit.quests do
				if quest.chapter ~= "c0" then
					continue
				end
				for _, o in quest.objectives do
					local scene = if o.scene then Recit.scenes[o.scene] else nil
					local id = if scene then scene.npcId else nil
					if id ~= nil and Recit.points[id] == nil then
						local known = if string.match(id, "^val_daube_")
							then habitants[id] == true
							else NpcData.byId[id] ~= nil and Recit.postes[id] ~= nil
						if not known then
							table.insert(missing, id)
						end
					end
				end
			end
			expect(table.concat(missing, ",")).to.equal("")
		end)
	end)
end
