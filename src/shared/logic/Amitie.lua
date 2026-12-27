--!strict
-- Amitié avec les habitants (PD §18.4). Ce n'est pas une jauge : un palier s'ouvre quand on a vécu certaines
-- choses avec quelqu'un (des jours où l'on s'est parlé, un cadeau juste, une aide, un moment partagé), et il
-- s'ouvre par une scène, jamais tout seul. Logique pure ; les personnes et leurs goûts sont injectés par le
-- serveur (src/server/amitie/AmitieData), pour qu'aucun joueur ne puisse les lire d'avance.
--
-- Écrit `data.friendship[pnj]` (palier, schéma) et `data.reputation[ville].people[pnj]` (souvenirs).

local Reputation = (require :: any)(
	if game ~= nil then script.Parent.Reputation else "./Reputation"
)

local Amitie = {}

export type Memory = {
	talks: number, -- jours où l'on s'est parlé
	talkDay: number,
	giftDay: number,
	gifts: { [string]: boolean }, -- cadeaux qui ont touché juste
	last: string?, -- le dernier d'entre eux
	aide: boolean, -- tu as fait quelque chose pour cette personne
	moment: boolean, -- vous avez vécu ce qui compte pour elle, le même jour
	tier: number,
}

local MAX_TALKS = 1000

local function int(value: any, default: number, min: number, max: number): number
	return if type(value) == "number" and value == value
		then math.clamp(math.floor(value), min, max)
		else default
end

function Amitie.dayOf(now: any): number?
	return if type(now) == "number"
			and now == now
			and now >= 0
			and now < math.huge
		then math.floor(now / 86400)
		else nil
end

-- Palier d'une personne (0 inconnu, 1 visage, 2 habitué, 3 ami, 4 proche).
function Amitie.tier(data: any, npcId: string): number
	local friends = if type(data) == "table" then data.friendship else nil
	return if type(friends) == "table" then int(friends[npcId], 0, 0, 4) else 0
end

-- Souvenirs avec une personne : copie propre.
function Amitie.memory(D: any, data: any, npcId: string): Memory
	local person = D.people[npcId]
	local city = if type(data) == "table"
			and type(data.reputation) == "table"
			and person ~= nil
		then data.reputation[person.city]
		else nil
	local people = if type(city) == "table" and type(city.people) == "table"
		then city.people
		else {}
	local raw: any = if type(people[npcId]) == "table" then people[npcId] else {}
	local gifts: { [string]: boolean } = {}
	for _, item in if person ~= nil then person.loves else {} do
		if type(raw.gifts) == "table" and raw.gifts[item] == true then
			gifts[item] = true
		end
	end
	return {
		talks = int(raw.talks, 0, 0, MAX_TALKS),
		talkDay = int(raw.talkDay, -1, -1, 10000000),
		giftDay = int(raw.giftDay, -1, -1, 10000000),
		gifts = gifts,
		last = if type(raw.last) == "string" and gifts[raw.last] then raw.last else nil,
		aide = raw.aide == true,
		moment = raw.moment == true,
		tier = Amitie.tier(data, npcId),
	}
end

-- Range un souvenir dans la mémoire de la ville. Une personne inconnue n'est jamais écrite : la taille du
-- profil reste bornée par le nombre de grands rôles.
local function keep(R: any, D: any, data: any, npcId: string, memory: Memory, now: number): boolean
	local cityId = D.people[npcId].city
	local state = if type(data.reputation) == "table" then data.reputation else {}
	local entry = Reputation.entry(R, state, cityId, now)
	if entry == nil then
		return false
	end
	local people = {}
	for id, kept in if type(entry.people) == "table" then entry.people else {} do
		if D.people[id] ~= nil then
			people[id] = kept
		end
	end
	people[npcId] = memory
	entry.people = people
	local nextState = table.clone(state)
	nextState[cityId] = entry
	data.reputation = nextState
	return true
end

