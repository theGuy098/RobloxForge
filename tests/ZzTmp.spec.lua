--!nocheck
-- Un joueur simulé joue le prologue et les chapitres 1 à 3 en entier, avec toutes les combinaisons de choix qui
-- comptent (drapeaux, classes). Il passe par les mêmes fonctions que le serveur : faits de jeu
-- (GameEventMap), conversations (DialogueFlow), effets écrits dans un vrai profil, avancement (StoryFlow.apply).
-- Seuls manquent Roblox et les services : le déplacement, l'affichage et les combats sont remplacés par leurs faits.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local function part(name)
	if game ~= nil then
		local data =
			game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("data")
		return require(data.histoire[name])
	end
	return Loader.load("data", "histoire/" .. name)
end
-- Récit complet, suite et catalogue des choix : côté serveur seulement (ils dévoilent la fin).
local function serverPart(name)
	if game ~= nil then
		local server = game:GetService("ServerScriptService"):WaitForChild("Server")
		return require(server:WaitForChild("histoire")[name])
	end
	return (require :: any)("../src/server/histoire/" .. name)
end
local Recit = serverPart("Chapitre2Recit")
local Lieux = part("Lieux")
local StoryFlow = Loader.load("logic", "StoryFlow")
local DialogueFlow = Loader.load("logic", "DialogueFlow")
local GameEventMap = Loader.load("logic", "GameEventMap")
local DataSchema = Loader.load("logic", "DataSchema")
local Books = Loader.load("logic", "Books")
local Classes = Loader.load("logic", "Classes")
local Progression = Loader.load("logic", "Progression")
local PlayerDefaults = Loader.load("data", "PlayerDefaults")
local ClassData = Loader.load("data", "ClassData")
local ProgressionData = Loader.load("data", "ProgressionData")
local MaterialData = Loader.load("data", "MaterialData")
local ConsumableData = Loader.load("data", "ConsumableData")
local ContinentData = Loader.load("data", "ContinentData")
local NpcData = Loader.load("data", "NpcData")
local Bestiary = Loader.load("data", "Bestiary")

local schema = DataSchema.new(PlayerDefaults)
local progression = Progression.new(ProgressionData.xp)
local NOW = 1800000000
local MARGIN = 20
local STEP_LIMIT = 900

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

-- Lieux dont l'arrivée est signalée, comme dans NpcService.
local watched = {}
for _, city in ContinentData.cities do
	table.insert(watched, city)
end
for id, spot in Recit.reperes do
	local x, z = Lieux.position(spot, NpcData.places)
	table.insert(watched, { id = id, x = x, z = z, radius = spot.radius })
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

-- Hasard reproductible (chaque partie a sa graine).
local function dice(seed)
	local state = seed * 48271 % 2147483647 + 1
	return function(limit)
		state = state * 48271 % 2147483647
		return state % limit + 1
	end
end

