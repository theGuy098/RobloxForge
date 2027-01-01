--!strict
-- Enchaînement d'une mort sur le profil (logique pure), PD §14.1. `apply` calcule tout avant d'écrire :
-- expérience et niveau (points de statistiques compris), usure, objets tombés si un joueur est l'agresseur.
-- Aucun objet n'est jamais détruit : à 0 de durabilité il est brisé, faible et réparable.
-- Le temps, le hasard, la courbe d'expérience et les réglages de statistiques viennent de l'appelant.

local DeathPenalty = require("./DeathPenalty")
local Progression = require("./Progression")
local ItemStats = require("./ItemStats")
local Durability = require("./Durability")

local DeathFlow = {}

-- Une seule pénalité par 5 s : un double signal de mort ne coûte jamais deux fois.
DeathFlow.COOLDOWN_SECONDS = 5

export type Position = { x: number, y: number, z: number }

export type Rules = {
	xpRequired: (level: number) -> number,
	stats: Progression.StatRules,
	config: DeathPenalty.Config?,
	-- Part de l'usure que cet objet subit (1 : normale). La souplesse d'une lame forgée à la main l'abaisse.
	usure: ((item: any) -> number)?,
}

export type Context = {
	cause: string,
	rng: (() -> number)?,
	killerLevel: number?,
	previousKills: number?,
}

-- Une chose tombée au sol, pour celui qui la ramasse. `item` ou `book` est une copie.
export type Drop = { kind: string, id: string, count: number, item: any?, book: any? }

export type Report = {
	cause: string,
	xpLost: number,
	levelsLost: number,
	durabilityLossPct: number,
	damagedItems: number,
	brokenItems: number,
	dropped: { Drop },
	-- Objets retirés de l'équipement parce que le nouveau niveau ne permet plus de les porter.
	unequipped: number,
	level: number,
	xp: number,
}

