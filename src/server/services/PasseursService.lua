--!strict
-- Passeurs côté serveur : villes visitées, départ, attente, arrivée. Les règles viennent de logic/Passeurs ; le
-- déplacement passe par SafeTeleport (sol vérifié). On paie à l'arrivée : une coupure en route ne coûte rien.
-- Drapeau : « passeurs » (éteint).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CoffresData = require(Shared.data.CoffresData)
local MarketData = require(Shared.data.MarketData)
local PasseursData = require(Shared.data.PasseursData)
local ProgressionData = require(Shared.data.ProgressionData)
local Coffres = require(Shared.logic.Coffres)
local MarketLedger = require(Shared.logic.MarketLedger)
local Passeurs = require(Shared.logic.Passeurs)
local SafeGround = require(Shared.logic.SafeGround)
local Stats = require(Shared.logic.Stats)
local StatsAuto = require(Shared.logic.StatsAuto)
local Transport = require(Shared.logic.Transport)
local AuditLog = require(script.Parent.AuditLog)
local DataService = require(script.Parent.Parent.persistence.DataService)
local ProgressionService = require(script.Parent.ProgressionService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)
local SafeTeleport = require(script.Parent.SafeTeleport)
local TerrainContinent = require(script.Parent.TerrainContinent)

-- Mêmes rayons que le voyage libre : le continent monte à 2 800 studs.
local CAST_TOP = 3200
local CAST_LENGTH = 3600
local STREAM_TIMEOUT = 6

local transport = Transport.new(MarketData)
local stats =
	Stats.new(ProgressionData.stats, ProgressionData.advancements, ProgressionData.economy)
local book = Passeurs.new(PasseursData, CoffresData.towns, transport)

local townById: { [string]: CoffresData.Town } = {}
for _, town in CoffresData.towns do
	townById[town.id] = town
end

local PasseursService = {}

local function now(): number
	return workspace:GetServerTimeNow()
end

local function idOf(player: Player): string
	return tostring(player.UserId)
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid == nil or humanoid.Health <= 0 or root == nil then
		return nil
	end
	return root :: BasePart
end

-- En combat : CombatActionService sort l'arme (attribut « Sheathed » faux) au geste ou au coup reçu, et ne la
-- range qu'après le temps de calme de Balance.sheathe.
local function fighting(player: Player): boolean
	local character = player.Character
	return character ~= nil and character:GetAttribute("Sheathed") == false
end

local function townOf(player: Player): string?
	local root = rootOf(player)
	return if root ~= nil
		then Coffres.townAt(CoffresData.towns, root.Position.X, root.Position.Z)
		else nil
end

local function bonusOf(data: any): number
	return Transport.statBonus(
		StatsAuto.stats(data).Force,
		stats.maxPointsPerStat(data.level),
		MarketData.transport.maxStatBonus
	)
end

local function discover(player: Player, data: any)
	local root = rootOf(player)
	if root == nil then
		return
	end
	for _, id in book.discover(data, root.Position.X, root.Position.Z) do
		AuditLog.record("place_discovered", { userId = player.UserId, place = id })
	end
end

local function snapshot(player: Player, data: any): { [string]: any }
	discover(player, data)
	local here = townOf(player)
	local trip = book.trip(idOf(player))
	local destinations = {}
	local bonus = bonusOf(data)
	local status = transport.status(MarketLedger.goods(data), data.classId, bonus)
	local blocked: string? = nil
	if here ~= nil then
		for _, town in CoffresData.towns do
			local quote, reason = book.quote(data, here, town.id, bonus)
			if quote ~= nil then
				table.insert(destinations, quote)
			elseif reason == "overloaded" then
				blocked = reason
			end
		end
		table.sort(destinations, function(a: any, b: any): boolean
			return a.km < b.km
		end)
	end
	return {
		inTown = here ~= nil,
		town = here,
		ecus = data.ecus,
		load = status.load,
		capacity = status.capacity,
		destinations = destinations,
		blocked = blocked,
		trip = if trip ~= nil
			then { to = trip.to, left = math.max(0, trip.readyAt - now()) }
			else nil,
	}
end

local function arrivalPoint(id: string): (number, number)
	local spot = PasseursData.arrivals[id] or townById[id]
	return spot.x, spot.z
end

local finish: (player: Player, trip: Passeurs.Trip) -> ()

function finish(player: Player, trip: Passeurs.Trip)
	local id = idOf(player)
	if player.Parent ~= Players or book.trip(id) ~= trip then
		return
	end
	-- Tout ce qui attend (décor de l'arrivée) passe AVANT de relire le profil et de débiter.
	local x, z = arrivalPoint(trip.to)
	local called, ready = pcall(TerrainContinent.preparer, player, x, z)
	local feet = if called and ready then SafeTeleport.find(x, z) else nil
	if feet ~= nil then
		pcall(function()
			player:RequestStreamAroundAsync(feet, STREAM_TIMEOUT)
		end)
	end
	local data = DataService.get(player)
	if data == nil or book.trip(id) ~= trip then
		TerrainContinent.annuler(player)
		return
	end
	local ok, reason, price = false, "combat" :: string?, 0
	if fighting(player) then
		book.cancel(id)
	else
		ok, reason, price = book.arrive(id, data, townOf(player), bonusOf(data), now(), function()
			return (SafeTeleport.move(player, x, z))
		end)
	end
	if reason == "too_early" then
		task.delay(1, finish, player, trip)
		return
	end
	if ok then
		ProgressionService.pushInitial(player)
	else
		TerrainContinent.annuler(player)
	end
	AuditLog.record(
		"ferry",
		{ userId = player.UserId, from = trip.from, to = trip.to, cost = price, ok = ok }
	)
	RemoteService.push(
		player,
		"PasseurFin",
		{ ok = ok, reason = reason, to = trip.to, cost = price }
	)
end

local function depart(player: Player, fromId: string, toId: string): any
	local data = DataService.get(player)
	if data == nil then
		return nil
	end
	discover(player, data)
	if fighting(player) then
		return { ok = false, reason = "combat", state = snapshot(player, data) }
	end
	local trip, reason =
		book.depart(idOf(player), data, townOf(player), fromId, toId, bonusOf(data), now())
	if trip ~= nil then
		local reserved = trip :: Passeurs.Trip
		task.delay(math.max(0, reserved.readyAt - now()), finish, player, reserved)
	end
	return { ok = trip ~= nil, reason = reason, state = snapshot(player, data) }
end

function PasseursService.start()
	SafeGround.CONFIG.castTop = CAST_TOP
	SafeGround.CONFIG.castLength = CAST_LENGTH
	RemoteService.on("PasseurEtat", function(player: Player): any
		local data = DataService.get(player)
		return if data ~= nil then snapshot(player, data) else nil
	end)
	RemoteService.on("PasseurPartir", depart)
	RemoteService.on("PasseurAnnuler", function(player: Player): any
		local data = DataService.get(player)
		if data == nil then
			return nil
		end
		local ok = book.cancel(idOf(player))
		return { ok = ok, state = snapshot(player, data) }
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		book.cancel(idOf(player))
	end)
	task.spawn(function()
		while true do
			task.wait(PasseursData.discoverPeriod)
			for _, player in Players:GetPlayers() do
				local data = DataService.get(player)
				if data ~= nil then
					discover(player, data)
				end
			end
		end
	end)
end

return PasseursService
