--!strict
-- PNJ des villes et relais : apparition à l'approche des joueurs, rondes, dialogue, quêtes
-- secondaires, commerce (via la boutique de CraftingService) et transport. Le serveur vérifie la
-- distance au PNJ à chaque action ; la logique vient de shared/logic (Dialogue, SideQuests,
-- Travel, npc/Marche).
--
-- Rondes : le trajet d'un PNJ ne dépend que de l'heure du serveur. Des attributs le décrivent, et
-- chaque client calcule le mouvement ; le serveur ne fait que savoir où est le PNJ.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Bestiary = require(Shared.data.Bestiary)
local BuildingKit = require(Shared.data.BuildingKit)
local ContinentData = require(Shared.data.ContinentData)
local NpcData = require(Shared.data.NpcData)
local NpcMarcheData = require(Shared.data.NpcMarcheData)
local NpcModules = require(Shared.data.NpcModules)
local SideQuestData = require(Shared.data.SideQuestData)
local Strings = require(Shared.data.Strings)
local Buildings = require(Shared.logic.Buildings)
local CityPlan = require(Shared.logic.CityPlan)
local Dialogue = require(Shared.logic.Dialogue)
local GameEventMap = require(Shared.logic.GameEventMap)
local Marche = require(Shared.logic.npc.Marche)
local NpcComposer = require(Shared.logic.NpcComposer)
local NpcGrid = require(Shared.logic.NpcGrid)
local NpcLook = require(Shared.logic.NpcLook)
local NpcRoster = require(Shared.logic.NpcRoster)
local SideQuests = require(Shared.logic.SideQuests)
local Spawning = require(Shared.logic.Spawning)
local Travel = require(Shared.logic.Travel)
local AuditLog = require(script.Parent.AuditLog)
local CraftingService = require(script.Parent.CraftingService)
local ForgeService = require(script.Parent.ForgeService)
local NpcAssembler = require(script.Parent.NpcAssembler)
local NpcOutfit = require(script.Parent.NpcOutfit)
local DestinyService = require(script.Parent.DestinyService)
local ProgressionService = require(script.Parent.ProgressionService)
local DataService = require(script.Parent.Parent.persistence.DataService)
local GameEvents = require(script.Parent.GameEvents)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)

local sideQuests = SideQuests.new(SideQuestData)
local travel = Travel.new(ContinentData.cities, NpcData.travel)

local PROMPT_RANGE = NpcData.promptDistance + NpcData.rangeTolerance

local NpcService = {}

local places = NpcData.places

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
local function positionOf(npc: NpcData.Npc): Vector3
	local place = places[npc.place]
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
	return root ~= nil and (root.Position - positionOf(npc)).Magnitude <= PROMPT_RANGE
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
	if quest.kind == "kill" then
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

