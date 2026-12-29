--!strict
-- Stats des équipements (logique pure) : le NIVEAU de l'objet (par dizaines) fait la puissance ; le
-- modèle (1 à 26 dans sa catégorie) n'apporte qu'un petit bonus (+25 % au plus pour le 26e).
-- Un objet s'équipe à partir de 20 niveaux sous son niveau ; au-dessus du niveau du porteur, ses stats
-- sont bridées à ce niveau. Les piles : 50 pour les équipements, 1000 pour tout le reste.

local ItemStats = {}

ItemStats.LEVEL_STEP = 10
ItemStats.MIN_LEVEL = 10
ItemStats.EQUIP_MARGIN = 20
ItemStats.EQUIPMENT_STACK = 50
ItemStats.OTHER_STACK = 1000
ItemStats.VARIANT_MAX = 26
ItemStats.VARIANT_BONUS_MAX = 0.25
ItemStats.BASE_POWER = 20
ItemStats.LEVEL_GROWTH = 0.05
ItemStats.DAMAGE_LEVEL_GROWTH = 0.01

ItemStats.rarityMultiplier =
	{ commun = 1.0, rare = 1.15, epique = 1.35, legendaire = 1.7 } :: { [string]: number }

-- Rareté des matériaux (comme les arbres) : 99 % / 0,6 % / 0,3 % / 0,1 %.
ItemStats.materialRarityWeights =
	{ commun = 0.99, rare = 0.006, epique = 0.003, legendaire = 0.001 }
ItemStats.rarityOrder = { "commun", "rare", "epique", "legendaire" }

-- Rareté PROPRE d'un matériau (MaterialStats), différente de la variante @rare de chaque exemplaire :
-- poids relatif d'un matériau dans un tirage de coffre ou de récolte.
ItemStats.materialDrawWeights =
	{ commun = 1, rare = 0.2, epique = 0.05, legendaire = 0.01 } :: { [string]: number }

