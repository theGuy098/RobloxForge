--!strict
-- Actions sur la maison et le coffre (logique pure, sans service Roblox). Chaque action reçoit un
-- portefeuille (plan de maison, écus, objets du sac, objets du coffre) et renvoie un NOUVEAU portefeuille,
-- ou nil et la raison du refus. Le portefeuille reçu n'est jamais modifié : un refus ne change rien.
--
-- Anti-duplication : un coût ou un transfert passe par Transaction, tout ou rien. Un transfert vérifie en
-- plus que chaque objet est conservé (Transaction.conserved). Retirer un meuble ne rembourse rien : un
-- remboursement créerait une conversion écus <-> meubles qu'il faudrait équilibrer séparément.
-- Aucune horloge, aucun hasard.

local DataSchema = if script ~= nil
	then require(script.Parent.DataSchema)
	else (require :: any)("./DataSchema")
local HousePlan = if script ~= nil
	then require(script.Parent.HousePlan)
	else (require :: any)("./HousePlan")
local Storage = if script ~= nil
	then require(script.Parent.Storage)
	else (require :: any)("./Storage")
local Transaction = if script ~= nil
	then require(script.Parent.Transaction)
	else (require :: any)("./Transaction")
local HouseData = if script ~= nil
	then require(script.Parent.Parent.data.HouseData)
	else (require :: any)("../data/HouseData")

export type Cell = { x: number, z: number }
export type Item = { id: string, x: number, z: number, rot: number }
export type Layout = { tier: number, items: { Item } }

-- Portefeuille : tout ce qu'une action peut lire ou modifier. `materials` est le sac, `storage` le coffre.
export type Wallet = {
	layout: Layout,
	ecus: number,
	materials: { [string]: number },
	storage: { [string]: number },
}

local HouseFlow = {}

-- Opération Transaction (même forme que Transaction.Op). Le type est redéclaré ici car Transaction est
-- chargé dynamiquement, comme les autres modules de ce fichier.
type Op = { kind: string, key: string, amount: number }

-- Clés du grand état Transaction : les écus, puis « sac:<objet> » et « coffre:<objet> » (voir Storage).
local ECUS = "ecus"
local BAG = "sac"
local CHEST = "coffre"

-- Index du catalogue par identifiant. Un identifiant inconnu est refusé avant tout calcul.
local itemsById: { [string]: any } = {}
for _, def in HouseData.items do
	itemsById[def.id] = def
end

-- Un seul état plat pour les écus, le sac et le coffre : c'est ce qui permet à Transaction et à Storage
-- de garantir qu'un coût ou un transfert est tout ou rien. Les quantités nulles ne sont pas écrites.
local function toLedger(wallet: Wallet): { [string]: number }
	local ledger: { [string]: number } = { [ECUS] = wallet.ecus }
	for key, count in wallet.materials do
		if count > 0 then
			ledger[BAG .. ":" .. key] = count
		end
	end
	for key, count in wallet.storage do
		if count > 0 then
			ledger[CHEST .. ":" .. key] = count
		end
	end
	return ledger
end

-- Inverse de toLedger. Les clés « sac:... » et « coffre:... » sont séparées par leur préfixe.
local function fromLedger(ledger: { [string]: number }, layout: Layout): Wallet
	local wallet: Wallet = {
		layout = layout,
		ecus = ledger[ECUS] or 0,
		materials = {},
		storage = {},
	}
	for key, count in ledger do
		if key ~= ECUS and count > 0 then
			local store, item = string.match(key, "^(%a+):(.+)$")
			-- Une clé sans préfixe connu ne vient jamais de toLedger : elle est ignorée.
			if store == BAG and item ~= nil then
				wallet.materials[item] = count
			elseif store == CHEST and item ~= nil then
				wallet.storage[item] = count
			end
		end
	end
	return wallet
end

