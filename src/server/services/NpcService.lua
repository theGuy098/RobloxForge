--!strict
-- PNJ des villes et relais : apparition à l'approche des joueurs, rondes, dialogue, quêtes
-- secondaires, commerce (via la boutique de CraftingService) et transport. Le serveur vérifie la
-- distance au PNJ à chaque action ; la logique vient de shared/logic (Dialogue, SideQuests,
-- Travel, npc/Marche).
--
-- Rondes : le trajet d'un PNJ ne dépend que de l'heure du serveur. Des attributs le décrivent, et
-- chaque client calcule le mouvement ; le serveur ne fait que savoir où est le PNJ.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Bestiary = require(Shared.data.Bestiary)
local BuildingKit = require(Shared.data.BuildingKit)
local ContinentData = require(Shared.data.ContinentData)
local NpcData = require(Shared.data.NpcData)
local ServerConfig = require(Shared.data.ServerConfig)
local NpcMarcheData = require(Shared.data.NpcMarcheData)
local NpcModules = require(Shared.data.NpcModules)
local SideQuestData = require(Shared.data.SideQuestData)
local Strings = require(Shared.data.Strings)
local Buildings = require(Shared.logic.Buildings)
local WorldPlaces = require(Shared.logic.WorldPlaces)
local LocalZones = require(Shared.logic.LocalZones)
local CityPlan = require(Shared.logic.CityPlan)
local Dialogue = require(Shared.logic.Dialogue)
local GameClock = require(Shared.logic.GameClock)
local GameEventMap = require(Shared.logic.GameEventMap)
local Marche = require(Shared.logic.npc.Marche)
local NpcComposer = require(Shared.logic.NpcComposer)
local NpcGrid = require(Shared.logic.NpcGrid)
local NpcLook = require(Shared.logic.NpcLook)
local NpcPresence = require(Shared.logic.NpcPresence)
local NpcRoster = require(Shared.logic.NpcRoster)
local SideQuests = require(Shared.logic.SideQuests)
local Spawning = require(Shared.logic.Spawning)
local Travel = require(Shared.logic.Travel)
local AuditLog = require(script.Parent.AuditLog)
local ClassService = require(script.Parent.ClassService)
local CraftingService = require(script.Parent.CraftingService)
local ForgeService = require(script.Parent.ForgeService)
local NpcAssembler = require(script.Parent.NpcAssembler)
local ApparencesRoles = require(script.Parent.Parent.histoire.ApparencesRoles)
local NpcOutfit = require(script.Parent.NpcOutfit)
local DestinyService = require(script.Parent.DestinyService)
local ProgressionService = require(script.Parent.ProgressionService)
local DataService = require(script.Parent.Parent.persistence.DataService)
local SafeTeleport = require(script.Parent.SafeTeleport)
local GameEvents = require(script.Parent.GameEvents)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)
local SuccesEnvois = require(script.Parent.SuccesEnvois)

local sideQuests = SideQuests.new(SideQuestData)
-- Villes du monde chargé : le continent au départ, remplacé par celles du monde local si c'est lui qui est chargé
-- (chooseTravel, appelé par spawnWorld une fois Workspace.World connu).
local travel: Travel.Travel = Travel.new(WorldPlaces.cities(true), NpcData.travel)

