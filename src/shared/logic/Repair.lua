--!strict
-- Réparation d'un objet (logique pure, PD §15.6). `quote` annonce le prix et le résultat, `apply` vérifie
-- tout avant d'écrire. Un objet à 0 est brisé, jamais détruit : il se répare toujours.

local AtelierData = require("../data/AtelierData")
local DataSchema = require("./DataSchema")
local Durability = require("./Durability")
local ItemHistory = require("./ItemHistory")

local Repair = {}

-- Qui répare : un marchand, ou un artisan joueur (soi-même compris) assez fort pour cet objet.
export type Smith = { kind: string, forgeLevel: number?, name: string? }

export type Quote = { from: number, to: number, price: number, clearsCrack: boolean }

-- Écus gagnés en une heure au niveau donné (interpolation entre les colonnes du PD §16.2).
function Repair.hourlyIncome(level: number): number
	local rows = AtelierData.hourlyIncome
	if not (level > rows[1].level) then
		return rows[1].ecus
	end
	for i = 2, #rows do
		local low, high = rows[i - 1], rows[i]
		if level <= high.level then
			return low.ecus
				+ (high.ecus - low.ecus) * (level - low.level) / (high.level - low.level)
		end
	end
	return rows[#rows].ecus
end

function Repair.quote(item: any, smith: Smith): (Quote?, string?)
	if type(item) ~= "table" or type(smith) ~= "table" then
		return nil, "unknown_item"
	end
	local cfg = AtelierData.repair
	local from = Durability.itemPct(item)
	local to, ratio, clearsCrack
	if smith.kind == "npc" then
		to = cfg.npcCap[item.rarity] or cfg.npcCap.legendaire
		ratio = 1
		clearsCrack = false
	elseif smith.kind == "artisan" then
		if (smith.forgeLevel or 0) < item.itemLevel then
			return nil, "forge_too_low"
		end
		to = Durability.ITEM_MAX
		ratio = cfg.artisanPriceRatio
		clearsCrack = item.damaged == true
	else
		return nil, "unknown_smith"
	end
	if from >= to and not clearsCrack then
		return nil, "nothing_to_repair"
	end
	to = math.max(from, to)
	-- Une fêlure seule coûte autant que dix points d'usure.
	local points = math.max(to - from, if clearsCrack then 10 else 0)
	local income = Repair.hourlyIncome(item.itemLevel)
	local full = points
		* income
		/ cfg.pointsPerHour
		* (cfg.rarity[item.rarity] or cfg.rarity.legendaire)
	local price = math.min(full, income * cfg.maxHours) * ratio
	return { from = from, to = to, price = math.max(1, math.ceil(price)), clearsCrack = clearsCrack },
		nil
end

-- Répare l'objet `itemId` du profil `data`, payé par ce même profil. Renvoie (devis, nil) ou (nil, raison).
function Repair.apply(data: any, itemId: string, smith: Smith, day: number): (Quote?, string?)
	local item = data.items[itemId]
	if item == nil then
		return nil, "unknown_item"
	end
	local quote, reason = Repair.quote(item, smith)
	if quote == nil then
		return nil, reason
	end
	if data.ecus < quote.price then
		return nil, "not_enough_ecus"
	end
	data.ecus -= quote.price
	item.durability = quote.to
	if quote.clearsCrack then
		item.damaged = false
	end
	if smith.kind == "artisan" then
		ItemHistory.add(item, "repare", day, smith.name or "")
	end
	return quote, nil
end

-- Réparation par un autre joueur : le propriétaire paie, l'artisan reçoit sa part. Renvoie (devis, part) ou
-- (nil, raison) sans rien changer.
function Repair.applyFor(
	owner: any,
	artisan: any,
	itemId: string,
	artisanName: string,
	day: number
): (Quote?, any)
	if owner == artisan then
		return nil, "unknown_smith"
	end
	-- La part de l'artisan doit tenir dans sa bourse : sinon on refuse avant de faire payer.
	local item = owner.items[itemId]
	if item ~= nil then
		local price = Repair.quote(item, { kind = "artisan", forgeLevel = artisan.forgeLevel })
		if price ~= nil then
			local due = math.floor(price.price * AtelierData.repair.artisanShare)
			if due > 0 and artisan.ecus + due > DataSchema.LIMITS.counter then
				return nil, "smith_wallet_full"
			end
		end
	end
	local quote, reason = Repair.apply(
		owner,
		itemId,
		{ kind = "artisan", forgeLevel = artisan.forgeLevel, name = artisanName },
		day
	)
	if quote == nil then
		return nil, reason
	end
	local share = math.floor(quote.price * AtelierData.repair.artisanShare)
	artisan.ecus += share
	return quote, share
end

return Repair
