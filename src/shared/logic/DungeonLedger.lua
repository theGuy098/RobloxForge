--!strict
-- Registre de participation (logique pure) : qui a frappé, qui a aidé. Sert aux donjons et aux boss du monde ouvert.
-- Le dernier coup ne vaut rien de plus que les autres : sont récompensés tous ceux qui ont pris part au combat.

local LootShare = (require :: any)(
	if game ~= nil
		then game:GetService("ReplicatedStorage")
			:WaitForChild("Shared")
			:WaitForChild("logic")
			:WaitForChild("LootShare")
		else "./LootShare"
)

export type Entry = { userId: number, damage: number, support: number }
export type Ledger = { entries: { [number]: Entry }, closed: boolean }

local DungeonLedger = {}

function DungeonLedger.new(): Ledger
	return { entries = {}, closed = false }
end

local function entryOf(ledger: Ledger, userId: number): Entry
	local entry = ledger.entries[userId]
	if entry == nil then
		entry = { userId = userId, damage = 0, support = 0 }
		ledger.entries[userId] = entry
	end
	return entry
end

local function usable(amount: any): boolean
	return type(amount) == "number" and amount == amount and amount > 0 and amount < math.huge
end

-- `amount` : PV réellement retirés (l'appelant borne au reste de vie, sinon un gros coup final gonfle sa part).
function DungeonLedger.damage(ledger: Ledger, userId: number, amount: number)
	if not ledger.closed and usable(amount) then
		entryOf(ledger, userId).damage += amount
	end
end

-- Un soin, une énigme, une réparation : `weight` 1 suffit à compter comme participant.
function DungeonLedger.support(ledger: Ledger, userId: number, weight: number?)
	local value = weight or 1
	if not ledger.closed and usable(value) then
		entryOf(ledger, userId).support += value
	end
end

-- Participants récompensés, dans un ordre stable. Si personne n'atteint les seuils, le meilleur contributeur compte :
-- un boss vaincu récompense toujours quelqu'un.
function DungeonLedger.eligible(ledger: Ledger): { number }
	local total = 0
	local best: Entry? = nil
	for _, entry in ledger.entries do
		total += entry.damage
		if
			best == nil
			or entry.damage > best.damage
			or (entry.damage == best.damage and entry.userId < best.userId)
		then
			best = entry
		end
	end
	local ids: { number } = {}
	for userId, entry in ledger.entries do
		if LootShare.isEligible(entry, total) then
			table.insert(ids, userId)
		end
	end
	if #ids == 0 and best ~= nil then
		table.insert(ids, best.userId)
	end
	table.sort(ids)
	return ids
end

-- Ferme le registre et rend les participants une seule fois ; ensuite, la liste est vide.
function DungeonLedger.close(ledger: Ledger): { number }
	if ledger.closed then
		return {}
	end
	local ids = DungeonLedger.eligible(ledger)
	ledger.closed = true
	return ids
end

function DungeonLedger.reset(ledger: Ledger)
	table.clear(ledger.entries)
	ledger.closed = false
end

return DungeonLedger
