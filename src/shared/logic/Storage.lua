--!strict
-- Coffre personnel (logique pure). Le sac et le coffre sont vus comme UN SEUL état plat, compatible
-- avec Transaction : chaque quantité est sous la clé « sac:<objet> » ou « coffre:<objet> ». Un transfert
-- est donc une paire d'opérations (retrait d'un côté, ajout de l'autre) appliquée tout ou rien, et
-- Transaction.conserved vérifie qu'aucun objet n'apparaît ni ne disparaît.
-- Capacité : le coffre compte des EMPLACEMENTS ; un emplacement contient jusqu'à `stackMax` objets
-- identiques. Le sac n'a pas de limite ici. Les refus renvoient une raison, jamais d'erreur.

local Transaction = if script ~= nil
	then require((script :: any).Parent.Transaction)
	else (require :: any)("./Transaction")

local Storage = {}

export type Ledger = { [string]: number }
export type Entry = { key: string, count: number, slots: number }

local BAG = "sac"
local CHEST = "coffre"

-- Nombre maximal d'objets identiques par emplacement.
Storage.STACK_MAX = 99

local function isStore(value: any): boolean
	return value == BAG or value == CHEST
end

-- Un identifiant d'objet ne contient pas « : » : la clé « store:objet » reste donc sans ambiguïté.
local function isItemKey(value: any): boolean
	return type(value) == "string" and value ~= "" and not string.find(value, ":", 1, true)
end

local function isStackMax(value: any): boolean
	return type(value) == "number" and value >= 1 and value == math.floor(value)
end

local function ledgerKey(store: string, key: string): string
	return store .. ":" .. key
end

-- Opérations Transaction pour déplacer `amount` objets de `from` vers `to`. Renvoie les opérations,
-- ou nil et la raison si les paramètres sont absurdes. Les quantités réelles sont vérifiées ensuite
-- par Transaction.apply (stock insuffisant, montant invalide).
function Storage.transferOps(
	from: string,
	to: string,
	key: string,
	amount: number
): ({ Transaction.Op }?, string?)
	if not isStore(from) or not isStore(to) or from == to then
		return nil, "transfert invalide"
	end
	if not isItemKey(key) then
		return nil, "objet invalide"
	end
	return {
		{ kind = "remove", key = ledgerKey(from, key), amount = amount },
		{ kind = "add", key = ledgerKey(to, key), amount = amount },
	},
		nil
end

-- Emplacements occupés dans un magasin (`sac` ou `coffre`) : chaque clé prend ceil(quantité / pile).
function Storage.slotsUsed(state: Ledger, store: string, stackMax: number?): number
	local max = stackMax or Storage.STACK_MAX
	local prefix = store .. ":"
	local slots = 0
	for key, count in state do
		if string.sub(key, 1, #prefix) == prefix and count > 0 then
			slots += math.ceil(count / max)
		end
	end
	return slots
end

-- Quantité totale d'un objet, sac et coffre réunis : la grandeur que les transferts conservent.
function Storage.total(state: Ledger, key: string): number
	return (state[ledgerKey(BAG, key)] or 0) + (state[ledgerKey(CHEST, key)] or 0)
end

-- Déplace `amount` objets de `from` vers `to`. Renvoie le nouvel état, ou nil et la raison. Un
-- transfert vers le coffre est refusé si le nombre d'emplacements dépasserait `capacity`.
function Storage.transfer(
	state: Ledger,
	from: string,
	to: string,
	key: string,
	amount: number,
	capacity: number?,
	stackMax: number?
): (Ledger?, string?)
	if type(state) ~= "table" then
		return nil, "coffre invalide"
	end
	local max = stackMax
	if max == nil then
		max = Storage.STACK_MAX
	end
	if not isStackMax(max) then
		return nil, "pile invalide"
	end
	if
		to == CHEST
		and (type(capacity) ~= "number" or capacity < 0 or capacity ~= math.floor(capacity))
	then
		return nil, "capacité invalide"
	end

	local ops, reason = Storage.transferOps(from, to, key, amount)
	if ops == nil then
		return nil, reason
	end
	local ok, result = Transaction.apply(state, ops)
	if not ok then
		return nil, tostring(result)
	end
	local nextState = result :: Ledger
	if to == CHEST and Storage.slotsUsed(nextState, CHEST, max) > (capacity :: number) then
		return nil, string.format("coffre plein (%d emplacements au maximum)", capacity :: number)
	end
	return nextState, nil
end

-- Range des objets dans un magasin, par `rank` puis par identifiant. Par défaut, tri alphabétique.
-- Ne modifie pas l'état : l'affichage s'en sert, la logique de stockage ne dépend pas de l'ordre.
function Storage.list(
	state: Ledger,
	store: string,
	rank: ((string) -> number)?,
	stackMax: number?
): { Entry }
	local out: { Entry } = {}
	if type(state) ~= "table" or not isStore(store) then
		return out
	end
	local max = stackMax or Storage.STACK_MAX
	local prefix = store .. ":"
	for ledger, count in state do
		if string.sub(ledger, 1, #prefix) == prefix and count > 0 then
			local key = string.sub(ledger, #prefix + 1)
			table.insert(out, { key = key, count = count, slots = math.ceil(count / max) })
		end
	end
	local function rankOf(key: string): number
		return if rank then rank(key) else 0
	end
	table.sort(out, function(a, b)
		local ra, rb = rankOf(a.key), rankOf(b.key)
		if ra ~= rb then
			return ra < rb
		end
		return a.key < b.key
	end)
	return out
end

-- Pose des objets du sac dans le coffre.
function Storage.deposit(
	state: Ledger,
	key: string,
	amount: number,
	capacity: number,
	stackMax: number?
): (Ledger?, string?)
	return Storage.transfer(state, BAG, CHEST, key, amount, capacity, stackMax)
end

-- Prend des objets du coffre pour les mettre dans le sac.
function Storage.withdraw(
	state: Ledger,
	key: string,
	amount: number,
	stackMax: number?
): (Ledger?, string?)
	return Storage.transfer(state, CHEST, BAG, key, amount, nil, stackMax)
end

return Storage
