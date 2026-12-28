--!strict
-- Rayons de soleil entre les arbres (logique pure, aucune API Roblox).
-- Entrée : les arbres proches (position, base, hauteur), la direction du soleil, les villes, la caméra.
-- Sortie : les trouées où poser un rayon, leur géométrie alignée sur le soleil, et l'opacité de chaque
-- rayon (hauteur du soleil, respiration lente, fondu quand on s'approche ou qu'on s'éloigne).
-- Réglages dans data/LightShaftsData.lua.

local Data = require("../data/LightShaftsData")

-- `radius` : demi-largeur du houppier (studs), quand elle est connue.
export type Tree = {
	key: string,
	x: number,
	y: number,
	z: number,
	height: number,
	radius: number?,
}
export type Place = { id: string, x: number, z: number, radius: number }
export type Vec = { x: number, y: number, z: number }

-- Trouée entre deux troncs : `id` stable (les deux clés triées), pied au sol, haut du couvert.
export type Candidate = {
	id: string,
	x: number,
	y: number,
	z: number,
	canopy: number,
	seed: number,
}
export type Choice = Candidate & { score: number }

local LightShafts = {}

local RAD_TO_DEG = 180 / math.pi
local HASH_MOD = 9973
local HASH_STEP = 31

local function clamp01(value: number): number
	return math.clamp(value, 0, 1)
end

local function smooth(t: number): number
	t = clamp01(t)
	return t * t * (3 - 2 * t)
end

-- Interpolation linéaire d'une courbe { { x, v... } } triée par x ; les bouts sont prolongés.
local function sample(curve: { { number } }, x: number, column: number): number
	local first = curve[1]
	if x <= first[1] then
		return first[column]
	end
	for i = 2, #curve do
		local a, b = curve[i - 1], curve[i]
		if x <= b[1] then
			local t = (x - a[1]) / (b[1] - a[1])
			return a[column] + (b[column] - a[column]) * t
		end
	end
	return curve[#curve][column]
end

-- Hauteur du soleil au-dessus de l'horizon, en degrés, depuis son vecteur (Lighting:GetSunDirection()).
function LightShafts.elevation(sun: Vec): number
	local length = math.sqrt(sun.x * sun.x + sun.y * sun.y + sun.z * sun.z)
	if length < 1e-6 then
		return -90
	end
	return math.asin(math.clamp(sun.y / length, -1, 1)) * RAD_TO_DEG
end

-- Force des rayons (0 à 1) selon la hauteur du soleil : maximale à l'aube et au couchant.
function LightShafts.sunStrength(elevationDeg: number): number
	return clamp01(sample(Data.sunCurve, elevationDeg, 2))
end

-- Teinte (0 à 255) des rayons selon la hauteur du soleil, plus dorée le matin.
function LightShafts.sunColor(elevationDeg: number, morning: boolean?): { number }
	local e = math.max(0, elevationDeg)
	local curve = if morning then Data.morningColorCurve else Data.colorCurve
	return { sample(curve, e, 2), sample(curve, e, 3), sample(curve, e, 4) }
end

-- Couvert forestier autour d'un point, de 0 (terrain ouvert) à 1 (sous-bois dense).
function LightShafts.forestCover(trees: { Tree }, px: number, pz: number): number
	local reach = Data.FOREST_RADIUS * Data.FOREST_RADIUS
	local count = 0
	for _, tree in trees do
		local dx, dz = tree.x - px, tree.z - pz
		if tree.height >= Data.MIN_TREE_HEIGHT and dx * dx + dz * dz <= reach then
			count += 1
		end
	end
	return smooth((count - Data.FOREST_FROM) / (Data.FOREST_FULL - Data.FOREST_FROM))
end

-- Vrai si (x, z) est dans une ville ou à moins de CITY_MARGIN de ses murs.
function LightShafts.inCity(places: { Place }, x: number, z: number): boolean
	for _, place in places do
		local reach = place.radius + Data.CITY_MARGIN
		local dx, dz = place.x - x, place.z - z
		if dx * dx + dz * dz <= reach * reach then
			return true
		end
	end
	return false
end

-- Ouverture : centre, direction vers l'intérieur (horizontale ou non), taille du passage et longueur du rayon.
export type Opening = {
	id: string,
	x: number,
	y: number,
	z: number,
	inward: Vec,
	width: number,
	height: number,
	length: number,
	force: number,
}
export type OpeningRay = {
	base: Vec,
	top: Vec,
	alpha: number, -- opacité avant respiration et fondus, 0 à 1
	color: { number },
}

-- Rayon d'une ouverture à l'heure du soleil donné : plein soleil s'il lui fait face, clarté du ciel sinon, lune la nuit.
function LightShafts.openingRay(opening: Opening, sun: Vec, morning: boolean): OpeningRay
	local elevation = LightShafts.elevation(sun)
	local length = math.max(1e-6, math.sqrt(sun.x * sun.x + sun.y * sun.y + sun.z * sun.z))
	local sx, sy, sz = sun.x / length, sun.y / length, sun.z / length
	local into = opening.inward
	-- La lumière voyage à l'opposé du soleil : elle entre si ce trajet va vers l'intérieur.
	local facing = -(sx * into.x + sy * into.y + sz * into.z)
	local dx, dy, dz: number
	local alpha, color
	if elevation > 0 and facing > Data.OPENING_SUN_FACING then
		dx, dy, dz = -sx, -sy, -sz
		local entered =
			smooth((facing - Data.OPENING_SUN_FACING) / (1 - Data.OPENING_SUN_FACING) * 2)
		alpha = math.max(Data.OPENING_SUN_MIN, LightShafts.sunStrength(elevation))
			* math.max(entered, Data.OPENING_SKY_FORCE)
		color = LightShafts.sunColor(elevation, morning)
	else
		local slope = math.rad(Data.OPENING_SKY_SLOPE)
		local flat = math.max(1e-6, math.sqrt(into.x * into.x + into.z * into.z))
		dx = into.x / flat * math.cos(slope)
		dy = -math.sin(slope)
		dz = into.z / flat * math.cos(slope)
		local dawn = Data.OPENING_DAWN
		local day = smooth((elevation - dawn[1]) / (dawn[2] - dawn[1]))
		local moon, sky = Data.OPENING_MOON_COLOR, Data.OPENING_SKY_COLOR
		alpha = Data.OPENING_MOON_FORCE + (Data.OPENING_SKY_FORCE - Data.OPENING_MOON_FORCE) * day
		color = {
			moon[1] + (sky[1] - moon[1]) * day,
			moon[2] + (sky[2] - moon[2]) * day,
			moon[3] + (sky[3] - moon[3]) * day,
		}
	end
	return {
		top = { x = opening.x, y = opening.y, z = opening.z },
		base = {
			x = opening.x + dx * opening.length,
			y = opening.y + dy * opening.length,
			z = opening.z + dz * opening.length,
		},
		alpha = clamp01(alpha * opening.force) * Data.OPENING_ALPHA,
		color = color,
	}
end

-- Les `limit` ouvertures les plus proches de (px, py, pz), à moins de OPENING_RADIUS ; ordre stable.
function LightShafts.nearestOpenings(
	openings: { Opening },
	px: number,
	py: number,
	pz: number,
	limit: number
): { Opening }
	local near: { { opening: Opening, distance: number } } = {}
	for _, opening in openings do
		local dx, dy, dz = opening.x - px, opening.y - py, opening.z - pz
		local distance = math.sqrt(dx * dx + dy * dy + dz * dz)
		if distance <= Data.OPENING_RADIUS then
			table.insert(near, { opening = opening, distance = distance })
		end
	end
	table.sort(near, function(a, b)
		if a.distance ~= b.distance then
			return a.distance < b.distance
		end
		return a.opening.id < b.opening.id
	end)
	local out: { Opening } = {}
	for index = 1, math.min(limit, #near) do
		table.insert(out, near[index].opening)
	end
	return out
end

function LightShafts.tier(presetId: string?): Data.Tier
	return Data.tiers[presetId or Data.DEFAULT_TIER] or Data.tiers[Data.DEFAULT_TIER]
end

-- Couches de Beam d'un rayon : deux avec la texture dessinée, quatre sans.
function LightShafts.layers(textured: boolean): { Data.Layer }
	return if textured then Data.texturedLayers else Data.layers
end

-- Nombre de Beam posés pour ce palier (pour le budget). Les rayons d'ouverture s'y ajouteront quand ils seront posés.
function LightShafts.beamCount(tier: Data.Tier, textured: boolean?): number
	return tier.shafts * #LightShafts.layers(textured == true)
end

local function seedOf(id: string): number
	local seed = 0
	for i = 1, #id do
		seed = (seed * HASH_STEP + string.byte(id, i)) % HASH_MOD
	end
	return seed
end

-- Trouées candidates : pour chaque grand arbre, son plus proche voisin à une distance de tronc à
-- tronc comprise entre MIN_GAP et MAX_GAP ; le rayon se pose au milieu. Il faut assez de grands
-- arbres autour (forêt, pas arbre isolé) et aucune ville à proximité. Le résultat ne dépend pas de
-- l'ordre de `trees`.
function LightShafts.candidates(trees: { Tree }, places: { Place }): { Candidate }
	local tall: { Tree } = {}
	for _, tree in trees do
		if tree.height >= Data.MIN_TREE_HEIGHT then
			table.insert(tall, tree)
		end
	end
	table.sort(tall, function(a, b)
		return a.key < b.key
	end)
	local seen: { [string]: boolean } = {}
	local found: { Candidate } = {}
	local densityLimit = Data.DENSITY_RADIUS * Data.DENSITY_RADIUS
	for _, a in tall do
		local best: Tree? = nil
		local bestDistance = math.huge
		for _, b in tall do
			if b.key ~= a.key then
				local dx, dz = b.x - a.x, b.z - a.z
				local distance = math.sqrt(dx * dx + dz * dz)
				if
					distance >= Data.MIN_GAP
					and distance <= Data.MAX_GAP
					and distance < bestDistance
				then
					best = b
					bestDistance = distance
				end
			end
		end
		if best ~= nil then
			local first, second = a, best
			if second.key < first.key then
				first, second = second, first
			end
			local id = first.key .. "|" .. second.key
			if not seen[id] then
				seen[id] = true
				local mx, mz = (a.x + best.x) / 2, (a.z + best.z) / 2
				local count = 0
				for _, other in tall do
					local dx, dz = other.x - mx, other.z - mz
					if dx * dx + dz * dz <= densityLimit then
						count += 1
					end
				end
				if count >= Data.MIN_TREES and not LightShafts.inCity(places, mx, mz) then
					table.insert(found, {
						id = id,
						x = mx,
						y = math.min(a.y, best.y),
						z = mz,
						canopy = math.min(a.y + a.height, best.y + best.height),
						seed = seedOf(id),
					})
				end
			end
		end
	end
	return found
end

-- Garde au plus `limit` trouées : proches de la distance préférée, avec un bonus pour celles déjà posées et
-- pour celles qui sont du côté du soleil (`sun`).
function LightShafts.select(
	candidates: { Candidate },
	px: number,
	pz: number,
	limit: number,
	previous: { [string]: boolean }?,
	sun: Vec?
): { Choice }
	local scored: { Choice } = {}
	local sunX, sunZ = 0, 0
	if sun ~= nil then
		local flat = math.sqrt(sun.x * sun.x + sun.z * sun.z)
		if flat > 1e-6 then
			sunX, sunZ = sun.x / flat, sun.z / flat
		end
	end
	for _, candidate in candidates do
		local dx, dz = candidate.x - px, candidate.z - pz
		local distance = math.sqrt(dx * dx + dz * dz)
		if distance <= Data.FAR_FADE_END then
			local score = 1 - math.abs(distance - Data.PREFERRED_DISTANCE) / Data.FAR_FADE_END
			if previous ~= nil and previous[candidate.id] then
				score += Data.STICKY_BONUS
			end
			if distance > 1e-6 then
				score += Data.SUN_SIDE_BONUS * (dx * sunX + dz * sunZ) / distance
			end
			local choice: any = table.clone(candidate)
			choice.score = score
			table.insert(scored, choice :: Choice)
		end
	end
	table.sort(scored, function(a, b)
		if a.score ~= b.score then
			return a.score > b.score
		end
		return a.id < b.id
	end)
	local chosen: { Choice } = {}
	local spacing = Data.MIN_SPACING * Data.MIN_SPACING
	for _, choice in scored do
		if #chosen >= limit then
			break
		end
		local free = true
		for _, other in chosen do
			if (other.x - choice.x) ^ 2 + (other.z - choice.z) ^ 2 < spacing then
				free = false
				break
			end
		end
		if free then
			table.insert(chosen, choice)
		end
	end
	return chosen
end

-- Géométrie d'un rayon : il traverse le haut du couvert (CENTER_HEIGHT), aligné sur le soleil (pente d'au moins
-- MIN_SLOPE degrés) ; monte de UP_LENGTH vers lui et descend jusqu'au sol (DOWN_MAX au plus, jamais dessous).
-- Renvoie le pied (bas) et le haut.
function LightShafts.geometry(candidate: Candidate, sun: Vec): (Vec, Vec)
	local length = math.sqrt(sun.x * sun.x + sun.y * sun.y + sun.z * sun.z)
	local dx, dy, dz = 0, 1, 0
	if length >= 1e-6 then
		dx, dy, dz = sun.x / length, sun.y / length, sun.z / length
	end
	local slope = math.sin(math.rad(Data.MIN_SLOPE))
	local flat = math.sqrt(dx * dx + dz * dz)
	if dy < slope and flat > 1e-6 then
		local scale = math.sqrt(1 - slope * slope) / flat
		dx, dy, dz = dx * scale, slope, dz * scale
	end
	local centerY = candidate.y + (candidate.canopy - candidate.y) * Data.CENTER_HEIGHT
	local down = Data.DOWN_MAX
	if dy > 1e-3 then
		down = math.min(Data.DOWN_MAX, (centerY - candidate.y) / dy)
	end
	local up = Data.UP_LENGTH
	local base = {
		x = candidate.x - dx * down,
		y = centerY - dy * down,
		z = candidate.z - dz * down,
	}
	local top = {
		x = candidate.x + dx * up,
		y = centerY + dy * up,
		z = candidate.z + dz * up,
	}
	return base, top
end

-- Distance (studs) d'un point à un segment.
function LightShafts.distanceToSegment(p: Vec, a: Vec, b: Vec): number
	local abx, aby, abz = b.x - a.x, b.y - a.y, b.z - a.z
	local lengthSquared = abx * abx + aby * aby + abz * abz
	local t = 0
	if lengthSquared > 1e-9 then
		t = clamp01(((p.x - a.x) * abx + (p.y - a.y) * aby + (p.z - a.z) * abz) / lengthSquared)
	end
	local cx, cy, cz = a.x + abx * t, a.y + aby * t, a.z + abz * t
	local dx, dy, dz = p.x - cx, p.y - cy, p.z - cz
	return math.sqrt(dx * dx + dy * dy + dz * dz)
end

-- Fondu de distance : 0 sous NEAR_FADE_END (caméra dans le rayon), 1 à partir de NEAR_FADE_START ;
-- redescend entre FAR_FADE_START et FAR_FADE_END.
function LightShafts.distanceFade(cameraToShaft: number, playerToBase: number): number
	local near =
		smooth((cameraToShaft - Data.NEAR_FADE_END) / (Data.NEAR_FADE_START - Data.NEAR_FADE_END))
	local far = 1
		- smooth((playerToBase - Data.FAR_FADE_START) / (Data.FAR_FADE_END - Data.FAR_FADE_START))
	return near * far
end

-- Respiration lente d'un rayon : entre 1 - BREATH_DEPTH et 1 ; fixe (BREATH_CALM) si `calm`.
function LightShafts.breath(time: number, seed: number, calm: boolean): number
	if calm then
		return Data.BREATH_CALM
	end
	local span = Data.BREATH_PERIOD_MAX - Data.BREATH_PERIOD_MIN
	local period = Data.BREATH_PERIOD_MIN + span * ((seed % 97) / 96)
	local phase = (seed % 61) / 61 * math.pi * 2
	local wave = 0.5 + 0.5 * math.sin(time * math.pi * 2 / period + phase)
	return 1 - Data.BREATH_DEPTH * (1 - wave)
end

-- Opacité de crête (1 = transparence nulle) d'une couche : force du soleil, respiration, fondu.
function LightShafts.alpha(
	strength: number,
	breath: number,
	fade: number,
	definition: Data.Layer?
): number
	if definition == nil then
		return 0
	end
	return clamp01(definition.alpha * clamp01(strength) * clamp01(breath) * clamp01(fade))
end

return LightShafts
