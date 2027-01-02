--!strict
-- Sertissage de gemmes et enchantements (runes) d'un objet forgé.
-- Règles : 1 à 3 emplacements selon rareté et niveau ; une gemme par type et par objet ; une rune
-- au plus par objet, remplaçable à coût majoré ; bonus de stats plafonné ; aucun échec ne détruit
-- l'objet (un échec coûte seulement les matériaux).
-- Logique pure : les données (shared/data/EnchantData.lua) sont lues ici, le jet de chance est
-- fourni par l'appelant (`rngRoll` dans [0, 1)) et les matériaux sont passés dans `inventory`
-- ({ identifiant -> quantité }), décrémenté seulement quand l'opération est effectivement payée.

local DataSchema = if script ~= nil
	then require(script.Parent.DataSchema)
	else (require :: any)("./DataSchema")
local EnchantData = (require :: any)(
	if game ~= nil
		then game:GetService("ReplicatedStorage")
			:WaitForChild("Shared")
			:WaitForChild("data")
			:WaitForChild("EnchantData")
		else "../data/EnchantData"
)

export type Socket = { id: string, tier: number }
export type Enchant = { id: string, tier: number }

-- Objet forgé (voir Forge.Item) enrichi de ses emplacements et de son enchantement.
export type Item = {
	defId: string,
	itemLevel: number,
	rarity: string,
	power: number,
	damaged: boolean,
	sockets: { Socket }?,
	enchant: Enchant?,
	enchantPity: number?,
}

export type Inventory = { [string]: number }
export type Cost = { { id: string, count: number } }

export type Result = {
	ok: boolean,
	reason: string?,
	item: Item?,
	-- Renseignés par apply : succès, tier tiré, matériaux consommés.
	success: boolean?,
	tier: number?,
	consumed: Cost?,
	-- Renseigné par unsocket : matériaux rendus.
	refund: Cost?,
}

local Enchanting = {}

local gemsById: { [string]: any } = {}
for _, gem in EnchantData.gems do
	gemsById[gem.id] = gem
end
local runesById: { [string]: any } = {}
for _, rune in EnchantData.runes do
	runesById[rune.id] = rune
end

local TIER_COUNT = #EnchantData.tiers

local function fail(reason: string): Result
	return { ok = false, reason = reason }
end

-- Un tier est un entier de 1 à TIER_COUNT ; NaN et les décimales sont refusés.
local function validTier(tier: any): boolean
	return type(tier) == "number" and tier >= 1 and tier <= TIER_COUNT and tier == math.floor(tier)
end

local function tierMultiplier(tier: number): number
	return EnchantData.tiers[tier].multiplier
end

-- Copie superficielle d'un objet : l'objet d'origine n'est jamais modifié.
local function copyItem(item: Item): Item
	local copy: Item = table.clone(item)
	if item.sockets then
		local sockets: { Socket } = {}
		for index, socket in item.sockets do
			sockets[index] = { id = socket.id, tier = socket.tier }
		end
		copy.sockets = sockets
	end
	return copy
end

-- Coût effectif : chaque quantité est multipliée puis arrondie au-dessus (jamais moins de 1).
local function scaledCost(cost: Cost, multiplier: number): Cost
	local list = {}
	for _, line in cost do
		table.insert(
			list,
			{ id = line.id, count = math.max(1, math.ceil(line.count * multiplier)) }
		)
	end
	return list
end

-- Vrai si l'inventaire couvre tout le coût. Ne modifie rien.
local function canAfford(inventory: Inventory, cost: Cost): boolean
	for _, line in cost do
		if (inventory[line.id] or 0) < line.count then
			return false
		end
	end
	return true
end

-- Débite le coût ; à n'appeler qu'après canAfford.
local function pay(inventory: Inventory, cost: Cost)
	for _, line in cost do
		inventory[line.id] = (inventory[line.id] or 0) - line.count
	end
end

-- Nombre d'emplacements d'un objet : base selon la rareté, +1 à partir du niveau de bonus, plafonné.
function Enchanting.slotsFor(item: Item): number
	local base = EnchantData.slots.rarityBase[item.rarity] or 1
	local bonus = if item.itemLevel >= EnchantData.slots.bonusFromLevel then 1 else 0
	return math.min(EnchantData.slots.max, base + bonus)
end

function Enchanting.findGem(id: string): any?
	return gemsById[id]
end

function Enchanting.findRune(id: string): any?
	return runesById[id]
end

-- Sertit une gemme dans le premier emplacement libre. Consomme la gemme et le coût de sertissage.
-- `gem` = { id, tier? } ; tier absent = 1.
function Enchanting.socket(
	item: Item,
	gem: { id: string, tier: number? },
	inventory: Inventory
): Result
	if item.damaged then
		return fail("damaged_item")
	end
	local entry = gemsById[gem.id]
	if entry == nil then
		return fail("unknown_gem")
	end
	local tier = gem.tier or 1
	if not validTier(tier) then
		return fail("invalid_tier")
	end
	local sockets: { Socket } = item.sockets or {}
	if #sockets >= Enchanting.slotsFor(item) then
		return fail("no_free_slot")
	end
	for _, socket in sockets do
		if socket.id == gem.id then
			return fail("duplicate_gem")
		end
	end
	-- La gemme elle-même est consommée, en plus du coût de sertissage.
	local needed: Cost = { { id = gem.id, count = 1 } }
	for _, line in entry.cost do
		table.insert(needed, { id = line.id, count = line.count })
	end
	if not canAfford(inventory, needed) then
		return fail("missing_materials")
	end
	pay(inventory, needed)

	local copy = copyItem(item)
	local list: { Socket } = copy.sockets or {}
	table.insert(list, { id = gem.id, tier = tier })
	copy.sockets = list
	return { ok = true, item = copy, consumed = needed }
