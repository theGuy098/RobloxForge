--!strict
-- Boutiques des PNJ (logique pure) : composition du stock d'un marchand pour un jour donné, limites
-- d'achat PERSONNELLES qui se renouvellent chaque jour. Aucun accès aux données du jeu : tout est injecté
-- (voir shared/data/ShopData et le contexte construit par ShopService).

local Loot = require("./Loot")
local Smithing = require("./Smithing")

local Shop = {}

export type Offer = {
	id: string,
	kind: string, -- consumable | material | armor | weapon
	ref: string, -- identifiant de l'objet (consommable, matériau, armure ou arme)
	price: number,
	limit: number, -- achats permis par jour pour un joueur
	rarity: string?,
	itemLevel: number?,
	rotating: boolean,
}

export type Context = {
	data: any, -- ShopData
	consumables: { any },
	materials: { { id: string, level: number, family: string } },
	weapons: { any },
	categories: { string },
	armor: { any },
	priceMultiplier: { [string]: number },
	materialValue: (string) -> number,
}

local DAY = 86400

function Shop.dayNumber(now: number): number
	return math.floor(now / DAY)
end

function Shop.secondsToRestock(now: number): number
	return DAY - (now % DAY)
end

-- Générateur déterministe (LCG) : même graine, mêmes tirages, sur tous les serveurs.
local function seeded(text: string): () -> number
	-- FNV-1a exact sur 32 bits (le produit par 16777619 est découpé pour rester entier).
	local hash = 2166136261
	for i = 1, #text do
		hash = bit32.bxor(hash, string.byte(text, i))
		hash = ((hash % 256) * 16777216 + hash * 403) % 4294967296
	end
	local state = hash % 2147483646 + 1
	local function step(): number
		state = (state * 48271) % 2147483647
		return state / 2147483647
	end
	for _ = 1, 8 do
		step()
	end
	return step
end
Shop.seeded = seeded

