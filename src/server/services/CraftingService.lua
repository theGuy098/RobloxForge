--!strict
-- Artisanat hors forge, consommables et boutique PNJ côté serveur. La logique (XP, plafonds,
-- achats) vient de shared/logic/Crafting ; ce service vérifie la proximité, applique l'effet des
-- consommables (soin) avec leur délai de réutilisation, et prévient le client.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ConsumableData = require(Shared.data.ConsumableData)
local CraftRecipeData = require(Shared.data.CraftRecipeData)
local Crafting = require(Shared.logic.Crafting)
local CraftingData = require(Shared.data.CraftingData)
local MaterialData = require(Shared.data.MaterialData)
local AuditLog = require(script.Parent.AuditLog)
local DataService = require(script.Parent.Parent.persistence.DataService)
local DestinyService = require(script.Parent.DestinyService)
local ProgressionService = require(script.Parent.ProgressionService)
local GameEvents = require(script.Parent.GameEvents)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)
local SuccesEnvois = require(script.Parent.SuccesEnvois)

local crafting = Crafting.new(CraftingData, MaterialData, ConsumableData, CraftRecipeData)

local STATION_TAG = "Workstation"
local SHOP_TAG = "PotionShop"
local RANGE = 12
local RANGE_TOLERANCE = 6

local lastUse: { [number]: number } = {}

local CraftingService = {}
CraftingService.stationTag = STATION_TAG
CraftingService.shopTag = SHOP_TAG

local function isNear(player: Player, tag: string): boolean
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root == nil then
		return false
	end
	for _, part in CollectionService:GetTagged(tag) do
		if
			part:IsA("BasePart")
			and ((part :: BasePart).Position - (root :: BasePart).Position).Magnitude
				<= RANGE + RANGE_TOLERANCE
		then
			return true
		end
	end
	return false
end

local function snapshot(data: DataService.PlayerData): { [string]: any }
	local skills = {}
	for _, activity in CraftingData.activities do
		local entry = crafting.skill(data :: any, activity)
		skills[activity] = {
			level = entry.level,
			xp = entry.xp,
			xpToNext = crafting.xpToNext(entry.level),
		}
	end
	local owned = {}
	for id, count in data.consumables do
		if count > 0 then
			table.insert(owned, { id = id, count = count })
		end
	end
	table.sort(owned, function(a, b)
		return a.id < b.id
	end)
	local materials = {}
	for id, count in data.materials do
		if count > 0 then
			table.insert(materials, {
				id = id,
				count = count,
				sellValue = crafting.sellPrice(id),
			})
		end
	end
	table.sort(materials, function(a, b)
		return a.id < b.id
	end)
	local recipes = {}
	for _, recipe in CraftRecipeData.recipes do
		if recipe.hidden and not crafting.hasInputs(data :: any, recipe.id) then
			continue
		end
		table.insert(recipes, {
			id = recipe.id,
			station = recipe.station,
			level = recipe.level,
			inputs = recipe.inputs,
			output = recipe.output,
		})
	end
	local shop = {}
	for _, consumable in ConsumableData.consumables do
		table.insert(shop, { id = consumable.id, price = consumable.price })
	end
	return {
		skills = skills,
		consumables = owned,
		materials = materials,
		recipes = recipes,
		shop = shop,
		ecus = data.ecus,
	}
end

local function push(player: Player, data: DataService.PlayerData)
	RemoteService.push(player, "CraftingChanged", snapshot(data))
	ProgressionService.pushInitial(player)
end

local function reply(
	player: Player,
	data: DataService.PlayerData,
	ok: boolean,
	reason: string?,
	extra: any?
): any
	push(player, data)
	return { ok = ok, reason = reason, extra = extra, state = snapshot(data) }
end

-- Sortie d'une recette : les objectifs de quête « fabriquer » visent l'objet produit, pas la recette.
local function outputOf(recipeId: string): any?
	for _, recipe in CraftRecipeData.recipes do
		if recipe.id == recipeId then
			return recipe.output
		end
	end
	return nil
end

function CraftingService.pushInitial(player: Player)
	local data = DataService.get(player)
	if data ~= nil then
		RemoteService.push(player, "CraftingChanged", snapshot(data))
	end
end

function CraftingService.start()
	RemoteService.on("GetCraftingState", function(player: Player): any
		local data = DataService.get(player)
		return if data then snapshot(data) else nil
	end)

	RemoteService.on("CraftRecipe", function(player: Player, recipeId: string): any
		local data = DataService.get(player)
		if data == nil then
			return nil
		end
		if not isNear(player, STATION_TAG) then
			return reply(player, data, false, "too_far")
		end
		local result = crafting.craft(data :: any, recipeId, os.time())
		if result.ok then
			DestinyService.action(player, "craft")
			pcall(SuccesEnvois.metiers, player, data)
			local output = outputOf(recipeId)
			if output ~= nil then
				pcall(
					GameEvents.emit,
					player,
					"itemCrafted",
					{ target = output.id, amount = output.count, kind = output.kind }
				)
			end
		end
		AuditLog.record(
			"craft_recipe",
			{ userId = player.UserId, recipe = recipeId, ok = result.ok, xp = result.xpGained }
		)
		return reply(player, data, result.ok, result.reason, result)
	end)

	RemoteService.on("UseConsumable", function(player: Player, consumableId: string): any
		local data = DataService.get(player)
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if data == nil or humanoid == nil or humanoid.Health <= 0 then
			return nil
		end
		local now = os.clock()
		local def
		for _, consumable in ConsumableData.consumables do
			if consumable.id == consumableId then
				def = consumable
			end
		end
		if def ~= nil and now - (lastUse[player.UserId] or -1e9) < def.cooldown then
			return reply(player, data, false, "cooldown")
		end
		local ok, reason, used = crafting.consume(data :: any, consumableId)
		if ok and used ~= nil then
			lastUse[player.UserId] = now
			humanoid.Health =
				math.min(humanoid.MaxHealth, humanoid.Health + humanoid.MaxHealth * used.amount)
			AuditLog.record("consumable_used", { userId = player.UserId, id = consumableId })
			pcall(GameEvents.quest, player, "potionUsed")
		end
		return reply(player, data, ok, reason)
	end)

	RemoteService.on(
		"SellMaterial",
		function(player: Player, materialId: string, count: number): any
			local data = DataService.get(player)
			if data == nil then
				return nil
			end
			if not isNear(player, SHOP_TAG) then
				return reply(player, data, false, "too_far")
			end
			local ok, reason, gain = crafting.sellMaterial(data :: any, materialId, count)
			AuditLog.record(
				"material_sold",
				{ userId = player.UserId, id = materialId, count = count, gain = gain, ok = ok }
			)
			return reply(player, data, ok, reason)
		end
	)
end

function CraftingService.forget(player: Player)
	lastUse[player.UserId] = nil
end

return CraftingService
