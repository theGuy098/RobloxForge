--!strict
-- Coffres de ville côté serveur : la ville vient de la position du personnage, les règles de logic/Coffres.
-- Aucun gestionnaire ne suspend l'exécution entre la lecture et l'écriture du profil.
-- Drapeau : « coffres » (éteint).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CoffresData = require(Shared.data.CoffresData)
local MarketData = require(Shared.data.MarketData)
local ProgressionData = require(Shared.data.ProgressionData)
local Coffres = require(Shared.logic.Coffres)
local MarketLedger = require(Shared.logic.MarketLedger)
local Stats = require(Shared.logic.Stats)
local StatsAuto = require(Shared.logic.StatsAuto)
local Transport = require(Shared.logic.Transport)
local AuditLog = require(script.Parent.AuditLog)
local ClassService = require(script.Parent.ClassService)
local CraftingService = require(script.Parent.CraftingService)
local DataService = require(script.Parent.Parent.persistence.DataService)
local ForgeService = require(script.Parent.ForgeService)
local ProgressionService = require(script.Parent.ProgressionService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)
local TradeGel = require(script.Parent.TradeGel)

local transport = Transport.new(MarketData)
local stats =
	Stats.new(ProgressionData.stats, ProgressionData.advancements, ProgressionData.economy)

local CoffresService = {}

-- Fourni par la chambre (drapeau `chambre`) : la ville dont le coffre s'ouvre hors d'une ville.
local locator: ((player: Player) -> string?)? = nil

function CoffresService.setLocator(find: (player: Player) -> string?)
	locator = find
end

-- Ville où se tient le personnage vivant, d'après le serveur.
local function townOf(player: Player): string?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid == nil or humanoid.Health <= 0 or root == nil then
		return nil
	end
	local elsewhere = if locator ~= nil then locator(player) else nil
	if elsewhere ~= nil then
		return elsewhere
	end
	local position = (root :: BasePart).Position
	return Coffres.townAt(CoffresData.towns, position.X, position.Z)
end

local function bonusOf(data: any): number
	return Transport.statBonus(
		StatsAuto.stats(data).Force,
		stats.maxPointsPerStat(data.level),
		MarketData.transport.maxStatBonus
	)
end

local function snapshot(player: Player, data: any): { [string]: any }
	local town = townOf(player)
	if town == nil then
		return { inTown = false }
	end
	local bag = {}
	for itemKey, count in MarketLedger.goods(data, true) do
		if string.match(itemKey, "^book:") == nil then
			table.insert(
				bag,
				{ itemKey = itemKey, count = count, detail = MarketLedger.detail(data, itemKey) }
			)
		end
	end
	table.sort(bag, function(a: any, b: any): boolean
		return a.itemKey < b.itemKey
	end)
	return {
		inTown = true,
		town = town,
		used = Coffres.used(data.townStorage[town], CoffresData.stackMax),
		slots = CoffresData.slots,
		bag = bag,
		chest = Coffres.lines(data, town),
	}
end

local function refreshPages(player: Player)
	ProgressionService.pushInitial(player)
	ForgeService.pushInitial(player)
	CraftingService.pushInitial(player)
	ClassService.pushInitial(player)
end

-- Vrai si le dépôt prendrait dans ce que le joueur propose à un échange.
local function frozenForTrade(player: Player, data: any, itemKey: string, quantity: number): boolean
	local frozen = TradeGel.frozenQuantity(player, itemKey)
	return frozen > 0 and MarketLedger.count(data, itemKey) - frozen < quantity
end

local function move(
	player: Player,
	action: string,
	town: string,
	itemKey: string,
	quantity: number
): any
	local data = DataService.get(player)
	if data == nil then
		return nil
	end
	local here = townOf(player)
	local ok: boolean, reason: string?
	if action == "deposit" and frozenForTrade(player, data, itemKey, quantity) then
		ok, reason = false, "in_trade"
	elseif action == "deposit" then
		ok, reason = Coffres.deposit(data, town, here, itemKey, quantity, CoffresData)
	else
		local bonus = bonusOf(data)
		ok, reason = Coffres.withdraw(data, town, here, itemKey, quantity, function(key: string)
			return transport.acceptable(MarketLedger.goods(data), key, data.classId, bonus)
		end)
	end
	if ok then
		AuditLog.record(
			"chest_" .. action,
			{ userId = player.UserId, town = town, item = itemKey, quantity = quantity }
		)
		refreshPages(player)
	end
	return { ok = ok, reason = reason, state = snapshot(player, data) }
end

function CoffresService.start()
	RemoteService.on("CoffreEtat", function(player: Player): any
		local data = DataService.get(player)
		return if data ~= nil then snapshot(player, data) else nil
	end)
	RemoteService.on(
		"CoffreDeposer",
		function(player: Player, town: string, itemKey: string, quantity: number): any
			return move(player, "deposit", town, itemKey, quantity)
		end
	)
	RemoteService.on(
		"CoffreRetirer",
		function(player: Player, town: string, itemKey: string, quantity: number): any
			return move(player, "withdraw", town, itemKey, quantity)
		end
	)
end

return CoffresService
