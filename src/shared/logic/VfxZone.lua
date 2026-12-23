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

-- Nombre de pièces d'un télégraphe et réglages qui le bornent (voir VfxZone.plan).
export type Plan = {
	-- Écart visé entre deux points du contour (studs).
	spacing: number,
	-- Tranches du remplissage d'un cône (0 pour les autres formes).
	slices: number,
	-- Contour sombre sous le trait clair ; coupé quand le plafond ne le permet pas.
	rim: boolean,
	edgeParts: number,
	rimParts: number,
	surfaceParts: number,
	total: number,
}

local SELF_RADIUS = 3
local SINGLE_RADIUS = 2.5
local GOLDEN = 0.6180339887

-- Densité sous laquelle l'appareil est modeste (QualityController.particleScale) : moins de pièces.
local LOW_DENSITY = 0.7
-- Écart entre deux points du contour (studs) : normal, appareil modeste, et limite quand on l'élargit.
local SPACING = 3
local SPACING_LOW = 4.5
local SPACING_MAX = 8
local SPACING_STEP = 0.5
-- Pièces maximales par télégraphe (contour + contour sombre + fond + remplissage). Une salve de trois
-- télégraphes tient ainsi dans le budget de pièces d'un appareil modeste (maxParts 140).
local PARTS_CAP = 90
local PARTS_CAP_LOW = 40
-- Tranches du remplissage d'un cône : un pas de 15 degrés (30 sur appareil modeste), au moins 4 (3).
local CONE_SLICE_DEGREES = 15
local CONE_SLICE_DEGREES_LOW = 30
local CONE_SLICES_MIN = 4
local CONE_SLICES_MIN_LOW = 3
-- Chaque tranche de cône fait deux triangles (gauche, droite), pour deux surfaces (fond, remplissage).
local CONE_PARTS_PER_SLICE = 4
local FLAT_SURFACE_PARTS = 2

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

-- Pièces d'un télégraphe : contour clair, contour sombre (même nombre), fond et remplissage. Sur
-- appareil modeste (density < 0.7), le contour est plus espacé et les cônes ont moins de tranches ;
-- si le total dépasse encore le plafond, l'écart s'élargit puis le contour sombre est abandonné.
-- `density` : QualityController.particleScale() (nil = qualité normale).
function VfxZone.plan(area: Zone, density: number?): Plan
	local low = (density or 1) < LOW_DENSITY
	local cap = if low then PARTS_CAP_LOW else PARTS_CAP
	local spacing = if low then SPACING_LOW else SPACING
	local slices = 0
	local surfaceParts = FLAT_SURFACE_PARTS
	if area.kind == "cone" then
		slices = if low
			then math.max(CONE_SLICES_MIN_LOW, math.ceil(area.angle / CONE_SLICE_DEGREES_LOW))
			else math.max(CONE_SLICES_MIN, math.ceil(area.angle / CONE_SLICE_DEGREES))
		surfaceParts = slices * CONE_PARTS_PER_SLICE
	end
	local edgeParts = #VfxZone.outline(area, spacing)
	while 2 * edgeParts + surfaceParts > cap and spacing < SPACING_MAX do
		spacing = math.min(SPACING_MAX, spacing + SPACING_STEP)
		edgeParts = #VfxZone.outline(area, spacing)
	end
	local rim = 2 * edgeParts + surfaceParts <= cap
	local rimParts = if rim then edgeParts else 0
	return {
		spacing = spacing,
		slices = slices,
		rim = rim,
		edgeParts = edgeParts,
		rimParts = rimParts,
		surfaceParts = surfaceParts,
		total = edgeParts + rimParts + surfaceParts,
	}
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
