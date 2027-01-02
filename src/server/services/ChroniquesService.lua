--!strict
-- Salle des Chroniques (drapeau `chroniques`, éteint : rien n'est branché). Les premiers du jeu sont notés une fois
-- pour toutes dans l'état du monde (WorldStateService), avec un nom passé par le filtre de Roblox.
-- NON VÉRIFIÉ EN STUDIO.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ChantierData = require(Shared.data.ChantierData)
local Data = require(Shared.data.ChroniquesData)
local ServerConfig = require(Shared.data.ServerConfig)
local Logic = require(Shared.logic.Chroniques)
local ItemHistory = require(Shared.logic.ItemHistory)
local Records = require(Shared.logic.Records)
local SeasonPass = require(Shared.logic.SeasonPass)
local NomMagasin = require(script.Parent.Parent.persistence.NomMagasin)
local DataService = require(script.Parent.Parent.persistence.DataService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)

local ChroniquesService = {}

local started = false
local world: any = nil
local filter: (text: string, userId: number) -> string?
local lastRefresh = -math.huge
local store: any = nil
local clock: () -> number = os.time
local guildOf: (userId: number) -> any = function(_userId: number)
	return nil
end
-- Copie de chaque classement, et quand elle a été lue ; dernière écriture par « classement|joueur ».
local cache: { [string]: { doc: any, at: number } } = {}
local written: { [string]: number } = {}

local function robloxFilter(text: string, userId: number): string?
	local ok, result = pcall(function()
		local TextService = game:GetService("TextService")
		return TextService:FilterStringAsync(text, userId):GetNonChatStringForBroadcastAsync()
	end)
	return if ok then result else nil
end

local function dataStore(): any
	local remote = game:GetService("DataStoreService"):GetDataStore(NomMagasin(Data.store))
	return {
		get = function(key: string)
			return pcall(function()
				return (remote:GetAsync(key))
			end)
		end,
		update = function(key: string, transform: (any) -> any)
			return pcall(function()
				return (remote:UpdateAsync(key, transform))
			end)
		end,
	}
end

-- Le classement tel qu'on le connaît ; relu au plus toutes les `refreshSeconds`.
local function board(key: string): any
	local held = cache[key]
	if held ~= nil and clock() - held.at < Data.refreshSeconds then
		return held.doc
	end
	local ok, doc = store.get(key)
	if not ok then
		return held and held.doc
	end
	cache[key] = { doc = doc, at = clock() }
	return doc
end

-- Nom d'affichage passé par le filtre, ou nil : rien ne s'écrit alors. Le filtre remplace ce qu'il refuse par des
-- dièses, et un nom abîmé n'est pas gardé.
local function clean(text: string, userId: number): string?
	local result = filter(text, userId)
	if result == nil or result == "" or string.find(result, "#", 1, true) then
		return nil
	end
	return result
end

-- Écrit dans le classement seulement si la candidature le change, et pas plus d'une fois par `rewriteSeconds`.
local function submit(key: string, size: number, entry: any, player: Player)
	if not Records.improves(board(key), entry, size) then
		return
	end
	local mark = `{key}|{entry.u}`
	if written[mark] ~= nil and clock() - written[mark] < Data.rewriteSeconds then
		return
	end
	local name = clean(player.DisplayName, player.UserId)
	if name == nil then
		return
	end
	if entry.g ~= nil then
		entry.g = clean(entry.g, player.UserId)
	end
	entry.n = entry.n or name
	entry.j = math.floor(clock() / 86400)
	written[mark] = clock()
	local ok, doc = store.update(key, function(old: any)
		return Records.merge(old, entry, size)
	end)
	if ok and doc ~= nil then
		cache[key] = { doc = doc, at = clock() }
	else
		cache[key] = nil
	end
end

local function forgeKey(): string
	return "forge_" .. (SeasonPass.currentSeasonId(clock()) or "avant")
end

local function compete(player: Player, data: any)
	local userId = tostring(player.UserId)
	local level = tonumber(data.forgeLevel) or 0
	if level >= Data.forgeMinLevel then
		local score = level * 10000000 + math.min(tonumber(data.forgeXp) or 0, 9999999)
		submit(forgeKey(), 1, { u = userId, s = score, level = level }, player)
	end
	local guild = guildOf(player.UserId)
	if guild ~= nil and (tonumber(guild.xp) or 0) > 0 then
		-- Le nom de guilde a été filtré à sa fondation.
		submit("guilde", 1, { u = guild.id, s = guild.xp, n = guild.name, xp = guild.xp }, player)
	end
	local best: any, bestId, bestScore = nil, "", 0
	for id, item in data.items do
		local score = Logic.fame(item, ItemHistory.WEIGHTS)
		if score > bestScore then
			best, bestId, bestScore = item, id, score
		end
	end
	if best ~= nil and bestScore >= Data.objectMinScore then
		submit(
			"objet",
			1,
			{ u = bestId, s = bestScore, d = best.defId, g = best.givenName },
			player
		)
	end
	if (ServerConfig.features :: any).chantiers == true and world.entries ~= nil then
		for _, chantier in ChantierData.list do
			local points = world.entries("plaque", `p:{chantier.id}:`)[userId]
			if points ~= nil and points > 0 then
				submit(
					"chantier_" .. chantier.id,
					Data.builders,
					{ u = userId, s = points },
					player
				)
			end
		end
	end
end

-- Note les premiers que ce joueur vient d'accomplir, puis sa place dans les classements.
function ChroniquesService.record(player: Player)
	local data: any = DataService.get(player)
	if data == nil or world == nil then
		return
	end
	local name: string? = nil
	for _, fait in Data.faits do
		if world.once(Data.domain, fait.id) == nil and Logic.achieved(data, fait) then
			name = name or clean(player.DisplayName, player.UserId)
			if name == nil then
				break
			end
			world.setOnce(Data.domain, fait.id, { n = name, j = math.floor(clock() / 86400) })
		end
	end
	compete(player, data)
end

local function leaders(): any
	local function rows(key: string): { any }
		local doc = board(key)
		return doc and doc.list or {}
	end
	local builders = {}
	if (ServerConfig.features :: any).chantiers == true then
		for _, chantier in ChantierData.list do
			table.insert(builders, { id = chantier.id, list = rows("chantier_" .. chantier.id) })
		end
	end
	return {
		forge = rows(forgeKey())[1],
		guilde = rows("guilde")[1],
		objet = rows("objet")[1],
		chantiers = builders,
	}
end

local function view(player: Player): any
	local data: any = DataService.get(player)
	if data == nil then
		return { ok = false, reason = "indisponible" }
	end
	if os.clock() - lastRefresh >= 60 then
		lastRefresh = os.clock()
		world.refresh(Data.domain)
		if (ServerConfig.features :: any).chantiers == true then
			world.refresh("plaque")
		end
	end
	ChroniquesService.record(player)
	world.flush(Data.domain)
	local vue = Logic.view(data, function(id: string)
		return world.once(Data.domain, id)
	end)
	vue.records = leaders()
	return { ok = true, vue = vue }
end

-- `deps` (essais) : `world`, `filter(text, userId)`, `store` (get, update), `now()`, `guild(userId)`.
function ChroniquesService.start(deps: {
	world: any?,
	filter: ((string, number) -> string?)?,
	store: any?,
	now: (() -> number)?,
	guild: ((number) -> any)?,
}?)
	if started or (ServerConfig.features :: any).chroniques ~= true then
		return
	end
	started = true
	filter = (deps and deps.filter) or robloxFilter
	store = (deps and deps.store) or dataStore()
	clock = (deps and deps.now) or os.time
	if deps and deps.guild then
		guildOf = deps.guild
	elseif (ServerConfig.features :: any).guildeJoueurs == true then
		local Guilds = require(script.Parent.GuildeJoueursService) :: any
		guildOf = Guilds.summaryOf
	end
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
