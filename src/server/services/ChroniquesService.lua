--!strict
-- Salle des Chroniques (drapeau `chroniques`, éteint : rien n'est branché). Les premiers du jeu sont notés une fois
-- pour toutes dans l'état du monde (WorldStateService), avec un nom passé par le filtre de Roblox.
-- NON VÉRIFIÉ EN STUDIO.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared.data.ChroniquesData)
local ServerConfig = require(Shared.data.ServerConfig)
local Logic = require(Shared.logic.Chroniques)
local DataService = require(script.Parent.Parent.persistence.DataService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)

local ChroniquesService = {}

local started = false
local world: any = nil
local filter: (text: string, userId: number) -> string?
local lastRefresh = -math.huge

local function robloxFilter(text: string, userId: number): string?
	local ok, result = pcall(function()
		local TextService = game:GetService("TextService")
		return TextService:FilterStringAsync(text, userId):GetNonChatStringForBroadcastAsync()
	end)
	return if ok then result else nil
end

-- Note les premiers que ce joueur vient d'accomplir. Sans nom accepté par le filtre, rien n'est écrit.
function ChroniquesService.record(player: Player)
	local data: any = DataService.get(player)
	if data == nil or world == nil then
		return
	end
	local name: string? = nil
	for _, fait in Data.faits do
		if world.once(Data.domain, fait.id) == nil and Logic.achieved(data, fait) then
			if name == nil then
				name = filter(player.DisplayName, player.UserId)
				-- Le filtre remplace ce qu'il refuse par des dièses : on ne garde pas un nom abîmé.
				if name == nil or name == "" or string.find(name, "#", 1, true) then
					return
				end
			end
			world.setOnce(Data.domain, fait.id, { n = name, j = math.floor(os.time() / 86400) })
		end
	end
end

local function view(player: Player): any
	local data: any = DataService.get(player)
	if data == nil then
		return { ok = false, reason = "indisponible" }
	end
	if os.clock() - lastRefresh >= 60 then
		lastRefresh = os.clock()
		world.refresh(Data.domain)
	end
	ChroniquesService.record(player)
	world.flush(Data.domain)
	return {
		ok = true,
		vue = Logic.view(data, function(id: string)
			return world.once(Data.domain, id)
		end),
	}
end

-- `deps` (essais) : `world` (once, setOnce, refresh, flush), `filter(text, userId)`.
function ChroniquesService.start(deps: { world: any?, filter: ((string, number) -> string?)? }?)
	if started or (ServerConfig.features :: any).chroniques ~= true then
		return
	end
	started = true
	filter = (deps and deps.filter) or robloxFilter
	if deps and deps.world then
		world = deps.world
	else
		local WorldStateService = require(script.Parent.WorldStateService) :: any
		WorldStateService.start()
		world = WorldStateService
	end
	RemoteService.on("ChroniquesEtat", view)
	task.spawn(function()
		world.refresh(Data.domain)
		while true do
			task.wait(Data.checkSeconds)
			for _, player in Players:GetPlayers() do
				task.spawn(ChroniquesService.record, player)
			end
		end
	end)
end

return ChroniquesService