-- `plan` : { flags = { lanterne = ..., ... }, class, seed, secret, dungeon, restless }.
local function newGame(plan)
	local random = dice(plan.seed)
	local books = Books.new({
		changeCooldownSeconds = ClassData.changeCooldownSeconds,
		commonBookPrice = ClassData.commonBookPrice,
		maxBooksPerPlayer = ClassData.maxBooksPerPlayer,
	}, Classes.new(ClassData, ProgressionData.stats.affinity))
	local game_ = {
		data = schema.default(NOW),
		paid = {},
		xp = 0,
		talkXp = 0,
		scenes = {},
		answers = {},
		reads = {},
		chapters = {},
	}
	local ids, clock = 0, 0
	local env = {
		now = NOW,
		isMaterial = function(id)
			return known.materials[id] == true
		end,
		isConsumable = function(id)
			return known.consumables[id] == true
		end,
		books = books,
		newId = function()
			ids += 1
			return "livre_" .. plan.seed .. "_" .. ids
		end,
	}
	-- Monte de niveau comme le jeu : chaque niveau apporte ses points de statistiques.
	function game_.raise(level)
		local data = game_.data
		data.unspentPoints += math.max(0, level - data.level) * PlayerDefaults.pointsPerLevel
		data.level = level
	end

	local function earn(amount)
		local data = game_.data
		local result = progression.applyXp(data.level, data.xp, amount)
		game_.raise(result.level)
		data.xp = result.xp
	end

	local extra = { secret = tostring(plan.secret or 1) }

	function game_.current()
		local state = StoryFlow.load(Recit, game_.data.mainQuest)
		local context = StoryFlow.contextOf(state, game_.data, extra)
		return StoryFlow.current(Recit, state, context), state, context
	end

	function game_.progress(event)
		local changes, moved = StoryFlow.apply(Recit, game_.data, event, extra)
		for _, change in changes do
			if change.kind == "questDone" then
				game_.paid[change.questId] = (game_.paid[change.questId] or 0) + 1
				game_.xp += change.reward.xp
				earn(change.reward.xp)
				for id, count in change.reward.consumables or {} do
					game_.data.consumables[id] = (game_.data.consumables[id] or 0) + count
				end
			elseif change.kind == "chapterDone" then
				table.insert(game_.chapters, change.chapter)
			end
		end
		return moved
	end

	function game_.emit(fact, fields)
		local result, reason = GameEventMap.plan(fact, fields)
		if result == nil then
			error("fait refusé « " .. fact .. " » : " .. tostring(reason))
		end
		local moved = false
		for _, signal in result.quests do
			local event = StoryFlow.eventFrom(signal.name, signal.payload)
			if event ~= nil then
				moved = game_.progress(event) or moved
			end
		end
		return moved
	end

	-- Déconnexion : seul le profil survit, et il doit rester valide.
	function game_.reconnect()
		game_.data = deepCopy(game_.data)
		local ok, reason = schema.validate(game_.data)
		if not ok then
			error("profil refusé : " .. tostring(reason))
		end
	end

	local function context()
		local _, _, current = game_.current()
		return current
	end

	local function request()
		clock += 1
		return {
			now = clock,
			context = context(),
			player = { x = 5, y = 0, z = 0 },
			npc = { x = 0, y = 2, z = 0 },
			commit = function(tree, effects)
				local applied, why = DialogueFlow.applyEffects(game_.data, tree, effects, env)
				if applied == nil then
					return false, why
				end
				game_.talkXp += applied.xp
				earn(applied.xp)
				for flag, value in applied.flags do
					game_.pending = { target = flag, value = value }
				end
				return true
			end,
			refresh = context,
		}
	end

	-- Une réponse conforme au plan : jamais un drapeau ou une classe d'une autre partie.
	local function allowed(node, option)
		if option.index == 0 then
			return plan.restless == true
		end
		local choice = node.choices[option.index]
		if choice.later then
			return plan.restless == true
		end
		for _, effect in choice.effects or {} do
			if effect.kind == "setFlag" and plan.flags[effect.flag] ~= effect.value then
				return false
			end
			if effect.kind == "giveBook" and effect.class ~= plan.class then
				return false
			end
		end
		return true
	end

	-- Joue une scène jusqu'au bout. Un joueur « distrait » s'en va parfois au milieu : la scène recommence.
	function game_.playScene(scene)
		local sessions = DialogueFlow.newSessions()
		local result = DialogueFlow.open(sessions, 1, scene, request())
		if not result.ok then
			error(scene.id .. " ne s'ouvre pas : " .. tostring(result.reason))
		end
		for _ = 1, 200 do
			local nodeId = sessions[1].state.nodeId
			local node = scene.nodes[nodeId]
			game_.reads[scene.id .. "/" .. nodeId] = true
			local options = {}
			for _, option in result.view.options do
				if allowed(node, option) then
					table.insert(options, option.index)
				end
			end
			if #options == 0 then
				error(scene.id .. "/" .. nodeId .. " : aucune réponse possible")
			end
			local index = options[random(#options)]
			result = DialogueFlow.choose(sessions, 1, index, request())
			if not result.ok then
				error(
					scene.id .. "/" .. nodeId .. " : réponse refusée, " .. tostring(result.reason)
				)
			end
			game_.answers[scene.id .. "/" .. nodeId .. "/" .. index] = true
			if game_.pending ~= nil then
				local fact = game_.pending
				game_.pending = nil
				game_.emit("choiceMade", fact)
			end
			if result.ended then
				if result.completed then
					game_.scenes[scene.id] = (game_.scenes[scene.id] or 0) + 1
					game_.progress({ type = "scene", target = scene.id })
				end
				return
			end
		end
		error(scene.id .. " : conversation sans fin")
	end

	local function placeOf(id)
		for _, place in watched do
			if place.id == id then
				return place
			end
		end
		error("lieu jamais signalé : " .. id)
	end

	-- Une vraie bête du jeu qui convient à la chasse.
	local function hunt(objective)
		for _, zone in Bestiary.zones do
			for _, species in zone.species do
				for _, id in { zone.id, species.id, zone.region } do
					if
						objective.target == "*"
						or objective.target == id
						or table.find(objective.also or {}, id)
					then
						return game_.emit(
							"monsterKilled",
							{ zone = zone.id, species = species.id, region = zone.region }
						)
					end
				end
			end
		end
		error("aucune bête ne convient : " .. objective.target)
	end

	-- Un geste de joueur pour l'objectif en cours. Chaque geste passe par le fait que le serveur émettrait.
	function game_.act()
		local now, state, ctx = game_.current()
		if now.locked then
			game_.raise(now.quest.level) -- le reste du jeu (chasses, métiers) fait monter
			game_.progress(nil)
			return
		end
		local objective = now.objective
		if objective == nil then
			-- Embranchement fermé ou quête à refermer : la mise à jour du serveur suffit.
			assert(game_.progress(nil), now.quest.id .. " : bloquée sans objectif")
			return
		end
		if plan.sells and objective.target == "marmite" then
			game_.data.materials.herbe_pale = nil -- il a tout vendu entre-temps
		end
		if plan.sells and objective.scene == "c2_wenna" then
			game_.data.materials.fil_lin = nil
		end
		if objective.scene ~= nil then
			local at = objective.at or objective.target
			local scene = StoryFlow.sceneAt(Recit, state, ctx, at)
			if scene == nil then
				error(now.quest.id .. " : pas de scène à " .. at)
			end
			game_.playScene(scene)
		elseif objective.type == "escort" then
			game_.emit(
				"escortStep",
				{ target = objective.target, value = objective.path[now.count + 1] }
			)
		elseif StoryFlow.GESTURES[objective.type] then
			local facts = { interact = "objectUsed", useMark = "markUsed", rest = "restTaken" }
			local id = if objective.path then objective.path[now.count + 1] else objective.target
			game_.emit(facts[objective.type], { target = id })
		elseif objective.type == "reach" then
			local place = placeOf(objective.target)
			local entered = GameEventMap.arrivals(watched, {}, place.x, place.z, MARGIN)
			for _, id in entered do
				game_.emit("placeReached", { target = id })
			end
		elseif objective.type == "kill" then
			hunt(objective)
		elseif objective.type == "dungeon" then
			if plan.dungeon then
				game_.emit("dungeonCleared", { target = objective.target })
			else
				hunt(objective.standIn)
			end
		elseif objective.type == "gather" then
			-- Sur le continent, on ne trouve pas toujours la plante exacte : la quête accepte sa famille.
			local material = objective.target
			if plan.wild then
				material = if objective.kind == "arbre" then "bois_sauvage" else "herbe_sauvage"
			else
				game_.data.materials[material] = (game_.data.materials[material] or 0) + 2
			end
			game_.emit("resourceGathered", { target = material, amount = 2, kind = objective.kind })
		elseif objective.type == "forge" then
			game_.data.materials.fer_brut -= 3 -- le fer donné par Haldren sert vraiment
			assert(game_.data.materials.fer_brut >= 0, "pas de quoi forger")
			game_.emit("weaponForged", { target = "epee" })
		elseif objective.type == "craft" then
			-- Les herbes données par Ysmé servent vraiment.
			game_.data.materials.herbe_pale -= 2
			assert(game_.data.materials.herbe_pale >= 0, "pas de quoi préparer")
			game_.emit(
				"itemCrafted",
				{ target = objective.target, amount = 1, kind = "consumable" }
			)
		elseif objective.type == "class" then
			for bookId in game_.data.books do
				books.equip(game_.data, bookId, NOW)
			end
			assert(game_.data.classId ~= nil, "aucun livre à ouvrir")
			game_.progress(nil)
		else
			error("objectif sans geste : " .. objective.type)
		end
	end

	-- Faits sans rapport avec l'objectif : ils ne doivent rien faire bouger.
	function game_.noise()
		local before = game_.data.mainQuest
		for _, fact in
			{
				{ "objectUsed", "objet_inconnu" },
				{ "markUsed", "nulle_part" },
				{ "restTaken", "sur_la_lune" },
				{ "dungeonCleared", "autre_donjon" },
				{ "npcConversation", "quelqu_un" },
				{ "choiceMade", "lanterne" },
			}
		do
			local a = StoryFlow.load(Recit, game_.data.mainQuest)
			game_.emit(fact[1], { target = fact[2] })
			local b = StoryFlow.load(Recit, game_.data.mainQuest)
			if a.index ~= b.index or a.current ~= b.current then
				print("AVANCE", fact[1], a.current, a.index, b.current, b.index, game_.data.level)
			end
		end
		if
			StoryFlow.load(Recit, before).index ~= StoryFlow.load(Recit, game_.data.mainQuest).index
		then
			error("un fait sans rapport a fait avancer l'histoire")
		end
	end

	-- Joue tout ce qui est écrit. Renvoie le nombre de gestes.
	function game_.finish()
		for step = 1, STEP_LIMIT do
			local now = game_.current()
			if now == nil or now.coming then
				return step
			end
			if plan.noise then
				game_.noise()
			end
			game_.act()
			game_.reconnect()
		end
		local now = game_.current()
		error("bloqué en " .. now.quest.id .. " objectif " .. tostring(game_.data.mainQuest.index))
	end

	return game_
end

local function combinations()
	local list = {}
	for _, lanterne in { "famille", "ami", "animal", "personne" } do
		for _, dormeur in { "tue", "libre" } do
			for _, cachette in { "dite", "tue" } do
				for _, phare in { "rallume", "noir" } do
					for _, oreille in { "pretee", "refusee" } do
						table.insert(list, {
							lanterne = lanterne,
							dormeur = dormeur,
							cachette = cachette,
							phare = phare,
							oreille = oreille,
						})
					end
				end
			end
		end
	end
	return list
end

local written = 0
for _, quest in Recit.quests do
	if not quest.coming then
		written += 1
	end
end

return function()
	-- Partagé par les tests de couverture ci-dessous.
	local answers, reads = {}, {}
	local function remember(run)
		for key in run.answers do
			answers[key] = true
		end
		for key in run.reads do
			reads[key] = true
		end
	end
	local function checkEnd(run, flags)
		expect(run.current().quest.id).to.equal("c4_01")
		expect(table.concat(run.chapters, ",")).to.equal("c0,c1,c2,c3")
		local count = 0
		for _, times in run.paid do
			expect(times).to.equal(1)
			count += 1
		end
		expect(count).to.equal(written)
		for flag, value in flags do
			expect(run.data.storyFlags[flag]).to.equal(value)
		end
	end

	describe("simulation du prologue et des chapitres 1 à 3", function()
		it("va au bout avec les 64 combinaisons de choix et les 12 classes", function()
			local seed = 0
			for _, flags in combinations() do
				for _, class in CLASSES do
					seed += 1
					local run = newGame({
						flags = flags,
						class = class,
						seed = seed,
						secret = seed % 6 + 1,
						dungeon = seed % 2 == 0,
						wild = seed % 3 == 0,
					})
					run.finish()
					checkEnd(run, flags)
					expect(run.data.classId).to.equal(class)
					remember(run)
				end
			end
			expect(seed).to.equal(768)
		end)

		it(
			"supporte un joueur qui quitte les conversations au milieu et reçoit des faits parasites",
			function()
				for seed = 1, 60 do
					local flags = combinations()[seed % 64 + 1]
					local run = newGame({
						flags = flags,
						class = CLASSES[seed % 12 + 1],
						seed = 1000 + seed,
						secret = seed % 6 + 1,
						restless = true,
						noise = true,
					})
					run.finish()
					checkEnd(run, flags)
					remember(run)
					-- Recommencer une scène ne redonne rien : un seul don par personnage.
					expect(run.data.materials.farine_cendre).to.equal(4)
					local iron = if flags.dormeur == "tue" then 4 else nil
					expect(run.data.materials.lingot_fer).to.equal(iron)
					local count = 0
					for _ in run.data.books do
						count += 1
					end
					expect(count).to.equal(1)
					expect(run.talkXp <= 180).to.equal(true) -- trois toits, 60 au plus chacun
					expect(run.talkXp >= 120).to.equal(true)
				end
			end
		)

		it("donne la même expérience de quête quel que soit le chemin", function()
			local total = nil
			for index, flags in combinations() do
				local run = newGame({ flags = flags, class = "clerc", seed = 5000 + index })
				run.finish()
				total = total or run.xp
				expect(run.xp).to.equal(total)
			end
		end)

		it("fait payer ou gagner la réputation annoncée", function()
			for index, flags in combinations() do
				local run = newGame({ flags = flags, class = "archer", seed = 6000 + index })
				-- La réputation ne descend jamais sous zéro : on part d'une ville où l'on est déjà connu.
				run.data.reputation.hautepine = { points = 50, day = 0, gained = 0, lost = 0 }
				run.finish()
				local reputation = run.data.reputation
				expect(reputation.hautepine.points).to.equal(
					if flags.cachette == "dite" then 90 else 20
				)
				local mill = if reputation.brechemoulin then reputation.brechemoulin.points else 0
				expect(mill).to.equal(if flags.dormeur == "tue" then 20 else 0)
				local port = if reputation.port_de_mareval
					then reputation.port_de_mareval.points
					else 0
				expect(port).to.equal(if flags.phare == "rallume" then 40 else 0)
			end
		end)

		it(
			"fait entendre chaque réplique et essayer chaque réponse dans au moins une partie",
			function()
				-- Parties de plus pour le hasard des petites réponses.
				for seed = 1, 60 do
					local run = newGame({
						flags = combinations()[seed % 64 + 1],
						class = CLASSES[seed % 12 + 1],
						seed = 9000 + seed,
						secret = seed % 6 + 1,
						restless = seed % 3 == 0,
						sells = seed % 4 == 0,
					})
					-- Un joueur riche, ou qui a déjà une classe, voit d'autres réponses.
					run.data.materials.bois_cendre = seed % 2 * 60
					run.data.materials.fer_brut = 40
					if seed % 5 == 0 then
						run.data.books.vieux = { classId = "epeiste", state = "equipped" }
						run.data.classId = "epeiste"
					end
					run.finish()
					remember(run)
				end
				local missed = {}
				for id, scene in Recit.scenes do
					for name, node in scene.nodes do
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
				if #missed > 0 then
					error("jamais vu : " .. table.concat(missed, ", "))
				end
			end
		)

		it("reprend un ancien prologue sans rien perdre ni bloquer", function()
			local flags = combinations()[1]
			local run = newGame({ flags = flags, class = "lancier", seed = 42 })
			run.raise(30)
			run.data.mainQuest = {
				current = "prologue_lingots",
				index = 2,
				count = 1,
				done = { prologue_port = true },
			}
			run.finish()
			checkEnd(run, flags)
			expect(run.data.mainQuest.done.prologue_port).to.equal(true)
		end)

		it("s'arrête proprement au bord du chapitre 4", function()
			local run = newGame({ flags = combinations()[3], class = "clerc", seed = 7 })
			run.finish()
			run.raise(200)
			for _, target in { "tour_commandante", "val_daube_forgeron" } do
				expect(run.emit("npcConversation", { target = target })).to.equal(false)
			end
			local now, state, context = run.current()
			expect(now.coming).to.equal(true)
			expect(StoryFlow.sceneAt(Recit, state, context, "tour_commandante")).to.never.be.ok()
			local entries = StoryFlow.journalEntries(Recit, state, context, tostring)
			expect(#entries).to.equal(written)
		end)

		it("refuse de changer un choix déjà fait", function()
			local run = newGame({ flags = combinations()[1], class = "clerc", seed = 8 })
			run.finish()
			local applied, reason = DialogueFlow.applyEffects(
				run.data,
				Recit.scenes.c1_morvane,
				{ { kind = "setFlag", flag = "cachette", value = "tue" } },
				{
					now = NOW,
					isMaterial = function()
						return true
					end,
					isConsumable = function()
						return true
					end,
				}
			)
			expect(applied).to.never.be.ok()
			expect(reason).to.equal("choice_locked")
		end)
	end)
end
