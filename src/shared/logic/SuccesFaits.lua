--!strict
-- Ce que les faits de jeu apportent aux succès EN PLUS de GameEventMap (logique pure). Rien ici n'émet : le hub
-- serveur ajoute ces signaux à ceux de GameEventMap, et les services émettent les faits (voir
-- docs/reprise/branchement/fiche_succes.md). Un fait ou un champ absent ne donne rien.

export type Signal = { stat: string, key: string?, delta: number }

local SuccesFaits = {}

-- Boss vaincu plus vite que cela : « Coup de maître ».
SuccesFaits.FAST_KILL_SECONDS = 90

-- Faits que GameEventMap ne connaît pas : le hub ne doit pas les lui passer.
SuccesFaits.NOUVEAUX = {
	playerDied = true,
	damageDealt = true,
	damageTaken = true,
	comboHit = true,
	parried = true,
	perfectDodge = true,
	walked = true,
	zoneEntered = true,
	poiReached = true,
	bossEngaged = true,
	bossPhaseCleared = true,
	goldEarned = true,
	wildlifeSeen = true,
	forgeLevel = true,
	skillLevel = true,
	partyJoined = true,
	guildJoined = true,
	marketSale = true,
	citiesAllied = true,
	introSeen = true,
	destinyXp = true,
	classChosen = true,
	bookObtained = true,
	weaponsOwned = true,
	armorOwned = true,
	legendaryObtained = true,
}

local function id(value: any): string?
	return if type(value) == "string" and value ~= "" and #value <= 64 then value else nil
end

-- Entier positif (les fractions sont coupées) ; nil sinon.
local function count(value: any): number?
	if type(value) ~= "number" or value ~= value or value < 1 or value == math.huge then
		return nil
	end
	return math.floor(value)
end

-- Fait → métrique comptée une fois.
local SIMPLES: { [string]: string } = {
	parried = "parries",
	partyJoined = "party_joined",
	guildJoined = "guild_joined",
	marketSale = "market_sales",
	introSeen = "intro_seen",
	classChosen = "class_chosen",
	bookObtained = "books_obtained",
	legendaryObtained = "legendary_items",
}

-- Fait à `value` (valeur atteinte, pas un ajout : voir Achievements.HIGH_WATER).
local VALEURS: { [string]: string } = {
	forgeLevel = "forge_level_reached",
	skillLevel = "skill_level_reached",
	citiesAllied = "cities_allied",
	weaponsOwned = "weapons_owned",
	armorOwned = "armor_pieces_worn",
}

function SuccesFaits.signals(eventName: string, payload: any): { Signal }
	local fields: { [string]: any } = if type(payload) == "table" then payload else {}
	local out: { Signal } = {}
	local function add(stat: string, delta: number?, key: string?)
		if delta ~= nil then
			table.insert(out, { stat = stat, delta = delta, key = key })
		end
	end
	-- Signal par région ou par boss : seulement si le fait dit lequel.
	local function keyed(stat: string, delta: number?, key: any)
		local valid = id(key)
		if valid ~= nil then
			add(stat, delta, valid)
		end
	end
	local zone = fields.zone

	if SIMPLES[eventName] then
		add(SIMPLES[eventName], 1)
	elseif VALEURS[eventName] then
		add(VALEURS[eventName], count(fields.value))
	elseif eventName == "playerDied" then
		add("deaths", 1)
		keyed("zone_deaths", 1, zone)
		keyed("boss_deaths", 1, fields.boss)
	elseif eventName == "damageDealt" then
		add("damage_dealt", count(fields.amount))
		keyed("boss_damage", count(fields.amount), fields.boss)
	elseif eventName == "damageTaken" then
		add("damage_taken", count(fields.amount))
	elseif eventName == "comboHit" then
		add("combo_hits", count(fields.amount or 1))
	elseif eventName == "perfectDodge" then
		add("perfect_dodges", 1)
		keyed("boss_dodges", 1, fields.boss)
	elseif eventName == "walked" then
		add("distance_walked", count(fields.amount))
		keyed("zone_distance_walked", count(fields.amount), zone)
	elseif eventName == "zoneEntered" then
		keyed("zone_entered", 1, zone)
	elseif eventName == "poiReached" then
		add("poi_reached", 1)
		keyed("zone_points_visited", 1, zone)
	elseif eventName == "bossEngaged" then
		keyed("boss_attempts", 1, fields.target)
	elseif eventName == "bossPhaseCleared" then
		keyed("boss_phases_cleared", 1, fields.target)
	elseif eventName == "goldEarned" then
		add("gold_earned", count(fields.amount))
		keyed("zone_gold_earned", count(fields.amount), zone)
	elseif eventName == "wildlifeSeen" then
		keyed("zone_wildlife_seen", 1, zone)
	elseif eventName == "destinyXp" then
		add("destiny_xp", count(fields.amount))
	elseif eventName == "resourceGathered" then
		keyed("zone_materials_gathered", count(fields.amount or 1), zone)
	elseif eventName == "chestOpened" then
		keyed("zone_chests_opened", 1, zone)
	elseif eventName == "lootCollected" then
		keyed("boss_loot", 1, fields.boss)
	elseif eventName == "monsterKilled" then
		if fields.elite == true then
			keyed("zone_elite_kills", 1, zone)
		end
		if fields.night == true then
			keyed("zone_night_kills", 1, zone)
		end
	elseif eventName == "bossKilled" then
		local boss = fields.target
		if fields.solo == true then
			keyed("boss_solo_kill", 1, boss)
		elseif fields.solo == false then
			keyed("boss_party_kill", 1, boss)
		end
		local duration = fields.duration
		if type(duration) == "number" and duration < SuccesFaits.FAST_KILL_SECONDS then
			keyed("boss_fast_kill", 1, boss)
		end
		if fields.downed == true then
			keyed("boss_comeback", 1, boss)
		end
		if fields.finalBlow == true then
			keyed("boss_final_blow", 1, boss)
		end
	end
	return out
end

return SuccesFaits