-- Tout ce que le panneau de dialogue doit afficher.
local function view(
	data: DataService.PlayerData,
	npc: NpcData.Npc,
	nodeId: string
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
		for _, destination in travel.destinations(discovered, npc.place) do
			table.insert(destinations, {
				id = destination.id,
				name = placeName(destination.id),
				km = destination.km,
				cost = destination.cost,
			})
		end
	end
	local position = positionOf(npc)
	return {
		npcId = npc.id,
		name = npc.name,
		role = npc.role,
		job = npc.title or Strings.get("npc_role_" .. npc.role),
		place = placeName(npc.place),
		text = text,
		choices = node.choices,
		quests = quests,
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
	-- Chaque réplique rappelle NpcTalk : seule l'ouverture de la conversation compte comme un fait de jeu.
	local opening = talking[player] ~= npc.id
	attend(player, npc)
	local result = view(data, npc, nodeId)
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
	if not isNear(player, npc) then
		return { ok = false, reason = "too_far" }
	end
	attend(player, npc)
	local _, state = ensure(data)
	local ok, reason, message = false, nil :: string?, nil :: string?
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
			refreshInventory(player)
			message = SideQuestData.byId[questId].thanks
				.. " "
				.. Strings.get("quest_reward", reward.xp, reward.ecus)
		end
	end
	AuditLog.record(
		"side_quest",
		{ userId = player.UserId, quest = questId, action = action, ok = ok, reason = reason }
	)
	return { ok = ok, reason = reason, message = message, view = view(data, npc, Dialogue.start) }
end

-- Déplace le personnage et le garde figé tant que le terrain d'arrivée n'est pas généré.
-- Renvoie faux (sans rien changer) si le déplacement initial échoue : le joueur n'est alors
-- pas débité.
local function teleport(player: Player, root: BasePart, place: any): boolean
	local character = root.Parent :: Model
	local target = Vector3.new(place.x, place.y + 6, place.z)
	local moved = pcall(function()
		root.Anchored = true
		character:PivotTo(CFrame.new(target))
	end)
	if not moved then
		pcall(function()
			root.Anchored = false
		end)
		return false
	end
	travelling[player] = true
	task.spawn(function()
		pcall(function()
			player:RequestStreamAroundAsync(target, 8)
		end)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { Workspace.Terrain }
		for _ = 1, 150 do
			if
				Workspace:Raycast(target + Vector3.new(0, 30, 0), Vector3.new(0, -80, 0), params)
			then
				break
			end
			task.wait(0.1)
		end
		if root.Parent ~= nil then
			character:PivotTo(CFrame.new(target))
			root.Anchored = false
		end
		travelling[player] = nil
	end)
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
	local destination = if type(placeId) == "string" then places[placeId] else nil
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
		ok, reason, price = travel.pay(traveller, npc.place, placeId)
	end
	if ok and not teleport(player, root, destination) then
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

local function onKill(player: Player, monsterLevel: number)
	local data = DataService.get(player)
	if data == nil then
		return
	end
	local _, state = ensure(data)
	for _, quest in sideQuests.recordKill(state, monsterLevel) do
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
}

local hasQuest: { [string]: boolean } = {}
for _, quest in SideQuestData.quests do
	hasQuest[quest.giver] = true
end

local function markerOf(npc: NpcData.Npc): string
	if npc.role == "marchand" then
		return "commerce"
	elseif npc.role == "passeur" then
		return "voyage"
	elseif npc.role == "donneur" then
		return "quete"
	end
	return if hasQuest[npc.id] then "secondaire" else "discussion"
end

local function billboard(root: BasePart, size: UDim2, height: number, range: number): TextLabel
	local gui = Instance.new("BillboardGui")
	gui.Size = size
	gui.StudsOffset = Vector3.new(0, height, 0)
	gui.MaxDistance = range
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.fromRGB(245, 236, 214)
	label.TextStrokeTransparency = 0.35
	label.Font = Enum.Font.Merriweather
	label.Parent = gui
	gui.Parent = root
	return label
end

local function addTags(root: BasePart, npc: NpcData.Npc)
	local name = billboard(root, UDim2.fromOffset(220, 34), 3.4, 32)
	name.TextSize = 13
	name.Text = npc.name .. "\n" .. (npc.title or Strings.get("npc_role_" .. npc.role))
	local style = MARKERS[markerOf(npc)]
	local marker = billboard(root, UDim2.fromOffset(20, 20), 5, 70)
	marker.Text = style.sign
	marker.TextColor3 = style.color
	marker.Font = Enum.Font.GothamBold
	marker.TextSize = 16
	marker.BackgroundColor3 = Color3.fromRGB(24, 22, 20)
	marker.BackgroundTransparency = 0.45
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = marker
end

local function spawnNpc(npc: NpcData.Npc, folder: Folder)
	local composition = compositions[npc.id]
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
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	-- Maillages importés si tous présents ; sinon nil et le corps n'est pas touché.
	local sole = if composition then NpcAssembler.assemble(model, composition) else nil

	-- Pieds au sol (hauteur du lieu), visage tourné vers la rue ou la fontaine.
	local place = places[npc.place]
	local box, size = model:GetBoundingBox()
	local lift = model:GetPivot().Position.Y - (sole or box.Position.Y - size.Y / 2)
	local ground = place.y + ContinentData.groundOffset + 0.3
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
	prompt.ActionText = Strings.get("npc_prompt")
	prompt.MaxActivationDistance = NpcData.promptDistance
	prompt.RequiresLineOfSight = false
	prompt.Parent = root
	prompt.Triggered:Connect(function(player: Player)
		local data = DataService.get(player)
		if data ~= nil and isNear(player, npc) then
			attend(player, npc)
			local ok, taken = false, false
			if opener ~= nil then
				ok, taken = pcall(opener, player, npc.id)
			end
			if not (ok and taken == true) then
				RemoteService.push(player, "NpcOpen", view(data, npc, Dialogue.start))
			end
			-- Après l'affichage : une remise ou un objectif accompli peut changer la suite, pas l'ouverture.
			beginTalk(player, npc)
		end
	end)
	if npc.role == "marchand" then
		CollectionService:AddTag(root, CraftingService.shopTag)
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
		table.insert(points, {
			id = npc.id,
			x = place.x + npc.x,
			z = place.z + npc.z,
			priority = npc.role == "passeur",
		})
	end
	return NpcGrid.new(points, NpcData.streaming)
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
	for _, item in grid.select(viewers, bodies) do
		wanted[item.id] = true
		if bodies[item.id] == nil then
			table.insert(missing, item.id)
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
		local away = root == nil
			or (root.Position - positionOf(NpcData.byId[id])).Magnitude > talk.release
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

-- Lieux dont l'arrivée est signalée : villes et relais du continent, lieux de départ, puis les repères
-- ajoutés par `watchPlaces`.
local watched: { any } = {}
for _, city in ContinentData.cities do
	table.insert(watched, { id = city.id, x = city.x, z = city.z, radius = city.radius })
end
for _, place in NpcData.startPlaces do
	table.insert(watched, { id = place.id, x = place.x, z = place.z, radius = START_PLACE_RADIUS })
end
local isTown: { [string]: boolean } = {}
for _, place in watched do
	isTown[place.id] = true
end
local spawning = Spawning.new(Bestiary :: any, ContinentData :: any)

-- Émet `placeReached` à chaque arrivée. `found` : lieux découverts à ce passage (première visite).
local function noticeArrivals(player: Player, position: Vector3, found: { string })
	local inside = whereabouts[player] or {}
	local entered, now =
		GameEventMap.arrivals(watched, inside, position.X, position.Z, LEAVE_MARGIN)
	whereabouts[player] = now
	for _, id in entered do
		local zone = spawning.zoneAt(position.X, position.Z)
		pcall(GameEvents.emit, player, "placeReached", {
			target = id,
			region = if zone ~= nil then zone.region else nil,
			first = table.find(found, id) ~= nil,
			town = isTown[id] == true,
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
				AuditLog.record("place_discovered", { userId = player.UserId, place = id })
			end
			noticeArrivals(player, root.Position, found)
		end
	end
end

-- Le joueur est-il assez près de ce PNJ pour lui parler (marchand : ouvrir sa boutique) ?
function NpcService.isNearNpc(player: Player, npcId: string): boolean
	local npc = NpcData.byId[npcId]
	return npc ~= nil and isNear(player, npc)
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
end

-- Fait apparaître les PNJ autour des joueurs (uniquement sur le continent).
function NpcService.spawnWorld()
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

-- Branche la règle du trajet guidé (appelée par QuestService au démarrage, si `guide` est actif).
function NpcService.setGuidedRule(rule: ((Player, string, Vector3) -> boolean)?)
	guidedRule = rule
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

-- Ajoute des repères dont l'arrivée est signalée : { id, x, z, radius }. Un identifiant déjà suivi est ignoré.
function NpcService.watchPlaces(list: { any })
	for _, place in list do
		local known = false
		for _, existing in watched do
			known = known or existing.id == place.id
		end
		if not known then
			table.insert(
				watched,
				{ id = place.id, x = place.x, z = place.z, radius = place.radius }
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
