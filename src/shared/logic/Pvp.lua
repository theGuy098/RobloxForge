--!strict
-- Qui peut frapper qui (PD §14.2). Logique pure : la position, le temps et l'état des joueurs viennent de
-- l'appelant. `Pvp.canHit` est la seule porte : tout coup entre joueurs passe par elle.

local Region = require("./Region")
local PvpData = (require :: any)(
	if game ~= nil then script.Parent.Parent.data.PvpData else "../data/PvpData"
)

export type Fighter = {
	userId: number,
	level: number,
	x: number,
	z: number,
	health: number?,
	partyId: any,
	guildId: string?,
	-- État de crime : voir Crime.read(data).state.
	crime: string?,
	-- Mode attaque, choisi par le joueur. Coupé : il ne frappe personne, sauf pour se défendre.
	hostile: boolean?,
	arrivedAt: number?,
	onRoad: boolean?,
	-- Lieu clos sans combat (intérieur protégé), décidé par le serveur.
	sanctuary: boolean?,
	-- Identifiant du duel en cours, partagé par les deux duellistes.
	duelWith: number?,
	-- Instant où il est sorti d'un lieu sûr.
	enteredAt: number?,
}

export type Aggression = { [string]: number }
export type Context = { now: number, aggression: Aggression? }
export type Info = {
	zone: string,
	duel: boolean,
	selfDefense: boolean,
	-- Vrai si le coup est un crime (route gardée, victime ni criminelle ni agresseur).
	crime: boolean,
}

local Pvp = {}

