--!strict
-- L'histoire côté serveur : relie le moteur pur (shared/logic/StoryFlow) et le récit (server/histoire/RecitComplet) au
-- monde. Il place les personnages, ouvre les scènes, suit les trajets, contrôle les gestes sur les objets,
-- enregistre l'avancement (`mainQuest`) et verse les récompenses.
--
-- Le serveur décide : le client n'envoie que « je touche ce point » (StoryInteract). Tout le reste vient des
-- faits de jeu (GameEvents) et des conversations (DialogueService).
-- Désactivé par défaut : ServerConfig.features.story. Demande aussi `quests` et `dialogue`.
-- À démarrer après QuestService et DialogueService, et avant NpcService.spawnWorld.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ContinentData = require(Shared.data.ContinentData)
local DungeonEntrees = require(script.Parent.Parent.donjons.DungeonEntrees)
local Lieux = require(Shared.data.histoire.Lieux)
local NpcData = require(Shared.data.NpcData)
local NpcLines = require(Shared.data.NpcLines)
local Recit = require(script.Parent.Parent.histoire.Chapitre2Recit) :: any
local ServerConfig = require(Shared.data.ServerConfig)
local TravauxVal = require(Shared.data.histoire.TravauxVal)
local TravauxVilles = require(script.Parent.Parent.histoire.TravauxVilles) :: any
local QuetesRegions = require(script.Parent.Parent.histoire.QuetesRegions) :: any
local RegionLogic = require(Shared.logic.QuetesRegions) :: any
local SideQuestData = require(Shared.data.SideQuestData)
local DialogueTree = require(Shared.logic.DialogueTree)
local Locale = require(Shared.logic.Locale)
local Strings = require(Shared.data.Strings)
local NpcRoster = require(Shared.logic.NpcRoster)
local QuestFlow = require(Shared.logic.QuestFlow)
local StoryFlow = require(Shared.logic.StoryFlow)
local DataService = require(script.Parent.Parent.persistence.DataService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)
local AuditLog = require(script.Parent.AuditLog)
local DialogueService = require(script.Parent.DialogueService)
local ForgeService = require(script.Parent.ForgeService)
local GameEvents = require(script.Parent.GameEvents)
local NpcService = require(script.Parent.NpcService)
local QuestService = require(script.Parent.QuestService)
local SafeTeleport = require(script.Parent.SafeTeleport)

local StoryService = {}

-- Période de suivi : trajets, niveau gagné, livre ouvert, point proche.
local WATCH_SECONDS = 1
-- Distance à laquelle le point à toucher est montré au joueur (studs).
local SHOW_DISTANCE = 90
-- Écart de hauteur toléré entre le joueur et un point (studs) : pas de geste depuis un pont ou un toit voisin.
local HEIGHT_TOLERANCE = 10
-- Marge de distance pour la latence.
local TOLERANCE = 4
-- Recherche du sol sous un point : départ au-dessus du joueur, longueur du rayon.
local RAY_UP = 12
local RAY_LENGTH = 90
-- Distance à laquelle une ville du récit est « atteinte » (studs), quand la carte ne la signale pas.
local CITY_REACH = 150
-- Attente du village posé dans Workspace.Carte (s), et du terrain d'une entrée de donjon.
local MAP_WAIT_SECONDS = 60
local ENTRANCE_TRIES = 6
local ENTRANCE_RETRY = 5
-- Un progrès peut en ouvrir un autre aussitôt (arrivée déjà faite) : borne de sécurité.
local MAX_CHAIN = 8

-- Drapeau `quetesRegions` : les quêtes secondaires des régions des chapitres 4 à 8. Textes au serveur.
local regions: any = nil
if (ServerConfig.features :: any).quetesRegions == true then
	regions = RegionLogic.assembler(
		QuetesRegions,
		ServerConfig.features,
		RegionLogic.recompense(SideQuestData.quests)
	)
	for lang, texts in regions.textes do
		for key, value in texts do
			Recit.textes[lang][key] = value
		end
	end
end

-- Fait émis quand le joueur touche un point, selon l'objectif.
local GESTURE_FACT = {
	interact = "objectUsed",
	useMark = "markUsed",
	rest = "restTaken",
}

-- Drapeau `travauxVal` : les petits travaux du Val d'Aube, intercalés dans le prologue.
local story: any = if (ServerConfig.features :: any).travauxVal == true
	then TravauxVal.inserer(Recit, ServerConfig.features)
	else Recit

