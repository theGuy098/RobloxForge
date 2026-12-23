--!strict
-- Profil visuel et ultime de chaque arme, calculés de façon déterministe à partir du catalogue.

local Themes = require("../../data/combat/Themes")
local Bricks = require("../../data/combat/Bricks")
local Categories = require("../../data/combat/Categories")
local Balance = require("../../data/combat/Balance")
local WeaponCatalog = require("../../data/WeaponCatalog")

export type Profile = {
	id: string,
	theme: string,
	primary: { number },
	secondary: { number },
	glow: { number },
	trail: string,
	arc: string,
	impact: string,
	sounds: string,
	passive: string?,
	speed: number,
	scale: number,
}
export type Ultimate = {
	id: string,
	name: string,
	steps: { { brick: string, params: { [string]: any }, speedMult: number? } },
	vfxTheme: string,
	cooldownKey: string,
}

local Profiles = {}

local RANK = { commun = 1, rare = 2, epique = 3, legendaire = 4 } :: { [string]: number }

-- Générateur pseudo-aléatoire stable (FNV-1a puis xorshift), identique serveur et client.
local function seeded(text: string): (number, number) -> number
	local hash = 2166136261
	for i = 1, #text do
		hash = bit32.bxor(hash, string.byte(text, i))
		hash = (hash * 403 + bit32.lshift(hash, 24)) % 4294967296
	end
	local state = if hash == 0 then 1 else hash
	return function(low: number, high: number): number
		state = bit32.bxor(state, bit32.lshift(state, 13))
		state = bit32.bxor(state, bit32.rshift(state, 17))
		state = bit32.bxor(state, bit32.lshift(state, 5))
		return low + (state % 10000) / 10000 * (high - low)
	end
end

local byId: { [string]: WeaponCatalog.Weapon } = {}
for _, weapon in WeaponCatalog.weapons do
	byId[weapon.id] = weapon
end

local function themeOf(weapon: WeaponCatalog.Weapon): string
	if Themes.elemental[weapon.category] then
		return Themes.byCategory[weapon.category]
	end
	local name = weapon.name .. " "
	for _, entry in Themes.keywords do
		for _, word in entry.words do
			-- Mot entier ou début de mot, pour que « If » ne trouve pas « Griffe ».
			if
				string.find(" " .. name, " " .. word, 1, true)
				or string.find(name, "-" .. word, 1, true)
				or string.find(name, "'" .. word, 1, true)
			then
				return entry.theme
			end
		end
	end
	return Themes.byCategory[weapon.category] or "acier"
end

local function tint(color: { number }, shift: number, warmth: number): { number }
	return {
		math.clamp(math.floor(color[1] + shift + warmth), 0, 255),
		math.clamp(math.floor(color[2] + shift), 0, 255),
		math.clamp(math.floor(color[3] + shift - warmth), 0, 255),
	}
end

local profileCache: { [string]: Profile } = {}

function Profiles.get(weaponId: string?, categoryId: string?): Profile
	local id = weaponId or ""
	-- Sans arme connue, le profil dépend de la catégorie : elle fait partie de la clé.
	local cacheKey = if byId[id] then id else id .. "|" .. (categoryId or "")
	local cached = profileCache[cacheKey]
	if cached then
		return cached
	end
	local weapon = byId[id]
	local category = if weapon then weapon.category else Categories.get(categoryId).id
	local override: { [string]: any } = Themes.overrides[id] or {}
	local themeName = override.theme
		or (if weapon then themeOf(weapon) else Themes.byCategory[category])
	local theme = Themes.list[themeName]
	local random = seeded(id .. category)
	local rank = RANK[if weapon then weapon.rarity else "commun"] or 1
	local speed = random(0.96, 1.04)
	local name = if weapon then weapon.name else ""
	if
		string.find(name, "Lourd", 1, true)
		or string.find(name, "Massif", 1, true)
		or string.find(name, "Plomb", 1, true)
	then
		speed = 0.92
	elseif
		string.find(name, "Vent", 1, true)
		or string.find(name, "Vive", 1, true)
		or string.find(name, "Souffle", 1, true)
	then
		speed = 1.08
	end
	local shift, warmth = random(-18, 18), random(-14, 14)
	local profile: Profile = {
		id = id,
		theme = themeName,
		primary = tint(theme.primary, shift, warmth),
		secondary = tint(theme.secondary, shift * 0.5, warmth),
		glow = tint(theme.glow, shift * 0.25, warmth * 0.5),
		trail = override.trail or (if random(0, 1) < 0.75
			then theme.trail
			else ({ "fine", "large", "double" })[math.floor(random(1, 3.999))]),
		arc = override.arc or (if random(0, 1) < 0.75
			then theme.arc
			else ({ "net", "dechire", "onde", "eclats" })[math.floor(random(1, 4.999))]),
		impact = theme.impact,
		sounds = theme.sounds,
		passive = if rank >= 3 then theme.passive else nil,
		speed = math.clamp(
			override.speed or math.floor(speed * 100 + 0.5) / 100,
			Balance.speed.min,
			Balance.speed.max
		),
		scale = math.clamp(
			override.scale
				or math.floor((0.88 + rank * 0.055 + random(-0.04, 0.04)) * 100 + 0.5) / 100,
			Balance.scale.min,
			Balance.scale.max
		),
	}
	profileCache[cacheKey] = profile
	return profile
end

