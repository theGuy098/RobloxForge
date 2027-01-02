--!nocheck
-- Joueur simulé de tout le récit (tests/HistoireComplete*.spec.lua) : HistoireSimulation étendue à tout le récit (chapitres 0 à 8, drapeau `chapitre4` allumé) : un joueur va du
-- prologue à la dernière quête sans jamais être bloqué, quels que soient ses choix, sa classe, les services allumés
-- ou éteints, ses départs au milieu d'une scène et ses déconnexions. Chaque geste est d'abord vérifié comme le
-- serveur le ferait (point montré, personnage présent, lieu signalé, donjon ouvert), puis passe par le fait qu'il
-- émettrait.
local Loader = (require :: any)(if game ~= nil then (script :: any).Parent.Loader else "./Loader")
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
	return (require :: any)("../../src/server/histoire/" .. name)
end
-- Assemblé comme Chapitre2Recit avec le drapeau allumé, sans toucher au drapeau partagé avec les autres fichiers.
local Base = part("Recit")
local Lieux = part("Lieux")
local RecitComplet = serverPart("RecitComplet")
local chapitres = { part("Prologue"), part("Chapitre1") }
for index = 2, 8 do
	local chapitre = serverPart("Chapitre" .. index)
	table.insert(chapitres, chapitre)
	for id, centre in chapitre.centres do
		Lieux.centres[id] = centre
	end
end
local Recit = RecitComplet.complete(Base.build(chapitres))
local Presences = serverPart("Presences")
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

local PresenceRecit = Loader.load("logic", "PresenceRecit")
local schema = DataSchema.new(PlayerDefaults)
local progression = Progression.new(ProgressionData.xp)
local NOW = 1800000000
local MARGIN = 20
local STEP_LIMIT = 2500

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

local function donjon(name)
	if game ~= nil then
		local server = game:GetService("ServerScriptService"):WaitForChild("Server")
		return require(server:WaitForChild("donjons")[name])
	end
	return (require :: any)("../../src/server/donjons/" .. name)
end

-- Les huit donjons à drapeau, avec le niveau que DungeonService demande pour les ouvrir.
local SUITE = {}
for _, name in { "MaraisDesNoyes", "KourganeDuPremierKhan", "ArchivesEnsablees" } do
	table.insert(SUITE, donjon(name))
end
local FIN = {}
for _, name in
	{ "ColGele", "TempleColosse", "FailleDArdent", "EnclumeFendue", "CrypteDesTroisCouronnes" }
do
	table.insert(FIN, donjon(name))
end

local ALL_ON = StoryFlow.readiness({
	monstresVal = true,
	dungeons = true,
	forgeGestes = true,
	recolte = true,
	cuisine = true,
	repairesRoute = true,
	repairesSylve = true,
	repairesCote = true,
}, { services = { "CraftingService", "ClassService" } })

-- « rien » et « tout » : avec le secours (histoireSecours). « ferme » et « ouvert » : sans lui (pas de `ready`),
-- les bêtes et les métiers tournent, les nouveaux donjons fermés ou ouverts.
local MONDES = {
	{ nom = "rien", ready = StoryFlow.readiness({}, { services = {} }) },
	{ nom = "tout", ready = ALL_ON, suite = true, fin = true },
	{ nom = "ferme" },
	{ nom = "ouvert", suite = true, fin = true },
	{ nom = "suite seule", ready = ALL_ON, suite = true },
	{ nom = "fin seule", ready = ALL_ON, fin = true },
}

-- StoryFlow.DUNGEONS est partagé avec les autres fichiers de tests : remis en état après chaque partie.
local function openDungeons(world)
	for _, group in { { SUITE, world.suite }, { FIN, world.fin } } do
		for _, def in group[1] do
			StoryFlow.DUNGEONS[def.id] = if group[2] then def.levelMin else nil
		end
	end
end

