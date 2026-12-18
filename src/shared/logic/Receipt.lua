--!strict
-- Traitement des reçus d'achat (MarketplaceService.ProcessReceipt), en logique pure.
--
-- Règle centrale : un achat (PurchaseId) n'est JAMAIS accordé deux fois. Le service ne répond
-- PurchaseGranted qu'APRÈS avoir sauvegardé le nouvel état renvoyé ici.
--
-- Mémoire bornée : on retient les 200 derniers PurchaseId (FIFO). Au-delà, un très vieux reçu rejoué
-- serait traité à nouveau. C'est sans danger uniquement parce que tous les produits actuels sont des
-- drapeaux « possédé » idempotents. Un produit consommable devra d'abord revoir ce choix.
--
-- Décisions :
--  * "granted" : accord appliqué, le PurchaseId est mémorisé. Le service sauvegarde puis répond PurchaseGranted.
--  * "already" : PurchaseId déjà traité. Le service répond PurchaseGranted sans rien ré-accorder.
--  * "unknown" : reçu mal formé ou produit absent du catalogue. Rien n'est accordé, NotProcessedYet.
--  * "retry"   : produit connu mais impossible à accorder maintenant (état corrompu, saison absente).
--                Rien n'est accordé, NotProcessedYet : Roblox représentera le reçu plus tard.

local Entitlements = if script ~= nil
	then require(script.Parent.Entitlements)
	else (require :: any)("./Entitlements")
local MonetisationData = if script ~= nil
	then require(script.Parent.Parent.data.MonetisationData)
	else (require :: any)("../data/MonetisationData")

-- Type des droits, déduit de la fonction de création : une fonction `require`d n'expose pas ses types.
type EntitlementsState = typeof(Entitlements.empty())

export type State = {
	purchases: { string },
	entitlements: EntitlementsState,
}

export type Decision = "granted" | "already" | "unknown" | "retry"

local Receipt = {}

-- Nombre de PurchaseId retenus par joueur. Voir l'en-tête pour la justification.
Receipt.MAX_REMEMBERED = 200

-- Longueur maximale d'un PurchaseId, au-delà le reçu est considéré comme mal formé.
local MAX_PURCHASE_ID_LENGTH = 128

-- Produits qui arrivent par ProcessReceipt. Les passes de jeu sont vérifiés autrement (UserOwnsGamePassAsync).
local RECEIPT_KINDS: { [string]: boolean } = {
	developerProduct = true,
	seasonPass = true,
}

local function isPurchaseId(value: any): boolean
	return type(value) == "string"
		and #value >= 1
		and #value <= MAX_PURCHASE_ID_LENGTH
		and string.match(value, "^[%w_%-%.:]+$") ~= nil
end

local function isValidState(state: any): boolean
	if type(state) ~= "table" or type(state.purchases) ~= "table" then
		return false
	end
	for _, purchaseId in state.purchases do
		if not isPurchaseId(purchaseId) then
			return false
		end
	end
	return Entitlements.isValid(state.entitlements)
end

local function contains(list: { string }, value: string): boolean
	for _, item in list do
		if item == value then
			return true
		end
	end
	return false
end

-- Retrouve le produit d'un ProductId Roblox. Un ProductId lié à plusieurs produits est une erreur de
-- configuration : on refuse plutôt que de deviner (renvoie nil).
local function findProductKey(productId: any): string?
	if type(productId) ~= "number" then
		return nil
	end
	local found: string? = nil
	for key, product in MonetisationData.products do
		if product.productId == productId and RECEIPT_KINDS[product.kind] then
			if found ~= nil then
				return nil
			end
			found = key
		end
	end
	return found
end

function Receipt.empty(): State
	return { purchases = {}, entitlements = Entitlements.empty() }
end

-- Traite un reçu. `seasonId` est la saison en cours (ou nil si aucune) : requis pour un passe de saison.
-- Ne modifie jamais `state`. Renvoie (decision, nouvel état, produit accordé ou nil).
function Receipt.process(state: State, info: any, seasonId: string?): (Decision, State, string?)
	if not isValidState(state) then
		return "retry", state, nil
	end
	if type(info) ~= "table" or not isPurchaseId(info.PurchaseId) then
		return "unknown", state, nil
	end

	local purchaseId: string = info.PurchaseId
	if contains(state.purchases, purchaseId) then
		return "already", state, nil
	end

	local productKey = findProductKey(info.ProductId)
	if productKey == nil then
		return "unknown", state, nil
	end

	local granted, result = Entitlements.grant(state.entitlements, productKey, seasonId)
	if not granted then
		return "retry", state, nil
	end

	local purchases = table.clone(state.purchases)
	table.insert(purchases, purchaseId)
	-- FIFO : on oublie d'abord les plus anciens PurchaseId, jamais les plus récents.
	while #purchases > Receipt.MAX_REMEMBERED do
		table.remove(purchases, 1)
	end

	local newState: State = {
		purchases = purchases,
		entitlements = result :: EntitlementsState,
	}
	return "granted", newState, productKey
end

-- Encode l'état en une ligne : "p=<id1>,<id2>|<chaîne Entitlements>". L'ordre FIFO est conservé.
function Receipt.serialize(state: State): string
	return "p="
		.. table.concat(state.purchases, ",")
		.. "|"
		.. Entitlements.serialize(state.entitlements)
end

-- Décode une chaîne produite par serialize. Une chaîne vide désigne un joueur neuf (état vide).
-- Renvoie nil si la chaîne est mal formée. Si plus de MAX_REMEMBERED ids sont présents, on garde les derniers.
function Receipt.deserialize(text: any): State?
	if text == "" then
		return Receipt.empty()
	end
	if type(text) ~= "string" then
		return nil
	end
	local bar = string.find(text, "|", 1, true)
	if bar == nil or string.sub(text, 1, 2) ~= "p=" then
		return nil
	end

	local entitlements = Entitlements.deserialize(string.sub(text, bar + 1))
	if entitlements == nil then
		return nil
	end

	local body = string.sub(text, 3, bar - 1)
	local purchases: { string } = {}
	if body ~= "" then
		local start = 1
		while true do
			local comma = string.find(body, ",", start, true)
			local item = if comma == nil
				then string.sub(body, start)
				else string.sub(body, start, comma - 1)
			if not isPurchaseId(item) then
				return nil
			end
			table.insert(purchases, item)
			if comma == nil then
				break
			end
			start = comma + 1
		end
	end
	while #purchases > Receipt.MAX_REMEMBERED do
		table.remove(purchases, 1)
	end

	return { purchases = purchases, entitlements = entitlements }
end

return Receipt