-- Briques d'ouverture puis de conclusion, par famille.
local OPENERS = {
	melee = { "dash_slash", "rising", "flurry", "charged_strike", "pierce" },
	bow = { "volley", "backflip_shot", "spin_shot", "kneel_shot", "ground_shot" },
	crossbow = { "volley", "backflip_shot", "spin_shot", "kneel_shot", "ground_shot" },
	staff = { "bolt", "channel", "leap_cast", "whirl" },
} :: { [string]: { string } }
local FINISHERS = {
	melee = { "leap_slam", "whirlwind", "wave" },
	bow = { "rain", "charged_shot", "fan_shot" },
	crossbow = { "rain", "charged_shot", "fan_shot" },
	staff = { "nova", "meteor", "beam", "summon" },
} :: { [string]: { string } }

-- Le nom de l'arme oriente le choix des briques.
local FLAVOURS = {
	{
		words = { "Tempête", "Vrille", "Chaîne", "Bourrasque" },
		melee = "whirlwind",
		ranged = "spin_shot",
		staff = "whirl",
	},
	{
		words = { "Pique", "Estoc", "Aiguille", "Perçant", "Traverse" },
		melee = "pierce",
		ranged = "kneel_shot",
		staff = "bolt",
	},
	{
		words = { "Marteau", "Verdict", "Justice", "Juge", "Tonnerre" },
		melee = "leap_slam",
		ranged = "rain",
		staff = "meteor",
	},
}

local TITLES = {
	"Jugement",
	"Rupture",
	"Déchaînement",
	"Apogée",
	"Serment",
	"Fracas",
	"Éveil",
	"Dernier souffle",
}

local function quantize(value: number, low: number, high: number): number
	if high - low >= 8 then
		return math.floor(value + 0.5)
	end
	return math.floor(value * 20 + 0.5) / 20
end

local function paramsFor(brick: string, random: (number, number) -> number): { [string]: any }
	local params: { [string]: any } = {}
	local fields = {}
	for field in Bricks.bounds[brick] do
		table.insert(fields, field)
	end
	table.sort(fields)
	for _, field in fields do
		local bound = Bricks.bounds[brick][field]
		if type(bound) == "table" then
			local value = quantize(random(bound[1], bound[2]), bound[1], bound[2])
			if
				field == "count"
				or field == "turns"
				or field == "ticks"
				or field == "arcs"
				or field == "fissures"
			then
				value = math.floor(value + 0.5)
			end
			params[field] = value
		else
			params[field] = random(0, 1) < 0.5
		end
	end
	return params
end

local function signature(category: string, steps: { any }): string
	local text = category
	for _, step in steps do
		text ..= "/" .. step.brick
		local fields = {}
		for field in step.params do
			table.insert(fields, field)
		end
		table.sort(fields)
		for _, field in fields do
			text ..= "," .. tostring(step.params[field])
		end
	end
	return text
end

local ultimates: { [string]: Ultimate }? = nil

local function compose(weapon: WeaponCatalog.Weapon, salt: number): Ultimate
	local category = Categories.get(weapon.category)
	local family = category.moveset.family
	local random = seeded(weapon.id .. "ult" .. salt)
	local rank = RANK[weapon.rarity] or 1
	local count = if rank >= 4
		then 3
		elseif rank >= 2 then 2
		else (if random(0, 1) < 0.5 then 1 else 2)
	if rank == 3 then
		count = if random(0, 1) < 0.5 then 2 else 3
	end
	local flavour: string? = nil
	for _, entry in FLAVOURS do
		for _, word in entry.words do
			if string.find(weapon.name, word, 1, true) then
				flavour = if family == "melee"
					then entry.melee
					elseif family == "staff" then entry.staff
					else entry.ranged
			end
		end
	end
	local function pick(list: { string }, avoid: { [string]: boolean }): string
		local start = math.floor(random(1, #list + 0.999))
		for i = 0, #list - 1 do
			local name = list[(start + i - 1) % #list + 1]
			if not avoid[name] then
				return name
			end
		end
		return list[1]
	end
	local used: { [string]: boolean } = {}
	local names = {}
	for i = 1, count do
		local list = if i == count then FINISHERS[family] else OPENERS[family]
		local name = pick(list, used)
		if flavour and not used[flavour] and table.find(list, flavour) then
			name = flavour
		end
		used[name] = true
		table.insert(names, name)
	end
	local steps = {}
	for i, name in names do
		steps[i] = { brick = name, params = paramsFor(name, random), speedMult = 1 }
	end
	return {
		id = weapon.id .. ".ult",
		name = TITLES[math.floor(random(1, #TITLES + 0.999))] .. " : " .. weapon.name,
		steps = steps,
		vfxTheme = themeOf(weapon),
		cooldownKey = "ultimate",
	}
end

-- Tous les ultimes, calculés ensemble pour garantir qu'aucun n'est le double d'un autre.
local function build(): { [string]: Ultimate }
	local all: { [string]: Ultimate } = {}
	local seen: { [string]: boolean } = {}
	for _, weapon in WeaponCatalog.weapons do
		local ultimate
		for salt = 0, 40 do
			ultimate = compose(weapon, salt)
			local key = signature(weapon.category, ultimate.steps)
			if not seen[key] then
				seen[key] = true
				break
			end
		end
		all[weapon.id] = ultimate :: Ultimate
	end
	return all
end

function Profiles.ultimate(weaponId: string?, categoryId: string?): Ultimate
	local all = ultimates or build()
	ultimates = all
	local found = all[weaponId or ""]
	if found then
		return found
	end
	local category = Categories.get(categoryId).id
	return all[category .. "_001"]
end

function Profiles.weapon(weaponId: string): WeaponCatalog.Weapon?
	return byId[weaponId]
end

Profiles.signature = signature

return Profiles
