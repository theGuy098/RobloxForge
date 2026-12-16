--!strict
-- Compose l'apparence d'un PNJ à partir des pièces interchangeables de shared/data/NpcModules
-- (format décrit dans son en-tête). Logique pure et déterministe selon l'identifiant : même PNJ,
-- même apparence d'une session à l'autre.

local NpcComposer = {}

export type Build = { id: string, width: number, depth: number, height: number }
export type Composition = {
	sex: string,
	build: Build,
	face: any,
	hair: any?,
	beard: any?,
	outfit: any,
	hat: any?,
	accessory: any?,
	skin: { number },
	hairColor: { number },
	eyeColor: { number },
	fabric: any,
}
export type Person = { id: string, job: string, sex: string? }

-- Corpulences utilisées tant que NpcModules.builds est vide.
NpcComposer.defaultBuilds = {
	{ id = "moyen", width = 1, depth = 1, height = 1 },
	{ id = "mince", width = 0.84, depth = 0.86, height = 1 },
	{ id = "elance", width = 0.88, depth = 0.9, height = 1.09 },
	{ id = "menu", width = 0.82, depth = 0.86, height = 0.9 },
	{ id = "petit", width = 0.96, depth = 0.96, height = 0.89 },
	{ id = "trapu", width = 1.17, depth = 1.14, height = 0.92 },
	{ id = "costaud", width = 1.2, depth = 1.12, height = 1.05 },
	{ id = "rond", width = 1.22, depth = 1.36, height = 0.96 },
	{ id = "colosse", width = 1.16, depth = 1.16, height = 1.11 },
} :: { Build }

local BEARD_PERCENT = 45

local function randomFor(key: string): (number) -> number
	local h = 5381
	for i = 1, #key do
		h = (h * 33 + string.byte(key, i)) % 2147483647
	end
	local state = h % 2147483646 + 1
	local function step(): number
		state = (state * 48271) % 2147483647
		return state
	end
	for _ = 1, 5 do
		step()
	end
	return function(count: number): number
		return 1 + math.floor(step() / 2147483647 * count)
	end
end