-- Combien de personnes ont déjà eu ce geste aujourd'hui, toutes villes confondues.
local function usedToday(D: any, data: any, field: string, day: number): number
	local count = 0
	for npcId in D.people do
		if (Amitie.memory(D, data, npcId) :: any)[field] >= day then
			count += 1
		end
	end
	return count
end

local function size(map: { [string]: boolean }): number
	local count = 0
	for _ in map do
		count += 1
	end
	return count
end

-- Ce qui manque pour le palier suivant, ou nil s'il peut s'ouvrir. Une raison, pas un nombre.
function Amitie.missing(D: any, memory: Memory, person: any, context: any): string?
	local need = D.tiers[memory.tier + 1]
	if need == nil then
		return "complete"
	end
	if need.trust and context.cityAngry then
		return "ville"
	end
	if memory.talks < need.talks then
		return "temps"
	end
	if size(memory.gifts) < need.gifts then
		return "cadeau"
	end
	if need.shared == "un" and not (memory.aide or memory.moment or size(memory.gifts) > 0) then
		return "souvenir"
	end
	if need.shared == "geste" and not (memory.aide or memory.moment) then
		return "souvenir"
	end
	if need.shared == "moment" and not memory.moment then
		return "souvenir"
	end
	if need.secret and person.after ~= nil and not context.done(person.after) then
		return "histoire"
	end
	return nil
end

export type Context = {
	-- Une quête de l'histoire est finie (les secrets attendent leur chapitre).
	done: (questId: string) -> boolean,
	-- La ville lui en veut : personne ne s'y confie.
	cityAngry: boolean,
}

export type Talk = { counted: boolean, reason: string?, tier: number, scene: any }

-- Une conversation ouverte. Compte une fois par jour et par personne ; ouvre au plus un palier par jour, avec sa
-- scène. Écrit le profil.
function Amitie.talk(R: any, D: any, data: any, npcId: any, now: number, context: Context): Talk
	local day = Amitie.dayOf(now)
	local person = if type(npcId) == "string" then D.people[npcId] else nil
	if type(data) ~= "table" or day == nil or person == nil then
		return { counted = false, reason = "unknown", tier = 0 }
	end
	local memory = Amitie.memory(D, data, npcId)
	-- Un jour abîmé, loin dans le futur, ne fige pas l'amitié.
	if memory.talkDay > day + 1 then
		memory.talkDay = day
	end
	if memory.talkDay >= day then
		return { counted = false, reason = "today", tier = memory.tier }
	end
	if usedToday(D, data, "talkDay", day) >= D.talksPerDay then
		return { counted = false, reason = "daily_cap", tier = memory.tier }
	end
	memory.talkDay = day
	memory.talks = math.min(memory.talks + 1, MAX_TALKS)
	local scene = nil
	if Amitie.missing(D, memory, person, context) == nil then
		memory.tier += 1
		scene = person.scenes[memory.tier]
	end
	if not keep(R, D, data, npcId, memory, now) then
		return { counted = false, reason = "unknown_city", tier = 0 }
	end
	if scene ~= nil then
		local friends = if type(data.friendship) == "table"
			then table.clone(data.friendship)
			else {}
		friends[npcId] = memory.tier
		data.friendship = friends
	end
	return { counted = true, tier = memory.tier, scene = scene }
end

export type Gift = { reaction: string, kept: boolean, reason: string? }

