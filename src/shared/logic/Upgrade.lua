--!strict
-- Amélioration +1 à +10 (logique pure, PD §15.1 et §15.6). Jusqu'à +5 la réussite est certaine ; au-delà
-- c'est un pari réservé aux objets fabriqués et aux artisans : un échec consomme les matériaux et les écus
-- et fêle l'objet, sans jamais le détruire. La chance est toujours annoncée avant.

local AtelierData = require("../data/AtelierData")
local ItemHistory = require("./ItemHistory")
local Melt = require("./Melt")
local Repair = require("./Repair")

local Upgrade = {}

export type Quote = {
	target: number,
	chance: number,
	price: number,
	materials: { [string]: number },
	gamble: boolean,
}

-- `kind` : matière de l'objet (voir Melt) ; `smith` : { kind = "npc" | "artisan", forgeLevel, name }.
function Upgrade.quote(item: any, kind: string, smith: Repair.Smith): (Quote?, string?)
	local cfg = AtelierData.upgrade
	local target = (item.upgrade or 0) + 1
	if target > cfg.max then
		return nil, "max_upgrade"
	end
	if item.damaged then
		return nil, "cracked"
	end
	if item.durability == 0 then
		return nil, "broken"
	end
	local gamble = target > cfg.safeMax
	if smith.kind == "artisan" then
		if (smith.forgeLevel or 0) < item.itemLevel then
			return nil, "forge_too_low"
		end
	elseif smith.kind ~= "npc" then
		return nil, "unknown_smith"
	end
	if gamble then
		if item.smithName == nil then
			return nil, "not_crafted"
		end
		if smith.kind ~= "artisan" then
			return nil, "artisan_only"
		end
	end
	local chance = cfg.chance[target]
	if gamble then
		local over = math.max(0, (smith.forgeLevel or 0) - item.itemLevel)
		chance += math.min(cfg.chanceBonusMax, over * cfg.chancePerForgeLevel)
	end
	local materials: { [string]: number } = {}
	for _, material in Melt.materialsFor(kind) do
		materials[material] = cfg.unitsPerStep * target
	end
	return {
		target = target,
		chance = math.min(1, chance),
		price = math.ceil(Repair.hourlyIncome(item.itemLevel) * cfg.hours[target]),
		materials = materials,
		gamble = gamble,
	},
		nil
end

-- Renvoie (réussi, devis) ou (nil, raison) sans rien changer.
function Upgrade.apply(
	data: any,
	itemId: string,
	kind: string,
	smith: Repair.Smith,
	rng: () -> number,
	day: number
): (boolean?, any)
	local item = data.items[itemId]
	if item == nil then
		return nil, "unknown_item"
	end
	local quote, reason = Upgrade.quote(item, kind, smith)
	if quote == nil then
		return nil, reason
	end
	if data.ecus < quote.price then
		return nil, "not_enough_ecus"
	end
	for material, count in quote.materials do
		if (data.materials[material] or 0) < count then
			return nil, "not_enough_materials"
		end
	end
	data.ecus -= quote.price
	for material, count in quote.materials do
		data.materials[material] -= count
	end
	local success = rng() < quote.chance
	if success then
		item.upgrade = quote.target
		-- Seuls les paliers marquants entrent dans l'histoire.
		if quote.target >= AtelierData.upgrade.safeMax then
			ItemHistory.add(item, "ameliore", day, quote.target, smith.name or "")
		end
	else
		item.damaged = true
		ItemHistory.add(item, "fele", day, smith.name or "")
	end
	return success, quote
end

return Upgrade
