--!strict
-- Droits d'un joueur : ce qu'il a acheté ou débloqué. Logique pure, sans service Roblox.
--
-- Tout est un drapeau « possédé » : acheter deux fois le même produit ne change rien. C'est ce qui rend le
-- traitement des reçus rejouable sans risque (voir Receipt). Les états ne sont jamais modifiés : chaque
-- opération rend un nouvel état, l'ancien reste valable pour un retour arrière.
--
-- Sérialisation compacte, sur une ligne : "v1;o=a,b;s=saison1;c=teinture_braise"
--   o : produits possédés (permanents)      s : saisons pour lesquelles le passe premium est acheté
--   c : cosmétiques débloqués par récompense de passe (les cosmétiques de produits sont déduits de o)

local MonetisationData = if script ~= nil
	then require(script.Parent.Parent.data.MonetisationData)
	else (require :: any)("../data/MonetisationData")

export type State = {
	owned: { [string]: boolean },
	seasons: { [string]: boolean },
	cosmetics: { [string]: boolean },
}

local FORMAT_TAG = "v1"
-- Longueur maximale d'un identifiant (produit, saison, cosmétique) : protège le décodage d'une
-- sauvegarde corrompue ou malveillante.
local MAX_ID_LENGTH = 64

local Entitlements = {}

-- Un identifiant ne contient que des lettres, chiffres, tirets et tirets bas : pas de séparateur
-- de sérialisation (`;`, `=`, `,`) ni d'espace.
local function isId(value: any): boolean
	return type(value) == "string"
		and #value >= 1
		and #value <= MAX_ID_LENGTH
		and string.match(value, "^[%w_%-]+$") ~= nil
end

-- Découpe `text` sur le séparateur simple `sep` (sans motifs Lua). Un champ vide est conservé.
local function splitPlain(text: string, sep: string): { string }
	local parts: { string } = {}
	local start = 1
	while true do
		local found = string.find(text, sep, start, true)
		if found == nil then
			table.insert(parts, string.sub(text, start))
			break
		end
		table.insert(parts, string.sub(text, start, found - 1))
		start = found + #sep
	end
	return parts
end

local function sortedKeys(set: { [string]: boolean }): { string }
	local keys: { string } = {}
	for key, value in set do
		if value == true then
			table.insert(keys, key)
		end
	end
	table.sort(keys)
	return keys
end

local function copySet(set: { [string]: boolean }): { [string]: boolean }
	return table.clone(set)
end

function Entitlements.empty(): State
	return { owned = {}, seasons = {}, cosmetics = {} }
end

-- Vrai si l'état a la forme attendue : tables de drapeaux `true`, clés identifiants valides.
function Entitlements.isValid(state: any): boolean
	if type(state) ~= "table" then
		return false
	end
	for _, field in { "owned", "seasons", "cosmetics" } do
		local set = state[field]
		if type(set) ~= "table" then
			return false
		end
		for key, value in set do
			if not isId(key) or value ~= true then
				return false
			end
		end
	end
	return true
end

-- Accorde un produit. Renvoie (true, nouvel état) ou (false, raison).
-- Un passe de saison exige l'identifiant de la saison à laquelle il s'applique.
function Entitlements.grant(
	state: State,
	productKey: string,
	seasonId: string?
): (boolean, State | string)
	if not Entitlements.isValid(state) then
		return false, "état invalide"
	end
	local product = MonetisationData.products[productKey]
	if product == nil then
		return false, "produit inconnu : " .. tostring(productKey)
	end

	local result: State = {
		owned = copySet(state.owned),
		seasons = copySet(state.seasons),
		cosmetics = copySet(state.cosmetics),
	}
	if product.kind == "seasonPass" then
		if not isId(seasonId) then
			return false, "saison requise pour un passe de saison"
		end
		result.seasons[seasonId :: string] = true
	else
		result.owned[productKey] = true
	end
	return true, result
end

-- Débloque un cosmétique accordé par une récompense de passe. Refuse un cosmétique inconnu.
function Entitlements.grantCosmetic(state: State, cosmeticId: string): (boolean, State | string)
	if not Entitlements.isValid(state) then
		return false, "état invalide"
	end
	if MonetisationData.cosmetics[cosmeticId] == nil then
		return false, "cosmétique inconnu : " .. tostring(cosmeticId)
	end
	local result: State = {
		owned = copySet(state.owned),
		seasons = copySet(state.seasons),
		cosmetics = copySet(state.cosmetics),
	}
	result.cosmetics[cosmeticId] = true
	return true, result
end

