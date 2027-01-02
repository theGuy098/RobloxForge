--!strict
-- État commun à tous les serveurs : adaptateurs Roblox (DataStore pour ce qui reste, MemoryStore pour ce qui
-- bouge vite, MessagingService pour prévenir) autour de logic/WorldState. Si un service Roblox tombe, le
-- serveur garde sa copie, continue de jouer et renvoie ses ajouts plus tard. Rien tant que `start` n'est
-- pas appelé.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local MemoryStoreService = game:GetService("MemoryStoreService")
local MessagingService = game:GetService("MessagingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local WorldState = require(Shared.logic.WorldState)
local NomMagasin = require(script.Parent.Parent.persistence.NomMagasin)

export type Deps = {
	durable: WorldState.Store?,
	volatile: WorldState.Store?,
	messaging: WorldState.Messaging?,
	serverId: string?,
	now: (() -> number)?,
}

local WorldStateService = {}

local STORE_NAME = "Monde_v1"
local TICK_SECONDS = 5
-- Durée de vie en mémoire : plus longue que l'événement le plus long, signes compris.
local VOLATILE_TTL = 2 * 86400

local node: WorldState.Node? = nil

local function dataStore(): WorldState.Store
	local store = DataStoreService:GetDataStore(NomMagasin(STORE_NAME))
	return {
		get = function(key)
			return pcall(function()
				return (store:GetAsync(key))
			end)
		end,
		update = function(key, transform)
			return pcall(function()
				return (store:UpdateAsync(key, transform))
			end)
		end,
	}
end

local function memoryStore(): WorldState.Store
	local map = MemoryStoreService:GetHashMap(NomMagasin(STORE_NAME))
	return {
		get = function(key)
			return pcall(function()
				return map:GetAsync(key)
			end)
		end,
		update = function(key, transform)
			return pcall(function()
				return map:UpdateAsync(key, transform, VOLATILE_TTL)
			end)
		end,
	}
end

local function robloxMessaging(): WorldState.Messaging
	return {
		publish = function(topic, text)
			return (
				pcall(function()
					MessagingService:PublishAsync(NomMagasin(topic), text)
				end)
			)
		end,
		subscribe = function(topic, callback)
			task.spawn(function()
				local ok, err = pcall(function()
					MessagingService:SubscribeAsync(NomMagasin(topic), function(message: any)
						callback(tostring(message.Data))
					end)
				end)
				if not ok then
					warn("[RobloxForge] WorldStateService : " .. tostring(err))
				end
			end)
		end,
	}
end

function WorldStateService.add(domain: string, key: string, amount: number): boolean
	return node ~= nil and node.add(domain, key, amount)
end

function WorldStateService.setOnce(domain: string, key: string, value: any): boolean
	return node ~= nil and node.setOnce(domain, key, value)
end

function WorldStateService.total(domain: string, key: string): number
	return if node ~= nil then node.total(domain, key) else 0
end

function WorldStateService.entries(domain: string, prefix: string): { [string]: number }
	return if node ~= nil then node.entries(domain, prefix) else {}
end

function WorldStateService.setActive(domain: string, active: boolean)
	if node ~= nil then
		node.setActive(domain, active)
	end
end

function WorldStateService.once(domain: string, key: string): any
	return if node ~= nil then node.once(domain, key) else nil
end

function WorldStateService.loaded(domain: string): boolean
	return node ~= nil and node.loaded(domain)
end

function WorldStateService.refresh(domain: string): boolean
	return node ~= nil and node.refresh(domain)
end

function WorldStateService.flush(domain: string): boolean
	return node ~= nil and node.flush(domain)
end

function WorldStateService.isStarted(): boolean
	return node ~= nil
end

function WorldStateService.start(injected: Deps?)
	if node ~= nil then
		return
	end
	local deps: Deps = injected or {}
	local durable = deps.durable or dataStore()
	local volatile = deps.volatile or memoryStore()
	local domains: { [string]: WorldState.DomainConfig } = {}
	for name, settings in WorldState.DOMAINS do
		local config: any = table.clone(settings :: any)
		config.store = if name == "evenements" then volatile else durable
		domains[name :: string] = config
	end
	local serverId = deps.serverId or game.JobId
	if serverId == "" then
		serverId = HttpService:GenerateGUID(false) -- Studio
	end
	local created = WorldState.newNode({
		serverId = serverId,
		now = deps.now or function()
			return os.time()
		end,
		domains = domains,
		messaging = deps.messaging or robloxMessaging(),
	})
	node = created
	game:BindToClose(function()
		created.flushAll()
	end)
	task.spawn(function()
		while true do
			local ok, err = pcall(created.tick :: any)
			if not ok then
				warn("[RobloxForge] WorldStateService : " .. tostring(err))
			end
			task.wait(TICK_SECONDS)
		end
	end)
end

return WorldStateService