-- Drapeau `travauxVilles` : travaux des villes (chapitres 1 à 8) et charrettes. Leurs textes restent au serveur.
local villes = (ServerConfig.features :: any).travauxVilles == true
if villes then
	local pack = TravauxVilles.pour(ServerConfig.features)
	story = TravauxVal.inserer(story, ServerConfig.features, pack)
	for lang, texts in TravauxVal.textes(pack) do
		for key, value in texts do
			Recit.textes[lang][key] = value
		end
	end
	Recit.textes.fr.hist_conduit = TravauxVilles.conduit.fr
	Recit.textes.en.hist_conduit = TravauxVilles.conduit.en
end
-- Drapeau `rythmeHistoire` : chapitres 4 à 8, quêtes plus généreuses ou niveaux plus bas (histoire/Rythme).
if (ServerConfig.features :: any).rythmeHistoire == true then
	story = (require :: any)(script.Parent.Parent.histoire.Rythme).appliquer(story)
end
local started = false
-- Dernier point envoyé à chaque joueur, pour ne pousser qu'un changement.
local shown: { [Player]: string } = {}
-- Dernier affichage connu (quête, objectif, niveau suffisant) : le journal suit un gain de niveau.
local lastView: { [Player]: string } = {}

-- Texte du récit : celui d'un chapitre gardé au serveur, sinon la table commune.
local function texte(key: string, ...: any): string
	return Recit.secret(key) or Strings.get(key, ...)
end

-- Langue du joueur, pour les textes que son client n'a pas.
local function langueDe(player: Player): string
	return Locale.resolve(player:GetAttribute("Language") :: any, Locale.SUPPORTED, player.LocaleId)
end

-- Drapeau `histoireSecours` : l'histoire sait ce qui tourne (StoryFlow.readiness), place les habitants de ses villes
-- et ouvre ceux du Val d'Aube. Éteint : comportement d'avant.
local function secours(): boolean
	return (ServerConfig.features :: any).histoireSecours == true
end

local function readyNow(): { [string]: boolean }?
	if not secours() then
		return nil
	end
	return StoryFlow.readiness(ServerConfig.features, ServerConfig.profiles[ServerConfig.profile])
end

local function extraOf(player: Player): { [string]: string }
	return { secret = tostring(StoryFlow.variant(player.UserId, Recit.secrets)) }
end

local function currentOf(player: Player, data: any): (any, any, any)
	local state = StoryFlow.load(story, data.mainQuest)
	local context = StoryFlow.contextOf(state, data, extraOf(player), readyNow())
	return StoryFlow.current(story, state, context), state, context
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local humanoid = if character ~= nil then character:FindFirstChildOfClass("Humanoid") else nil
	local root = if character ~= nil then character:FindFirstChild("HumanoidRootPart") else nil
	if humanoid == nil or humanoid.Health <= 0 or root == nil or not root:IsA("BasePart") then
		return nil
	end
	return root
end

local function flatDistance(position: Vector3, x: number, z: number): number
	return math.sqrt((position.X - x) ^ 2 + (position.Z - z) ^ 2)
end

-- Hauteur du sol sous un point, cherchée à partir de la hauteur du joueur (il est proche, au même étage).
local function groundAt(x: number, z: number, from: Vector3): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignored: { Instance } = {}
	for _, player in Players:GetPlayers() do
		if player.Character ~= nil then
			table.insert(ignored, player.Character)
		end
	end
	params.FilterDescendantsInstances = ignored
	local origin = Vector3.new(x, from.Y + RAY_UP, z)
	local hit = Workspace:Raycast(origin, Vector3.new(0, -RAY_LENGTH, 0), params)
	return if hit ~= nil then hit.Position.Y else from.Y
end

-- Point de l'objectif en cours : identifiant, données, position au sol, distance. Nil s'il n'y en a pas.
local function gesturePoint(_player: Player, now: any): (string?, any, number?, number?)
	if now == nil or now.objective == nil then
		return nil, nil, nil, nil
	end
	local objective = StoryFlow.touchable(now.objective)
	local id: string? = nil
	local ready = readyNow()
	-- La cuisine tourne : c'est elle qui valide, toucher le chaudron ne suffit pas.
	if objective.lien == "cuisine" and ready ~= nil and ready.cuisine then
		return nil, nil, nil, nil
	end
	if objective.type == "escort" then
		return nil, nil, nil, nil
	elseif objective.path ~= nil then
		id = objective.path[now.count + 1]
	elseif objective.scene ~= nil then
		id = story.scenes[objective.scene].npcId
	elseif StoryFlow.GESTURES[objective.type] then
		id = objective.target
	end
	local point = if id ~= nil then story.points[id] else nil
	if point == nil then
		return nil, nil, nil, nil
	end
	local x, z = Lieux.position(point)
	return id, point, x, z
