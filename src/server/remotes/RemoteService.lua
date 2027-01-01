--!strict
-- Crée les remotes déclarés dans shared/data/RemoteDefinitions.lua et filtre chaque appel client :
-- remote connu, nombre et type d'arguments, cadence. Toute requête invalide est rejetée et journalisée ;
-- trop de violations dans la fenêtre de temps entraînent l'expulsion du joueur.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RateLimiter = require(Shared.logic.RateLimiter)
local RemoteDefinitions = require(Shared.data.RemoteDefinitions)
local PlayerDefaults = require(Shared.data.PlayerDefaults)
local ConsumableData = require(Shared.data.ConsumableData)
local WorldPlaces = require(Shared.logic.WorldPlaces)
local NpcData = require(Shared.data.NpcData)
local SideQuestData = require(Shared.data.SideQuestData)
local SkillData = require(Shared.data.SkillData)
local CraftRecipeData = require(Shared.data.CraftRecipeData)
local MaterialData = require(Shared.data.MaterialData)
local RecipeData = require(Shared.data.RecipeData)
local RemoteGuard = require(Shared.logic.RemoteGuard)
local ServerConfig = require(Shared.data.ServerConfig)
local Validators = require(Shared.logic.Validators)
local AuditLog = require(script.Parent.Parent.services.AuditLog)

export type Handler = (player: Player, ...any) -> any

local DEBUG_REMOTES: { [string]: boolean } = {
	DebugEcho = true,
	DebugGrantXp = true,
	DebugSetVar = true,
	DebugGrantClass = true,
	DebugRollBook = true,
	DebugGrantNonCommon = true,
	DebugGrantMaterials = true,
	DebugEquipClass = true,
}

local RemoteService = {}

local handlers: { [string]: Handler } = {}
local guard: RemoteGuard.Guard? = nil
local remotesFolder: Folder? = nil

local observers: { [string]: { (player: Player, ...any) -> () } } = {}

function RemoteService.on(name: string, handler: Handler)
	assert(handlers[name] == nil, "handler already registered for " .. name)
	handlers[name] = handler
end

-- Écoute, sans répondre, les appels valides d'un remote traité par un autre service (ex. : une attaque
-- fait descendre de monture).
function RemoteService.observe(name: string, observer: (player: Player, ...any) -> ())
	local list = observers[name] or {}
	table.insert(list, observer)
	observers[name] = list
end

-- Envoie un événement serveur vers un client (remote déclaré avec le type "serverEvent").
function RemoteService.push(player: Player, name: string, payload: any)
	local folder = remotesFolder
	if folder == nil then
		return
	end
	local remote = folder:FindFirstChild(name)
	if remote ~= nil and remote:IsA("RemoteEvent") then
		remote:FireClient(player, payload)
	end
end

function RemoteService.forget(player: Player)
	if guard ~= nil then
		guard:forget(player.UserId)
	end
end