local function finite(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

local function isUserId(value: any): boolean
	return finite(value) and value ~= 0 and math.floor(value) == value
end

local RANK = { sure = 3, gardee = 2, sauvage = 1 }

-- « sure », « gardee » ou « sauvage ». Une position abîmée est sûre : dans le doute, personne n'est frappé.
function Pvp.zoneAt(x: number, z: number, onRoad: boolean?): string
	if not finite(x) or not finite(z) then
		return "sure"
	end
	-- Étages de guilde : pièces posées très loin à l'est de la carte.
	if x > 50000 then
		return "sure"
	end
	if Region.townAt(x, z) ~= nil then
		return "sure"
	end
	local region = Region.regionAt(x, z)
	if region ~= nil and PvpData.safeRegions[region] then
		return "sure"
	end
	if onRoad == true then
		return "gardee"
	end
	-- Abords : à moins de `townOutskirts` du bord d'une ville, sur l'une des huit directions.
	local reach = PvpData.townOutskirts
	local diagonal = reach * 0.7071
	for _, offset in
		{
			{ reach, 0 },
			{ -reach, 0 },
			{ 0, reach },
			{ 0, -reach },
			{ diagonal, diagonal },
			{ -diagonal, diagonal },
			{ diagonal, -diagonal },
			{ -diagonal, -diagonal },
		}
	do
		if Region.townAt(x + offset[1], z + offset[2]) ~= nil then
			return "gardee"
		end
	end
	return "sauvage"
end

export type Route = { type: string, points: string }

-- « Ce point est-il sur une grande route ? » à partir des tracés (data/carte/Routes : « x,z,altitude,largeur; »).
function Pvp.roadFinder(routes: { Route }): (x: number, z: number) -> boolean
	local CELL = 256
	local grid: { [string]: { { number } } } = {}
	for _, route in routes do
		if not PvpData.roadTypes[route.type] then
			continue
		end
		local lastX: number?, lastZ: number? = nil, nil
		for x, z, width in string.gmatch(route.points, "([^,;]+),([^,;]+),[^,;]+,([^,;]+)") do
			local bx, bz = tonumber(x) :: number, tonumber(z) :: number
			local reach = (tonumber(width) :: number) / 2 + PvpData.roadMargin
			if lastX ~= nil and lastZ ~= nil then
				local segment = { lastX, lastZ, bx, bz, reach }
				for i = (math.min(lastX, bx) - reach) // CELL, (math.max(lastX, bx) + reach) // CELL do
					for j = (math.min(lastZ, bz) - reach) // CELL, (math.max(lastZ, bz) + reach) // CELL do
						local key = i .. ":" .. j
						grid[key] = grid[key] or {}
						table.insert(grid[key], segment)
					end
				end
			end
			lastX, lastZ = bx, bz
		end
	end
	return function(x: number, z: number): boolean
		if not finite(x) or not finite(z) then
			return false
		end
		local near: { { number } } = grid[(x // CELL) .. ":" .. (z // CELL)] or {}
		for _, s in near do
			local dx, dz = s[3] - s[1], s[4] - s[2]
			local length = dx * dx + dz * dz
			local t = if length > 0
				then math.clamp(((x - s[1]) * dx + (z - s[2]) * dz) / length, 0, 1)
				else 0
			local ox, oz = x - s[1] - dx * t, z - s[2] - dz * t
			if ox * ox + oz * oz <= s[5] * s[5] then
				return true
			end
		end
		return false
	end
end

local function pairKey(a: number, b: number): string
	return string.format("%.0f>%.0f", a, b)
end

-- Vrai si `victim` a frappé `attacker` le premier, depuis peu : riposter n'est pas un crime.
function Pvp.isSelfDefense(
	ledger: Aggression?,
	attacker: number,
	victim: number,
	now: number
): boolean
	local at = ledger and ledger[pairKey(victim, attacker)]
	return at ~= nil and now - at >= 0 and now - at <= PvpData.selfDefenseSeconds
end

-- À noter après chaque coup accepté. Une riposte ne fait pas du défenseur un agresseur.
function Pvp.record(ledger: Aggression, attacker: number, victim: number, now: number)
	-- La riposte ne prolonge rien : le délai court depuis le dernier coup de l'agresseur.
	if not finite(now) or Pvp.isSelfDefense(ledger, attacker, victim, now) then
		return
	end
	ledger[pairKey(attacker, victim)] = now
end

-- Oublie les vieilles agressions (à appeler de temps en temps).
function Pvp.prune(ledger: Aggression, now: number)
	for key, at in ledger do
		if now - at > PvpData.selfDefenseSeconds then
			ledger[key] = nil
		end
	end
end

local function valid(fighter: any): boolean
	return type(fighter) == "table" and isUserId(fighter.userId) and finite(fighter.level)
end

-- Renvoie (true, nil, info) ou (false, raison). Raisons : invalid, self, dead, prison, duel, safe_zone,
-- low_level, group, guild, arrival_attacker, arrival_victim, not_warned, peaceful.
function Pvp.canHit(attacker: Fighter, victim: Fighter, ctx: Context): (boolean, string?, Info?)
	if not valid(attacker) or not valid(victim) or type(ctx) ~= "table" or not finite(ctx.now) then
		return false, "invalid"
	end
	if attacker.userId == victim.userId then
		return false, "self"
	end
	for _, fighter in { attacker, victim } do
		local health = fighter.health
		if health ~= nil and not (finite(health) and health > 0) then
			return false, "dead"
		end
		if fighter.crime == "prison" then
			return false, "prison"
		end
	end
	-- Un duel est un accord entre deux personnes : il passe avant tout, et n'admet aucun tiers.
	if attacker.duelWith ~= nil or victim.duelWith ~= nil then
		if attacker.duelWith == victim.userId and victim.duelWith == attacker.userId then
			return true, nil, { zone = "sauvage", duel = true, selfDefense = false, crime = false }
		end
		return false, "duel"
	end

	local attackerZone = Pvp.zoneAt(attacker.x, attacker.z, attacker.onRoad)
	local victimZone = Pvp.zoneAt(victim.x, victim.z, victim.onRoad)
	local zone = if RANK[attackerZone] > RANK[victimZone] then attackerZone else victimZone
	if zone == "sure" or attacker.sanctuary or victim.sanctuary then
		return false, "safe_zone"
	end
	local floor = PvpData.protectedBelowLevel
	if attacker.level < floor or victim.level < floor then
		return false, "low_level"
	end
	if attacker.partyId ~= nil and attacker.partyId == victim.partyId then
		return false, "group"
	end
	local guild = attacker.guildId
	if guild ~= nil and guild ~= "" and guild == victim.guildId then
		return false, "guild"
	end
	local selfDefense = Pvp.isSelfDefense(ctx.aggression, attacker.userId, victim.userId, ctx.now)
	for index, fighter in { attacker, victim } do
		local at = fighter.arrivedAt
		if at ~= nil and finite(at) and ctx.now - at < PvpData.arrivalSeconds then
			return false, if index == 1 then "arrival_attacker" else "arrival_victim"
		end
	end
	local entered = victim.enteredAt
	if
		entered ~= nil
		and finite(entered)
		and ctx.now - entered < PvpData.enterSeconds
		and victim.hostile ~= true
		and not selfDefense
	then
		return false, "not_warned"
	end
	if attacker.hostile ~= true and not selfDefense then
		return false, "peaceful"
	end
	return true,
		nil,
		{
			zone = zone,
			duel = false,
			selfDefense = selfDefense,
			crime = zone == "gardee" and not selfDefense and victim.crime ~= "criminel",
		}
end

return Pvp