local EARLY = { "lanterne", "dormeur", "cachette", "phare", "oreille" }
local LATE = { "serment", "eau", "pelerinage", "lame", "severin", "marques" }
local Drapeaux = serverPart("Drapeaux")

local function product(names)
	local list = { {} }
	for _, name in names do
		local grown = {}
		for _, flags in list do
			for _, value in Drapeaux[name].values do
				local copy = table.clone(flags)
				copy[name] = value
				table.insert(grown, copy)
			end
		end
		list = grown
	end
	return list
end

local earlyChoices, lateChoices = product(EARLY), product(LATE)

local function choices(index)
	local flags = table.clone(lateChoices[(index - 1) % #lateChoices + 1])
	-- 29 est premier avec 64 : tous les choix d'avant reviennent, mêlés aux choix d'après.
	for name, value in earlyChoices[(index * 29 + index // 64) % #earlyChoices + 1] do
		flags[name] = value
	end
	return flags
end

-- `plan` : { flags, class, seed, secret, world, shuffle, restless, noise, cut, wild }.
local function newGame(plan)
	-- `plan.recit` : le récit avec des quêtes intercalées (petits travaux), à la place du récit commun.
	local Recit = plan.recit or Recit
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
		world = plan.world,
		cuts = {},
		tries = {},
		cleared = {},
		replaced = {},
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
		local context = StoryFlow.contextOf(state, game_.data, extra, game_.world.ready)
		return StoryFlow.current(Recit, state, context), state, context
	end

	function game_.progress(event)
		local changes, moved = StoryFlow.apply(Recit, game_.data, event, extra, game_.world.ready)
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
			return game_.mayLeave
		end
		local choice = node.choices[option.index]
		if choice.later then
			return game_.mayLeave
		end
		for _, effect in choice.effects or {} do
			if
				effect.kind == "setFlag"
				and plan.flags[effect.flag] ~= nil
				and plan.flags[effect.flag] ~= effect.value
			then
				return false
			end
			if effect.kind == "giveBook" and effect.class ~= plan.class then
				return false
			end
		end
		return true
	end

	-- Joue une scène jusqu'au bout. Un joueur « distrait » s'en va parfois au milieu : la scène recommence.
	-- `cut` : il se déconnecte après la 1re réponse, puis après la 2e, etc., jusqu'à pouvoir finir.
	function game_.playScene(scene)
		-- Un joueur distrait finit par rester : trois départs au plus par scène.
		local tries = (game_.tries[scene.id] or 0) + 1
		game_.tries[scene.id] = tries
		game_.mayLeave = plan.restless == true and tries <= 3
		local sessions = DialogueFlow.newSessions()
		local result = DialogueFlow.open(sessions, 1, scene, request())
		if not result.ok then
			error(scene.id .. " ne s'ouvre pas : " .. tostring(result.reason))
		end
		local cut = if plan.cut then (game_.cuts[scene.id] or 0) + 1 else nil
		for answered = 1, 200 do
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
			if answered == cut then
				game_.cuts[scene.id] = cut
				return
			end
		end
		error(scene.id .. " : conversation sans fin")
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

	local function fail(now, text)
		error(
			string.format(
				"%s (%s, monde %s, graine %d) : %s",
				now.quest.id,
				tostring(now.objective and now.objective.target),
				game_.world.nom,
				plan.seed,
				text
			)
		)
	end

	-- Personnage à qui l'on parle : il existe et il est là (PresenceRecit).
	local function meet(now, id)
		if NpcData.byId[id] == nil and not game_.people[id] then
			fail(now, "personne « " .. id .. " »")
		end
		local state = StoryFlow.load(Recit, game_.data.mainQuest)
		local rule = PresenceRecit.etat(Presences, id, {
			quete = state.current,
			objectif = state.index,
			drapeaux = game_.data.storyFlags,
		})
		if PresenceRecit.affichage(rule) ~= "ici" then
			fail(now, "personnage absent « " .. id .. " »")
		end
	end

	-- Comme StoryService.gesturePoint : le point que le joueur peut toucher existe et a une place.
	local function point(now, id)
		local spot = Recit.points[id]
		if spot == nil then
			fail(now, "point absent « " .. tostring(id) .. " »")
		end
		local x, z = Lieux.position(spot, NpcData.places)
		if x == nil or z == nil then
			fail(now, "point sans place « " .. id .. " »")
		end
	end

	game_.people = {}
	for _, person in Recit.people do
		game_.people[person.id] = true
	end

	-- Un geste de joueur pour l'objectif en cours. Chaque geste passe par le fait que le serveur émettrait.
	function game_.act()
		local now, state, ctx = game_.current()
		local ready = game_.world.ready
		if now.locked then
			game_.raise(now.quest.level) -- le reste du jeu (chasses, métiers) fait monter
			game_.progress(nil)
			return
		end
		local objective = now.objective
		if objective == nil then
			if not game_.progress(nil) then
				fail(now, "bloquée sans objectif")
			end
			return
		end
		if objective.type == "dungeon" then
			local needed = StoryFlow.DUNGEONS[objective.target]
			local open = needed ~= nil and game_.data.level >= needed
			if ready ~= nil and not open then
				fail(now, "donjon fermé sans remplaçant")
			end
			if open then
				game_.cleared[objective.target] = true
				game_.emit("dungeonCleared", { target = objective.target })
				return
			end
			if objective.standIn == nil then
				fail(now, "donjon fermé sans remplaçant")
			end
			game_.replaced[objective.target] = true
			if objective.standIn.type == "kill" then
				hunt(objective.standIn)
				return
			end
		end
		objective = StoryFlow.touchable(objective)
		if objective.scene ~= nil then
			local at = objective.at or objective.target
			local scene = StoryFlow.sceneAt(Recit, state, ctx, at)
			-- Sans secours, la scène d'un remplaçant n'est pas montrée : aucun récit n'en a.
			if scene == nil then
				fail(now, "pas de scène à " .. at)
			end
			if Recit.points[at] ~= nil then
				point(now, at)
			else
				meet(now, at)
			end
			game_.playScene(scene)
		elseif objective.type == "escort" then
			local step = objective.path[now.count + 1]
			point(now, step)
			game_.emit("escortStep", { target = objective.target, value = step })
		elseif StoryFlow.GESTURES[objective.type] then
			local facts = { interact = "objectUsed", useMark = "markUsed", rest = "restTaken" }
			local id = if objective.path then objective.path[now.count + 1] else objective.target
			-- La cuisine qui tourne valide elle-même, sans point à toucher.
			if not (objective.lien == "cuisine" and ready ~= nil and ready.cuisine) then
				point(now, id)
			end
			game_.emit(facts[objective.type], { target = id })
		elseif objective.type == "talk" then
			meet(now, objective.target)
			game_.emit("npcConversation", { target = objective.target })
		elseif objective.type == "reach" then
			local place = nil
			for _, candidate in watched do
				if candidate.id == objective.target then
					place = candidate
				end
			end
			if place ~= nil then
				for _, id in GameEventMap.arrivals(watched, {}, place.x, place.z, MARGIN) do
					game_.emit("placeReached", { target = id })
				end
			elseif ready ~= nil and Lieux.centres[objective.target] ~= nil then
				game_.emit("placeReached", { target = objective.target }) -- StoryService.watch
			else
				fail(now, "lieu jamais signalé")
			end
		elseif objective.type == "kill" then
			hunt(objective)
		elseif objective.type == "gather" then
			local material = objective.target
			if plan.wild then
				material = if objective.kind == "arbre" then "bois_sauvage" else "herbe_sauvage"
			else
				game_.data.materials[material] = (game_.data.materials[material] or 0) + 2
			end
			game_.emit("resourceGathered", { target = material, amount = 2, kind = objective.kind })
		elseif objective.type == "forge" then
			game_.data.materials.fer_brut = (game_.data.materials.fer_brut or 0) - 3
			if game_.data.materials.fer_brut < 0 then
				fail(now, "pas de quoi forger")
			end
			game_.emit("weaponForged", { target = "epee" })
		elseif objective.type == "craft" then
			game_.data.materials.herbe_pale = (game_.data.materials.herbe_pale or 0) - 2
			if game_.data.materials.herbe_pale < 0 then
				fail(now, "pas de quoi préparer")
			end
			game_.emit(
				"itemCrafted",
				{ target = objective.target, amount = 1, kind = "consumable" }
			)
		elseif objective.type == "class" then
			for bookId in game_.data.books do
				books.equip(game_.data, bookId, NOW)
			end
			if game_.data.classId == nil then
				fail(now, "aucun livre à ouvrir")
			end
			game_.progress(nil)
		else
			fail(now, "objectif sans geste : " .. objective.type)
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
			game_.emit(fact[1], { target = fact[2] })
		end
		if
			StoryFlow.load(Recit, before).index ~= StoryFlow.load(Recit, game_.data.mainQuest).index
		then
			error("un fait sans rapport a fait avancer l'histoire")
		end
	end

	-- Joue tout le récit. Déconnexion après chaque geste ; `shuffle` : les services changent aussi à ce moment-là.
	function game_.finish()
		local draw = dice(plan.seed + 7)
		for step = 1, STEP_LIMIT do
			openDungeons(game_.world)
			local now = game_.current()
			if now == nil then
				return step
			end
			if now.coming then
				error("quête non écrite : " .. now.quest.id)
			end
			if plan.noise then
				game_.noise()
			end
			game_.act()
			game_.reconnect()
			if plan.shuffle then
				game_.world = MONDES[draw(#MONDES)]
			end
		end
		local now = game_.current()
		fail(now, "bloqué à l'objectif " .. tostring(game_.data.mainQuest.index))
	end

	return game_
end

local function planOf(index, more)
	local plan = {
		flags = choices(index),
		class = CLASSES[(index - 1) % 12 + 1],
		seed = index,
		secret = index % 6 + 1,
		world = MONDES[(index - 1) % #MONDES + 1],
		wild = index % 3 == 0,
	}
	for key, value in more or {} do
		plan[key] = value
	end
	return plan
end

-- Une partie entière, puis tout ce qui doit être vrai à la fin. `expect` vient du fichier de test.
local function play(plan, expect)
	local Recit = plan.recit or Recit
	local run = newGame(plan)
	-- Le canal n'est proposé qu'à un joueur connu des deux villes.
	if plan.flags.eau == "canal" then
		for _, city in { "cantelame", "selvent" } do
			run.data.reputation[city] = { points = 200, day = 0, gained = 0, lost = 0 }
		end
	end
	local base = table.clone(StoryFlow.DUNGEONS)
	local ok, problem = pcall(run.finish)
	table.clear(StoryFlow.DUNGEONS)
	for id, level in base do
		StoryFlow.DUNGEONS[id] = level
	end
	if not ok then
		error(problem, 0)
	end

	expect(table.concat(run.chapters, ",")).to.equal("c0,c1,c2,c3,c4,c5,c6,c7,c8")
	local missing = {}
	for _, quest in Recit.quests do
		local times = run.paid[quest.id] or 0
		if times > 1 or (times == 0 and quest.when == nil) then
			table.insert(missing, quest.id .. " x" .. times)
		end
	end
	expect(table.concat(missing, " ")).to.equal("")
	for flag, value in plan.flags do
		expect(run.data.storyFlags[flag]).to.equal(value)
	end
	expect(run.data.mainQuest.current).to.never.be.ok()
	return run
end

return {
	StoryFlow = StoryFlow,
	Recit = Recit,
	Drapeaux = Drapeaux,
	SUITE = SUITE,
	FIN = FIN,
	EARLY = EARLY,
	LATE = LATE,
	earlyChoices = earlyChoices,
	lateChoices = lateChoices,
	planOf = planOf,
	play = play,
}