-- Nouveau portefeuille avec un autre plan et des copies des autres champs (l'ancien reste intact).
local function withLayout(wallet: Wallet, layout: Layout): Wallet
	return {
		layout = layout,
		ecus = wallet.ecus,
		materials = table.clone(wallet.materials),
		storage = table.clone(wallet.storage),
	}
end

-- Opérations de débit d'un meuble : ses écus et les matériaux de son coût, sur le sac. Un coût nul
-- n'ajoute aucune opération (Transaction refuse un montant nul).
local function costOps(def: any): { Op }
	local ops: { Op } = {}
	local cost = def.cost
	if cost.ecus > 0 then
		table.insert(ops, { kind = "remove", key = ECUS, amount = cost.ecus })
	end
	for _, need in cost.materials do
		table.insert(ops, { kind = "remove", key = BAG .. ":" .. need.id, amount = need.count })
	end
	return ops
end

-- Plafond d'emplacements du coffre pour le niveau de maison du portefeuille.
function HouseFlow.capacity(wallet: Wallet): number?
	local tier = HouseData.tiers[wallet.layout.tier]
	if tier == nil then
		return nil
	end
	return tier.storage
end

-- Emplacements occupés dans le coffre (chaque objet prend au moins un emplacement).
function HouseFlow.storageSlots(wallet: Wallet): number
	return Storage.slotsUsed(toLedger(wallet), CHEST)
end

-- Pose un meuble : le plan doit l'accepter ET les ressources doivent suffire. Les deux conditions sont
-- vérifiées avant toute écriture, donc un refus ne débite rien.
function HouseFlow.place(
	wallet: Wallet,
	itemId: string,
	cell: Cell,
	rot: number
): (Wallet?, string?)
	local def = itemsById[itemId]
	if def == nil then
		return nil, "meuble inconnu"
	end
	local layout, reason = HousePlan.place(wallet.layout, itemId, cell, rot)
	if layout == nil then
		return nil, reason
	end
	local ok, result = Transaction.apply(toLedger(wallet), costOps(def))
	if not ok then
		return nil, string.format("ressources insuffisantes pour %s", def.label)
	end
	return fromLedger(result :: any, layout), nil
end

-- Retire le meuble d'indice `index`. Sans remboursement (voir l'en-tête).
function HouseFlow.remove(wallet: Wallet, index: number): (Wallet?, string?)
	local layout, reason = HousePlan.remove(wallet.layout, index)
	if layout == nil then
		return nil, reason
	end
	return withLayout(wallet, layout), nil
end

-- Déplace un meuble. Aucun coût : le meuble est déjà payé. Un refus laisse le plan d'origine intact.
function HouseFlow.move(wallet: Wallet, index: number, cell: Cell, rot: number): (Wallet?, string?)
	local layout, reason = HousePlan.move(wallet.layout, index, cell, rot)
	if layout == nil then
		return nil, reason
	end
	return withLayout(wallet, layout), nil
end

-- Déplace `amount` objets entre le sac et le coffre. Le coffre est contrôlé par sa capacité en
-- emplacements ; la conservation est vérifiée après coup, en plus de la règle « tout ou rien ».
local function transfer(
	wallet: Wallet,
	from: string,
	to: string,
	key: string,
	amount: number
): (Wallet?, string?)
	local ops, reason = Storage.transferOps(from, to, key, amount)
	if ops == nil then
		return nil, reason
	end
	local capacity: number? = nil
	if to == BAG and (wallet.materials[key] or 0) + amount > DataSchema.LIMITS.counter then
		return nil, "sac plein"
	end
	if to == CHEST then
		capacity = HouseFlow.capacity(wallet)
		if capacity == nil then
			return nil, "niveau de maison inconnu"
		end
	end
	local before = toLedger(wallet)
	local after, failure = Storage.transfer(before, from, to, key, amount, capacity)
	if after == nil then
		return nil, failure
	end
	if not Transaction.conserved(before, after, ops) then
		return nil, "transfert refusé : un objet ne serait pas conservé"
	end
	return fromLedger(after, wallet.layout), nil
end

-- Range `amount` objets du sac dans le coffre. Refusé si le sac n'en a pas assez ou si le coffre est plein.
function HouseFlow.deposit(wallet: Wallet, key: string, amount: number): (Wallet?, string?)
	return transfer(wallet, BAG, CHEST, key, amount)
end

-- Sort `amount` objets du coffre vers le sac. Refusé si le coffre n'en contient pas assez.
function HouseFlow.withdraw(wallet: Wallet, key: string, amount: number): (Wallet?, string?)
	return transfer(wallet, CHEST, BAG, key, amount)
end

return HouseFlow
