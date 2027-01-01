--!strict
-- Règles des grands chantiers : avancement, paliers, don vérifié avant tout retrait, plaque. Logique pure.

local ChantierData = (require :: any)(
	if game ~= nil then script.Parent.Parent.data.ChantierData else "../data/ChantierData"
)
local Transaction = (require :: any)(
	if game ~= nil then script.Parent.Transaction else "./Transaction"
)

export type Progress = {
	-- Ce qui est compté par besoin, jamais au-delà de la cible.
	got: { [string]: number },
	fraction: number,
	-- 0 (fermé) à 3 (ouvert).
	tier: number,
	done: boolean,
}
export type Gift = {
	source: string,
	-- Retrait à appliquer au sac, en une seule transaction.
	ops: { { kind: string, key: string, amount: number } },
	accepted: number,
	points: number,
}

local Chantier = {}

local byId: { [string]: any } = {}
for _, chantier in ChantierData.list do
	byId[chantier.id] = chantier
end

function Chantier.get(id: string): any
	return byId[id]
end

local function need(chantier: any, key: string): any
	for _, entry in chantier.needs do
		if entry.key == key then
			return entry
		end
	end
	return nil
end

function Chantier.counterKey(chantierId: string, needKey: string): string
	return `c:{chantierId}:{needKey}`
end

-- `read(needKey)` rend le total connu pour ce besoin.
function Chantier.progress(chantierId: string, read: (needKey: string) -> number): Progress
	local chantier = byId[chantierId]
	local got: { [string]: number } = {}
	if chantier == nil then
		return { got = got, fraction = 0, tier = 0, done = false }
	end
	local sum, done = 0, true
	for _, entry in chantier.needs do
		local value = read(entry.key)
		value = if type(value) == "number"
				and value == value
				and value > 0
			then math.floor(value)
			else 0
		got[entry.key] = math.min(value, entry.target)
		sum += got[entry.key] / entry.target
		done = done and value >= entry.target
	end
	local fraction = sum / #chantier.needs
	local tier = 0
	for index, threshold in ChantierData.TIERS do
		if fraction >= threshold then
			tier = index
		end
	end
	if done then
		tier, fraction = ChantierData.FINAL_TIER, 1
	end
	return { got = got, fraction = fraction, tier = tier, done = done }
end