end

-- Retire la gemme du `slot` (index de 1 à n). La gemme est perdue ; une partie du coût de
-- sertissage revient (au moins 1 exemplaire par matériau) dans l'inventaire.
function Enchanting.unsocket(item: Item, slot: number, inventory: Inventory): Result
	local sockets = item.sockets or {}
	if type(slot) ~= "number" or slot ~= math.floor(slot) or slot < 1 or slot > #sockets then
		return fail("invalid_slot")
	end
	local gem = gemsById[sockets[slot].id]
	local refund: Cost = {}
	if gem ~= nil then
		for _, line in gem.cost do
			local back = math.max(1, math.floor(line.count * EnchantData.unsocketRefund))
			if (inventory[line.id] or 0) + back > DataSchema.LIMITS.counter then
				return fail("stack_full")
			end
		end
		for _, line in gem.cost do
			local back = math.max(1, math.floor(line.count * EnchantData.unsocketRefund))
			table.insert(refund, { id = line.id, count = back })
			inventory[line.id] = (inventory[line.id] or 0) + back
		end
	end
	local copy = copyItem(item)
	table.remove(copy.sockets :: { Socket }, slot)
	return { ok = true, item = copy, refund = refund }
end

-- Chance de réussite d'une rune pour un objet ayant déjà échoué `pity` fois de suite.
function Enchanting.chanceFor(rune: any, pity: number): number
	local failures = math.max(0, math.floor(pity))
	return math.min(EnchantData.pity.cap, rune.chance + EnchantData.pity.step * failures)
end

-- Tier tiré à partir du jet normalisé `x` dans [0, 1) (les poids des tiers somment à 1).
local function tierFromRoll(x: number): number
	local cumulative = 0
	for index, tier in EnchantData.tiers do
		cumulative += tier.weight
		if x < cumulative then
			return index
		end
	end
	return TIER_COUNT
end

-- Pose une rune. Le coût est payé à chaque tentative (remplacement compris) ; un échec ne change
-- pas l'enchantement existant et augmente seulement la pitié. Un succès tire un tier : le même jet
-- sert à la réussite (rngRoll < chance) puis au tier (rngRoll / chance, réparti par les poids).
function Enchanting.apply(
	item: Item,
	enchantId: string,
	rngRoll: number,
	inventory: Inventory
): Result
	local rune = runesById[enchantId]
	if rune == nil then
		return fail("unknown_enchant")
	end
	if item.damaged then
		return fail("damaged_item")
	end
	if item.enchant and item.enchant.id == enchantId then
		return fail("already_enchanted")
	end
	if type(rngRoll) ~= "number" or rngRoll ~= rngRoll or rngRoll < 0 or rngRoll >= 1 then
		return fail("invalid_roll")
	end

	local replacing = item.enchant ~= nil
	local cost = scaledCost(rune.cost, if replacing then EnchantData.replaceCostMultiplier else 1)
	if not canAfford(inventory, cost) then
		return fail("missing_materials")
	end
	pay(inventory, cost)

	local pity = math.max(0, math.floor(item.enchantPity or 0))
	local chance = Enchanting.chanceFor(rune, pity)
	local copy = copyItem(item)
	if rngRoll >= chance then
		copy.enchantPity = pity + 1
		return { ok = true, item = copy, success = false, consumed = cost }
	end

	local tier = tierFromRoll(rngRoll / chance)
	copy.enchant = { id = enchantId, tier = tier }
	copy.enchantPity = 0
	return { ok = true, item = copy, success = true, tier = tier, consumed = cost }
end

-- Bonus de stats de l'objet : { nom de stat -> fraction de la valeur de base }, somme des gemmes
-- et de la rune, plafonnée à EnchantData.maxStatBonus pour chaque stat. Entrées inconnues ignorées.
function Enchanting.statBonus(item: Item): { [string]: number }
	local totals: { [string]: number } = {}
	local sockets: { Socket } = item.sockets or {}
	for _, socket in sockets do
		local gem = gemsById[socket.id]
		if gem ~= nil and validTier(socket.tier) then
			totals[gem.stat] = (totals[gem.stat] or 0) + gem.amount * tierMultiplier(socket.tier)
		end
	end
	if item.enchant ~= nil then
		local rune = runesById[item.enchant.id]
		if rune ~= nil and validTier(item.enchant.tier) then
			totals[rune.stat] = (totals[rune.stat] or 0)
				+ rune.amount * tierMultiplier(item.enchant.tier)
		end
	end
	for stat, value in totals do
		totals[stat] = math.min(value, EnchantData.maxStatBonus)
	end
	return totals
end

return Enchanting
