--!strict
-- Classes : consultation, tirage de rareté, bonus de stats, affinité selon l'activité.
-- Logique pure : les données (shared/data/ClassData.lua) et l'affinité sont injectées.
-- Le générateur aléatoire est injecté (`rng() -> [0, 1)`) pour rester testable.

export type ClassDef = {
	id: string,
	rarity: string,
	domain: string,
	weaponCategory: string?,
	stats: { string },
}

export type RarityRule = { count: number, drawWeight: number, statBonus: number }

-- Les données arrivent de shared/data/ClassData.lua (qui porte davantage de champs) : le typage
-- strict de Luau refuse les champs en trop sur les tables imbriquées, d'où ce type volontairement large.
export type Data = any

export type Affinity = {
	specialty: number,
	hybrid: number,
	craftInCombat: number,
	outOfDomain: number,
}

export type Activity = "combat" | "craft"

export type Classes = {
	get: (id: string) -> ClassDef?,
	list: () -> { ClassDef },
	listByRarity: (rarity: string) -> { ClassDef },
	rollRarity: (rng: () -> number) -> string,
	rollClass: (rng: () -> number) -> string,
	rollNonCommonClass: (rng: () -> number) -> string,
	statBonus: (id: string?, stat: string) -> number,
	affinity: (id: string?, activity: Activity) -> number,
	isBuyable: (id: string) -> boolean,
	forgeBonusKind: (id: string?) -> string,
}

local Classes = {}

function Classes.new(source: Data, affinities: Affinity): Classes
	local data = source :: {
		rarityOrder: { string },
		rarities: { [string]: RarityRule },
		nonCommonSplit: { [string]: number },
		classes: { ClassDef },
	}
	local byId: { [string]: ClassDef } = {}
	local byRarity: { [string]: { ClassDef } } = {}
	for _, rarity in data.rarityOrder do
		byRarity[rarity] = {}
	end
	for _, def in data.classes do
		assert(byId[def.id] == nil, "duplicate class id: " .. def.id)
		byId[def.id] = def
		table.insert(byRarity[def.rarity], def)
	end
	for _, rarity in data.rarityOrder do
		assert(#byRarity[rarity] == data.rarities[rarity].count, "wrong class count for " .. rarity)
	end

	local function get(id: string): ClassDef?
		return byId[id]
	end

	local function list(): { ClassDef }
		return data.classes
	end

	local function listByRarity(rarity: string): { ClassDef }
		return byRarity[rarity] or {}
	end

	-- Choisit une clé selon des poids (la somme des poids vaut 1), dans l'ordre donné.
	local function pick(order: { string }, weights: { [string]: number }, value: number): string
		local cumulative = 0
		for _, key in order do
			cumulative += weights[key]
			if value < cumulative then
				return key
			end
		end
		return order[#order]
	end

	local drawWeights: { [string]: number } = {}
	for _, rarity in data.rarityOrder do
		drawWeights[rarity] = data.rarities[rarity].drawWeight
	end

	local nonCommonOrder: { string } = {}
	for _, rarity in data.rarityOrder do
		if data.nonCommonSplit[rarity] ~= nil then
			table.insert(nonCommonOrder, rarity)
		end
	end

	local function classIn(rarity: string, rng: () -> number): string
		local pool = byRarity[rarity]
		return pool[math.min(#pool, math.floor(rng() * #pool) + 1)].id
	end

	-- Rareté tirée : 99 % / 0,6 % / 0,3 % / 0,1 %.
	local function rollRarity(rng: () -> number): string
		return pick(data.rarityOrder, drawWeights, rng())
	end

	-- Classe tirée : rareté puis classe uniforme dans la rareté.
	local function rollClass(rng: () -> number): string
		return classIn(rollRarity(rng), rng)
	end

	-- Livre non commun (récompense d'une quête rare) : 60 % rare, 30 % épique, 10 % légendaire.
	local function rollNonCommonClass(rng: () -> number): string
		return classIn(pick(nonCommonOrder, data.nonCommonSplit, rng()), rng)
	end

	-- Bonus de stat apporté par une classe (par exemple 0,05 pour +5 %), 0 si la stat n'est pas ciblée.
	local function statBonus(id: string?, stat: string): number
		if id == nil then
			return 0
		end
		local def = byId[id]
		if def == nil then
			return 0
		end
		if table.find(def.stats, stat) == nil then
			return 0
		end
		return data.rarities[def.rarity].statBonus
	end

	-- Affinité de la classe avec une activité (voir docs/design_systemes.md §2.2).
	local function affinity(id: string?, activity: Activity): number
		local def = if id then byId[id] else nil
		if def == nil then
			return affinities.outOfDomain
		end
		if def.domain == "tout" then
			return affinities.specialty
		end
		if def.domain == "combat" then
			return if activity == "combat" then affinities.specialty else affinities.outOfDomain
		end
		if def.domain == "hybride" then
			return if activity == "combat" then affinities.hybrid else affinities.outOfDomain
		end
		-- métier
		return if activity == "craft" then affinities.specialty else affinities.craftInCombat
	end

	local function isBuyable(id: string): boolean
		local def = byId[id]
		return def ~= nil and def.rarity == "commune"
	end

	-- Type de bonus de forge d'une classe : les domaines "metier" et "tout" forgent, "combat" et
	-- "hybride" non. Une classe légendaire de ces domaines donne le bonus légendaire.
	local function forgeBonusKind(id: string?): string
		local def = if id then byId[id] else nil
		if def == nil or (def.domain ~= "metier" and def.domain ~= "tout") then
			return "aucune"
		end
		return if def.rarity == "legendaire" then "legendaire_forge" else "artisan_commune"
	end

	return {
		get = get,
		forgeBonusKind = forgeBonusKind,
		list = list,
		listByRarity = listByRarity,
		rollRarity = rollRarity,
		rollClass = rollClass,
		rollNonCommonClass = rollNonCommonClass,
		statBonus = statBonus,
		affinity = affinity,
		isBuyable = isBuyable,
	}
end

return Classes
