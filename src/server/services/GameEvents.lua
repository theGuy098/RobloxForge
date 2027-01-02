--!strict
-- Hub des faits de jeu côté serveur. Les services signalent ce qui vient de se passer (monstre abattu,
-- récolte, coffre ouvert...) ; GameEvents calcule le plan avec shared/logic/GameEventMap, puis le transmet
-- à QuestService.receive et StoryService.receive (quêtes) et à RewardService.notifyStat (succès).
--
-- Contrat : les services appellent `pcall(GameEvents.emit, player, nom, charge)` APRÈS que leur action a
-- réussi. Si le drapeau de QuestService (`quests`) ou de RewardService (`rewards`) est coupé dans
-- ServerConfig, si le service est absent ou ne se charge pas, l'appel ne fait rien : le comportement de jeu
-- ne dépend jamais de ce hub, et tant que les drapeaux sont coupés, le hub est sans effet.
--
-- Pas de `require` au chargement pour QuestService et RewardService : ils sont résolus à chaque appel.
-- QuestService dépend de ProgressionService, lui-même appelé par les services de combat ; un require
-- direct créerait donc un cycle selon l'ordre de chargement.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameEventMap = require(Shared.logic.GameEventMap)
local LocalZones = require(Shared.logic.LocalZones)
local SuccesFaits = require(Shared.logic.SuccesFaits)
local BossDeMondeData = require(Shared.data.BossDeMondeData)
local WorldEventFlow = require(Shared.logic.WorldEventFlow)
local WorldPlaces = require(Shared.logic.WorldPlaces)
local ServerConfig = require(Shared.data.ServerConfig)

local GameEvents = {}

-- Fait qui signale la mort d'un boss mondial. Il n'est pas un fait de quête : il va à WorldEventService.
local WORLD_KILL_EVENT = "kill"

-- Services qui font avancer des quêtes, dans l'ordre, avec leur drapeau.
local QUEST_RECEIVERS = {
	{ service = "QuestService", flag = "quests" },
	{ service = "StoryService", flag = "story" },
	{ service = "GuildeService", flag = "guilde" },
	{ service = "QueteRareService", flag = "quetesRares" },
	{ service = "BossConnusService", flag = "pageBoss" },
	{ service = "ProjetsGuildeService", flag = "projetsGuilde" },
	{ service = "FetesService", flag = "fetesSaison" },
}

-- Renvoie le service voisin si son drapeau de fonctionnalité est activé, qu'il existe, se charge sans
-- erreur et expose la fonction demandée. Drapeau coupé = aucun effet, aucun chargement : le service n'a
-- alors jamais été démarré par init.server.lua, donc ne doit pas recevoir de fait de jeu.
local function serviceNamed(name: string, functionName: string, flag: string): any?
	if not (ServerConfig.features :: any)[flag] then
		return nil
	end
	local module = script.Parent:FindFirstChild(name)
	if module == nil then
		return nil
	end
	local ok, service = pcall(require, module)
	if not ok or type(service) ~= "table" or type(service[functionName]) ~= "function" then
		return nil
	end
	return service
end

-- Identifiants des boss mondiaux annoncés, lus dans le planning de WorldEventFlow (module pur, sans service).
local function announcedBossIds(): { string }
	local ids: { string } = {}
	local defs: { any } = BossDeMondeData.annonces(ServerConfig.features)
		or WorldEventFlow.bosses :: any
	for _, def in defs do
		table.insert(ids, def.id)
	end
	return ids
end

