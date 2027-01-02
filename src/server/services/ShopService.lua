--!strict
-- Boutiques des PNJ marchands : stock propre à chaque marchand (offres fixes + offres tournantes du jour),
-- limites d'achat PERSONNELLES par offre, renouvelées chaque jour. Le serveur décide de tout : proximité du
-- marchand, prix, limite, place dans le sac. La composition du stock vient de shared/logic/Shop.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArmorData = require(Shared.data.ArmorData)
local Bestiary = require(Shared.data.Bestiary)
local ConsumableData = require(Shared.data.ConsumableData)
local ContinentData = require(Shared.data.ContinentData)
local CraftingData = require(Shared.data.CraftingData)
local DataSchema = require(Shared.logic.DataSchema)
local EquipmentData = require(Shared.data.EquipmentData)
local MaterialData = require(Shared.data.MaterialData)
local NpcData = require(Shared.data.NpcData)
local Shop = require(Shared.logic.Shop)
local ServerConfig = require(Shared.data.ServerConfig)
local ShopData = require(Shared.data.ShopData)
local Spawning = require(Shared.logic.Spawning)
local WeaponCatalog = require(Shared.data.WeaponCatalog)
local AuditLog = require(script.Parent.AuditLog)
local CraftingService = require(script.Parent.CraftingService)
local DataService = require(script.Parent.Parent.persistence.DataService)
local ForgeService = require(script.Parent.ForgeService)
local GameEvents = require(script.Parent.GameEvents)
local NpcService = require(script.Parent.NpcService)
local ProgressionService = require(script.Parent.ProgressionService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)
local TradeGel = require(script.Parent.TradeGel)

local ShopService = {}

local spawning = Spawning.new(Bestiary :: any, ContinentData :: any)

-- Les marchands ne vendent pas les drops des créatures : ils se gagnent sur elles.
local materials: { { id: string, level: number, family: string, comptoir: boolean? } } = {}
for _, material in MaterialData.materials do
	if material.source ~= "creature" then
		table.insert(materials, {
			id = material.id,
			level = material.level,
			family = material.family,
			comptoir = table.find(material.provenance or {}, "boutique") ~= nil,
		})
	end
end

local context: Shop.Context = {
	data = ShopData,
	consumables = ConsumableData.consumables,
	materials = materials,
	weapons = WeaponCatalog.weapons,
	categories = WeaponCatalog.categories,
	armor = ArmorData.pieces,
	priceMultiplier = EquipmentData.priceMultiplier,
	materialValue = function(id: string): number
		local material = MaterialData.byId[id]
		return if material
			then material.value or CraftingData.materialBaseValue * material.level
			else 0
	end,
}

-- Niveau de la région du marchand (monstres autour de sa ville).
local function levelOf(npc: any): number
	local place = NpcData.places[npc.place]
	local zone = if place then spawning.zoneAt(place.x, place.z) else nil
	return if zone then math.floor((zone.minLevel + zone.maxLevel) / 2) else 1
end

local function merchant(npcId: string): any?
	local npc = NpcData.byId[npcId]
	return if npc and npc.role == "marchand" then npc else nil
end

local function offersOf(npc: any, day: number, playerLevel: number?): { Shop.Offer }
	local offers = Shop.offers(context, npc.id, npc.name, levelOf(npc), day, playerLevel)
	-- Fêtes de saison : remise des marchands (bonus « price » de SeasonEventData). La boutique ne rachète rien.
	if (ServerConfig.features :: any).fetesSaison == true then
		local FetesVie = (require :: any)(Shared.logic.FetesVie)
		for _, offer in offers do
			offer.price = FetesVie.prix(offer.price, os.time())
		end
	end
	return offers
end