end

-- Envoie le point à toucher s'il est proche, ou rien. Ne pousse que lors d'un changement.
local function pushPoint(player: Player, now: any)
	local id, point, x, z = gesturePoint(player, now)
	local root = rootOf(player)
	-- Loin du point de l'histoire : le point de quête de région le plus proche, s'il y en a un.
	local data = if regions ~= nil then DataService.get(player) else nil
	if
		data ~= nil
		and root ~= nil
		and (x == nil or z == nil or flatDistance(root.Position, x, z) > SHOW_DISTANCE)
	then
		local best = SHOW_DISTANCE
		for _, entry in RegionLogic.points(regions, data) do
			local spot = regions.points[entry.id]
			local distance = flatDistance(root.Position, spot.x, spot.z)
			if not entry.escorte and distance <= best then
				best = distance
				id, point, x, z = entry.id, spot, spot.x, spot.z
			end
		end
	end
	local near = id ~= nil
		and root ~= nil
		and x ~= nil
		and z ~= nil
		and flatDistance(root.Position, x, z) <= SHOW_DISTANCE
	local signature = if near then id :: string else ""
	if shown[player] == signature then
		return
	end
	shown[player] = signature
	if not near then
		RemoteService.push(player, "StoryState", {})
		return
	end
	local at = (root :: BasePart).Position
	RemoteService.push(player, "StoryState", {
		id = id,
		position = Vector3.new(
			x :: number,
			groundAt(x :: number, z :: number, at) + 2,
			z :: number
		),
		name = Recit.secret("hist_lieu_" .. id :: string, langueDe(player))
			or "hist_lieu_" .. id :: string,
		action = "hist_geste_" .. point.geste,
		radius = point.radius or Lieux.reach,
	})
end

-- Lignes montrées au joueur après un progrès.
local function messagesFor(changes: { any }, now: any): { string }
	local list: { string } = {}
	for _, change in changes do
		if change.kind == "questDone" then
			local quest = story.byId[change.questId]
			table.insert(list, Strings.get("hist_quete_finie", texte(quest.title)))
		elseif change.kind == "chapterDone" then
			for _, chapter in Recit.chapters do
				if chapter.id == change.chapter then
					table.insert(list, Strings.get("hist_chapitre_fini", texte(chapter.title)))
				end
			end
		elseif change.kind == "questStarted" and now ~= nil and now.objective ~= nil then
			table.insert(list, Strings.get("hist_quete_debut", texte(now.quest.title)))
		end
	end
	return list
end

local progress: (player: Player, event: any, depth: number) -> boolean
local targetOf: (player: Player, data: any) -> any

-- Objectif loin derrière soi (TravauxVilles.trajets) : une charrette y conduit. Sol pas prêt : rien ne bouge.
local function conduire(player: Player, data: any)
	local now, state = currentOf(player, data)
	if
		not villes
		or now == nil
		or now.objective == nil
		or not TravauxVilles.trajets[`{now.quest.id}/{state.index}`]
	then
		return
	end
	local target = targetOf(player, data)
	if
		target ~= nil
		and SafeTeleport.move(player, target.x + 6, target.z + 6, {
			continent = Workspace:FindFirstChild("World") == nil,
		})
	then
		QuestService.refresh(player, { Recit.textes[langueDe(player)].hist_conduit })
	end
end

-- Objectif « aller à » ouvert alors que le joueur y est déjà : il est rempli tout de suite.
local function standing(player: Player, now: any, depth: number)
	local objective = if now ~= nil then now.objective else nil
	if objective ~= nil and objective.type == "reach" and depth < MAX_CHAIN then
		if NpcService.placesOf(player)[objective.target] then
			progress(player, { type = "reach", target = objective.target }, depth + 1)
		end
	end
end