-- Identifiant d'un lieu de voyage : « brechemoulin_depart » (lieu de départ des PNJ locaux) et « brechemoulin »
-- (la ville du voyage) désignent la même ville.
local DEPART_SUFFIX = "_depart"
local function travelPlaceId(placeId: string): string
	if string.sub(placeId, -#DEPART_SUFFIX) == DEPART_SUFFIX then
		return string.sub(placeId, 1, #placeId - #DEPART_SUFFIX)
	end
	return placeId
end

local PROMPT_RANGE = NpcData.promptDistance + NpcData.rangeTolerance
-- Attente de Workspace.World au démarrage (s). init.server.lua crée World de façon synchrone avec son attribut
-- `Continent` (BootstrapService.ensureWorld pose l'attribut avant de le parenter) ; un World déjà dans le lieu a
-- l'attribut ou non dès le chargement : à l'instant où World existe, le mode est donc définitif.
local WORLD_WAIT_SECONDS = 60

local NpcService = {}

-- Centre des lieux du monde chargé. Le continent utilise les coordonnées de NpcData ; le monde local de la
-- place (3072 studs) ne contient que les lieux de départ, décalés de ContinentData.start.z (voir
-- activateLocalWorld).
local places: { [string]: { x: number, y: number, z: number } } = NpcData.places
local localWorld = false
-- Village posé dans Workspace.Carte (sans Workspace.World) : le sol se mesure aussi, voir openValDAube.
local valDaube = false
local spawnStarted = false
-- Hauteur du rayon de recherche du sol au-dessus de la hauteur du lieu (studs) : sous les auvents des étals et des
-- forges (au moins 5 studs au-dessus du sol), au-dessus des petites bosses du terrain (moins de 2 studs).
local GROUND_RAY_ABOVE = 2
-- Profondeur de la recherche du sol (studs) : couvre une berge et un ponton.
local GROUND_RAY_DEPTH = 40
-- Éléments de Workspace.World qui ne sont pas des sols praticables (le rayon les ignore).
local NOT_GROUND = { Vegetation = true, Ressources = true, Camps = true }
local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Include
groundParams.IgnoreWater = true

-- PNJ actuellement instanciés.
local bodies: { [string]: Model? } = {}
local travelling: { [Player]: boolean } = {}

-- Ronde d'un PNJ déjà apparu au moins une fois. Elle continue quand son corps est retiré.
type Walk = {
	route: Marche.Route,
	text: string,
	stride: number,
	-- Heure du serveur + shift = instant du trajet.
	shift: number,
	haltAt: number?,
	resumeAt: number?,
}
local walks: { [string]: Walk } = {}
-- PNJ arrêtés pour parler : à qui, et depuis quand (dernier échange).
local listeners: { [string]: { player: Player, since: number } } = {}
-- Vrai si ce PNJ a un arbre de dialogue à proposer dans le panneau ordinaire. Branché par DialogueService.
local hasTree: ((string) -> boolean)? = nil
-- Conversation ouverte de chaque joueur (identifiant du PNJ). Deux joueurs peuvent parler au même PNJ.
local talking: { [Player]: string? } = {}
-- Lieux où se trouve chaque joueur en ce moment (villes, relais, lieux de départ, repères ajoutés).
local whereabouts: { [Player]: { [string]: boolean } } = {}
-- Rayon d'arrivée des lieux de départ, qui n'ont pas de rayon dans leurs données, et marge de sortie (studs).
local START_PLACE_RADIUS = 160
local LEAVE_MARGIN = 40

local function placeName(id: string): string
	return NpcData.placeNames[id] or id
end

local function sampleOf(walk: Walk): Marche.Sample
	local now = Workspace:GetServerTimeNow()
	return Marche.sample(walk.route, Marche.pathTime(now, walk.shift, walk.haltAt, walk.resumeAt))
end

-- Position actuelle d'un PNJ (hauteur du buste) : son poste, ou le point de sa ronde.
-- Nil si le lieu n'existe pas dans le monde chargé.
local function positionOf(npc: NpcData.Npc): Vector3?
	local place = places[npc.place]
	if place == nil then
		return nil
	end
	local walk = walks[npc.id]
	if walk then
		local at = sampleOf(walk)
		return Vector3.new(at.x, place.y + 3, at.z)
	end
	return Vector3.new(place.x + npc.x, place.y + 3, place.z + npc.z)
end

---------------------------------------------------------------------------------------- Rondes

local cityRounds: { [string]: { [string]: { Marche.Waypoint } } } = {}
local roundDeps =
	{ continent = ContinentData, kit = BuildingKit, cityPlan = CityPlan, buildings = Buildings }

-- Rondes d'un lieu, relatives à son centre ; aucune hors des villes (rues inconnues).
local function roundsOf(placeId: string): { [string]: { Marche.Waypoint } }
	local cached = cityRounds[placeId]
	if cached then
		return cached
	end
	local rounds: { [string]: { Marche.Waypoint } } = {}
	for index, city in ContinentData.cities do
		if city.id == placeId then
			local people: { Marche.Person } = {}
			for _, npc in NpcData.npcs do
				if npc.place == placeId then
					table.insert(people, {
						id = npc.id,
						role = npc.role,
						x = npc.x,
						z = npc.z,
						faceX = npc.faceX,
						faceZ = npc.faceZ,
						-- Le forgeron reste à son poste.
						fixed = npc.forge == true,
					})
				end
			end
			local free = NpcRoster.walkArea(roundDeps :: any, city, index, NpcMarcheData.obstacles)
			rounds = Marche.planRounds(people, free, NpcMarcheData.rounds)
		end
	end
	-- Lieux de départ : pas de rues connues, mais de petites rondes écrites à la main autour du poste.
	for _, npc in NpcData.npcs do
		local steps = NpcMarcheData.startRounds[npc.id]
		-- Trajets relevés dans le monde local seulement : sur le continent, les rues sont celles de la ville.
		if localWorld and npc.place == placeId and steps ~= nil then
			local points: { Marche.Waypoint } = {}
			for _, step in steps do
				table.insert(
					points,
					{ x = npc.x + step.dx, z = npc.z + step.dz, pause = step.pause }
				)
			end
			rounds[npc.id] = points
		end
	end
	cityRounds[placeId] = rounds
	return rounds
end

-- Longueurs des jambes du corps assemblé : la foulée en dépend.
local function rigOf(model: Model): Marche.Rig
	local function point(limb: string, name: string): Vector3?
		local part = model:FindFirstChild(limb)
		local found = part and part:FindFirstChild(name .. "RigAttachment")
		return if found and found:IsA("Attachment") then found.Position else nil
	end
	local hip = point("LeftUpperLeg", "LeftHip")
	local knee = point("LeftUpperLeg", "LeftKnee")
	local shinTop = point("LeftLowerLeg", "LeftKnee")
	local ankle = point("LeftLowerLeg", "LeftAnkle")
	local socket = point("LowerTorso", "LeftHip")
	if hip and knee and shinTop and ankle and socket then
		return {
			thigh = (knee - hip).Magnitude,
			shin = (ankle - shinTop).Magnitude,
			hipHalf = math.abs(socket.X),
		}
	end
	return NpcMarcheData.rig
end

local function walkOf(npc: NpcData.Npc, model: Model): Walk?
	local existing = walks[npc.id]
	if existing then
		return existing
	end
	local round = roundsOf(npc.place)[npc.id]
	if round == nil then
		return nil
	end
	local place = places[npc.place]
	local world: { Marche.Waypoint } = {}
	for i, point in round do
		world[i] = { x = place.x + point.x, z = place.z + point.z, pause = point.pause }
	end
	local variation = Marche.variation(npc.id, NpcMarcheData)
	-- Un cycle couvre deux pas : à la vitesse de référence, il dure cycleSeconds.
	local stride = 2 * Marche.stepLength(NpcMarcheData, rigOf(model))
	local speed = stride / NpcMarcheData.cycleSeconds * variation.speed
	local text = Marche.encode(world)
	-- Compilé depuis le texte, comme chez le client : les deux calculs sont identiques.
	local walk: Walk = {
		route = Marche.compile(Marche.decode(text), speed, NpcMarcheData.roundTurnRate),
		text = text,
		stride = stride,
		shift = variation.offset - Workspace:GetServerTimeNow(),
	}
	walks[npc.id] = walk
	return walk
end

local function publish(model: Model, walk: Walk)
	model:SetAttribute("Round", walk.text)
	model:SetAttribute("Speed", walk.route.speed)
	model:SetAttribute("Stride", walk.stride)
	model:SetAttribute("TimeShift", walk.shift)
	model:SetAttribute("HaltAt", walk.haltAt)
	model:SetAttribute("ResumeAt", walk.resumeAt)
end

-- Replace le corps côté serveur (invite de dialogue, boutique) ; le mouvement visible est calculé
-- par chaque client.
local function follow(model: Model, walk: Walk)
	local at = sampleOf(walk)
	local current = model:GetPivot().Position
	local target = Vector3.new(at.x, current.Y, at.z)
	if (target - current).Magnitude > 0.5 then
		model:PivotTo(CFrame.new(target) * CFrame.Angles(0, at.yaw, 0))
	end
end

-- Le PNJ s'arrête et se tourne vers celui qui lui parle.
local function attend(player: Player, npc: NpcData.Npc)
	local model = bodies[npc.id]
	if model == nil then
		return
	end
	local now = Workspace:GetServerTimeNow()
	listeners[npc.id] = { player = player, since = now }
	model:SetAttribute("Listener", player.UserId)
	local walk = walks[npc.id]
	if walk and walk.haltAt == nil then
		walk.haltAt = Marche.pathTime(now, walk.shift, nil, walk.resumeAt)
		walk.resumeAt = nil
		publish(model, walk)
		follow(model, walk)
	end
end

local function release(npcId: string)
	local listener = listeners[npcId]
	if listener ~= nil and talking[listener.player] == npcId then
		talking[listener.player] = nil
	end
	listeners[npcId] = nil
	local walk = walks[npcId]
	if walk and walk.haltAt then
		-- Le temps de se retourner avant de repartir.
		local resume = Workspace:GetServerTimeNow() + NpcMarcheData.talk.resumeDelay
		walk.shift = walk.haltAt - resume
		walk.resumeAt = resume
		walk.haltAt = nil
	end
	local model = bodies[npcId]
	if model then
		model:SetAttribute("Listener", nil)
		if walk then
			publish(model, walk)
		end
	end
end

local function livingRoot(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if root == nil or humanoid == nil or humanoid.Health <= 0 then
		return nil
	end
	return root :: BasePart
end

local function isNear(player: Player, npc: NpcData.Npc): boolean
	local root = livingRoot(player)
	local position = positionOf(npc)
	return root ~= nil and position ~= nil and (root.Position - position).Magnitude <= PROMPT_RANGE
end

local function notice(player: Player, text: string)
	RemoteService.push(player, "NpcNotice", { text = text })
end

-- Les profils créés avant les PNJ n'ont pas ces champs : ils sont ajoutés au premier usage.
local function ensure(data: DataService.PlayerData): ({ [string]: boolean }, SideQuests.State)
	local discovered = data.discovered or {}
	local quests = data.quests or sideQuests.newState()
	data.discovered = discovered
	data.quests = quests
	return discovered, quests
end

local function objective(quest: any, progress: number): string
	if quest.kind == "kill" and quest.hunt ~= nil then
		-- Avis de recherche : la créature nommée, pas un niveau.
		return Strings.get(
			"quest_objective_hunt",
			Strings.get("monster_" .. quest.hunt),
			progress,
			quest.count
		)
	elseif quest.kind == "kill" then
		return Strings.get("quest_objective_kill", progress, quest.count, quest.monsterLevel)
	elseif quest.kind == "harvest" then
		return Strings.get(
			"quest_objective_harvest",
			Strings.get("material_" .. quest.material),
			progress,
			quest.count
		)
	end
	local target = NpcData.byId[quest.target]
	return Strings.get("quest_objective_message", target.name, placeName(target.place))
end

-- Zone de chasse du donneur d'une quête (monde local seulement), pour les succès « quêtes par zone ».
local function zoneOfQuest(quest: any): string?
	if not localWorld then
		return nil
	end
	local giver = NpcData.byId[quest.giver]
	local position = if giver ~= nil then positionOf(giver) else nil
	if position == nil then
		return nil
	end
	return "zone_" .. LocalZones.regionAt(position.X, position.Z)
end

-- Clé de texte d'une quête (quest_<id>_title / _text / _thanks) si elle existe dans Strings, sinon nil :
-- le client traduit avec la clé et garde le texte brut en repli.
local function questKey(questId: string, part: string): string?
	local key = "quest_" .. questId .. "_" .. part
	return if Strings.has(key) then key else nil
end

-- Tout ce que le panneau de dialogue doit afficher.
-- Récit de la quête principale en cours, dit par son donneur (branché par QuestService) : nil si ce PNJ n'a rien à
-- raconter à ce joueur.
local storyProvider: ((Player, string) -> any?)? = nil

-- Présence propre à chaque joueur (PresenceRecitService) : nil = présent, false = absent, table = sa forge.
local presenceRule: ((Player, string) -> any)? = nil
local function presenceOf(player: Player, npcId: string): any
	if presenceRule == nil then
		return nil
	end
	return presenceRule(player, npcId)
end

local function presented(stand: any, result: any): any
	if stand and result ~= nil then
		result.name, result.job = stand.name, stand.job
		result.text, result.textKey = stand.text, stand.textKey
		result.choices, result.quests, result.tree = {}, {}, false
		result.story, result.destinations = nil, nil
	end
	return result
end

local function view(
	data: DataService.PlayerData,
	npc: NpcData.Npc,
	nodeId: string,
	player: Player?
): { [string]: any }?
	local node = Dialogue.node(npc.dialogue, nodeId)
	if node == nil then
		return nil
	end
	local discovered, state = ensure(data)
	local text = node.text
	local quests = {}
	for _, entry in sideQuests.forNpc(state, npc.id, data.level, data.materials) do
		local quest = entry.quest
		table.insert(quests, {
			id = quest.id,
			title = quest.title,
			text = quest.text,
			titleKey = questKey(quest.id, "title"),
			textKey = questKey(quest.id, "text"),
			thanksKey = questKey(quest.id, "thanks"),
			status = entry.status,
			objective = objective(quest, entry.progress),
			level = quest.level,
			xp = quest.reward.xp,
			ecus = quest.reward.ecus,
		})
	end
	local destinations = nil
	if npc.role == "passeur" then
		destinations = {}
		for _, destination in travel.destinations(discovered, travelPlaceId(npc.place)) do
			table.insert(destinations, {
				id = destination.id,
				name = placeName(destination.id),
				km = destination.km,
				cost = destination.cost,
			})
		end
	end
	local position = positionOf(npc) or Vector3.zero
	return {
		npcId = npc.id,
		name = npc.name,
		role = npc.role,
		job = npc.title or Strings.get("npc_role_" .. npc.role),
		place = placeName(npc.place),
		text = text,
		textKey = node.textKey,
		choices = node.choices,
		quests = quests,
		story = if storyProvider ~= nil and player ~= nil
			then storyProvider(player, npc.id)
			else nil,
		destinations = destinations,
		shop = npc.role == "marchand",
		forge = npc.forge == true,
		tree = hasTree ~= nil and hasTree(npc.id),
		ecus = data.ecus,
		position = position,
	}
end

local function refreshInventory(player: Player)
	ProgressionService.pushInitial(player)
	ForgeService.pushInitial(player)
	CraftingService.pushInitial(player)
end

-- Seul point d'émission du fait « conversation » : à l'ouverture réelle, par l'invite ou par le premier
-- message du panneau. Les répliques suivantes de la même conversation n'émettent rien.
local function beginTalk(player: Player, npc: NpcData.Npc)
	talking[player] = npc.id
	pcall(GameEvents.emit, player, "npcConversation", { target = npc.id })
end

-- Conversation prise en charge par un autre service (scène d'histoire, arbre de dialogue) : renvoie vrai si
-- elle s'est ouverte, et le panneau ordinaire ne s'affiche alors pas. Branché par StoryService.
local opener: ((Player, string) -> boolean)? = nil

local function onTalk(player: Player, npcId: string, nodeId: string): any
	local data = DataService.get(player)
	local npc = NpcData.byId[npcId]
	if data == nil or npc == nil then
		return nil
	end
	if not isNear(player, npc) then
		return { ok = false, reason = "too_far" }
	end
	local stand = presenceOf(player, npc.id)
	if stand == false then
		return { ok = false, reason = "too_far" }
	end
	-- Chaque réplique rappelle NpcTalk : seule l'ouverture de la conversation compte comme un fait de jeu.
	local opening = stand == nil and talking[player] ~= npc.id
	attend(player, npc)
	local result = presented(stand, view(data, npc, nodeId, player))
	if result == nil then
		return { ok = false, reason = "unknown_node" }
	end
	if opening then
		beginTalk(player, npc)
	end
	return { ok = true, view = result }
end

local function onQuest(player: Player, npcId: string, questId: string, action: string): any
	local data = DataService.get(player)
	local npc = NpcData.byId[npcId]
	if data == nil or npc == nil then
		return nil
	end
	if presenceOf(player, npc.id) ~= nil then
		return { ok = false, reason = "too_far" }
	end
	if not isNear(player, npc) then
		return { ok = false, reason = "too_far" }
	end
	attend(player, npc)
	local _, state = ensure(data)
	local ok, reason, message = false, nil :: string?, nil :: string?
	local thanksKey: string? = nil
	if action == "accept" then
		ok, reason = sideQuests.accept(state, questId, npcId, data.level)
		if ok then
			message = Strings.get("quest_accepted", SideQuestData.byId[questId].title)
		end
	elseif action == "abandon" then
		ok, reason = sideQuests.abandon(state, questId)
		if ok then
			message = Strings.get("quest_abandoned")
		end
	else
		local reward
		ok, reason, reward = sideQuests.turnIn(state, questId, npcId, data.materials)
		if ok and reward ~= nil then
			ProgressionService.grant(player, reward.xp, reward.ecus)
			DestinyService.action(player, "quest")
			pcall(
				GameEvents.emit,
				player,
				"questCompleted",
				{ kind = "side", zone = zoneOfQuest(SideQuestData.byId[questId]), npc = npcId }
			)
			refreshInventory(player)
			thanksKey = questKey(questId, "thanks")
			message = SideQuestData.byId[questId].thanks
				.. " "
				.. Strings.get("quest_reward", reward.xp, reward.ecus)
		end
	end
	AuditLog.record(
		"side_quest",
		{ userId = player.UserId, quest = questId, action = action, ok = ok, reason = reason }
	)
	return {
		ok = ok,
		reason = reason,
		message = message,
		thanksKey = thanksKey,
		view = view(data, npc, Dialogue.start, player),
	}
end

-- Déplace le personnage vers (x, z) par le garde-fou commun (SafeTeleport) : le sol doit être vérifié (hors eau,
-- hors mur, 5 studs libres). Renvoie faux, sans rien déplacer, si aucun sol sûr n'existe : le joueur n'est alors
-- pas débité. Sur le continent, le personnage reste figé tant que le terrain d'arrivée n'est pas généré.
local function teleport(player: Player, place: any): boolean
	travelling[player] = true
	local moved = SafeTeleport.move(player, place.x, place.z, {
		continent = not localWorld,
		hintY = place.y,
		onDone = function()
			travelling[player] = nil
		end,
	})
	if not moved then
		travelling[player] = nil
		return false
	end
	return true
end

-- Règle du trajet guidé, branchée par QuestService quand le drapeau `guide` est actif : renvoie vrai si le
-- trajet vers `placeId` est celui que le guidage propose (il est alors gratuit). Absente = aucun trajet gratuit.
local guidedRule: ((Player, string, Vector3) -> boolean)? = nil

local function onTravel(player: Player, npcId: string, placeId: string): any
	local data = DataService.get(player)
	local npc = NpcData.byId[npcId]
	if data == nil or npc == nil or npc.role ~= "passeur" then
		return nil
	end
	local root = livingRoot(player)
	if root == nil or travelling[player] or not isNear(player, npc) then
		return { ok = false, reason = "too_far" }
	end
	attend(player, npc)
	local discovered = ensure(data)
	-- La destination doit exister dans les deux tables avant tout débit.
	-- Monde local : les villes du voyage sont celles de WorldPlaces (même source que la carte), pas les ancres des PNJ.
	local destination = nil
	if type(placeId) == "string" then
		destination = if localWorld then WorldPlaces.byId(false, placeId) else places[placeId]
	end
	if destination == nil then
		AuditLog.record("travel", {
			userId = player.UserId,
			from = npc.place,
			to = tostring(placeId),
			cost = 0,
			ok = false,
		})
		return { ok = false, reason = "unknown_place" }
	end
	-- Le paiement est calculé sur une copie : data.ecus n'est touché qu'une fois le voyage parti.
	local traveller = { discovered = discovered, ecus = data.ecus }
	-- Trajet proposé par le guidage : gratuit, seulement vers un lieu déjà découvert.
	local rule = guidedRule
	local guided = rule ~= nil
		and discovered[placeId] == true
		and rule(player, placeId, root.Position)
	local ok: boolean, reason: string?, price: number
	if guided then
		ok, reason, price = true, nil, 0
	else
		ok, reason, price = travel.pay(traveller, travelPlaceId(npc.place), placeId)
	end
	if ok and not teleport(player, destination) then
		ok, reason = false, "travel_failed"
	end
	AuditLog.record(
		"travel",
		{ userId = player.UserId, from = npc.place, to = placeId, cost = price, ok = ok }
	)
	if not ok then
		return { ok = false, reason = reason }
	end
	data.ecus = traveller.ecus
	ProgressionService.pushInitial(player)
	return { ok = true, message = Strings.get("travel_arrived", placeName(placeId), price) }
end

local function onKill(player: Player, monsterLevel: number, species: string?)
	local data = DataService.get(player)
	if data == nil then
		return
	end
	local _, state = ensure(data)
	for _, quest in sideQuests.recordKill(state, monsterLevel, species) do
		if sideQuests.isComplete(state, quest.id, data.materials) then
			notice(player, Strings.get("quest_ready_notice", quest.title))
		end
	end
end

-- Pièces interchangeables de chaque PNJ, sans doublon dans un même lieu. Vide tant que
-- NpcModules l'est : les PNJ sont alors habillés en pièces simples.
local compositions: { [string]: NpcComposer.Composition } = {}
do
	local people: { [string]: { NpcComposer.Person } } = {}
	for _, npc in NpcData.npcs do
		local list = people[npc.place] or {}
		people[npc.place] = list
		table.insert(list, {
			id = npc.id,
			job = NpcLook.tradeOf(npc :: any),
			sex = if NpcLook.isFemale(npc :: any) then "femme" else "homme",
		})
	end
	for _, list in people do
		for id, composition in NpcComposer.composePlace(NpcModules, list) do
			compositions[id] = composition
		end
	end
end

-- Gabarits de personnages : un par corpulence, créé une seule fois puis cloné et habillé.
local templates: { [string]: Model? } = {}

local function makeTemplate(build: NpcComposer.Build): Model
	local ok, result = pcall(function()
		local description = Instance.new("HumanoidDescription")
		return Players:CreateHumanoidModelFromDescription(description, Enum.HumanoidRigType.R15)
	end)
	local model: Model
	if ok then
		model = result
	else
		-- Secours : silhouette simple si la création du personnage échoue.
		AuditLog.record("npc_model_failed", { error = tostring(result) }, "warn")
		model = Instance.new("Model")
		local part = Instance.new("Part")
		part.Name = "HumanoidRootPart"
		part.Size = Vector3.new(2, 5, 1.4)
		part.Parent = model
		model.PrimaryPart = part
	end
	for _, item in model:GetDescendants() do
		if item:IsA("BaseScript") or item:IsA("BodyColors") then
			item:Destroy()
		elseif item:IsA("BasePart") then
			item.CastShadow = false
			item.CanTouch = false
		end
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		humanoid.EvaluateStateMachine = false
		-- Sinon le Humanoid rétablirait les proportions d'origine.
		humanoid.AutomaticScalingEnabled = false
	end
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	root.Anchored = true
	NpcOutfit.prepare(model)
	NpcOutfit.shape(model, build)
	-- Le corps et sa tenue arrivent d'un bloc chez le client.
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	return model
end

-- Repère au-dessus de la tête : { signe, couleur }.
local MARKERS: { [string]: { sign: string, color: Color3 } } = {
	quete = { sign = "!", color = Color3.fromRGB(242, 190, 60) },
	secondaire = { sign = "!", color = Color3.fromRGB(190, 205, 220) },
	commerce = { sign = "$", color = Color3.fromRGB(110, 200, 130) },
	voyage = { sign = "\u{00BB}", color = Color3.fromRGB(100, 165, 245) },
	discussion = { sign = "\u{2026}", color = Color3.fromRGB(200, 195, 185) },
	forge = { sign = "F", color = Color3.fromRGB(236, 130, 60) },
	atelier = { sign = "A", color = Color3.fromRGB(90, 190, 190) },
	marche = { sign = "M", color = Color3.fromRGB(240, 205, 90) },
}

local hasQuest: { [string]: boolean } = {}
for _, quest in SideQuestData.quests do
	hasQuest[quest.giver] = true
end

local function markerOf(npc: NpcData.Npc): string
	if npc.forge == true then
		return "forge"
	elseif npc.service ~= nil then
		return npc.service
	elseif npc.role == "marchand" then
		return "commerce"
	elseif npc.role == "passeur" then
		return "voyage"
	elseif npc.role == "donneur" then
		return "quete"
	end
	return if hasQuest[npc.id] then "secondaire" else "discussion"
end

-- Étiquettes : tailles en pixels d'écran (BillboardGui à taille fixe), pensées pour un téléphone tenu en paysage.
local NAME_SIZE = UDim2.fromOffset(250, 46)
local NAME_TEXT_SIZE = 17
local TITLE_TEXT_SIZE = 13
local NAME_HEIGHT = 3.6 -- studs au-dessus de la racine
local NAME_RANGE = 40 -- studs
local MARKER_SIZE = 30 -- pixels
local MARKER_TEXT_SIZE = 22
local MARKER_HEIGHT = 5.6
local MARKER_RANGE = 70
-- Repère de quête (« ! ») : plus grand et visible de plus loin, pour qu'un joueur sur téléphone le repère de la rue.
local QUEST_MARKER_SIZE = 40 -- pixels
local QUEST_MARKER_TEXT_SIZE = 30
local QUEST_MARKER_RANGE = 110 -- studs
local QUEST_MARKER_HEIGHT = 6
-- Fond sombre derrière le texte : lisible sur le sable comme sur la neige.
local TAG_BACKDROP = Color3.fromRGB(24, 22, 20)
local TAG_BACKDROP_TRANSPARENCY = 0.5

local function billboard(root: BasePart, size: UDim2, height: number, range: number): TextLabel
	local gui = Instance.new("BillboardGui")
	gui.Size = size
	gui.StudsOffset = Vector3.new(0, height, 0)
	gui.MaxDistance = range
	gui.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.fromRGB(245, 236, 214)
	label.TextStrokeTransparency = 0.25
	label.Font = Enum.Font.Merriweather
	label.Parent = gui
	gui.Parent = root
	return label
end

local function addTags(root: BasePart, npc: NpcData.Npc)
	local name = billboard(root, NAME_SIZE, NAME_HEIGHT, NAME_RANGE)
	name.RichText = true
	name.TextSize = NAME_TEXT_SIZE
	name.Text = string.format(
		'<b>%s</b>\n<font size="%d" color="rgb(214,200,170)">%s</font>',
		npc.name,
		TITLE_TEXT_SIZE,
		npc.title or Strings.get("npc_role_" .. npc.role)
	)
	name.BackgroundColor3 = TAG_BACKDROP
	name.BackgroundTransparency = TAG_BACKDROP_TRANSPARENCY
	local pill = Instance.new("UICorner")
	pill.CornerRadius = UDim.new(0, 8)
	pill.Parent = name
	local kind = markerOf(npc)
	local style = MARKERS[kind]
	local isQuest = kind == "quete" or kind == "secondaire"
	local markerSize = if isQuest then QUEST_MARKER_SIZE else MARKER_SIZE
	local marker = billboard(
		root,
		UDim2.fromOffset(markerSize, markerSize),
		if isQuest then QUEST_MARKER_HEIGHT else MARKER_HEIGHT,
		if isQuest then QUEST_MARKER_RANGE else MARKER_RANGE
	)
	marker.Text = style.sign
	marker.TextColor3 = style.color
	marker.Font = Enum.Font.GothamBold
	marker.TextSize = if isQuest then QUEST_MARKER_TEXT_SIZE else MARKER_TEXT_SIZE
	marker.BackgroundColor3 = TAG_BACKDROP
	marker.BackgroundTransparency = TAG_BACKDROP_TRANSPARENCY
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = marker
end

-- Invites des services ouverts côté client : le Hud (forge, atelier) et MarketPage (marché) écoutent ces noms.
local SERVICE_PROMPTS: { [string]: { name: string, action: string } } = {
	atelier = { name = "AtelierOuvrir", action = "npc_open_workshop" },
	marche = { name = "MarcheOuvrir", action = "npc_open_market" },
	forge = { name = "ForgeOuvrir", action = "npc_open_forge" },
}
-- Touche de la seconde invite d'un PNJ (la première, « Parler », garde E) et décalage pour ne pas la recouvrir.
local SERVICE_KEY = Enum.KeyCode:FromName(NpcData.servicePrompt.key) :: Enum.KeyCode
local SERVICE_GAMEPAD_KEY = Enum.KeyCode:FromName(NpcData.servicePrompt.gamepad) :: Enum.KeyCode
local SERVICE_UI_OFFSET = Vector2.new(0, 64)

local function makeServicePrompt(
	parent: Instance,
	service: string,
	objectText: string,
	distance: number
)
	local spec = SERVICE_PROMPTS[service]
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = spec.name
	prompt.ObjectText = objectText
	prompt.ActionText = Strings.get(spec.action)
	prompt.MaxActivationDistance = distance
	prompt.RequiresLineOfSight = false
	prompt.Parent = parent
	return prompt
end

-- Seconde invite d'un PNJ de service : le panneau s'ouvre côté client, le serveur revérifie la portée à chaque
-- action de jeu (CraftingService, ForgeService).
local function addServicePrompt(root: BasePart, npc: NpcData.Npc)
	local prompt = makeServicePrompt(root, npc.service :: string, npc.name, NpcData.promptDistance)
	prompt.KeyboardKeyCode = SERVICE_KEY
	prompt.GamepadKeyCode = SERVICE_GAMEPAD_KEY
	prompt.UIOffset = SERVICE_UI_OFFSET
end

-- Hauteur du sol sous (x, z), cherchée depuis `hint` : terrain et bâtiments du monde local, jamais les PNJ ni la
-- végétation. Nil sans résultat (le terrain n'est pas encore là) : l'appelant garde la hauteur du lieu.
local function groundAt(x: number, z: number, hint: number): number?
	local hit = Workspace:Raycast(
		Vector3.new(x, hint + GROUND_RAY_ABOVE, z),
		Vector3.new(0, -GROUND_RAY_DEPTH, 0),
		groundParams
	)
	return if hit then hit.Position.Y else nil
end

-- Apparence imposée d'un grand rôle (drapeau grandsRoles), si toutes ses pièces sont rangées ; sinon nil.
local function roleLook(npcId: string): NpcComposer.Composition?
	if (ServerConfig.features :: any).grandsRoles ~= true then
		return nil
	end
	local assets = game:GetService("ServerStorage"):FindFirstChild("Assets")
	local root = assets and assets:FindFirstChild("Pnj")
	return ApparencesRoles.pour(npcId, function(folderName: string, id: string): boolean
		local group = root and root:FindFirstChild(folderName)
		return group ~= nil and group:FindFirstChild(id) ~= nil
	end) :: any
end

local function spawnNpc(npc: NpcData.Npc, folder: Folder)
	local composition = roleLook(npc.id) or compositions[npc.id]
	local build = if composition
		then composition.build
		else NpcComposer.buildFor(NpcModules.builds, npc.id)
	local template = templates[build.id]
	if template == nil then
		template = makeTemplate(build)
		templates[build.id] = template
	end
	local model = (template :: Model):Clone()
	model.Name = npc.id
	-- Métier : choisit le geste de repos côté client (Gestures).
	model:SetAttribute("Trade", NpcLook.tradeOf(npc :: any))
	-- Les habitants du monde local réagissent au joueur (salut, pas de côté, regard vers un combat) : côté client.
	if npc.scene ~= nil then
		model:SetAttribute("Reacts", true)
		-- Scène et rang du PNJ : le client en tire les couples qui conversent (NpcBubbles).
		model:SetAttribute("SceneKey", NpcPresence.key(npc.place, npc.id, npc.scene))
		model:SetAttribute("SceneSlot", npc.slot)
	end
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	-- Maillages importés si tous présents ; sinon nil et le corps n'est pas touché.
	local sole = if composition then NpcAssembler.assemble(model, composition) else nil

	-- Pieds au sol (hauteur du lieu), visage tourné vers la rue ou la fontaine.
	local place = places[npc.place]
	local box, size = model:GetBoundingBox()
	local lift = model:GetPivot().Position.Y - (sole or box.Position.Y - size.Y / 2)
	local fallback = place.y + ContinentData.groundOffset + 0.3
	-- Monde local : le sol réel (terrain lisse ou ponton), pas la hauteur moyenne du lieu.
	local measured = if localWorld or valDaube
		then groundAt(place.x + npc.x, place.z + npc.z, place.y)
		else nil
	local ground = if measured then measured + 0.3 else fallback
	local feet = Vector3.new(place.x + npc.x, ground + lift, place.z + npc.z)
	local yaw = Marche.yawToward(npc.faceX - npc.x, npc.faceZ - npc.z)
	model:SetAttribute("HomeYaw", yaw)
	local walk = walkOf(npc, model)
	if walk then
		local at = sampleOf(walk)
		feet, yaw = Vector3.new(at.x, feet.Y, at.z), at.yaw
		publish(model, walk)
	end
	model:PivotTo(CFrame.new(feet) * CFrame.Angles(0, yaw, 0))
	if sole == nil then
		NpcOutfit.dress(model, npc :: any)
	end
	-- Un PNJ qui marche ne bouscule personne.
	if walk then
		for _, item in model:GetDescendants() do
			if item:IsA("BasePart") then
				item.CanCollide = false
			end
		end
	end

	addTags(root, npc)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = npc.name
	prompt.ActionText = Strings.get(if npc.classShop then "shop_prompt_action" else "npc_prompt")
	if npc.classShop then
		-- Boutique des classes : comme l'ancien PNJ en blocs, l'attribut et l'étiquette de ClassService sur la racine
		-- (Hud ouvre la page des classes pour toute invite dont le parent porte ClassShop ; ClassService mesure la
		-- distance à ce point). Cette invite unique remplace « Parler ».
		root:SetAttribute(ClassService.shopTag, true)
		CollectionService:AddTag(root, ClassService.shopTag)
	end
	prompt.MaxActivationDistance = NpcData.promptDistance
	prompt.RequiresLineOfSight = false
	prompt.Parent = root
	prompt.Triggered:Connect(function(player: Player)
		-- Boutique des classes : le Hud ouvre la page des classes, pas de dialogue.
		if npc.classShop then
			return
		end
		local data = DataService.get(player)
		if data ~= nil and isNear(player, npc) then
			local stand = presenceOf(player, npc.id)
			if stand ~= nil then
				if stand then
					local shownView = view(data, npc, Dialogue.start, player)
					RemoteService.push(player, "NpcOpen", presented(stand, shownView))
				end
				return
			end
			attend(player, npc)
			-- Une scène d'histoire peut prendre la conversation ; sinon le panneau ordinaire.
			local ok, taken = false, false
			if opener ~= nil then
				ok, taken = pcall(opener, player, npc.id)
			end
			if not (ok and taken == true) then
				RemoteService.push(player, "NpcOpen", view(data, npc, Dialogue.start, player))
			end
			-- Après l'affichage : une remise ou un objectif accompli peut changer la suite, pas l'ouverture.
			beginTalk(player, npc)
		end
	end)
	if npc.role == "marchand" then
		CollectionService:AddTag(root, CraftingService.shopTag)
	end
	if npc.service ~= nil then
		addServicePrompt(root, npc)
	end
	-- Un forgeron tient son poste : on forge et on fabrique près de lui. Sans cela, aucun lieu du continent ne
	-- porte ces étiquettes (elles n'existaient que dans le monde de test).
	if npc.forge == true then
		CollectionService:AddTag(root, ForgeService.forgeTag)
		CollectionService:AddTag(root, CraftingService.stationTag)
	end
	bodies[npc.id] = model
	model.Parent = folder
end

local function makeGrid(): NpcGrid.NpcGrid
	local points: { NpcGrid.Point } = {}
	for _, npc in NpcData.npcs do
		local place = places[npc.place]
		if place ~= nil then
			table.insert(points, {
				id = npc.id,
				x = place.x + npc.x,
				z = place.z + npc.z,
				priority = npc.role == "passeur",
			})
		end
	end
	return NpcGrid.new(points, NpcData.streaming)
end

-- Présence des habitants du monde local selon l'heure du jeu (GameClock : le serveur ne fait pas avancer
-- Lighting.ClockTime, seul le client le fait) : `shown` est l'état validé, `seen` l'instant
-- de la dernière évaluation. Un changement (sortie ou rentrée d'un habitant) n'est validé que hors de la vue du joueur
-- le plus proche (NpcPresence.swapRadius), pour qu'aucun habitant ne surgisse ni ne s'évapore sous ses yeux ; un
-- habitant qu'on n'avait pas évalué depuis STALE_SECONDS (hors portée, ou joueur arrivé par téléportation) prend
-- tout de suite l'état de l'heure.
local STALE_SECONDS = 3
local shown: { [string]: boolean } = {}
local seen: { [string]: number } = {}

local function inStreet(npc: NpcData.Npc, distance: number, now: number): boolean
	if npc.schedule == nil then
		return true
	end
	local hour = GameClock.hour(
		ServerConfig.features.dayNightWeather,
		Workspace:GetServerTimeNow(),
		Lighting.ClockTime
	)
	local out = NpcPresence.isOut(NpcPresence.key(npc.place, npc.id, npc.scene), npc.schedule, hour)
	local committed = shown[npc.id]
	local last = seen[npc.id]
	seen[npc.id] = now
	local fresh = committed == nil or last == nil or now - last > STALE_SECONDS
	if fresh or (committed ~= out and NpcPresence.canSwap(distance)) then
		committed = out
	end
	shown[npc.id] = committed
	return committed
end

-- Retire les PNJ trop loin et renvoie ceux qui restent à créer, les plus proches d'abord.
local function refresh(grid: NpcGrid.NpcGrid): { string }
	local viewers: { NpcGrid.Viewer } = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if character then
			local p = character:GetPivot().Position
			table.insert(viewers, { x = p.X, z = p.Z })
		end
	end
	local wanted: { [string]: boolean } = {}
	local missing: { string } = {}
	local now = os.clock()
	for _, item in grid.select(viewers, bodies) do
		local npc = NpcData.byId[item.id]
		if npc ~= nil and inStreet(npc, item.distance, now) then
			wanted[item.id] = true
			if bodies[item.id] == nil then
				table.insert(missing, item.id)
			end
		end
	end
	for id, model in bodies do
		if model ~= nil and not wanted[id] then
			if listeners[id] then
				release(id)
			end
			model:Destroy()
			bodies[id] = nil
		end
	end
	return missing
end

-- Reprend les rondes une fois la conversation finie, et replace les PNJ proches des joueurs.
local function tick()
	local talk = NpcMarcheData.talk
	local now = Workspace:GetServerTimeNow()
	for id, listener in listeners do
		local root = livingRoot(listener.player)
		local spot = positionOf(NpcData.byId[id])
		local away = root == nil or spot == nil or (root.Position - spot).Magnitude > talk.release
		local held = now - listener.since
		if (away and held >= talk.minHold) or held >= talk.maxHold then
			release(id)
		end
	end
	local roots: { Vector3 } = {}
	for _, player in Players:GetPlayers() do
		local root = livingRoot(player)
		if root then
			table.insert(roots, root.Position)
		end
	end
	for id, walk in walks do
		local model = bodies[id]
		if model == nil then
			continue
		end
		local pivot = model:GetPivot().Position
		for _, position in roots do
			if (position - pivot).Magnitude <= NpcMarcheData.server.syncRadius then
				follow(model, walk)
				break
			end
		end
	end
end

-- Lieux dont l'arrivée est signalée : villes et relais du monde chargé (et, sur le continent, les lieux de
-- départ), puis les repères ajoutés par `watchPlaces` (`mark`), gardés quand le monde local remplace les villes.
local watched: { any } = {}
local function watchTowns(continent: boolean)
	local list: { any } = {}
	for _, city in WorldPlaces.cities(continent) do
		table.insert(list, { id = city.id, x = city.x, z = city.z, radius = city.radius })
	end
	if continent then
		for _, place in NpcData.startPlaces do
			table.insert(
				list,
				{ id = place.id, x = place.x, z = place.z, radius = START_PLACE_RADIUS }
			)
		end
	end
	for _, place in watched do
		if place.mark then
			table.insert(list, place)
		end
	end
	watched = list
end
watchTowns(true)
local spawning = Spawning.new(Bestiary :: any, ContinentData :: any)

-- Émet `placeReached` à chaque arrivée : seul point d'émission de `reach` et de `zoneEntered:<lieu>`.
-- `found` : lieux découverts à ce passage (première visite). La ville découverte est comptée par `townVisited`.
local function noticeArrivals(player: Player, position: Vector3, found: { string })
	local inside = whereabouts[player] or {}
	local entered, now =
		GameEventMap.arrivals(watched, inside, position.X, position.Z, LEAVE_MARGIN)
	whereabouts[player] = now
	for _, id in entered do
		local zone = if localWorld then nil else spawning.zoneAt(position.X, position.Z)
		local region = if localWorld
			then LocalZones.regionAt(position.X, position.Z)
			elseif zone ~= nil then zone.region
			else nil
		pcall(GameEvents.emit, player, "placeReached", {
			target = id,
			region = region,
			first = table.find(found, id) ~= nil,
		})
	end
end

local function discoverPlaces()
	for _, player in Players:GetPlayers() do
		local data = DataService.get(player)
		local root = livingRoot(player)
		if data ~= nil and root ~= nil and not travelling[player] then
			local discovered = ensure(data)
			local found = travel.discover(discovered, root.Position.X, root.Position.Z)
			for _, id in found do
				notice(player, Strings.get("place_discovered", placeName(id)))
				DestinyService.action(player, "discover")
				pcall(GameEvents.emit, player, "townVisited", { target = id })
				pcall(SuccesEnvois.envoyer, player, "poiReached")
				AuditLog.record("place_discovered", { userId = player.UserId, place = id })
			end
			noticeArrivals(player, root.Position, found)
			pcall(SuccesEnvois.marche, player, root.Position.X, root.Position.Z)
		end
	end
end

-- Le joueur est-il assez près de ce PNJ pour lui parler (marchand : ouvrir sa boutique) ?
function NpcService.isNearNpc(player: Player, npcId: string): boolean
	local npc = NpcData.byId[npcId]
	return npc ~= nil and presenceOf(player, npcId) == nil and isNear(player, npc)
end

-- Remotes et suivi des quêtes de chasse.
function NpcService.start()
	RemoteService.on("NpcTalk", onTalk)
	RemoteService.on("NpcQuest", onQuest)
	RemoteService.on("NpcTravel", onTravel)

	-- Tous les services de monstres récompensent par `rewardKill` : on s'abonne pour compter.
	ProgressionService.onKill(onKill)

	Players.PlayerRemoving:Connect(function(player: Player)
		travelling[player] = nil
		talking[player] = nil
		whereabouts[player] = nil
		for id, listener in listeners do
			if listener.player == player then
				release(id)
			end
		end
	end)

	-- Monde local : init.server n'appelle spawnWorld que pour le continent. On attend donc le monde de la place
	-- (le continent le pose lui-même avec son attribut, spawnWorld ne s'exécute alors qu'une fois).
	task.spawn(function()
		local world = Workspace:WaitForChild("World", WORLD_WAIT_SECONDS)
		if world == nil then
			return
		end
		if not WorldPlaces.isContinent(world) then
			NpcService.spawnWorld()
		end
	end)
end

-- PNJ posés à la main dans Workspace.World (générateur tools/monde_gen) et remplacés par les PNJ du service :
-- même poste, mais sans dialogue ni invite. Le bibliothécaire du port (`shop_npc_name`, boutique des classes) est
-- remplacé par port_de_mareval_bibliothecaire, qui garde sa fonction (voir spawnNpc : classShop).
local SUPERSEDED_STATIC =
	{ npc_merchant = true, npc_smith = true, npc_guild_master = true, shop_npc_name = true }

local function removeStaticDuplicates(world: Instance)
	for _, item in world:GetDescendants() do
		if
			item:IsA("Model")
			and SUPERSEDED_STATIC[item.Name]
			and item:FindFirstChildOfClass("Humanoid")
		then
			item:Destroy()
		end
	end
end

-- Postes de forge et d'atelier du monde local : une invite chacun, car aucun autre service n'en crée.
local STATION_SERVICES = {
	{ tag = ForgeService.forgeTag, service = "forge" },
	{ tag = CraftingService.stationTag, service = "atelier" },
}
local STATION_LABELS = { forge = "forge_title", atelier = "craft_station_name" }

local function addStationPrompts()
	for _, station in STATION_SERVICES do
		local spec = SERVICE_PROMPTS[station.service]
		for _, part in CollectionService:GetTagged(station.tag) do
			if part:IsA("BasePart") and part:FindFirstChild(spec.name) == nil then
				makeServicePrompt(
					part,
					station.service,
					Strings.get(STATION_LABELS[station.service]),
					NpcData.promptDistance
				)
			end
		end
	end
end

-- Monde local de la place : les lieux de départ, en coordonnées locales (z du continent moins start.z).
local function activateLocalWorld(world: Instance)
	localWorld = true
	local localPlaces: { [string]: { x: number, y: number, z: number } } = {}
	for _, place in NpcData.startPlaces do
		localPlaces[place.id] = { x = place.x, y = place.y, z = place.z - ContinentData.start.z }
	end
	places = localPlaces
	watchTowns(false)
	local solid: { Instance } = { Workspace.Terrain }
	for _, child in world:GetChildren() do
		if not NOT_GROUND[child.Name] and not child:IsA("SpawnLocation") then
			table.insert(solid, child)
		end
	end
	groundParams.FilterDescendantsInstances = solid
	removeStaticDuplicates(world)
	addStationPrompts()
end

-- Fait apparaître les PNJ autour des joueurs : sur le continent (appelé par init.server) ou dans le monde local
-- de la place (appelé par start). Sans effet au second appel.
function NpcService.spawnWorld()
	if spawnStarted then
		return
	end
	spawnStarted = true
	local world = Workspace:FindFirstChild("World")
	if world ~= nil then
		travel = Travel.new(WorldPlaces.cities(WorldPlaces.isContinent(world)), NpcData.travel)
	end
	if world ~= nil and not WorldPlaces.isContinent(world) then
		activateLocalWorld(world)
	end
	local folder = Instance.new("Folder")
	folder.Name = "Npcs"
	folder.Parent = Workspace
	local grid = makeGrid()
	local settings = NpcData.streaming
	-- Une seule boucle : la création, étalée sur plusieurs images, finit avant le tri suivant.
	task.spawn(function()
		while true do
			for i, id in refresh(grid) do
				spawnNpc(NpcData.byId[id], folder)
				-- Une tenue compte une trentaine de pièces : deux PNJ par image au plus.
				if i % math.min(settings.perFrame, 2) == 0 then
					task.wait()
				end
			end
			task.wait(settings.interval)
		end
	end)
	task.spawn(function()
		while true do
			discoverPlaces()
			task.wait(2)
		end
	end)
	task.spawn(function()
		while true do
			tick()
			task.wait(NpcMarcheData.server.interval)
		end
	end)
end

-- Ouvre les habitants d'un village posé dans Workspace.Carte, sans Workspace.World : le sol à mesurer est le terrain
-- et le village lui-même. À appeler après `addPeople`. NON VÉRIFIÉ EN STUDIO.
function NpcService.openValDAube(village: Instance)
	valDaube = true
	groundParams.FilterDescendantsInstances = { Workspace.Terrain, village }
	NpcService.spawnWorld()
end

-- Branche la règle du trajet guidé (appelée par QuestService au démarrage, si `guide` est actif).
function NpcService.setGuidedRule(rule: ((Player, string, Vector3) -> boolean)?)
	guidedRule = rule
end

-- Branche le récit de l'intrigue (appelé par QuestService au démarrage).
function NpcService.setPresenceRule(rule: ((Player, string) -> any)?)
	presenceRule = rule
end

function NpcService.setStoryProvider(provider: ((Player, string) -> any?)?)
	storyProvider = provider
end

-- Prise en charge d'une conversation par une scène (voir `opener`) ; nil = panneau ordinaire.
function NpcService.setOpener(handler: ((Player, string) -> boolean)?)
	opener = handler
end

-- Indique quels PNJ ont un arbre de dialogue : le panneau ordinaire affiche alors un bouton pour l'ouvrir.
function NpcService.setTreeLookup(lookup: ((string) -> boolean)?)
	hasTree = lookup
end

-- Lieux où se trouve le joueur en ce moment (table en lecture seule).
function NpcService.placesOf(player: Player): { [string]: boolean }
	return whereabouts[player] or {}
end

-- Ajoute des repères dont l'arrivée est signalée : { id, x, z, radius }. Un identifiant déjà suivi est ignoré, sauf
-- une ville de l'ancien continent quand celui-ci n'est pas là : Auréval n'est plus au même endroit.
function NpcService.watchPlaces(list: { any })
	local former = Workspace:FindFirstChild("World") ~= nil
	for _, place in list do
		if not former then
			for index = #watched, 1, -1 do
				if watched[index].id == place.id and not watched[index].mark then
					table.remove(watched, index)
				end
			end
		end
		local known = false
		for _, existing in watched do
			known = known or existing.id == place.id
		end
		if not known then
			table.insert(
				watched,
				{ id = place.id, x = place.x, z = place.z, radius = place.radius, mark = true }
			)
		end
	end
end

-- Accepte une quête secondaire au nom de son donneur (effet de dialogue `startQuest`). Renvoie faux si la
-- quête n'existe pas ou ne peut pas être prise.
function NpcService.startQuest(player: Player, questId: string): boolean
	local data = DataService.get(player)
	local quest = SideQuestData.byId[questId]
	if data == nil or quest == nil then
		return false
	end
	local _, state = ensure(data)
	local ok = sideQuests.accept(state, questId, quest.giver, data.level)
	if ok then
		notice(player, Strings.get("quest_accepted", quest.title))
	end
	return ok == true
end

-- Ajoute des personnages (l'histoire) et leurs lieux. À appeler avant `spawnWorld`. Un identifiant ou un lieu
-- déjà connu n'est jamais remplacé : quand la carte les fournira elle-même, elle gagnera.
function NpcService.addPeople(newPlaces: { any }, people: { NpcData.Npc })
	for _, place in newPlaces do
		if places[place.id] == nil then
			places[place.id] = place
			NpcData.placeNames[place.id] = place.name
		end
	end
	local added: { NpcComposer.Person } = {}
	for _, npc in people do
		if NpcData.byId[npc.id] == nil and places[npc.place] ~= nil then
			NpcData.byId[npc.id] = npc
			table.insert(NpcData.npcs, npc)
			table.insert(added, {
				id = npc.id,
				job = NpcLook.tradeOf(npc :: any),
				sex = if NpcLook.isFemale(npc :: any) then "femme" else "homme",
			})
		end
	end
	for id, composition in NpcComposer.composePlace(NpcModules, added) do
		compositions[id] = composition
	end
end

function NpcService.positionOfId(npcId: string): Vector3?
	local npc = NpcData.byId[npcId]
	if npc == nil then
		return nil
	end
	return positionOf(npc)
end

return NpcService
