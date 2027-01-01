--!strict
-- Fonte d'un objet (logique pure, PD §15.6) : il disparaît et rend 30 à 50 % de ses matériaux. Les
-- fourchettes sont annoncées avant. Ni un objet porté ni un objet d'histoire ne se fondent.
-- La fonte ne rend jamais plus que ce que l'objet a coûté, compté au prix de vente des matières : une pièce
-- forgée garde ce prix sur sa ligne de forge (« forge|jour|artisan|lieu|signature|coût », aucun champ neuf).

local AtelierData = require("../data/AtelierData")
local ConsumableData = require("../data/ConsumableData")
local CraftRecipeData = require("../data/CraftRecipeData")
local CraftingData = require("../data/CraftingData")
local ForgeGestesData = require("../data/ForgeGestesData")
local MaterialData = require("../data/MaterialData")
local Crafting = require("./Crafting")
local DataSchema = require("./DataSchema")
local ItemHistory = require("./ItemHistory")

local Melt = {}

export type Yield = { material: string, min: number, max: number }

local prices = Crafting.new(CraftingData, MaterialData, ConsumableData, CraftRecipeData)

-- Écus touchés pour un exemplaire de cette matière (clé avec ou sans rareté) à l'étal.
Melt.price = prices.sellPrice

local function forgeLine(item: any): (number?, ItemHistory.Line?)
	for index, raw in item.history or {} do
		local line = ItemHistory.decode(raw)
		if line and line.code == "forge" then
			return index, line
		end
	end
	return nil, nil
end

-- Note sur la ligne de forge ce que les matières consommées valaient. Le nom y est raccourci au besoin : le nom
-- complet reste dans `smithName`.
function Melt.stampCost(item: any, cost: number)
	local index, line = forgeLine(item)
	if index == nil or line == nil then
		return
	end
	local smith, place, signature = line.args[1] or "", line.args[2] or "", line.args[3] or ""
	local head = `forge|{line.day}|`
	local tail = `|{place}|{signature}|{math.floor(cost)}`
	local room = DataSchema.LIMITS.historyLineBytes - #head - #tail
	while #smith > math.max(0, room) do
		smith = string.sub(smith, 1, (utf8.offset(smith, -1) or 1) - 1)
	end
	item.history[index] = head .. smith .. tail
end

-- Une arme des cinq gestes (sa ligne de forge porte une signature) n'a coûté qu'un nombre fixe de matières,
-- quel que soit son niveau : la compter d'après le niveau permettrait de forger puis fondre sans fin.
local function spentOnGestures(item: any): number?
	local _, line = forgeLine(item)
	if line == nil or line.args[3] == nil or line.args[3] == "" then
		return nil
	end
	local total = 0
	for _, place in ForgeGestesData.matieres do
		total += place.quantite
	end
	return total
end

local function unitsFor(itemLevel: number, rarity: string): number
	local cfg = AtelierData.melt
	local base = cfg.baseUnits + math.floor(math.max(0, itemLevel) / cfg.levelsPerUnit)
	return math.floor(base * (cfg.rarity[rarity] or 1))
end

-- Plafond en écus de ce que la fonte rend, ou nil : seules les parts de `quote` comptent. Une pièce forgée sans
-- coût noté (ancienne) ne vaut que la forge la moins chère : ses matières communes à un écu chacune. Un objet
-- trouvé ou acheté reste borné par son niveau et sa rareté (`units`).
local function budget(item: any): number?
	local _, line = forgeLine(item)
	local cost = if line then tonumber(line.args[4]) else nil
	if cost ~= nil then
		return cost
	end
	if item.smithName ~= nil then
		return spentOnGestures(item) or unitsFor(item.itemLevel, "commun")
	end
	return nil
end

-- `kind` : matière de l'objet (« arme », « plaque », « cuir », « tissu »).
function Melt.units(item: any): number
	local spent = spentOnGestures(item)
	if spent ~= nil then
		return spent
	end
	return unitsFor(item.itemLevel, item.rarity)
end

function Melt.materialsFor(kind: string): { string }
	return AtelierData.materials[kind] or AtelierData.materials.arme
end

function Melt.quote(item: any, kind: string, forgeLevel: number): { Yield }
	local cfg = AtelierData.melt
	local list = Melt.materialsFor(kind)
	local each = Melt.units(item) / #list
	local low = if forgeLevel >= item.itemLevel then cfg.artisanMinShare else cfg.minShare
	local result = {}
	for _, material in list do
		table.insert(result, {
			material = material,
			min = math.max(1, math.floor(each * low)),
			max = math.max(1, math.floor(each * cfg.maxShare)),
		})
	end
	local limit: number? = nil
	if limit ~= nil then
		-- On retire une matière à la fois, là où la part vaut le plus, jusqu'à passer sous le plafond.
		while true do
			local total, richest, worth = 0, nil, 0
			for _, entry in result do
				local value = entry.max * Melt.price(entry.material)
				total += value
				if value >= worth and entry.max > 0 then
					richest, worth = entry, value
				end
			end
			if total <= limit or richest == nil then
				break
			end
			richest.max -= 1
			richest.min = math.min(richest.min, richest.max)
		end
	end
	return result
end

local function isEquipped(data: any, itemId: string): boolean
	if data.equippedWeaponId == itemId then
		return true
	end
	for _, uid in data.equipment or {} do
		if uid == itemId then
			return true
		end
	end
	return false
end

Melt.isEquipped = isEquipped

-- Renvoie (matériaux gagnés, nil, objet fondu) ou (nil, raison) sans rien changer.
function Melt.apply(
	data: any,
	itemId: string,
	kind: string,
	rng: () -> number
): ({ [string]: number }?, string?, any)
	local item = data.items[itemId]
	if item == nil then
		return nil, "unknown_item"
	end
	if item.storyItem then
		return nil, "story_item"
	end
	if isEquipped(data, itemId) then
		return nil, "equipped"
	end
	local gained: { [string]: number } = {}
	for _, entry in Melt.quote(item, kind, data.forgeLevel) do
		local count = entry.min + math.floor(rng() * (entry.max - entry.min + 1))
		count = math.min(count, entry.max)
		if count > 0 then
			gained[entry.material] = count
		end
	end
	data.items[itemId] = nil
	for material, count in gained do
		data.materials[material] = (data.materials[material] or 0) + count
	end
	return gained, nil, item
end

return Melt