-- Vrai si le produit est possédé. Pour un passe de saison, vrai si une saison au moins est achetée.
function Entitlements.has(state: State, productKey: string): boolean
	local product = MonetisationData.products[productKey]
	if product == nil or not Entitlements.isValid(state) then
		return false
	end
	if product.kind == "seasonPass" then
		return next(state.seasons) ~= nil
	end
	return state.owned[productKey] == true
end

-- Vrai si le passe premium est acheté pour cette saison précise.
function Entitlements.hasSeasonPremium(state: State, seasonId: string): boolean
	return Entitlements.isValid(state) and isId(seasonId) and state.seasons[seasonId] == true
end

-- Somme d'un champ numérique des grants des produits possédés (chaque produit compte une fois).
local function sumGrant(state: State, field: string): number
	local total = 0
	for productKey in state.owned do
		local product = MonetisationData.products[productKey]
		if product ~= nil then
			local value = (product.grants :: any)[field]
			if type(value) == "number" then
				total += value
			end
		end
	end
	return total
end

-- Nombre d'emplacements de sac gagnés grâce aux produits possédés.
function Entitlements.inventoryBonus(state: State): number
	return sumGrant(state, "inventorySlots")
end

-- Nombre d'emplacements de sauvegarde de tenues gagnés grâce aux produits possédés.
function Entitlements.saveSlotBonus(state: State): number
	return sumGrant(state, "saveSlots")
end

-- Vrai si un produit possédé ouvre l'onglet de boutique premium.
function Entitlements.hasShopTab(state: State): boolean
	return Entitlements.hasGrant(state, "shopTab")
end

-- Vrai si un produit possédé débloque la bannière de guilde.
function Entitlements.hasGuildBanner(state: State): boolean
	return Entitlements.hasGrant(state, "guildBanner")
end

function Entitlements.hasGrant(state: State, field: string): boolean
	for productKey in state.owned do
		local product = MonetisationData.products[productKey]
		if product ~= nil and (product.grants :: any)[field] == true then
			return true
		end
	end
	return false
end

-- Liste triée et sans doublon des cosmétiques possédés (produits possédés + récompenses de passe).
function Entitlements.cosmetics(state: State): { string }
	local set: { [string]: boolean } = copySet(state.cosmetics)
	for productKey in state.owned do
		local product = MonetisationData.products[productKey]
		if product ~= nil and product.grants.cosmetics ~= nil then
			for _, cosmeticId in product.grants.cosmetics do
				set[cosmeticId] = true
			end
		end
	end
	return sortedKeys(set)
end

-- Encode l'état sur une ligne. L'ordre est trié : deux états égaux donnent la même chaîne.
function Entitlements.serialize(state: State): string
	return table.concat({
		FORMAT_TAG,
		"o=" .. table.concat(sortedKeys(state.owned), ","),
		"s=" .. table.concat(sortedKeys(state.seasons), ","),
		"c=" .. table.concat(sortedKeys(state.cosmetics), ","),
	}, ";")
end

-- Décode une chaîne produite par serialize. Renvoie nil si le format est invalide.
-- Un produit ou un cosmétique qui n'existe plus dans le catalogue est écarté (pas d'erreur) : retirer
-- un produit du catalogue ne doit pas rendre toute la sauvegarde illisible.
function Entitlements.deserialize(text: any): State?
	if type(text) ~= "string" then
		return nil
	end
	local parts = splitPlain(text, ";")
	if #parts ~= 4 or parts[1] ~= FORMAT_TAG then
		return nil
	end

	local function readList(field: string, prefix: string): { string }?
		local body = string.sub(field, #prefix + 1)
		if string.sub(field, 1, #prefix) ~= prefix then
			return nil
		end
		if body == "" then
			return {}
		end
		local ids = splitPlain(body, ",")
		for _, id in ids do
			if not isId(id) then
				return nil
			end
		end
		return ids
	end

	local owned = readList(parts[2], "o=")
	local seasons = readList(parts[3], "s=")
	local cosmetics = readList(parts[4], "c=")
	if owned == nil or seasons == nil or cosmetics == nil then
		return nil
	end

	local state = Entitlements.empty()
	for _, key in owned do
		if MonetisationData.products[key] ~= nil then
			state.owned[key] = true
		end
	end
	for _, seasonId in seasons do
		state.seasons[seasonId] = true
	end
	for _, cosmeticId in cosmetics do
		if MonetisationData.cosmetics[cosmeticId] ~= nil then
			state.cosmetics[cosmeticId] = true
		end
	end
	return state
end

return Entitlements