local function accepts(entry: any, itemId: string): boolean
	for _, prefix in entry.prefixes or {} do
		if string.sub(itemId, 1, #prefix) == prefix then
			return true
		end
	end
	return false
end

-- Combien on peut encore prendre de ce besoin, borné par la demande.
local function acceptable(entry: any, progress: Progress, amount: number): number
	return math.min(amount, entry.target - (progress.got[entry.key] or 0))
end

local function wholeAmount(amount: any): boolean
	return type(amount) == "number"
		and amount >= 1
		and amount <= ChantierData.MAX_PER_GIFT
		and math.floor(amount) == amount
end

-- Prépare un don d'objets sans rien modifier. `bag` = { [id] = quantité } de la source du besoin.
function Chantier.planGift(
	chantierId: string,
	needKey: string,
	itemId: string,
	amount: number,
	bag: { [string]: number },
	progress: Progress
): (Gift?, string?)
	local chantier = byId[chantierId]
	local entry = if chantier ~= nil then need(chantier, needKey) else nil
	if entry == nil then
		return nil, "unknown"
	end
	if entry.prefixes == nil or type(itemId) ~= "string" or not accepts(entry, itemId) then
		return nil, "wrong_item"
	end
	if not wholeAmount(amount) then
		return nil, "amount"
	end
	local accepted = acceptable(entry, progress, amount)
	if accepted <= 0 then
		return nil, "complete"
	end
	local ops = { { kind = "remove", key = itemId, amount = accepted } }
	local ok = Transaction.apply(bag, ops)
	if not ok then
		return nil, "not_enough"
	end
	return {
		source = entry.source,
		ops = ops,
		accepted = accepted,
		points = accepted * entry.points,
	},
		nil
end

-- Travail ou transport : rien à retirer, le serveur a prouvé l'effort.
function Chantier.planEffort(
	chantierId: string,
	needKey: string,
	units: number,
	progress: Progress
): (Gift?, string?)
	local chantier = byId[chantierId]
	local entry = if chantier ~= nil then need(chantier, needKey) else nil
	if entry == nil or entry.prefixes ~= nil then
		return nil, "unknown"
	end
	if not wholeAmount(units) then
		return nil, "amount"
	end
	local accepted = acceptable(entry, progress, units)
	if accepted <= 0 then
		return nil, "complete"
	end
	return { source = entry.source, ops = {}, accepted = accepted, points = accepted * entry.points },
		nil
end

function Chantier.transportUnits(fromX: number, fromZ: number, chantierId: string): number
	local chantier = byId[chantierId]
	if chantier == nil then
		return 0
	end
	local distance = math.sqrt((fromX - chantier.x) ^ 2 + (fromZ - chantier.z) ^ 2)
	if distance ~= distance or distance == math.huge then
		return 0
	end
	return math.min(
		ChantierData.MAX_PER_GIFT,
		math.floor(distance / ChantierData.STUDS_PER_TRANSPORT_UNIT)
	)
end

-- Ce qu'il faut pour un don : le sac, le retrait et l'état commun, fournis par le serveur.
export type Io = {
	bag: (source: string) -> { [string]: number }?,
	-- Retire tout ou rien ; faux : rien n'a été retiré.
	take: (source: string, ops: { any }) -> boolean,
	read: (needKey: string) -> number,
}

-- Un don : vérifié, retiré du sac, puis rendu à l'appelant pour être compté. Rien n'est à compter si un
-- motif est rendu. Aucun des appels de `io` ne doit attendre : deux demandes ne peuvent pas se croiser.
function Chantier.donate(
	chantierId: string,
	needKey: string,
	itemId: string,
	amount: number,
	io: Io
): (Gift?, string?)
	local chantier = byId[chantierId]
	local entry = if chantier ~= nil then need(chantier, needKey) else nil
	local bag = if entry ~= nil then io.bag(entry.source) else nil
	if bag == nil then
		return nil, "unknown"
	end
	local gift, why = Chantier.planGift(
		chantierId,
		needKey,
		itemId,
		amount,
		bag,
		Chantier.progress(chantierId, io.read)
	)
	if gift == nil then
		return nil, why
	end
	if not io.take(gift.source, gift.ops) then
		return nil, "not_enough"
	end
	return gift, nil
end

-- Les dons proposés au joueur : chaque objet du sac qui sert encore, avec la quantité qu'un appui donnerait.
function Chantier.offers(
	chantierId: string,
	progress: Progress,
	bags: { [string]: { [string]: number } }
): { { need: string, item: string, amount: number } }
	local out = {}
	local chantier = byId[chantierId]
	if chantier == nil then
		return out
	end
	for _, entry in chantier.needs do
		local ids = {}
		local bag: { [string]: number } = bags[entry.source] or {}
		for id, count in bag do
			if count >= 1 and accepts(entry, id) then
				table.insert(ids, id)
			end
		end
		table.sort(ids)
		for _, id in ids do
			local held = math.floor(bag[id])
			local amount = acceptable(entry, progress, math.min(held, ChantierData.MAX_PER_GIFT))
			if amount >= 1 then
				table.insert(out, { need = entry.key, item = id, amount = amount })
			end
		end
	end
	return out
end

-- La plaque : les plus généreux d'abord, puis tous les autres, sans en oublier.
function Chantier.plaque(
	points: { [string]: number }
): ({ { userId: string, points: number } }, { string })
	local all = {}
	for userId, value in points do
		table.insert(all, { userId = userId, points = value })
	end
	table.sort(all, function(a, b)
		if a.points ~= b.points then
			return a.points > b.points
		end
		return a.userId < b.userId
	end)
	local top, others = {}, {}
	for index, entry in all do
		if index <= ChantierData.PLAQUE_TOP then
			table.insert(top, entry)
		else
			table.insert(others, entry.userId)
		end
	end
	return top, others
end

return Chantier