-- Applique un évènement au récit d'un joueur, verse ce qui est gagné et met l'affichage à jour.
progress = function(player: Player, event: any, depth: number): boolean
	local data = DataService.get(player)
	if data == nil then
		return false
	end
	local changes, moved = StoryFlow.apply(story, data, event, extraOf(player), readyNow())
	if not moved then
		return false
	end
	-- L'avancement est déjà écrit : une récompense qui échoue est journalisée, jamais donnée deux fois.
	for _, change in changes do
		if change.kind == "questDone" then
			AuditLog.record("story_quest_done", { userId = player.UserId, quest = change.questId })
			QuestService.reward(player, change.reward)
			-- Fait de jeu : une quête principale finie compte pour les succès, comme celles de l'ancien prologue.
			-- Un petit travail compte comme une quête secondaire.
			local kind = if story.byId[change.questId].travail then "side" else "main"
			pcall(GameEvents.emit, player, "questCompleted", { kind = kind })
		end
	end
	local now = currentOf(player, data)
	QuestService.refresh(player, messagesFor(changes, now))
	pushPoint(player, now)
	standing(player, now, depth)
	-- Un objectif vient de s'ouvrir (pas un simple compteur) : la charrette, s'il est loin derrière soi.
	if #changes > 0 then
		conduire(player, data)
	end
	return true
end

-- Retour offert à la fin d'une scène (Lieux.retours) : le joueur est ramené, et on le lui dit. Sol pas prêt ou
-- personnage absent : rien ne bouge, il rentre à pied.
local function bringBack(player: Player, sceneId: string)
	local retour = if secours() then Lieux.retours[sceneId] else nil
	if retour == nil and (ServerConfig.features :: any).travauxVal == true then
		retour = TravauxVal.retours[sceneId]
	end
	-- Retours des chapitres gardés au serveur : une liste, la première destination dont les conditions passent.
	local data = DataService.get(player)
	if retour == nil and secours() and data ~= nil and Recit.retours ~= nil then
		local _, _, context = currentOf(player, data)
		for _, choice in Recit.retours[sceneId] or {} do
			if DialogueTree.meets(choice.when, context) then
				retour = choice
				break
			end
		end
	end
	if retour == nil then
		return
	end
	local moved = SafeTeleport.move(player, retour.x, retour.z, {
		continent = Workspace:FindFirstChild("World") == nil,
		hintY = retour.y,
	})
	if moved then
		QuestService.refresh(player, { Strings.get("hist_retour") })
	end
end

-- Joue la scène d'un objectif. À la fin, l'objectif est rempli ; remise à plus tard, rien ne change.
local function playScene(player: Player, scene: any, at: () -> Vector3?): boolean
	return DialogueService.play(player, {
		tree = Recit.scene(scene, langueDe(player)),
		at = at,
		onEnd = function(completed: boolean)
			if completed then
				if progress(player, { type = "scene", target = scene.id }, 0) then
					bringBack(player, scene.id)
				end
			end
		end,
	})
end

-- Remise d'objets : les matériaux sont retirés (tout ou rien), puis le fait est signalé.
local function deliver(player: Player, npcId: string)
	local data = DataService.get(player)
	if data == nil then
		return
	end
	local now = currentOf(player, data)
	if now == nil or now.objective == nil or now.objective.type ~= "deliver" then
		return
	end
	local due = QuestFlow.deliveryDue(
		now.objective,
		now.count,
		{ materials = data.materials, talkingTo = npcId }
	)
	if due ~= nil and QuestFlow.takeMaterial(data.materials, due.item, due.amount) then
		ForgeService.pushInitial(player)
		GameEvents.emit(player, "deliveryDone", {
			target = now.objective.target,
			item = due.item,
			amount = due.amount,
		})
	end
end

-- Une quête de région vient de finir : récompense, comme une quête secondaire.
local function regionDone(player: Player, quete: any)
	AuditLog.record("region_quest_done", { userId = player.UserId, quest = quete.id })
	QuestService.reward(player, quete.reward)
	pcall(GameEvents.emit, player, "questCompleted", { kind = "side" })
end

local function regionRefresh(player: Player)
	local data = DataService.get(player)
	if data ~= nil then
		QuestService.refresh(player)
		pushPoint(player, (currentOf(player, data)))
	end
end

local function regionStep(player: Player, quete: any)
	local data = DataService.get(player)
	if data ~= nil and RegionLogic.avancer(quete, data, 1) then
		regionDone(player, quete)
	end
	regionRefresh(player)