local function pick<T>(list: { T }, rng: () -> number): T
	return list[1 + math.floor(rng() * #list) % #list]
end

-- Profil d'un marchand : mots du nom, sinon tirage pondéré par l'identifiant (stable).
function Shop.profile(data: any, npcId: string, name: string): string
	for _, entry in data.keywords do
		if string.find(name, entry[1], 1, true) then
			return entry[2]
		end
	end
	local total = 0
	for _, entry in data.randomProfiles do
		total += entry[2]
	end
	local roll = seeded("profil:" .. npcId)() * total
	for _, entry in data.randomProfiles do
		roll -= entry[2]
		if roll <= 0 then
			return entry[1]
		end
	end
	return "general"
end

local function matchesPool(consumable: any, pool: string?, data: any, level: number): boolean
	if consumable.price > data.cheapPrice + level * 45 then
		return false
	end
	if pool == "cheap" then
		return consumable.price <= data.cheapPrice
	elseif pool == "heal" then
		return data.foodIds[consumable.id] ~= true
	elseif pool == "food" then
		return data.foodIds[consumable.id] == true
	end
	return true
end

local function materialMatches(material: any, pool: string?, level: number): boolean
	if material.level > math.ceil(level / 12) + 1 then
		return false
	end
	if pool == nil or pool == "any" then
		return true
	elseif pool == "basic" then
		return material.level <= 2
	end
	return material.family == pool
		or (pool == "metal" and (material.family == "metal" or material.family == "minerai"))
end

-- Offres d'un marchand pour `day` : `level` = niveau de la région (monstres du lieu).
function Shop.offers(
	ctx: Context,
	npcId: string,
	name: string,
	level: number,
	day: number
): { Offer }
	local data = ctx.data
	local profile = data.profiles[Shop.profile(data, npcId, name)]
	local out: { Offer } = {}
	local taken: { [string]: boolean } = {}
	local itemLevel = Loot.itemLevel(level)

	local function limitFor(kind: string, rng: () -> number): number
		local range = data.limits[kind]
		return range[1] + math.floor(rng() * (range[2] - range[1] + 1))
	end

	local function add(spec: any, rotating: boolean, rng: () -> number, limitRng: () -> number)
		local offer: any = nil
		for _ = 1, 12 do -- quelques essais pour éviter les doublons
			if spec.kind == "consumable" then
				local list = {}
				for _, consumable in ctx.consumables do
					if matchesPool(consumable, spec.pool, data, level) then
						table.insert(list, consumable)
					end
				end
				if #list > 0 then
					local item = pick(list, rng)
					offer = {
						id = "c:" .. item.id,
						kind = "consumable",
						ref = item.id,
						price = item.price,
					}
				end
			elseif spec.kind == "material" then
				local list = {}
				for _, material in ctx.materials do
					if materialMatches(material, spec.pool, level) then
						table.insert(list, material)
					end
				end
				if #list > 0 then
					local item = pick(list, rng)
					offer = {
						id = "m:" .. item.id,
						kind = "material",
						ref = item.id,
						price = math.max(
							1,
							math.floor(ctx.materialValue(item.id) * data.materialMarkup)
						),
					}
				end
			elseif spec.kind == "armor" then
				local slots = { "casque", "plastron", "bottes" }
				local target = math.max(1, itemLevel + math.floor(rng() * 5) - 2)
				local piece =
					Smithing.pickArmor(ctx.armor, pick(slots, rng), spec.material, target, rng)
				if piece then
					local rarity = if spec.tier == "rare" then "rare" else "commun"
					offer = {
						id = "a:" .. piece.id .. ":" .. rarity,
						kind = "armor",
						ref = piece.id,
						rarity = rarity,
						itemLevel = piece.level,
						price = math.floor(piece.price * (ctx.priceMultiplier[rarity] or 1)),
					}
				end
			else
				local category = pick(ctx.categories, rng)
				local rarity = if spec.tier == "rare" then "rare" else "commun"
				local target = math.max(1, itemLevel + math.floor(rng() * 3) - 1)
				local weapon = Smithing.pickWeapon(ctx.weapons, category, rarity, target)
					or Smithing.pickWeapon(ctx.weapons, category, "commun", target)
				if weapon then
					offer = {
						id = "w:" .. weapon.id,
						kind = "weapon",
						ref = weapon.id,
						rarity = weapon.rarity,
						itemLevel = weapon.itemLevel,
						price = math.floor(
							Smithing.price(weapon.itemLevel)
								* (ctx.priceMultiplier[weapon.rarity] or 1)
						),
					}
				end
			end
			if offer and not taken[offer.id] then
				break
			end
			offer = nil
		end
		if offer then
			taken[offer.id] = true
			offer.rotating = rotating
			offer.limit = limitFor(offer.kind, limitRng)
			if offer.kind == "armor" or offer.kind == "weapon" then
				offer.limit = math.max(1, offer.limit)
			end
			table.insert(out, offer)
		end
	end

	-- Offres fixes : graine = le marchand seul. La limite, elle, varie chaque jour.
	local fixedRng = seeded("fixe:" .. npcId)
	local limitRng = seeded(`limite:{npcId}:{day}`)
	for _, spec in profile.fixed do
		for _ = 1, spec.count do
			add(spec, false, fixedRng, limitRng)
		end
	end
	-- Spécialités : deux offres propres à ce marchand (type et objet tirés de son identifiant).
	local kinds = { "weapon", "armor", "material", "consumable", "armor", "weapon" }
	for _ = 1, 2 do
		add({ kind = pick(kinds, fixedRng), pool = "any" }, false, fixedRng, limitRng)
	end
	-- Offres tournantes : graine = le marchand et le jour.
	local dayRng = seeded(`jour:{npcId}:{day}`)
	for _, spec in profile.rotating do
		for _ = 1, spec.count do
			add(spec, true, dayRng, limitRng)
		end
	end
	return out
end

-- Achats déjà faits aujourd'hui pour cette offre (0 si le jour a changé).
function Shop.bought(
	buys: { [string]: { day: number, count: number } }?,
	key: string,
	day: number
): number
	local entry = if buys then buys[key] else nil
	return if entry and entry.day == day then entry.count else 0
end

function Shop.key(npcId: string, offerId: string): string
	return npcId .. "|" .. offerId
end

-- Enregistre un achat ; renvoie le nouveau total du jour. Purge les entrées périmées.
function Shop.record(
	buys: { [string]: { day: number, count: number } },
	key: string,
	day: number,
	count: number
): number
	for k, entry in buys do
		if entry.day < day then
			buys[k] = nil
		end
	end
	local total = Shop.bought(buys, key, day) + count
	buys[key] = { day = day, count = total }
	return total
end

return Shop