-- Corpulence d'un PNJ ; toujours définie, même sans aucune pièce importée.
function NpcComposer.buildFor(builds: { Build }?, npcId: string): Build
	local list = if builds ~= nil and #builds > 0 then builds else NpcComposer.defaultBuilds
	return list[randomFor(npcId .. ":corpulence")(#list)]
end

-- Facteurs d'échelle (x, y, z) d'un membre R15 pour une corpulence. La tête reste proportionnée,
-- les membres s'élargissent un peu moins que le buste.
function NpcComposer.limbScale(build: Build, limb: string): (number, number, number)
	local w, d, h = build.width - 1, build.depth - 1, build.height
	if limb == "Head" then
		local k = 1 + (h - 1) * 0.35 + w * 0.15
		return k, k, k
	elseif string.find(limb, "Torso") ~= nil then
		return 1 + w, h, 1 + d
	elseif string.find(limb, "Leg") ~= nil or string.find(limb, "Foot") ~= nil then
		return 1 + w * 0.85, h, 1 + d * 0.6
	end
	return 1 + w * 0.7, h, 1 + d * 0.6
end

local function fits(entry: any, sex: string): boolean
	return entry.sex == nil or entry.sex == "tous" or entry.sex == sex
end

local function filter(list: { any }?, keep: (any) -> boolean): { any }
	local result = {}
	local source: { any } = list or {}
	for _, entry in source do
		if keep(entry) then
			table.insert(result, entry)
		end
	end
	return result
end

local function isCivil(entry: any): boolean
	return entry.jobs == nil or #entry.jobs == 0
end

-- Pièces réservées au métier, et pièces civiles.
local function byJob(list: { any }?, job: string, sex: string): ({ any }, { any })
	local own = filter(list, function(entry)
		return fits(entry, sex) and entry.jobs ~= nil and table.find(entry.jobs, job) ~= nil
	end)
	local civil = filter(list, function(entry)
		return fits(entry, sex) and isCivil(entry)
	end)
	return own, civil
end

local function isGrey(color: { number }): boolean
	local high = math.max(color[1], color[2], color[3])
	local low = math.min(color[1], color[2], color[3])
	return high >= 100 and high - low <= 30
end

local function compose(
	modules: any,
	npcId: string,
	job: string,
	sex: string?,
	attempt: number
): Composition?
	local key = if attempt == 0 then npcId else `{npcId}#{attempt}`
	local random = randomFor(key .. ":pieces")
	local function pick(list: { any }): any
		if #list == 0 then
			return nil
		end
		return list[random(#list)]
	end
	local function chance(percent: number): boolean
		return random(100) <= percent
	end

	local gender = sex or (if randomFor(npcId .. ":sexe")(2) == 1 then "femme" else "homme")
	local face = pick(filter(modules.faces, function(entry)
		return fits(entry, gender)
	end))
	local ownOutfits, civilOutfits = byJob(modules.outfits, job, gender)
	local outfit = pick(if #ownOutfits > 0 then ownOutfits else civilOutfits)
	local skin = pick(modules.skins or {})
	local eyeColor = pick(modules.eyeColors or {})
	local fabric = pick(modules.fabrics or {})
	local hairColors: { any } = modules.hairColors or {}
	if face == nil or outfit == nil or skin == nil or eyeColor == nil or fabric == nil then
		return nil
	end

	-- Cheveux gris ou blancs : fréquents chez les visages âgés, rares ailleurs.
	local wantGrey = chance(if face.age == "age" then 85 elseif face.age == "jeune" then 0 else 6)
	local matching = filter(hairColors, function(color)
		return isGrey(color) == wantGrey
	end)
	local hairColor = pick(if #matching > 0 then matching else hairColors)
	if hairColor == nil then
		return nil
	end

	local hair = pick(filter(modules.hairs, function(entry)
		return fits(entry, gender)
	end))
	local beard = nil
	if gender == "homme" and chance(BEARD_PERCENT) then
		beard = pick(modules.beards or {})
	end

	-- Un métier avec sa coiffe ou son objet le porte presque toujours.
	local ownHats, civilHats = byJob(modules.hats, job, gender)
	local hat = nil
	if #ownHats > 0 and chance(90) then
		hat = pick(ownHats)
	elseif #ownHats == 0 and chance(30) then
		hat = pick(civilHats)
	end
	local ownItems, civilItems = byJob(modules.accessories, job, gender)
	local accessory = nil
	if #ownItems > 0 and chance(90) then
		accessory = pick(ownItems)
	elseif #ownItems == 0 and chance(30) then
		accessory = pick(civilItems)
	end
	if hat ~= nil and hat.hidesHair then
		hair = nil
	end

	return {
		sex = gender,
		build = NpcComposer.buildFor(modules.builds, key),
		face = face,
		hair = hair,
		beard = beard,
		outfit = outfit,
		hat = hat,
		accessory = accessory,
		skin = skin,
		hairColor = hairColor,
		eyeColor = eyeColor,
		fabric = fabric,
	}
end

-- Renvoie nil tant que les pièces indispensables (visage, tenue, couleurs) manquent.
-- `sex` : "femme" ou "homme" ; tiré de l'identifiant s'il est absent.
function NpcComposer.compose(modules: any, npcId: string, job: string, sex: string?): Composition?
	return compose(modules, npcId, job, sex, 0)
end

-- Ce qui distingue visiblement deux PNJ.
function NpcComposer.signature(c: Composition): string
	local function id(entry: any?): string
		return if entry then entry.id else "-"
	end
	return table.concat({
		c.sex,
		c.build.id,
		id(c.face),
		id(c.hair),
		id(c.beard),
		id(c.outfit),
		id(c.hat),
		id(c.accessory),
		table.concat(c.skin, ","),
		table.concat(c.hairColor, ","),
		c.fabric.id,
	}, "|")
end

-- Tous les PNJ d'un même lieu, sans combinaison répétée (tant que les pièces le permettent).
-- Le résultat ne dépend pas de l'ordre de la liste.
function NpcComposer.composePlace(modules: any, people: { Person }): { [string]: Composition }
	local ordered = table.clone(people)
	table.sort(ordered, function(a, b)
		return a.id < b.id
	end)
	local used: { [string]: boolean } = {}
	local result: { [string]: Composition } = {}
	for _, person in ordered do
		for attempt = 0, 20 do
			local c = compose(modules, person.id, person.job, person.sex, attempt)
			if c == nil then
				break
			end
			local key = NpcComposer.signature(c)
			if not used[key] or attempt == 20 then
				used[key] = true
				result[person.id] = c
				break
			end
		end
	end
	return result
end

return NpcComposer