-- Tire un élément de `list` selon sa rareté propre (commun si absente). Un seul appel à `rng`.
function ItemStats.pickByRarity(list: { any }, rng: () -> number): any
	local total = 0
	for _, entry in list do
		total += ItemStats.materialDrawWeights[entry.rarity or "commun"] or 1
	end
	local at = rng() * total
	for _, entry in list do
		at -= ItemStats.materialDrawWeights[entry.rarity or "commun"] or 1
		if at < 0 then
			return entry
		end
	end
	return list[#list]
end

-- Niveau arrondi à la dizaine inférieure, jamais sous 10.
function ItemStats.snapLevel(level: number): number
	return math.max(
		ItemStats.MIN_LEVEL,
		math.floor(level / ItemStats.LEVEL_STEP) * ItemStats.LEVEL_STEP
	)
end

-- Niveaux que peut choisir un forgeron de niveau `forgeLevel` : 10, 20, ... jusqu'à son niveau.
function ItemStats.forgeLevels(forgeLevel: number): { number }
	local list = {}
	local top = ItemStats.snapLevel(forgeLevel)
	for level = ItemStats.MIN_LEVEL, top, ItemStats.LEVEL_STEP do
		table.insert(list, level)
	end
	return list
end

-- Niveau demandé ramené à un niveau permis (dizaine, entre 10 et le plafond du forgeron).
function ItemStats.clampForgeLevel(requested: number?, forgeLevel: number): number
	local top = ItemStats.snapLevel(forgeLevel)
	if requested == nil then
		return top
	end
	return math.clamp(ItemStats.snapLevel(requested), ItemStats.MIN_LEVEL, top)
end

-- Niveau d'un butin ou d'une offre : dans la fourchette du joueur (jusqu'à 14 niveaux sous lui).
function ItemStats.dropLevel(playerLevel: number, rng: () -> number): number
	return ItemStats.snapLevel(playerLevel - math.floor(rng() * 15))
end

function ItemStats.minEquipLevel(itemLevel: number): number
	return math.max(1, itemLevel - ItemStats.EQUIP_MARGIN)
end

function ItemStats.canEquip(playerLevel: number, itemLevel: number): boolean
	return playerLevel >= ItemStats.minEquipLevel(itemLevel)
end

-- Niveau réellement pris en compte : celui de l'objet, bridé au niveau du porteur.
function ItemStats.effectiveLevel(itemLevel: number, playerLevel: number): number
	return math.max(1, math.min(itemLevel, playerLevel))
end

-- Bonus du modèle : 1,00 pour le n°1, 1,25 pour le n°26.
function ItemStats.variantBonus(variant: number): number
	local v = math.clamp(variant, 1, ItemStats.VARIANT_MAX)
	return 1 + ItemStats.VARIANT_BONUS_MAX * (v - 1) / (ItemStats.VARIANT_MAX - 1)
end

function ItemStats.power(level: number, rarity: string, variant: number): number
	return ItemStats.BASE_POWER
		* (1 + ItemStats.LEVEL_GROWTH * (level - 1))
		* (ItemStats.rarityMultiplier[rarity] or 1)
		* ItemStats.variantBonus(variant)
end

-- Puissance affichée pour ce porteur (niveau bridé).
function ItemStats.effectivePower(
	itemLevel: number,
	rarity: string,
	variant: number,
	playerLevel: number
): number
	return ItemStats.power(ItemStats.effectiveLevel(itemLevel, playerLevel), rarity, variant)
end

-- Facteur de dégâts d'une arme : 1 pour un modèle n°1 commun au niveau du porteur.
function ItemStats.damageFactor(
	itemLevel: number,
	rarity: string,
	variant: number,
	playerLevel: number
): number
	local level = ItemStats.effectiveLevel(itemLevel, playerLevel)
	local ratio = (1 + ItemStats.DAMAGE_LEVEL_GROWTH * (level - 1))
		/ (1 + ItemStats.DAMAGE_LEVEL_GROWTH * (math.max(1, playerLevel) - 1))
	return ratio * (ItemStats.rarityMultiplier[rarity] or 1) * ItemStats.variantBonus(variant)
end

function ItemStats.rollMaterialRarity(rng: () -> number): string
	local value = rng()
	local cumulative = 0
	for _, rarity in ItemStats.rarityOrder do
		cumulative += ItemStats.materialRarityWeights[rarity]
		if value < cumulative then
			return rarity
		end
	end
	return "commun"
end

-- Identifiant de matériau avec rareté : "bois_chene" (commun) ou "bois_chene@rare".
function ItemStats.materialKey(id: string, rarity: string?): string
	if rarity == nil or rarity == "commun" then
		return id
	end
	return id .. "@" .. rarity
end

function ItemStats.parseMaterialKey(key: string): (string, string)
	local base, rarity = string.match(key, "^(.-)@(%a+)$")
	if base and rarity and ItemStats.materialRarityWeights[rarity] then
		return base, rarity
	end
	return key, "commun"
end

-- Taille de pile : 50 pour les équipements, 1000 sinon.
function ItemStats.stackSize(isEquipment: boolean): number
	return if isEquipment then ItemStats.EQUIPMENT_STACK else ItemStats.OTHER_STACK
end

-- Découpe `count` exemplaires en piles de `size` (la dernière peut être plus petite).
function ItemStats.splitStacks(count: number, size: number): { number }
	local stacks = {}
	local left = count
	while left > 0 do
		local n = math.min(size, left)
		table.insert(stacks, n)
		left -= n
	end
	return stacks
end

-- Amélioration (+0 à +10) : chaque niveau ajoute 4 % aux statistiques de l'objet.
ItemStats.UPGRADE_STEP = 0.04
ItemStats.UPGRADE_MAX = 10
-- À niveau et rareté égaux, l'objet fabriqué (signé) est meilleur que l'objet trouvé [R69].
ItemStats.CRAFTED_BONUS = 1.1

-- Qualité de la main, 0 à 100 (guide §7.2) : de 0,90 à 1,10 ; 50 ne change rien. Absente : aucun effet.
ItemStats.QUALITY_MIN_FACTOR = 0.90
ItemStats.QUALITY_SPAN = 0.20
function ItemStats.qualityFactor(quality: any): number
	if type(quality) ~= "number" then
		return 1
	end
	return ItemStats.QUALITY_MIN_FACTOR + ItemStats.QUALITY_SPAN * math.clamp(quality, 0, 100) / 100
end

-- Le mot qui précède le chiffre : grossier, honnete, soigne, remarquable, chef.
function ItemStats.qualityWord(quality: number): string
	return if quality < 45
		then "grossier"
		elseif quality < 60 then "honnete"
		elseif quality < 75 then "soigne"
		elseif quality < 90 then "remarquable"
		else "chef"
end

-- Multiplicateur de statistiques propre à cet objet (artisan, amélioration et qualité). L'usure se compte à part
-- (Durability.itemEfficiency).
function ItemStats.itemBonus(item: any): number
	local upgrade = math.clamp(math.floor(tonumber(item.upgrade) or 0), 0, ItemStats.UPGRADE_MAX)
	local crafted = if item.smithName ~= nil then ItemStats.CRAFTED_BONUS else 1
	return crafted * (1 + ItemStats.UPGRADE_STEP * upgrade) * ItemStats.qualityFactor(item.quality)
end

export type StackItem = {
	id: string,
	defId: string,
	itemLevel: number,
	rarity: string,
	damaged: boolean?,
	durability: number?,
	smithName: string?,
	givenName: string?,
	history: { string }?,
	upgrade: number?,
	storyItem: boolean?,
	quality: number?,
}
export type Stack = {
	key: string,
	defId: string,
	itemLevel: number,
	rarity: string,
	count: number,
	ids: { string },
}

-- Ce qui empêche deux objets de même modèle d'être empilés. Un objet nommé, d'histoire ou qui a une
-- histoire reste seul ; un objet signé, amélioré ou usé ne s'empile qu'avec ses pareils.
local function signature(item: StackItem): string
	if item.givenName ~= nil or item.storyItem or (item.history ~= nil and #item.history > 0) then
		return "|u" .. item.id
	end
	local parts = ""
	if item.smithName ~= nil then
		parts ..= "|s" .. item.smithName
	end
	if (item.upgrade or 0) > 0 then
		parts ..= "|+" .. tostring(item.upgrade)
	end
	if item.quality ~= nil then
		parts ..= "|q" .. tostring(item.quality)
	end
	if (item.durability or 100) < 100 then
		parts ..= "|d" .. tostring(item.durability)
	end
	return parts
end

-- Regroupe des équipements identiques (même modèle, niveau, rareté, état) en piles de 50.
function ItemStats.groupItems(items: { StackItem }): { Stack }
	local buckets: { [string]: { StackItem } } = {}
	local order: { string } = {}
	for _, item in items do
		local key =
			`{item.defId}|{item.itemLevel}|{item.rarity}|{if item.damaged then 1 else 0}{signature(
				item
			)}`
		if buckets[key] == nil then
			buckets[key] = {}
			table.insert(order, key)
		end
		table.insert(buckets[key], item)
	end
	table.sort(order)
	local stacks: { Stack } = {}
	for _, key in order do
		local list = buckets[key]
		table.sort(list, function(a, b)
			return a.id < b.id
		end)
		local first = list[1]
		local index = 1
		while index <= #list do
			local ids = {}
			for i = index, math.min(index + ItemStats.EQUIPMENT_STACK - 1, #list) do
				table.insert(ids, list[i].id)
			end
			table.insert(stacks, {
				key = key .. "#" .. #stacks,
				defId = first.defId,
				itemLevel = first.itemLevel,
				rarity = first.rarity,
				count = #ids,
				ids = ids,
			})
			index += ItemStats.EQUIPMENT_STACK
		end
	end
	return stacks
end

return ItemStats