end

-- Fait de jeu reçu de GameEvents (noms et charges : GameEventMap). Un nom sans rapport ne fait rien.
function StoryService.receive(player: Player, eventName: string, payload: any)
	local event = if started then StoryFlow.eventFrom(eventName, payload) else nil
	if event == nil then
		return
	end
	local data = if regions ~= nil then DataService.get(player) else nil
	if data ~= nil and (event.type == "gather" or event.type == "forge") then
		for _, quete in RegionLogic.fait(regions, data, event.type, event.kind, event.amount) do
			regionDone(player, quete)
		end
		regionRefresh(player)
	end
	progress(player, event, 0)
	if event.type == "talk" and event.target ~= nil then
		deliver(player, event.target)
	end
end

-- Le joueur s'adresse à un personnage : la scène de l'objectif en cours, s'il y en a une ici.
local function onNpcOpened(player: Player, npcId: string): boolean
	local data = DataService.get(player)
	if data == nil then
		return false
	end
	local _, state, context = currentOf(player, data)
	local scene = StoryFlow.sceneAt(story, state, context, npcId)
	if scene == nil then
		return false
	end
	return playScene(player, scene, function(): Vector3?
		return NpcService.positionOfId(npcId)
	end)
end

-- Point d'une quête de région touché : même contrôle de distance que l'histoire.
local function regionInteract(player: Player, data: any, root: BasePart, pointId: string)
	for _, entry in RegionLogic.points(regions, data) do
		if entry.id ~= pointId or entry.escorte then
			continue
		end
		local spot = regions.points[pointId]
		local at = root.Position
		local ground = groundAt(spot.x, spot.z, at)
		if
			flatDistance(at, spot.x, spot.z) > Lieux.reach + TOLERANCE
			or math.abs(at.Y - ground) > HEIGHT_TOLERANCE
		then
			return
		end
		if entry.scene == nil then
			regionStep(player, entry.quete)
			return
		end
		local position = Vector3.new(spot.x, ground + 2, spot.z)
		DialogueService.play(player, {
			tree = Recit.scene(regions.scenes[entry.scene], langueDe(player)),
			at = function(): Vector3?
				return position
			end,
			onEnd = function(completed: boolean)
				if not completed then
					return
				end
				if not entry.offre then
					regionStep(player, entry.quete)
					return
				end
				local saved = DataService.get(player)
				if saved ~= nil then
					RegionLogic.accepter(entry.quete, saved, SideQuestData.maxActive)
					regionRefresh(player)
				end
			end,
		})
		return
	end
end

-- Le joueur touche un point du monde : accepté seulement si c'est celui de son objectif, et à portée.
local function onInteract(player: Player, pointId: string)
	local data = DataService.get(player)
	local root = rootOf(player)
	if data == nil or root == nil then
		return
	end
	local now = currentOf(player, data)
	local id, point, x, z = gesturePoint(player, now)
	if regions ~= nil and id ~= pointId then
		regionInteract(player, data, root, pointId)
		return
	end
	if id == nil or id ~= pointId or x == nil or z == nil then
		return -- point d'un objectif déjà fini (double appui) : rien à signaler
	end
	local at = root.Position
	local ground = groundAt(x, z, at)
	if
		flatDistance(at, x, z) > (point.radius or Lieux.reach) + TOLERANCE
		or math.abs(at.Y - ground) > HEIGHT_TOLERANCE
	then
		AuditLog.record("story_point_too_far", { userId = player.UserId, point = pointId }, "warn")
		return
	end
	local objective = StoryFlow.touchable(now.objective)
	if objective.scene ~= nil then
		local position = Vector3.new(x, ground + 2, z)
		playScene(player, story.scenes[objective.scene], function(): Vector3?
			return position
		end)
		return
	end
	local fact = GESTURE_FACT[objective.type]
	if fact ~= nil then
		GameEvents.emit(player, fact, { target = pointId })
	end
end

local function placeAt(spot: any): (number?, number?)
	local x, z = Lieux.position(spot)
	return x, z
end

