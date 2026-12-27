--!strict
-- Ce que l'armure portée retire à chaque coup (PD §13.1 et blocage 10). Logique pure sur le profil : trois pièces,
-- leur matière, leur niveau bridé à celui du porteur, leur rareté, l'artisan et l'usure. Jamais plus de `MAX`.

local ItemStats = require("./ItemStats")
local Durability = require("./Durability")

local ArmorDefense = {}

-- Part des dégâts retirée par une tenue complète commune, neuve, au niveau du porteur.
ArmorDefense.FULL_SET = 0.2
-- Plafond : l'adresse doit rester plus utile que l'armure.
ArmorDefense.MAX = 0.4

local SLOT_WEIGHT: { [string]: number } = { casque = 0.25, plastron = 0.5, bottes = 0.25 }
local MATERIAL_WEIGHT: { [string]: number } = { tissu = 0.75, cuir = 0.9, plaque = 1.1 }

export type Piece = { slot: string, material: string }

local function finite(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

-- `pieceOf` : ArmorData.piece. Un profil absent ou abîmé ne protège pas (0), sans erreur.
function ArmorDefense.reduction(data: any, pieceOf: (id: any) -> Piece?): number
	if
		type(data) ~= "table"
		or type(data.equipment) ~= "table"
		or type(data.items) ~= "table"
		or not finite(data.level)
	then
		return 0
	end
	local level = math.max(1, data.level)
	local total = 0
	for slot, weight in SLOT_WEIGHT do
		local uid = data.equipment[slot]
		local item = if type(uid) == "string" then data.items[uid] else nil
		local piece = if type(item) == "table" then pieceOf(item.defId) else nil
		if piece == nil or piece.slot ~= slot or not finite(item.itemLevel) then
			continue
		end
		total += weight * ArmorDefense.FULL_SET * (MATERIAL_WEIGHT[piece.material] or 1) * ItemStats.effectiveLevel(
			item.itemLevel,
			level
		) / level * (ItemStats.rarityMultiplier[item.rarity] or 1) * ItemStats.itemBonus(item) * Durability.itemEfficiency(
			item
		)
	end
	return math.clamp(total, 0, ArmorDefense.MAX)
end

return ArmorDefense
