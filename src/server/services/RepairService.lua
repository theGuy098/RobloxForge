--!strict
-- Atelier côté serveur : réparer, fondre, améliorer et nommer un objet, près d'une forge. Les règles sont
-- dans logic/Repair, Melt, Upgrade et ItemHistory ; ici, seulement les droits, la distance et le filtre.
-- Ne fait rien tant que `start` n'est pas appelé.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArmorData = require(Shared.data.ArmorData)
local ItemHistory = require(Shared.logic.ItemHistory)
local Melt = require(Shared.logic.Melt)
local Repair = require(Shared.logic.Repair)
local Upgrade = require(Shared.logic.Upgrade)
local AuditLog = require(script.Parent.AuditLog)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)
local TradeGel = require(script.Parent.TradeGel)

export type Deps = {
	getData: ((player: Player) -> any)?,
	isNearForge: ((player: Player) -> boolean)?,
	-- Appelé après un changement du profil.
	onChanged: ((player: Player) -> ())?,
}

local RepairService = {}

local ARTISAN_RANGE = 24
local REQUEST_SECONDS = 60

local deps: Deps = {}
local started = false
local random = Random.new()
-- Demandes en attente : artisan -> propriétaire -> { itemId, at }.
local requests: { [number]: { [number]: { itemId: string, price: number, at: number } } } = {}

local function rootOf(player: Player): BasePart?
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function today(): number
	return os.time() // 86400
end

local function kindOf(item: any): string
	local piece = ArmorData.byId[item.defId]
	return if piece then piece.material else "arme"
end

-- Le joueur est l'artisan s'il est assez fort pour l'objet ; sinon c'est le marchand.
local function selfSmith(player: Player, data: any, item: any): Repair.Smith
	if data.forgeLevel >= item.itemLevel then
		return { kind = "artisan", forgeLevel = data.forgeLevel, name = player.DisplayName }
	end
	return { kind = "npc" }
end

local function changed(player: Player)
	if deps.onChanged then
		deps.onChanged(player)
	end
end

local function fail(reason: string?): any
	return { ok = false, reason = reason }
end

local function inTrade(player: Player, itemId: string): boolean
	return TradeGel.frozenQuantity(player, "item:" .. itemId) > 0
end