-- Suivi d'un joueur : étape de trajet franchie, niveau devenu suffisant, point à montrer.
local function watch(player: Player)
	local data = DataService.get(player)
	if data == nil then
		return
	end
	local walker = if regions ~= nil then rootOf(player) else nil
	if walker ~= nil then
		for _, entry in RegionLogic.points(regions, data) do
			local spot = regions.points[entry.id]
			if
				entry.escorte
				and flatDistance(walker.Position, spot.x, spot.z) <= Lieux.escortReach
			then
				regionStep(player, entry.quete)
				break
			end
		end
	end
	-- Ce qui change sans évènement : niveau atteint, livre de classe ouvert, embranchement fermé.
	if progress(player, nil, 0) then
		return
	end
	local now = currentOf(player, data)
	local root = rootOf(player)
	local objective = if now ~= nil then now.objective else nil
	if objective ~= nil and objective.type == "escort" and root ~= nil then
		local step = objective.path[now.count + 1]
		local x, z = Lieux.position(story.points[step])
		if x ~= nil and z ~= nil and flatDistance(root.Position, x, z) <= Lieux.escortReach then
			GameEvents.emit(player, "escortStep", { target = objective.target, value = step })
			return
		end
	end
	-- Lieu du récit que la carte ne signale pas (ville) ou signale ailleurs (entrée provisoire d'un donjon).
	if secours() and objective ~= nil and objective.type == "reach" and root ~= nil then
		local repere = story.reperes[objective.target]
		local spot = repere or Lieux.centres[objective.target]
		local x, z = nil, nil
		if spot ~= nil then
			x, z = placeAt(spot)
		end
		local radius = if repere ~= nil then repere.radius else CITY_REACH
		if x ~= nil and z ~= nil and flatDistance(root.Position, x, z) <= radius then
			progress(player, { type = "reach", target = objective.target }, 0)
			return
		end
	end
	local view = if now == nil
		then ""
		else now.quest.id .. (if now.locked then "/verrou" else "/ouvert")
	if lastView[player] ~= view then
		lastView[player] = view
		-- Première connexion, ou niveau atteint : l'affichage suit.
		QuestService.refresh(player)
		standing(player, now, 0)
	end
	pushPoint(player, now)
end

-- Affichage : quête en cours, au format attendu par QuestService.useStory.
local function questView(player: Player, data: any): any
	local now = currentOf(player, data)
	if now == nil then
		return nil
	end
	local label = Strings.get("hist_suite")
	if now.locked and not now.coming then
		label = Strings.get("hist_plus_tard", now.quest.level)
	elseif now.objective ~= nil then
		label = texte(now.objective.label)
	end
	return {
		questId = now.quest.id,
		title = texte(now.quest.title),
		index = StoryFlow.load(story, data.mainQuest).index,
		total = #now.quest.objectives,
		label = label,
		count = now.count,
		required = now.required,
		level = now.quest.level,
	}
end

-- Bête vivante la plus proche qui convient (nil : toutes). Les monstres posés portent l'attribut `Species`.
local function nearestBeast(player: Player, objective: any): any
	local root = rootOf(player)
	local folder = Workspace:FindFirstChild("Greybox")
	if root == nil or folder == nil then
		return nil
	end
	local best, bestDistance = nil, math.huge
	for _, part in folder:GetChildren() do
		local species = part:GetAttribute("Species")
		if
			part:IsA("BasePart")
			and type(species) == "string"
			and part:GetAttribute("Dead") ~= true
			and (
				objective == nil
				or objective.target == "*"
				or objective.target == species
				or (objective.also ~= nil and table.find(objective.also, species) ~= nil)
			)
		then
			local distance = flatDistance(root.Position, part.Position.X, part.Position.Z)
			if distance < bestDistance then
				best, bestDistance = { x = part.Position.X, z = part.Position.Z }, distance
			end
		end
	end
	return best
end

local function npcAt(id: string): { x: number, z: number }?
	local at = NpcService.positionOfId(id)
	return if at ~= nil then { x = at.X, z = at.Z } else nil
end

-- Où aller : personnage, point, étape, repère ou ville. Nil quand l'objectif se fait n'importe où.
function targetOf(player: Player, data: any): any
	local now = currentOf(player, data)
	local objective = if now ~= nil then now.objective else nil
	if secours() and now ~= nil then
		if now.locked then
			return nearestBeast(player, nil) -- il faut des niveaux : aller chasser
		end
		if objective == nil then
			return nil
		end
		local beast = if objective.type == "kill" then nearestBeast(player, objective) else nil
		local _, state, context = currentOf(player, data)
		return beast
			or StoryFlow.guideSpot(
				story,
				now.quest,
				state.index,
				now.count,
				context,
				npcAt,
				placeAt,
				Lieux.centres
			)
	end
	if objective == nil then
		return nil
	end
	local spot = StoryFlow.pointOf(story, objective, now.count) or story.reperes[objective.target]
	if spot ~= nil then
		local x, z = Lieux.position(spot)
		return if x ~= nil and z ~= nil then { x = x, z = z } else nil
	end
	local npc = NpcService.positionOfId(objective.at or objective.target)
	if npc ~= nil then
		return { x = npc.X, z = npc.Z }
	end
	for _, city in ContinentData.cities do
		if city.id == objective.target then
			return { x = city.x, z = city.z }
		end
	end
	return nil
end

local function terrainHeight(x: number, z: number): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { Workspace.Terrain }
	params.IgnoreWater = true
	local hit = Workspace:Raycast(Vector3.new(x, 1000, z), Vector3.new(0, -2000, 0), params)
	return if hit ~= nil then hit.Position.Y else 0
end

-- Personnages du récit absents de la carte. Un identifiant que la carte connaît déjà gagne (NpcService).
local function people(): ({ any }, { any })
	local list: { any } = {}
	local newPlaces: { [string]: any } = {}
	for _, person in Recit.people do
		local poste = Lieux.poste(person, NpcData.places)
		if poste == nil then
			warn("[RobloxForge] personnage du récit sans poste : " .. person.id)
			continue
		end
		if poste.nouveau and newPlaces[person.place] == nil then
			-- Hauteur du lieu : le terrain en son centre.
			local centre = Lieux.centres[person.place]
			poste.lieu.y = terrainHeight(centre.x, centre.z)
			newPlaces[person.place] = poste.lieu
		end
		table.insert(list, {
			id = person.id,
			place = person.place,
			role = person.role,
			name = person.name,
			title = person.title,
			authored = true,
			forge = person.forge,
			female = person.female,
			x = poste.x,
			z = poste.z,
			faceX = poste.faceX,
			faceZ = poste.faceZ,
			deplace = person.deplace,
			look = NpcRoster.look(NpcLines, person.id, NpcData.outfits.habitant),
			dialogue = {
				start = { text = texte("hist_salut_" .. person.id), choices = {} },
			},
		})
	end
	local places: { any } = {}
	for _, place in newPlaces do
		table.insert(places, place)
	end
	return places, list
end

-- Personnages de la carte que le récit fait parler (Recit.postes) : leur fiche les place aux anciennes coordonnées.
-- Sans Workspace.World (nouvelle carte), ils prennent le poste du récit.
local function movePostes()
	local places: { any } = {}
	local moved: { [any]: string } = {}
	for id, poste in Recit.postes do
		local known = NpcData.byId[id]
		if known ~= nil then
			local place = "recit_" .. known.place
			local centre = Lieux.centres[known.place] or poste
			if NpcData.placeNames[place] == nil then
				table.insert(places, {
					id = place,
					name = NpcData.placeNames[known.place] or known.place,
					x = 0,
					y = terrainHeight(centre.x, centre.z),
					z = 0,
				})
			end
			moved[known] = place
			known.faceX, known.faceZ = centre.x, centre.z
			known.x, known.z = poste.x, poste.z
		end
	end
	NpcService.addPeople(places, {})
	for known, place in moved do
		known.place = place
	end
end

-- Personne d'autre n'ouvre les habitants quand `habitantsVal` est éteint : sans eux, aucune scène ne se joue.
local function openVillage()
	if (ServerConfig.features :: any).habitantsVal == true then
		return
	end
	task.spawn(function()
		if Workspace:FindFirstChild("World") ~= nil then
			return
		end
		local carte = Workspace:WaitForChild("Carte", MAP_WAIT_SECONDS)
		local village = if carte then carte:WaitForChild("ValDAube", MAP_WAIT_SECONDS) else nil
		if village ~= nil then
			NpcService.openValDAube(village)
		end
	end)
end

-- Entrée d'un donjon dont le terrain définitif manque : la provisoire, comme le donjon lui-même.
local function fallbackEntrances()
	task.spawn(function()
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { Workspace.Terrain }
		local function ground(x: number, z: number): boolean
			local hit = Workspace:Raycast(Vector3.new(x, 900, z), Vector3.new(0, -1100, 0), params)
			return hit ~= nil and hit.Material ~= Enum.Material.Water
		end
		for attempt = 1, ENTRANCE_TRIES do
			local missingGround = false
			for id, spots in DungeonEntrees do
				if not ground(spots.lieu.x, spots.lieu.z) then
					missingGround = true
					if attempt == ENTRANCE_TRIES and ground(spots.attente.x, spots.attente.z) then
						Lieux.entrees[id] = { x = spots.attente.x, z = spots.attente.z }
					end
				end
			end
			if not missingGround then
				return
			end
			task.wait(ENTRANCE_RETRY)
		end
	end)
end

-- Pièces manquantes au câblage, ou nil si tout est là. L'histoire refuse de démarrer à moitié.
local function missing(): string?
	local features = ServerConfig.features :: any
	if features.quests ~= true or features.dialogue ~= true then
		return "les drapeaux `quests` et `dialogue` doivent être allumés"
	end
	if Strings.get("hist_continuer") == "hist_continuer" then
		return "textes/Histoire n'est pas listé dans StringsExtra"
	end
	local problems = StoryFlow.validate(story)
	if #problems > 0 then
		return problems[1]
	end
	return nil
end

function StoryService.start()
	assert(not started, "StoryService already started")
	local problem = missing()
	if problem ~= nil then
		warn("[RobloxForge] StoryService non démarré : " .. problem)
		return
	end
	started = true

	local places, list = people()
	NpcService.addPeople(places, list)
	-- Personnages que la carte connaît déjà mais ailleurs : l'histoire les fait venir (voir Chapitre2.gens).
	for _, person in list do
		local known = NpcData.byId[person.id]
		if person.deplace and known ~= nil then
			known.place, known.x, known.z = person.place, person.x, person.z
			known.faceX, known.faceZ = person.faceX, person.faceZ
		end
	end
	if secours() then
		if Workspace:FindFirstChild("World") == nil then
			movePostes()
		end
		fallbackEntrances()
		openVillage()
	end
	local marks: { any } = {}
	for id, spot in Recit.reperes do
		local x, z = Lieux.position(spot)
		if x ~= nil and z ~= nil then
			table.insert(marks, { id = id, x = x, z = z, radius = spot.radius })
		end
	end
	NpcService.watchPlaces(marks)
	NpcService.setOpener(onNpcOpened)
	DialogueService.setStoryContext(
		function(player: Player, data: any): ({ [string]: string }, { [string]: string })
			return StoryFlow.questStates(StoryFlow.load(story, data.mainQuest)), extraOf(player)
		end
	)
	QuestService.useStory({
		sideTarget = function(_player: Player, data: any, id: string): any
			local quete = if regions ~= nil then regions.byId[id] else nil
			if quete == nil then
				return nil
			end
			local step, _, count = RegionLogic.etape(quete, data)
			local at = if step ~= nil and step.path ~= nil
				then regions.points[step.path[count + 1]]
				else nil
			return if at ~= nil then { x = at.x, z = at.z } else nil
		end,
		entries = function(player: Player, data: any): { any }
			local _, state, context = currentOf(player, data)
			local entries = StoryFlow.journalEntries(
				story,
				state,
				context,
				function(key: string): string
					return texte(key)
				end
			)
			if regions ~= nil then
				local langue = Recit.textes[langueDe(player)]
				for _, quete in regions.quetes do
					local step, _, count = RegionLogic.etape(quete, data)
					if step ~= nil then
						table.insert(entries, {
							id = quete.id,
							source = "side",
							title = langue[quete.titre],
							label = langue[quete.but],
							level = quete.level,
							status = "active",
							count = count,
							required = if step.path ~= nil then #step.path else step.count,
							xp = quete.reward.xp,
							ecus = quete.reward.ecus,
						})
					end
				end
			end
			return entries
		end,
		quest = questView,
		target = targetOf,
	})
	RemoteService.on("StoryInteract", onInteract)

	Players.PlayerRemoving:Connect(function(player: Player)
		shown[player] = nil
		lastView[player] = nil
	end)
	task.spawn(function()
		while true do
			QuestFlow.forEachIsolated(Players:GetPlayers(), watch, function(player, message)
				AuditLog.record(
					"story_watch_failed",
					{ userId = player.UserId, error = message },
					"warn"
				)
			end)
			task.wait(WATCH_SECONDS)
		end
	end)
end

return StoryService
