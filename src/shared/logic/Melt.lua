--!strict
-- Fonte d'un objet (logique pure, PD §15.6) : il disparaît et rend 30 à 50 % de ses matériaux. Les
-- fourchettes sont annoncées avant. Ni un objet porté ni un objet d'histoire ne se fondent.

local DataSchema = require("./DataSchema")
local AtelierData = require("../data/AtelierData")
local ForgeGestesData = require("../data/ForgeGestesData")
local ItemHistory = require("./ItemHistory")

local Melt = {}

export type Yield = { material: string, min: number, max: number }

-- Une arme des cinq gestes (sa ligne de forge porte une signature) n'a coûté qu'un nombre fixe de matières,
-- quel que soit son niveau : la compter d'après le niveau permettrait de forger puis fondre sans fin.
local function spentOnGestures(item: any): number?
	for _, raw in item.history or {} do
		local line = ItemHistory.decode(raw)
		if line and line.code == "forge" and line.args[3] ~= nil then
			local total = 0
			for _, place in ForgeGestesData.matieres do
				total += place.quantite
			end
			return total
		end
	end
	return nil
end

-- `kind` : matière de l'objet (« arme », « plaque », « cuir », « tissu »).
function Melt.units(item: any): number
	local spent = spentOnGestures(item)
	if spent ~= nil then
		return spent
	end
	local cfg = AtelierData.melt
	local base = cfg.baseUnits + math.floor(math.max(0, item.itemLevel) / cfg.levelsPerUnit)
	return math.floor(base * (cfg.rarity[item.rarity] or 1))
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
	local quote = Melt.quote(item, kind, data.forgeLevel)
	-- Refus avant de détruire l'objet si le meilleur tirage dépassait le plafond d'une pile.
	for _, entry in quote do
		if (data.materials[entry.material] or 0) + entry.max > DataSchema.LIMITS.counter then
			return nil, "stack_full"
		end
	end
	local gained: { [string]: number } = {}
	for _, entry in quote do
		local count = entry.min + math.floor(rng() * (entry.max - entry.min + 1))
		gained[entry.material] = math.min(count, entry.max)
	end
	data.items[itemId] = nil
	for material, count in gained do
		data.materials[material] = (data.materials[material] or 0) + count
	end
	return gained, nil, item
end

return Melt
