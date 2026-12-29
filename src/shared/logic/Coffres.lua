--!strict
-- Coffres de ville : un coffre par ville dans `data.townStorage`. Logique pure.
-- Le sac et le coffre sont dans le même profil et rien ici ne suspend l'exécution : un mouvement est écrit en entier
-- ou pas du tout, sans doublon possible. La place (emplacements) vient de logic/Storage, la sortie du sac de
-- logic/MarketDepot (qui refuse les objets portés ou d'histoire), le poids de logic/Transport.

local DataSchema = require("./DataSchema")
local MarketDepot = require("./MarketDepot")
local MarketLedger = require("./MarketLedger")
local Storage = require("./Storage")

export type Town = { id: string, x: number, z: number, radius: number }
export type Line = { itemKey: string, count: number, detail: any }

local Coffres = {}

local FIELDS: { [string]: string } = { material = "materials", consumable = "consumables" }

-- Ville où se trouve le point (la plus proche si deux territoires se touchent), ou nil.
function Coffres.townAt(towns: { Town }, x: number, z: number): string?
	local found, best = nil, math.huge
	for _, town in towns do
		local distance = (x - town.x) ^ 2 + (z - town.z) ^ 2
		if distance <= town.radius ^ 2 and distance < best then
			found, best = town.id, distance
		end
	end
	return found
end

-- Vue à plat du coffre pour logic/Storage (« genre.identifiant » : Storage réserve les deux-points).
local function ledger(vault: any): { [string]: number }
	local state: { [string]: number } = {}
	for kind, field in FIELDS do
		for id, count in if vault then vault[field] else {} do
			state["coffre:" .. kind .. "." .. id] = count
		end
	end
	return state
end

local function itemsIn(vault: any): number
	local n = 0
	for _ in if vault then vault.items else {} do
		n += 1
	end
	return n
end

local function entries(map: { [any]: any }): number
	local n = 0
	for _ in map do
		n += 1
	end
	return n
end

function Coffres.used(vault: any, stackMax: number): number
	return Storage.slotsUsed(ledger(vault), "coffre", stackMax) + itemsIn(vault)
end

-- Contenu du coffre d'une ville, trié par clé.
function Coffres.lines(data: any, town: string): { Line }
	local lines: { Line } = {}
	local vault = data.townStorage[town]
	if vault == nil then
		return lines
	end
	for kind, field in FIELDS do
		for id, count in vault[field] do
			if count > 0 then
				table.insert(lines, { itemKey = kind .. ":" .. id, count = count })
			end
		end
	end
	for id, item in vault.items do
		table.insert(lines, { itemKey = "item:" .. id, count = 1, detail = item })
	end
	table.sort(lines, function(a: Line, b: Line): boolean
		return a.itemKey < b.itemKey
	end)
	return lines
end

-- Contrôles communs. `here` : ville où le SERVEUR voit le joueur.
local function check(
	town: any,
	here: string?,
	itemKey: any,
	quantity: any
): (string?, string?, string?)
	if here == nil or town ~= here then
		return nil, nil, "not_here"
	end
	if type(itemKey) ~= "string" then
		return nil, nil, "unknown_item"
	end
	local kind, id = MarketLedger.split(itemKey)
	if kind == "book" then
		return nil, nil, "not_storable"
	end
	if FIELDS[kind or ""] == nil and kind ~= "item" then
		return nil, nil, "unknown_item"
	end
	if not MarketDepot.isCount(quantity) or (kind == "item" and quantity ~= 1) then
		return nil, nil, "invalid_quantity"
	end
	return kind, id, nil
end

function Coffres.deposit(
	data: any,
	town: any,
	here: string?,
	itemKey: any,
	quantity: any,
	rules: { slots: number, stackMax: number }
): (boolean, string?)
	local kind, id, refusal = check(town, here, itemKey, quantity)
	if kind == nil or id == nil then
		return false, refusal
	end
	local vault = data.townStorage[town]
	if vault == nil and entries(data.townStorage) >= DataSchema.LIMITS.towns then
		return false, "vault_full"
	end
	local field = FIELDS[kind]
	if MarketLedger.count(data, itemKey) < quantity then
		if kind == "item" and data.items[id] ~= nil then
			return false, if data.items[id].storyItem == true then "story_item" else "equipped"
		end
		return false, "missing_goods"
	end
	if kind == "item" then
		if vault ~= nil and vault.items[id] ~= nil then
			return false, "unknown_item"
		end
		if
			Coffres.used(vault, rules.stackMax) >= rules.slots
			or itemsIn(vault) >= DataSchema.LIMITS.townItems
		then
			return false, "vault_full"
		end
	else
		local key = kind .. "." .. id
		local state = ledger(vault)
		state["sac:" .. key] = quantity
		local after = Storage.deposit(
			state,
			key,
			quantity,
			math.max(0, rules.slots - itemsIn(vault)),
			rules.stackMax
		)
		local held = if vault ~= nil then vault[field][id] or 0 else 0
		if
			after == nil
			or held + quantity > DataSchema.LIMITS.counter
			or (
				held == 0
				and vault ~= nil
				and entries(vault[field]) >= DataSchema.LIMITS.townStacks
			)
		then
			return false, "vault_full"
		end
	end
	local ok, detail = MarketDepot.take(data, itemKey, quantity)
	if not ok then
		return false, detail
	end
	if vault == nil then
		vault = DataSchema.emptyVault()
		data.townStorage[town] = vault
	end
	if kind == "item" then
		vault.items[id] = detail
	else
		vault[field][id] = (vault[field][id] or 0) + quantity
	end
	return true, nil
end

-- `room` : exemplaires que le joueur peut encore porter (Transport.acceptable).
function Coffres.withdraw(
	data: any,
	town: any,
	here: string?,
	itemKey: any,
	quantity: any,
	room: (itemKey: string) -> number
): (boolean, string?)
	local kind, id, refusal = check(town, here, itemKey, quantity)
	if kind == nil or id == nil then
		return false, refusal
	end
	local vault = data.townStorage[town]
	local field = FIELDS[kind]
	local held = 0
	if vault ~= nil then
		held = if kind == "item"
			then (if vault.items[id] ~= nil then 1 else 0)
			else vault[field][id] or 0
	end
	if held < quantity then
		return false, "nothing_stored"
	end
	if kind == "item" then
		if data.items[id] ~= nil then
			return false, "unknown_item"
		end
	elseif MarketLedger.count(data, itemKey) + quantity > DataSchema.LIMITS.counter then
		return false, "bag_full"
	end
	if quantity > room(itemKey) then
		return false, "too_heavy"
	end
	local detail = nil
	if kind == "item" then
		detail = vault.items[id]
		vault.items[id] = nil
	else
		vault[field][id] = if held > quantity then held - quantity else nil
	end
	MarketDepot.give(data, itemKey, quantity, detail)
	return true, nil
end

return Coffres