-- Vrai si payer `price` entamerait les écus proposés (un manque d'écus ordinaire garde son motif).
local function spendsFrozen(player: Player, data: any, price: number): boolean
	return data.ecus >= price and data.ecus - TradeGel.frozenEcus(player) < price
end

-- Profil et objet du joueur près d'une forge, ou nil et la raison.
local function open(player: Player, itemId: string): (any, any, string?)
	local getData = deps.getData
	local data = getData and getData(player)
	if data == nil then
		return nil, nil, "no_profile"
	end
	local near = deps.isNearForge
	if near == nil or not near(player) then
		return nil, nil, "too_far"
	end
	local item = data.items[itemId]
	if item == nil then
		return nil, nil, "unknown_item"
	end
	return data, item, nil
end

local function quote(player: Player, itemId: string): any
	local data, item, reason = open(player, itemId)
	if data == nil then
		return fail(reason)
	end
	local smith = selfSmith(player, data, item)
	local npc = Repair.quote(item, { kind = "npc" })
	local artisan = if smith.kind == "artisan" then Repair.quote(item, smith) else nil
	local upgrade, upgradeReason = Upgrade.quote(item, kindOf(item), smith)
	local meltReason = if item.storyItem
		then "story_item"
		elseif Melt.isEquipped(data, itemId) then "equipped"
		else nil
	return {
		ok = true,
		repairNpc = npc,
		repairSelf = artisan,
		-- Prix chez un autre joueur assez fort : connu avant de demander.
		repairArtisan = Repair.quote(item, { kind = "artisan", forgeLevel = item.itemLevel }),
		melt = if meltReason then nil else Melt.quote(item, kindOf(item), data.forgeLevel),
		meltReason = meltReason,
		upgrade = upgrade,
		upgradeReason = upgradeReason,
	}
end

local function repair(player: Player, itemId: string, kind: string): any
	local data, item, reason = open(player, itemId)
	if data == nil then
		return fail(reason)
	end
	local smith: Repair.Smith = if kind == "npc"
		then { kind = "npc" }
		else selfSmith(player, data, item)
	if smith.kind ~= kind then
		return fail("forge_too_low")
	end
	local price = Repair.quote(item, smith)
	if inTrade(player, itemId) or (price ~= nil and spendsFrozen(player, data, price.price)) then
		return fail("in_trade")
	end
	local result, why = Repair.apply(data, itemId, smith, today())
	if result == nil then
		return fail(why)
	end
	AuditLog.record("repair", { userId = player.UserId, price = result.price, smith = kind })
	changed(player)
	return { ok = true, durability = result.to, price = result.price }
end

local function melt(player: Player, itemId: string): any
	local data, item, reason = open(player, itemId)
	if data == nil then
		return fail(reason)
	end
	if inTrade(player, itemId) then
		return fail("in_trade")
	end
	local gained, why = Melt.apply(data, itemId, kindOf(item), function()
		return random:NextNumber()
	end)
	if gained == nil then
		return fail(why)
	end
	AuditLog.record("melt", { userId = player.UserId, defId = item.defId, rarity = item.rarity })
	changed(player)
	return { ok = true, materials = gained }
end

-- `target` : le niveau que le joueur a vu et confirmé. Un envoi répété ne lance pas le niveau suivant.
local function upgrade(player: Player, itemId: string, target: number): any
	local data, item, reason = open(player, itemId)
	if data == nil then
		return fail(reason)
	end
	if target ~= (item.upgrade or 0) + 1 then
		return fail("changed")
	end
	if inTrade(player, itemId) then
		return fail("in_trade")
	end
	local cost = Upgrade.quote(item, kindOf(item), selfSmith(player, data, item))
	if cost ~= nil then
		if spendsFrozen(player, data, cost.price) then
			return fail("in_trade")
		end
		for material, count in cost.materials do
			local frozen = TradeGel.frozenQuantity(player, "material:" .. material)
			if frozen > 0 and (data.materials[material] or 0) - frozen < count then
				return fail("in_trade")
			end
		end
	end
	local success, result = Upgrade.apply(
		data,
		itemId,
		kindOf(item),
		selfSmith(player, data, item),
		function()
			return random:NextNumber()
		end,
		today()
	)
	if success == nil then
		return fail(result)
	end
	AuditLog.record(
		"upgrade",
		{ userId = player.UserId, target = result.target, success = success }
	)
	changed(player)
	return { ok = true, success = success, upgrade = item.upgrade or 0, cracked = item.damaged }
end

local function rename(player: Player, itemId: string, text: string): any
	local data, _, reason = open(player, itemId)
	if data == nil then
		return fail(reason)
	end
	local ok, filtered = (pcall :: any)(function()
		return TextService:FilterStringAsync(text, player.UserId)
			:GetNonChatStringForBroadcastAsync()
	end)
	if not ok then
		return fail("filter_unavailable")
	end
	-- Le filtre a suspendu le fil : le profil et l'objet sont relus.
	local freshData, item, again = open(player, itemId)
	if freshData == nil then
		return fail(again)
	end
	if inTrade(player, itemId) then
		return fail("in_trade")
	end
	local named, why = ItemHistory.setGivenName(item, filtered, today())
	if not named then
		return fail(why)
	end
	changed(player)
	return { ok = true, name = item.givenName }
end

local function together(a: Player, b: Player): boolean
	local first, second = rootOf(a), rootOf(b)
	return first ~= nil
		and second ~= nil
		and (first.Position - second.Position).Magnitude <= ARTISAN_RANGE
end

local function ask(player: Player, artisanId: number, itemId: string): any
	local data, item, reason = open(player, itemId)
	if data == nil then
		return fail(reason)
	end
	if inTrade(player, itemId) then
		return fail("in_trade")
	end
	local artisan = Players:GetPlayerByUserId(artisanId)
	if artisan == nil or artisan == player or not together(player, artisan) then
		return fail("artisan_away")
	end
	local getData = deps.getData
	local smithData = getData and getData(artisan)
	if smithData == nil then
		return fail("no_profile")
	end
	-- Prix annoncé au propriétaire avant tout accord de l'artisan.
	local price, why = Repair.quote(item, { kind = "artisan", forgeLevel = smithData.forgeLevel })
	if price == nil then
		return fail(why)
	elseif data.ecus < price.price then
		return fail("not_enough_ecus")
	end
	local waiting = requests[artisanId] or {}
	requests[artisanId] = waiting
	waiting[player.UserId] = { itemId = itemId, price = price.price, at = os.clock() }
	RemoteService.push(artisan, "AtelierAsked", {
		userId = player.UserId,
		name = player.DisplayName,
		defId = item.defId,
		itemLevel = item.itemLevel,
		rarity = item.rarity,
		price = price.price,
	})
	return { ok = true, price = price.price }
end

local function accept(artisan: Player, ownerId: number): any
	local waiting = requests[artisan.UserId]
	local request = waiting and waiting[ownerId]
	if waiting == nil or request == nil or os.clock() - request.at > REQUEST_SECONDS then
		return fail("no_request")
	end
	waiting[ownerId] = nil
	local owner = Players:GetPlayerByUserId(ownerId)
	if owner == nil or not together(owner, artisan) then
		return fail("artisan_away")
	end
	local getData = deps.getData
	local smithData = getData and getData(artisan)
	local data, item, reason = open(owner, request.itemId)
	if smithData == nil or data == nil then
		return fail(reason or "no_profile")
	end
	-- L'objet s'est abîmé depuis la demande : le propriétaire n'a pas accepté ce nouveau prix.
	local price = Repair.quote(item, { kind = "artisan", forgeLevel = smithData.forgeLevel })
	if price ~= nil and price.price > request.price then
		return fail("price_changed")
	end
	if
		inTrade(owner, request.itemId)
		or (price ~= nil and spendsFrozen(owner, data, price.price))
	then
		return fail("in_trade")
	end
	local result, share =
		Repair.applyFor(data, smithData, request.itemId, artisan.DisplayName, today())
	if result == nil then
		return fail(share)
	end
	AuditLog.record(
		"repair",
		{ userId = ownerId, price = result.price, smith = artisan.UserId, share = share }
	)
	changed(owner)
	changed(artisan)
	return { ok = true, earned = share }
end

function RepairService.start(injected: Deps?)
	if started then
		return
	end
	started = true
	deps = if injected then table.clone(injected) else {}
	-- Mêmes enclumes que la forge (pièces « Forge » et points de la carte).
	if deps.isNearForge == nil then
		local ForgeService = require(script.Parent.ForgeService)
		deps.isNearForge = function(player: Player): boolean
			return ForgeService.nearestForge(player) ~= nil
		end
	end
	if deps.getData == nil then
		local DataService = require(script.Parent.Parent.persistence.DataService)
		deps.getData = DataService.get
		if deps.onChanged == nil then
			-- La fiche (écus), le sac et les matières de l'établi changent tous les trois.
			local CraftingService = require(script.Parent.CraftingService)
			local ForgeService = require(script.Parent.ForgeService)
			local ProgressionService = require(script.Parent.ProgressionService)
			deps.onChanged = function(player: Player)
				ProgressionService.pushInitial(player)
				ForgeService.pushInitial(player)
				CraftingService.pushInitial(player)
			end
		end
	end
	RemoteService.on("AtelierQuote", quote)
	RemoteService.on("AtelierRepair", repair)
	RemoteService.on("AtelierMelt", melt)
	RemoteService.on("AtelierUpgrade", upgrade)
	RemoteService.on("AtelierName", rename)
	RemoteService.on("AtelierAsk", ask)
	RemoteService.on("AtelierAccept", accept)
	Players.PlayerRemoving:Connect(function(player: Player)
		requests[player.UserId] = nil
		for _, waiting in requests do
			waiting[player.UserId] = nil
		end
	end)
end

return RepairService