local function isFinite(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

local function isValidPosition(position: any): boolean
	return type(position) == "table"
		and isFinite(position.x)
		and isFinite(position.y)
		and isFinite(position.z)
end

-- Anti-boucle : vrai si aucune pénalité n'a été appliquée depuis au moins `cooldownSeconds` (5 s par défaut).
-- Renvoie (false, "cooldown") pendant le délai, ou (false, "invalid_input") si une valeur est aberrante
-- ou si l'horloge a reculé depuis la dernière pénalité.
function DeathFlow.canPenalize(
	lastPenaltyAt: number?,
	now: number,
	cooldownSeconds: number?
): (boolean, string?)
	if not isFinite(now) then
		return false, "invalid_input"
	end
	if lastPenaltyAt == nil then
		return true, nil
	end
	local last = lastPenaltyAt :: number
	if not isFinite(last) or now < last then
		return false, "invalid_input"
	end
	local cooldown = DeathFlow.COOLDOWN_SECONDS
	if isFinite(cooldownSeconds) and (cooldownSeconds :: number) >= 0 then
		cooldown = cooldownSeconds :: number
	end
	if now - last < cooldown then
		return false, "cooldown"
	end
	return true, nil
end

local function equippedSet(data: any): { [string]: boolean }
	local set: { [string]: boolean } = {}
	if type(data.equippedWeaponId) == "string" then
		set[data.equippedWeaponId] = true
	end
	for _, uid in data.equipment or {} do
		set[uid] = true
	end
	return set
end

local function sortedKeys(map: any): { string }
	local keys: { string } = {}
	for key in map or {} do
		table.insert(keys, key)
	end
	table.sort(keys)
	return keys
end

-- Tout ce que le joueur a sur lui, dans un ordre stable. Les coffres et le marché n'en font pas partie.
function DeathFlow.carried(data: any): { DeathPenalty.Carried }
	local list: { DeathPenalty.Carried } = {}
	local equipped = equippedSet(data)
	for _, uid in sortedKeys(data.items) do
		local item = data.items[uid]
		table.insert(list, {
			kind = "item",
			id = uid,
			count = 1,
			equipped = equipped[uid] == true,
			storyItem = item.storyItem == true,
			paid = item.paid == true,
		})
	end
	for _, kind in { "material", "consumable" } do
		local stacks = if kind == "material" then data.materials else data.consumables
		for _, id in sortedKeys(stacks) do
			if stacks[id] > 0 then
				table.insert(list, { kind = kind, id = id, count = stacks[id] })
			end
		end
	end
	for _, id in sortedKeys(data.books) do
		local book = data.books[id]
		table.insert(list, {
			kind = "book",
			id = id,
			count = 1,
			activeBook = book.state == "equipped",
		})
	end
	return list
end

local function removeFromEquipment(data: any, uid: string): boolean
	local removed = false
	if data.equippedWeaponId == uid then
		data.equippedWeaponId = nil
		removed = true
	end
	for slot, equippedUid in data.equipment or {} do
		if equippedUid == uid then
			data.equipment[slot] = nil
			removed = true
		end
	end
	return removed
end

-- Applique une mort au profil. Renvoie (compte rendu, nil), ou (nil, raison) sans rien avoir écrit.
function DeathFlow.apply(data: any, context: Context, rules: Rules): (Report?, string?)
	if
		type(data) ~= "table"
		or type(data.items) ~= "table"
		or type(data.stats) ~= "table"
		or not isFinite(data.level)
		or not isFinite(data.xp)
		or data.xp < 0
		or not isFinite(data.unspentPoints)
	then
		return nil, "invalid_input"
	end
	local penalty, reason = DeathPenalty.compute(data.level, context, rules.config)
	if penalty == nil then
		return nil, reason
	end
	if penalty.dropChance > 0 and context.rng == nil then
		return nil, "invalid_input"
	end

	-- 1. Tout calculer.
	local level, xp, xpLost, levelsLost = data.level, data.xp, 0, 0
	local unspent, stats = data.unspentPoints, data.stats
	if penalty.xpFraction > 0 then
		local amount = math.floor(rules.xpRequired(level) * penalty.xpFraction + 0.5)
		local result =
			Progression.removeXp(level, xp, amount, penalty.canLoseLevel, rules.xpRequired)
		level, xp, xpLost, levelsLost = result.level, result.xp, result.xpLost, result.levelsLost
		if levelsLost > 0 then
			unspent, stats = Progression.fitStatPoints(unspent, stats, level, rules.stats)
		end
	end
	local dropped: { DeathPenalty.Carried } = {}
	if penalty.dropChance > 0 then
		dropped = DeathPenalty.rollDrops(
			DeathFlow.carried(data),
			penalty.dropChance,
			context.rng :: () -> number
		)
	end

	-- 2. Tout écrire : plus rien ne peut échouer.
	data.level, data.xp, data.unspentPoints, data.stats = level, xp, unspent, stats
	local report: Report = {
		cause = context.cause,
		xpLost = xpLost,
		levelsLost = levelsLost,
		durabilityLossPct = penalty.durabilityLoss,
		damagedItems = 0,
		brokenItems = 0,
		dropped = {},
		unequipped = 0,
		level = level,
		xp = xp,
	}
	for _, entry in dropped do
		local drop: Drop = { kind = entry.kind, id = entry.id, count = entry.count }
		if entry.kind == "item" then
			drop.item = data.items[entry.id]
			removeFromEquipment(data, entry.id)
			data.items[entry.id] = nil
		elseif entry.kind == "book" then
			drop.book = data.books[entry.id]
			data.books[entry.id] = nil
		elseif entry.kind == "material" then
			data.materials[entry.id] = nil
		else
			data.consumables[entry.id] = nil
		end
		table.insert(report.dropped, drop)
	end
	if penalty.durabilityLoss > 0 then
		for _, item in data.items do
			local part = if rules.usure then rules.usure(item) else 1
			local lost = Durability.wearItem(item, math.floor(penalty.durabilityLoss * part + 0.5))
			if lost > 0 then
				report.damagedItems += 1
				if item.durability == 0 then
					report.brokenItems += 1
				end
			end
		end
	end
	if levelsLost > 0 then
		for _, uid in sortedKeys(equippedSet(data)) do
			local item = data.items[uid]
			if item ~= nil and not ItemStats.canEquip(level, item.itemLevel) then
				removeFromEquipment(data, uid)
				report.unequipped += 1
			end
		end
	end
	return report, nil
end

-- Retient le dernier endroit sûr (auberge, camp, village). Renvoie false si la position est invalide.
function DeathFlow.setLastSafe(data: any, position: Position, place: string?): boolean
	if
		type(data) ~= "table"
		or not isValidPosition(position)
		or math.abs(position.x) > 1e7
		or math.abs(position.y) > 1e7
		or math.abs(position.z) > 1e7
		or (place ~= nil and (type(place) ~= "string" or #place == 0 or #place > 64))
	then
		return false
	end
	data.lastSafe = { x = position.x, y = position.y, z = position.z, place = place }
	return true
end

-- Point de réapparition : le dernier point sûr s'il est valide, sinon le point de repli. Renvoie nil si
-- aucun des deux n'est utilisable. La table renvoyée est une copie.
function DeathFlow.respawnPoint(lastSafe: Position?, fallback: Position): Position?
	local source: Position? = nil
	if isValidPosition(lastSafe) then
		source = lastSafe
	elseif isValidPosition(fallback) then
		source = fallback
	end
	if source == nil then
		return nil
	end
	local point = source :: Position
	return { x = point.x, y = point.y, z = point.z }
end

return DeathFlow