-- Enregistre la mort d'un boss mondial auprès de WorldEventService. Un monstre ordinaire, une charge mal
-- formée ou un boss non annoncé ne font rien : c'est le cas courant, pas une erreur. Le service n'est résolu
-- que si le drapeau worldEvents est activé ; l'appel est en pcall pour qu'un souci d'annonce ne bloque pas le combat.
local function recordWorldBossKill(payload: any)
	local enabled = ServerConfig.features.worldEvents == true
	local service = if enabled
		then serviceNamed("WorldEventService", "recordKill", "worldEvents")
		else nil
	local bossId = GameEventMap.worldBossKill(payload, announcedBossIds(), enabled, service ~= nil)
	if bossId == nil or service == nil then
		return
	end
	-- L'instant de la mort est l'heure UTC du serveur : WorldEventFlow compare cet instant aux créneaux UTC.
	local ok, err = pcall(service.recordKill, bossId, os.time())
	if not ok then
		warn(
			"[GameEvents] mort du boss mondial « " .. bossId .. " » en erreur : " .. tostring(err)
		)
	end
end

-- Monde local : zone de chasse où se tient le joueur qui vient de tuer un monstre (position du personnage, ou
-- `payload.position` si l'appelant la connaît). Sur le continent, le bestiaire connaît ses zones : rien à ajouter.
local function localZoneOf(player: Player, payload: any): string?
	if WorldPlaces.isContinent(Workspace:FindFirstChild("World")) then
		return nil
	end
	-- Un monstre de camp appartient à la zone de son camp, où qu'il soit tué.
	local campZone = if type(payload) == "table" then LocalZones.ofCamp(payload.camp) else nil
	if campZone ~= nil then
		return campZone
	end
	local position: Vector3? = nil
	if type(payload) == "table" and typeof(payload.position) == "Vector3" then
		position = payload.position
	else
		local character = player.Character
		local root = if character ~= nil then character:FindFirstChild("HumanoidRootPart") else nil
		if root ~= nil and root:IsA("BasePart") then
			position = root.Position
		end
	end
	if position == nil then
		return nil
	end
	return LocalZones.zoneAt(position.X, position.Z)
end

-- Faits de succès comptés aussi par région : le hub la déduit quand le service ne la donne pas.
local SUCCES_PAR_ZONE = {
	playerDied = true,
	walked = true,
	poiReached = true,
	goldEarned = true,
	wildlifeSeen = true,
	resourceGathered = true,
	chestOpened = true,
}

local continentZones: any = nil

-- Zone de chasse où se tient le joueur, monde local ou continent ; nil hors de toute zone.
function GameEvents.zoneDe(player: Player, payload: any?): string?
	if not WorldPlaces.isContinent(Workspace:FindFirstChild("World")) then
		return localZoneOf(player, payload)
	end
	local character = player.Character
	local root = if character ~= nil then character:FindFirstChild("HumanoidRootPart") else nil
	if root == nil or not root:IsA("BasePart") then
		return nil
	end
	if continentZones == nil then
		local Spawning = require(Shared.logic.Spawning) :: any
		continentZones = Spawning.new(
			require(Shared.data.Bestiary) :: any,
			require(Shared.data.ContinentData) :: any
		)
	end
	local zone = continentZones.zoneAt(root.Position.X, root.Position.Z)
	return if zone ~= nil then zone.id else nil
end

-- Signaux de succès en plus de ceux de GameEventMap. La charge reçue n'est pas modifiée : les quêtes ne
-- voient pas la zone déduite ici.
local function succesSignals(player: Player, eventName: string, payload: any): { any }
	if SUCCES_PAR_ZONE[eventName] and (type(payload) ~= "table" or payload.zone == nil) then
		local fields: { [string]: any } = if type(payload) == "table"
			then table.clone(payload)
			else {}
		fields.zone = GameEvents.zoneDe(player, payload)
		payload = fields
	end
	return SuccesFaits.signals(eventName, payload)
end

-- Signale un fait de jeu. Les quêtes reçoivent leurs évènements dans l'ordre du plan, puis les succès.
-- Une erreur dans un destinataire est journalisée et n'empêche ni les autres destinataires ni le jeu.
function GameEvents.emit(player: Player, eventName: string, payload: any?)
	if eventName == WORLD_KILL_EVENT then
		recordWorldBossKill(payload)
		return
	end
	-- Un monstre ordinaire n'annonce pas sa zone : l'objectif « abattre dans une zone » la déduit du lieu.
	if eventName == "monsterKilled" and (type(payload) ~= "table" or payload.target == nil) then
		local zone = localZoneOf(player, payload)
		if zone ~= nil then
			-- L'espèce et la région déjà connues restent : un objectif peut viser l'une des trois.
			local fields: { [string]: any } = if type(payload) == "table"
				then table.clone(payload)
				else {}
			fields.target, fields.zone = zone, zone
			payload = fields
		end
	end
	local rewards = (ServerConfig.features :: any).rewards == true
	-- Un fait propre aux succès : drapeau `rewards` éteint, rien ne se calcule.
	if SuccesFaits.NOUVEAUX[eventName] and not rewards then
		return
	end
	local reputation = serviceNamed("ReputationService", "receive", "reputation")
	if reputation ~= nil then
		local ok, err = pcall(reputation.receive, player, eventName, payload)
		if not ok then
			warn("[GameEvents] réputation en erreur : " .. tostring(err))
		end
	end
	local bannieres = serviceNamed("FactionsVillesService", "receive", "factionsVilles")
	if bannieres ~= nil then
		local ok, err = pcall(bannieres.receive, player, eventName, payload)
		if not ok then
			warn("[GameEvents] faction de ville en erreur : " .. tostring(err))
		end
	end
	local eveil = serviceNamed("EveilService", "receive", "eveil")
	if eveil ~= nil then
		local ok, err = pcall(eveil.receive, player, eventName, payload)
		if not ok then
			warn("[GameEvents] éveil en erreur : " .. tostring(err))
		end
	end
	local metiers = serviceNamed("ExperienceMetiersService", "receive", "experienceMetiers")
	if metiers ~= nil then
		local ok, err = pcall(metiers.receive, player, eventName, payload)
		if not ok then
			warn("[GameEvents] expérience des métiers en erreur : " .. tostring(err))
		end
	end
	local plan: GameEventMap.Plan?
	local reason: string?
	if SuccesFaits.NOUVEAUX[eventName] then
		plan = { quests = {}, stats = {} }
	else
		plan, reason = GameEventMap.plan(eventName, payload)
	end
	if plan == nil then
		-- Un service n'émet que des noms connus : toute autre raison est un bug d'appelant à signaler.
		warn("[GameEvents] fait refusé « " .. tostring(eventName) .. " » : " .. tostring(reason))
		return
	end
	if rewards then
		for _, signal in succesSignals(player, eventName, payload) do
			table.insert(plan.stats, signal)
		end
	end

	-- Tutoriel et ancien prologue (QuestService), puis histoire (StoryService) : chacun derrière son drapeau.
	for _, receiver in QUEST_RECEIVERS do
		local service = serviceNamed(receiver.service, "receive", receiver.flag)
		if service ~= nil then
			for _, signal in plan.quests do
				local ok, err = pcall(service.receive, player, signal.name, signal.payload)
				if not ok then
					warn(
						"[GameEvents] quête « "
							.. signal.name
							.. " » en erreur : "
							.. tostring(err)
					)
				end
			end
		end
	end

	local rewardService = serviceNamed("RewardService", "notifyStat", "rewards")
	if rewardService ~= nil then
		for _, signal in plan.stats do
			local ok, err =
				pcall(rewardService.notifyStat, player, signal.stat, signal.delta, signal.key)
			if not ok then
				warn(
					"[GameEvents] succès « " .. signal.stat .. " » en erreur : " .. tostring(err)
				)
			end
		end
	end
end

-- Évènements de quête sans équivalent en succès (`attacked`, `dodged`, `skillUsed`, `potionUsed`, `itemEquipped`...) :
-- transmis tels quels à QuestService.notify, qui valide le nom et la charge. Même contrat que `emit` : drapeau
-- `quests` coupé ou service absent = aucun effet, et un appelant l'enveloppe dans pcall.
function GameEvents.quest(player: Player, eventName: string, payload: any?)
	local questService = serviceNamed("QuestService", "notify", "quests")
	if questService ~= nil then
		questService.notify(player, eventName, payload)
	end
end

return GameEvents