local function reject(activeGuard: RemoteGuard.Guard, player: Player, name: string, reason: string)
	local now = os.clock()
	-- Un excès de cadence est ignoré sans sanction (un joueur qui clique vite n'est pas un tricheur) ;
	-- seul un déluge très supérieur à l'usage humain est traité comme une attaque.
	local abusive
	if reason == "rate_limited" then
		abusive = activeGuard:drop(player.UserId, now)
	else
		AuditLog.record(
			"remote_rejected",
			{ userId = player.UserId, remote = name, reason = reason },
			"warn"
		)
		abusive = activeGuard:strike(player.UserId, now)
	end
	if abusive then
		AuditLog.record(
			"player_kicked",
			{ userId = player.UserId, reason = "too_many_violations" },
			"warn"
		)
		player:Kick(ServerConfig.kickMessages.tooManyViolations)
	end
end

local function process(
	activeGuard: RemoteGuard.Guard,
	player: Player,
	name: string,
	...: any
): (boolean, any)
	local argc = select("#", ...)
	local args = { ... }
	local ok, reason = activeGuard:check(name, player.UserId, os.clock(), args, argc)
	if not ok then
		reject(activeGuard, player, name, reason or "invalid")
		return false, nil
	end
	local handler = handlers[name]
	if handler == nil then
		AuditLog.record("remote_unhandled", { userId = player.UserId, remote = name }, "warn")
		return false, nil
	end
	local watching = observers[name]
	if watching ~= nil then
		for _, observer in watching do
			pcall(observer, player, ...)
		end
	end
	local success, result = pcall(handler, player, ...)
	if not success then
		AuditLog.record("remote_handler_error", { remote = name, error = tostring(result) }, "warn")
		return false, nil
	end
	return true, result
end

function RemoteService.start(options: { enableDebug: boolean })
	assert(guard == nil, "RemoteService already started")

	local definitions: { RemoteDefinitions.Definition } = {}
	local serverEvents: { string } = {}
	local recipeIds: { string } = {}
	for _, recipe in RecipeData.recipes do
		table.insert(recipeIds, recipe.id)
	end
	local craftIds =
		{ recipes = {} :: { string }, consumables = {} :: { string }, materials = {} :: { string } }
	for _, recipe in CraftRecipeData.recipes do
		table.insert(craftIds.recipes, recipe.id)
	end
	for _, consumable in ConsumableData.consumables do
		table.insert(craftIds.consumables, consumable.id)
	end
	for _, material in MaterialData.materials do
		table.insert(craftIds.materials, material.id)
	end
	local npcIds = { npcs = {} :: { string }, quests = {} :: { string }, places = {} :: { string } }
	for _, npc in NpcData.npcs do
		table.insert(npcIds.npcs, npc.id)
	end
	for _, quest in SideQuestData.quests do
		table.insert(npcIds.quests, quest.id)
	end
	-- Lieux des deux mondes possibles : le service qui reçoit l'appel vérifie que le lieu existe
	-- dans celui qui est chargé.
	local knownPlaces: { [string]: boolean } = {}
	for _, continent in { true, false } do
		for _, place in WorldPlaces.cities(continent) do
			if not knownPlaces[place.id] then
				knownPlaces[place.id] = true
				table.insert(npcIds.places, place.id)
			end
		end
	end
	local skillIds: { string } = {}
	for _, list in SkillData.classes do
		for _, skill in list do
			table.insert(skillIds, skill.id)
		end
	end
	for _, definition in
		RemoteDefinitions.build(
			Validators,
			PlayerDefaults.statNames,
			PlayerDefaults.classIds,
			recipeIds,
			craftIds,
			npcIds,
			skillIds
		)
	do
		local isDebug = DEBUG_REMOTES[definition.name] == true
			or string.sub(definition.name, 1, 5) == "Debug"
		if options.enableDebug or not isDebug then
			if definition.kind == "serverEvent" then
				table.insert(serverEvents, definition.name)
			else
				table.insert(definitions, definition)
			end
		end
	end

	local activeGuard = RemoteGuard.new(definitions, RateLimiter.new, ServerConfig.remotes)
	guard = activeGuard

	local folder = Instance.new("Folder")
	folder.Name = "Remotes"

	for _, definition in definitions do
		local name = definition.name
		if definition.kind == "event" then
			local remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.OnServerEvent:Connect(function(player: Player, ...: any)
				process(activeGuard, player, name, ...)
			end)
			remote.Parent = folder
		else
			local remote = Instance.new("RemoteFunction")
			remote.Name = name
			remote.OnServerInvoke = function(player: Player, ...: any): any
				local ok, result = process(activeGuard, player, name, ...)
				if ok then
					return result
				end
				return nil
			end
			remote.Parent = folder
		end
	end

	for _, name in serverEvents do
		local remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = folder
	end

	remotesFolder = folder
	folder.Parent = ReplicatedStorage
	AuditLog.record("remotes_ready", { count = #definitions + #serverEvents })
end

return RemoteService