-- Un cadeau : « aime » (gardé, un souvenir de plus), « deja » (rendu : il a déjà le même), « poli » (rendu) ou
-- « froid » (rendu, et mal reçu). Un cadeau raté n'est jamais perdu, mais le jour, lui, est passé.
-- `take(item)` retire l'objet du sac et renvoie vrai si le joueur l'avait bien.
function Amitie.gift(
	R: any,
	D: any,
	data: any,
	npcId: any,
	itemId: any,
	family: string?,
	now: number,
	take: (itemId: string) -> boolean
): Gift
	local function refuse(reason: string): Gift
		return { reaction = "refus", kept = false, reason = reason }
	end
	local day = Amitie.dayOf(now)
	local person = if type(npcId) == "string" then D.people[npcId] else nil
	if type(data) ~= "table" or day == nil or person == nil or type(itemId) ~= "string" then
		return refuse("unknown")
	end
	local held = if type(data.materials) == "table" then data.materials[itemId] else nil
	if type(held) ~= "number" or held ~= held or held < 1 then
		return refuse("not_owned")
	end
	local memory = Amitie.memory(D, data, npcId)
	if memory.tier < 1 then
		return refuse("stranger")
	end
	if memory.giftDay > day + 1 then
		memory.giftDay = day
	end
	if memory.giftDay >= day then
		return refuse("today")
	end
	if usedToday(D, data, "giftDay", day) >= D.giftsPerDay then
		return refuse("daily_cap")
	end
	local reaction = "poli"
	if table.find(person.loves, itemId) ~= nil then
		reaction = if memory.gifts[itemId] then "deja" else "aime"
	elseif
		table.find(person.dislikes, itemId) ~= nil
		or (family ~= nil and table.find(person.dislikes, family) ~= nil)
	then
		reaction = "froid"
	end
	if reaction == "aime" then
		if not take(itemId) then
			return refuse("not_owned")
		end
		memory.gifts[itemId] = true
		memory.last = itemId
	end
	memory.giftDay = day
	keep(R, D, data, npcId, memory, now)
	return { reaction = reaction, kept = reaction == "aime" }
end

-- Un acte déjà compté par Reputation.act devient un souvenir : une aide pour `npcId`, et un moment partagé avec
-- ceux de la ville à qui l'on a parlé aujourd'hui et pour qui cet acte compte. Renvoie les personnes touchées.
function Amitie.witness(
	R: any,
	D: any,
	data: any,
	actId: string,
	cityId: string,
	npcId: any,
	now: number
): { string }
	local day = Amitie.dayOf(now)
	local act = R.acts[actId]
	if type(data) ~= "table" or day == nil or act == nil or act.points <= 0 then
		return {}
	end
	local touched = {}
	for id, person in D.people do
		if id == npcId or (person.city == cityId and person.moment == actId) then
			local memory = Amitie.memory(D, data, id)
			local changed = false
			if id == npcId and not memory.aide then
				memory.aide = true
				changed = true
			end
			if
				person.moment == actId
				and person.city == cityId
				and memory.tier >= 1
				and memory.talkDay == day
				and not memory.moment
			then
				memory.moment = true
				changed = true
			end
			if changed and keep(R, D, data, id, memory, now) then
				table.insert(touched, id)
			end
		end
	end
	table.sort(touched)
	return touched
end

-- Ce que la page affiche : les personnes déjà rencontrées, ce qu'elles ont dit, et une phrase sur ce qui manque.
-- `lang` : « fr » ou « en ». Une confidence n'est jamais envoyée avant son palier.
function Amitie.view(
	D: any,
	data: any,
	lang: string,
	contextOf: (cityId: string) -> Context
): { any }
	local list = {}
	for id, person in D.people do
		local memory = Amitie.memory(D, data, id)
		if memory.talks > 0 then
			local told = {}
			for tier = 1, memory.tier do
				table.insert(told, person.scenes[tier][lang] or person.scenes[tier].fr)
			end
			table.insert(list, {
				id = id,
				name = person.name[lang] or person.name.fr,
				city = person.city,
				tier = memory.tier,
				gift = memory.last,
				aide = memory.aide,
				moment = memory.moment,
				missing = Amitie.missing(D, memory, person, contextOf(person.city)),
				told = told,
			})
		end
	end
	table.sort(list, function(a, b)
		return if a.tier ~= b.tier then a.tier > b.tier else a.id < b.id
	end)
	return list
end

return Amitie
