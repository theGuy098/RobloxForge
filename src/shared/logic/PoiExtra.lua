--!strict
-- Placement déterministe des points d'intérêt supplémentaires (logique pure). Pour une zone et une
-- graine donnée, renvoie toujours les mêmes positions. Les positions respectent un espacement minimal
-- et évitent les cellules refusées par `isBlocked` (routes, villes, rampes, eau : fournies par l'appelant,
-- ce module n'en connaît pas la géométrie). Aucune horloge ni aucun service Roblox.

local Seeded = require("./Seeded")
local PoiExtraData = (require :: any)(
	if game ~= nil
		then game:GetService("ReplicatedStorage")
			:WaitForChild("Shared")
			:WaitForChild("data")
			:WaitForChild("PoiExtraData")
		else "../data/PoiExtraData"
)

export type Zone = { minX: number, maxX: number, minZ: number, maxZ: number }
export type Point = { x: number, z: number }

local PoiExtra = {}

-- Plafond de points demandés en une fois : protège le serveur d'une demande absurde.
PoiExtra.MAX_COUNT = 50
-- Essais tirés par point demandé avant d'abandonner : borne le temps de calcul.
local ATTEMPTS_PER_POINT = 40

local function isFiniteNumber(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

local function isZone(zone: any): boolean
	return type(zone) == "table"
		and isFiniteNumber(zone.minX)
		and isFiniteNumber(zone.maxX)
		and isFiniteNumber(zone.minZ)
		and isFiniteNumber(zone.maxZ)
		and zone.minX <= zone.maxX
		and zone.minZ <= zone.maxZ
end

local function farEnough(points: { Point }, x: number, z: number, spacing2: number): boolean
	for _, point in points do
		local dx, dz = point.x - x, point.z - z
		if dx * dx + dz * dz < spacing2 then
			return false
		end
	end
	return true
end

-- Positions de `count` points (par défaut 1) dans `zone`. Renvoie moins de points si la zone est trop
-- petite ou trop encombrée. Même `zone`, même `seed` et même `isBlocked` : même résultat.
function PoiExtra.place(
	zone: Zone,
	seed: string,
	count: number?,
	isBlocked: ((number, number) -> boolean)?
): { Point }
	local points: { Point } = {}
	local wanted = count or 1
	if type(seed) ~= "string" or not isZone(zone) then
		return points
	end
	if type(wanted) ~= "number" or wanted < 1 or wanted ~= math.floor(wanted) then
		return points
	end
	wanted = math.min(wanted, PoiExtra.MAX_COUNT)

	local rng = Seeded.new("poi_extra:" .. seed)
	local spacing = PoiExtraData.spacing
	local spacing2 = spacing * spacing
	for _ = 1, wanted * ATTEMPTS_PER_POINT do
		if #points >= wanted then
			break
		end
		local x = zone.minX + rng() * (zone.maxX - zone.minX)
		local z = zone.minZ + rng() * (zone.maxZ - zone.minZ)
		local blocked = isBlocked ~= nil and isBlocked(x, z)
		if not blocked and farEnough(points, x, z, spacing2) then
			table.insert(points, { x = x, z = z })
		end
	end
	return points
end

-- Liste les incohérences des données : identifiants en double ou en collision avec PoiData.kinds,
-- type ou région inconnus, zone hors de sa région, niveau ou récompense absurdes. Vide = cohérent.
-- `poiKinds` : PoiData.kinds ; `regions` : ContinentData.regions indexées par identifiant (centre x, z).
function PoiExtra.problems(
	poiKinds: { [string]: any },
	regions: { [string]: { x: number, z: number } }
): { string }
	local found: { string } = {}
	local seen: { [string]: boolean } = {}
	for _, entry in PoiExtraData.list do
		local id = entry.id
		if seen[id] then
			table.insert(found, "identifiant en double : " .. id)
		end
		seen[id] = true
		if poiKinds[id] ~= nil then
			table.insert(found, "identifiant en collision avec PoiData : " .. id)
		end
		if PoiExtraData.kinds[entry.kind] == nil then
			table.insert(found, "type inconnu pour " .. id)
		end
		local region = regions[entry.region]
		if region == nil then
			table.insert(found, "région inconnue pour " .. id)
		elseif isZone(entry.zone) then
			local cx = (entry.zone.minX + entry.zone.maxX) / 2
			local cz = (entry.zone.minZ + entry.zone.maxZ) / 2
			if math.abs(cx - region.x) > 1 or math.abs(cz - region.z) > 1 then
				table.insert(found, "zone hors du centre de la région pour " .. id)
			end
		else
			table.insert(found, "zone invalide pour " .. id)
		end
		if
			type(entry.level) ~= "number"
			or entry.level < 1
			or entry.level ~= math.floor(entry.level)
		then
			table.insert(found, "niveau invalide pour " .. id)
		end
		local reward = entry.reward
		if type(reward) ~= "table" or type(reward.ecus) ~= "number" or reward.ecus < 0 then
			table.insert(found, "récompense invalide pour " .. id)
		end
		if
			entry.kind == "source"
			and (type(entry.healPct) ~= "number" or entry.healPct <= 0 or entry.healPct > 100)
		then
			table.insert(found, "soin invalide pour la source " .. id)
		end
	end
	return found
end

return PoiExtra