local function view(player: Player, npc: any, now: number): { [string]: any }?
	local data = DataService.get(player)
	if data == nil then
		return nil
	end
	local day = Shop.dayNumber(now)
	local list = {}
	for _, offer in offersOf(npc, day, data.level) do
		local bought = Shop.bought(data.shopBuys, Shop.key(npc.id, offer.id), day)
		table.insert(list, {
			id = offer.id,
			kind = offer.kind,
			ref = offer.ref,
			price = offer.price,
			limit = offer.limit,
			bought = bought,
			rarity = offer.rarity,
			itemLevel = offer.itemLevel,
			variant = offer.variant,
			rotating = offer.rotating,
		})
	end
	return {
		npcId = npc.id,
		name = npc.name,
		profile = ShopData.profiles[Shop.profile(ShopData, npc.id, npc.name)].label,
		offers = list,
		restockSeconds = Shop.secondsToRestock(now),
		ecus = data.ecus,
	}
end

local function reply(player: Player, npc: any, ok: boolean, reason: string?): any
	return { ok = ok, reason = reason, shop = view(player, npc, os.time()) }
end

local function buy(player: Player, npcId: string, offerId: string, count: number): any
	local data = DataService.get(player)
	local npc = merchant(npcId)
	if data == nil or npc == nil then
		return { ok = false, reason = "unknown_shop" }
	end
	if not NpcService.isNearNpc(player, npcId) then
		return reply(player, npc, false, "too_far")
	end
	local now = os.time()
	local day = Shop.dayNumber(now)
	local offer: Shop.Offer? = nil
	for _, candidate in offersOf(npc, day, data.level) do
		if candidate.id == offerId then
			offer = candidate
		end
	end
	if offer == nil then
		return reply(player, npc, false, "not_for_sale")
	end
	local key = Shop.key(npcId, offer.id)
	local buys = data.shopBuys or {}
	local left = offer.limit - Shop.bought(buys, key, day)
	if left < 1 then
		return reply(player, npc, false, "limit_reached")
	end
	count = math.min(count, left)
	if offer.kind == "armor" or offer.kind == "weapon" then
		count = 1 -- un équipement à la fois : chaque exemplaire est un objet à part
	end
	local total = offer.price * count
	if data.ecus < total then
		return reply(player, npc, false, "not_enough_ecus")
	end
	if data.ecus - TradeGel.frozenEcus(player) < total then
		return reply(player, npc, false, "in_trade")
	end
	-- Un achat payé ne doit jamais être rogné par le plafond d'une pile.
	local stack = if offer.kind == "consumable"
		then data.consumables
		elseif offer.kind == "material" then data.materials
		else nil
	if stack and (stack[offer.ref] or 0) + count > DataSchema.LIMITS.counter then
		return reply(player, npc, false, "inventory_full")
	end
	-- Livraison d'abord (le sac peut être plein), paiement ensuite.
	if offer.kind == "consumable" then
		data.consumables[offer.ref] =
			math.min(DataSchema.LIMITS.counter, (data.consumables[offer.ref] or 0) + count)
	elseif offer.kind == "material" then
		if not ForgeService.addMaterial(player, offer.ref, count) then
			return reply(player, npc, false, "unknown_item")
		end
	else
		local given = ForgeService.grantDrop(player, {
			defId = offer.ref,
			itemLevel = offer.itemLevel or 10,
			rarity = offer.rarity or "commun",
			variant = offer.variant or 1,
		})
		if not given then
			return reply(player, npc, false, "inventory_full")
		end
	end
	data.ecus -= total
	data.shopBuys = buys
	Shop.record(buys, key, day, count)
	AuditLog.record("shop_buy", {
		userId = player.UserId,
		npc = npcId,
		offer = offer.id,
		count = count,
		price = total,
	})
	CraftingService.pushInitial(player)
	ProgressionService.pushInitial(player)
	ForgeService.pushInitial(player)
	-- Succès « Client fidèle » : un achat réussi, une fois la livraison et le paiement faits.
	pcall(GameEvents.emit, player, "shopPurchase")
	return reply(player, npc, true, nil)
end

function ShopService.start()
	RemoteService.on("ShopOpen", function(player: Player, npcId: string): any
		local npc = merchant(npcId)
		if npc == nil then
			return { ok = false, reason = "unknown_shop" }
		end
		if not NpcService.isNearNpc(player, npcId) then
			return { ok = false, reason = "too_far" }
		end
		return reply(player, npc, true, nil)
	end)
	RemoteService.on("ShopBuy", buy)
end

return ShopService
