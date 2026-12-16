--!strict
-- Géométrie au sol d'une compétence, tirée de sa forme réelle (SkillData), sans la tolérance
-- serveur. Repère local : x vers la droite, z vers l'avant. Logique pure.

export type Zone = {
	-- "circle", "cone" ou "line".
	kind: string,
	-- Origine du repère : "caster", "aim" (point visé) ou "target" (la cible).
	anchor: string,
	radius: number,
	angle: number,
	length: number,
	width: number,
}

export type Point = { x: number, z: number }

local SELF_RADIUS = 3
local SINGLE_RADIUS = 2.5
local GOLDEN = 0.6180339887

local VfxZone = {}

local function zone(kind: string, anchor: string, radius: number): Zone
	return { kind = kind, anchor = anchor, radius = radius, angle = 360, length = 0, width = 0 }
end

function VfxZone.circle(radius: number, anchor: string?): Zone
	return zone("circle", anchor or "caster", radius)
end

function VfxZone.fromShape(shape: any): Zone
	if shape.kind == "single" then
		return zone("circle", "target", SINGLE_RADIUS)
	elseif shape.kind == "circle" then
		local thrown = (shape.range or 0) > 0
		return zone("circle", if thrown then "aim" else "caster", shape.radius)
	elseif shape.kind == "cone" then
		local result = zone("cone", "caster", shape.range)
		result.angle = shape.angle
		return result
	elseif shape.kind == "line" then
		local result = zone("line", "caster", 0)
		result.length = shape.range
		result.width = shape.width
		return result
	end
	return zone("circle", "caster", SELF_RADIUS)
end

-- Distance maximale entre l'origine et le bord.
function VfxZone.extent(area: Zone): number
	return if area.kind == "line" then area.length else area.radius
end

function VfxZone.contains(area: Zone, x: number, z: number): boolean
	if area.kind == "line" then
		return z >= -1e-6 and z <= area.length + 1e-6 and math.abs(x) <= area.width / 2 + 1e-6
	end
	local distance = math.sqrt(x * x + z * z)
	if distance > area.radius + 1e-6 then
		return false
	end
	if area.kind == "cone" then
		return distance < 1e-3 or z / distance >= math.cos(math.rad(area.angle / 2)) - 1e-6
	end
	return true
end

local function polar(radius: number, angle: number): Point
	return { x = math.sin(angle) * radius, z = math.cos(angle) * radius }
end

local function edge(list: { Point }, a: Point, b: Point, spacing: number)
	local length = math.sqrt((b.x - a.x) ^ 2 + (b.z - a.z) ^ 2)
	local steps = math.max(1, math.ceil(length / spacing))
	for i = 0, steps - 1 do
		local t = i / steps
		table.insert(list, { x = a.x + (b.x - a.x) * t, z = a.z + (b.z - a.z) * t })
	end
end

-- Contour fermé (le dernier point rejoint le premier). `spacing` : longueur visée d'un segment.
function VfxZone.outline(area: Zone, spacing: number): { Point }
	local points: { Point } = {}
	if area.kind == "line" then
		local half = area.width / 2
		local corners = {
			{ x = -half, z = 0 },
			{ x = -half, z = area.length },
			{ x = half, z = area.length },
			{ x = half, z = 0 },
		}
		for i, corner in corners do
			edge(points, corner, corners[i % 4 + 1], spacing)
		end
	elseif area.kind == "cone" then
		local half = math.rad(area.angle / 2)
		local steps = math.max(4, math.ceil(area.radius * half * 2 / spacing))
		edge(points, { x = 0, z = 0 }, polar(area.radius, -half), spacing)
		for i = 0, steps - 1 do
			table.insert(points, polar(area.radius, -half + half * 2 * i / steps))
		end
		edge(points, polar(area.radius, half), { x = 0, z = 0 }, spacing)
	else
		local steps = math.clamp(math.ceil(area.radius * math.pi * 2 / spacing), 12, 48)
		for i = 0, steps - 1 do
			table.insert(points, polar(area.radius, math.pi * 2 * i / steps))
		end
	end
	return points
end

-- `count` points répartis régulièrement dans la zone (toujours les mêmes).
function VfxZone.scatter(area: Zone, count: number): { Point }
	local points: { Point } = {}
	for i = 1, count do
		local along = (i - 0.5) / count
		local turn = (i * GOLDEN) % 1
		if area.kind == "line" then
			table.insert(points, { x = (turn - 0.5) * area.width * 0.85, z = along * area.length })
		elseif area.kind == "cone" then
			local angle = (turn - 0.5) * math.rad(area.angle) * 0.9
			table.insert(points, polar(math.sqrt(along) * area.radius, angle))
		else
			table.insert(points, polar(math.sqrt(along) * area.radius * 0.92, turn * math.pi * 2))
		end
	end
	return points
end

-- `count` points sur le bord le plus éloigné (cercle, arc du cône, bout de la ligne).
function VfxZone.rim(area: Zone, count: number): { Point }
	local points: { Point } = {}
	for i = 1, count do
		local t = (i - 0.5) / count
		if area.kind == "line" then
			table.insert(points, { x = (t - 0.5) * area.width, z = area.length })
		elseif area.kind == "cone" then
			table.insert(points, polar(area.radius, (t - 0.5) * math.rad(area.angle)))
		else
			table.insert(points, polar(area.radius, t * math.pi * 2))
		end
	end
	return points
end

return VfxZone
