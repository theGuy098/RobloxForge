--!strict
-- Calculs purs de la carte du monde et de la minimap : conversions monde <-> carte <-> écran,
-- recherche du lieu sous un pixel, ombrage du relief et couleurs du parchemin.
-- Aucun service Roblox : tout est testable avec Lune. Les couleurs sont des tables { r, g, b } (0 à 255).

export type RGB = { number }

export type Place = { id: string, x: number, z: number }

-- Vue de l'écran : fenêtre de w x h pixels centrée sur (cx, cz), s pixels par stud.
export type View = { w: number, h: number, cx: number, cz: number, s: number }

-- Zone cliquable d'un libellé : largeur, hauteur, et décalage vertical de son bord haut
-- par rapport au centre de l'icône (pixels).
export type LabelBox = { w: number, h: number, dy: number }

local MapMath = {}

MapMath.PARCHMENT = { 233, 220, 190 } :: RGB
MapMath.PARCHMENT_DARK = { 205, 186, 148 } :: RGB
MapMath.INK = { 58, 40, 26 } :: RGB
MapMath.WATER_FALLBACK = { 70, 196, 202 } :: RGB

-- Zone cliquable minimale d'un lieu ou d'un libellé à la souris (pixels).
MapMath.MIN_HIT = 28
-- Zone minimale au tactile : la cible de 44 px de la bible UI.
MapMath.TOUCH_HIT = 44

-- Couleurs des matériaux que la palette de ContinentData.style ne définit pas.
MapMath.extraColors = {
	Basalt = { 92, 88, 96 },
	CrackedLava = { 170, 82, 48 },
	Glacier = { 196, 226, 240 },
} :: { [string]: RGB }

local GREY: RGB = { 150, 148, 160 }

function MapMath.lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end

function MapMath.clamp(v: number, lo: number, hi: number): number
	return math.max(lo, math.min(hi, v))
end

function MapMath.mix(a: RGB, b: RGB, t: number): RGB
	return {
		a[1] + (b[1] - a[1]) * t,
		a[2] + (b[2] - a[2]) * t,
		a[3] + (b[3] - a[3]) * t,
	}
end

function MapMath.scale(c: RGB, k: number): RGB
	return {
		MapMath.clamp(c[1] * k, 0, 255),
		MapMath.clamp(c[2] * k, 0, 255),
		MapMath.clamp(c[3] * k, 0, 255),
	}
end

-- Nombre pseudo-aléatoire déterministe dans [0, 1[ pour une case (ix, iy) et une graine.
function MapMath.hash(ix: number, iy: number, seed: number): number
	local n = (ix * 73856093 + iy * 19349663 + seed * 83492791) % 2147483647
	n = (n * 48271) % 2147483647
	n = (n * 48271) % 2147483647
	return n / 2147483647
end

-- Monde -> pixel d'une image carrée de `size` pixels couvrant `span` studs autour de (cx, cz).
function MapMath.worldToPixel(
	x: number,
	z: number,
	cx: number,
	cz: number,
	span: number,
	size: number
): (number, number)
	return ((x - cx) / span + 0.5) * size, ((z - cz) / span + 0.5) * size
end

function MapMath.pixelToWorld(
	px: number,
	py: number,
	cx: number,
	cz: number,
	span: number,
	size: number
): (number, number)
	return cx + (px / size - 0.5) * span, cz + (py / size - 0.5) * span
end

-- Écran (position relative à la fenêtre) -> monde.
function MapMath.screenToWorld(view: View, rx: number, ry: number): (number, number)
	return view.cx + (rx - view.w / 2) / view.s, view.cz + (ry - view.h / 2) / view.s
end

function MapMath.worldToScreen(view: View, x: number, z: number): (number, number)
	return (x - view.cx) * view.s + view.w / 2, (z - view.cz) * view.s + view.h / 2
end

-- Écart maximal du centre de la vue pour un zoom donné (la carte ne sort pas de la fenêtre).
function MapMath.centerLimit(halfSpan: number, zoom: number): number
	return halfSpan * (1 - 1 / zoom)
end

function MapMath.clampCenter(c: number, halfSpan: number, zoom: number): number
	local limit = MapMath.centerLimit(halfSpan, zoom)
	return MapMath.clamp(c, -limit, limit)
end

-- Zoom après un cran de molette (delta > 0 : on zoome) ou un pincement (facteur direct).
function MapMath.wheelZoom(zoom: number, delta: number, minZoom: number, maxZoom: number): number
	local factor = if delta > 0 then 1.15 else 1 / 1.15
	return MapMath.clamp(zoom * factor, minZoom, maxZoom)
end

function MapMath.pinchZoom(
	zoom: number,
	previous: number,
	scale: number,
	minZoom: number,
	maxZoom: number
): number
	if previous <= 0 or scale <= 0 then
		return zoom
	end
	return MapMath.clamp(zoom * (scale / previous), minZoom, maxZoom)
end

-- Largeur d'une zone cliquable : jamais sous le minimum tactile.
function MapMath.hitSize(size: number, minimum: number?): number
	return math.max(size, minimum or MapMath.MIN_HIT)
end

-- Lieu le plus proche d'un point du monde : (lieu, distance en studs).
function MapMath.nearest(list: { Place }, x: number, z: number): (Place?, number)
	local best: Place? = nil
	local bestD2 = math.huge
	for _, place in list do
		local dx, dz = x - place.x, z - place.z
		local d2 = dx * dx + dz * dz
		if d2 < bestD2 then
			best, bestD2 = place, d2
		end
	end
	return best, math.sqrt(bestD2)
end

-- Quel lieu se trouve sous le pixel (rx, ry) de la fenêtre ? L'icône de chaque lieu offre une zone de
-- `MIN_HIT` pixels de côté ; `boxes` (facultatif) ajoute celle de son libellé. Le lieu dont le centre est
-- le plus proche du pointeur l'emporte. `minimum` (facultatif) remplace MIN_HIT : le tactile passe TOUCH_HIT.
-- Renvoie (lieu, distance en pixels) ou (nil, math.huge).
function MapMath.placeAtPixel(
	places: { Place },
	view: View,
	rx: number,
	ry: number,
	boxes: { [string]: LabelBox }?,
	minimum: number?
): (Place?, number)
	local half = (minimum or MapMath.MIN_HIT) / 2
	local best: Place? = nil
	local bestD = math.huge
	for _, place in places do
		local sx, sy = MapMath.worldToScreen(view, place.x, place.z)
		local dx, dy = rx - sx, ry - sy
		local hit = math.abs(dx) <= half and math.abs(dy) <= half
		if not hit and boxes ~= nil then
			local box = boxes[place.id]
			if box ~= nil then
				local bw = MapMath.hitSize(box.w, minimum)
				local bh = MapMath.hitSize(box.h, minimum)
				hit = math.abs(dx) <= bw / 2 and dy >= box.dy and dy <= box.dy + bh
			end
		end
		if hit then
			local d = math.sqrt(dx * dx + dy * dy)
			if d < bestD then
				best, bestD = place, d
			end
		end
	end
	return best, bestD
end

-- Ombrage du relief : lumière venue du nord-ouest. Renvoie un facteur multiplicatif (autour de 1).
-- hW, hE, hN, hS : altitudes des quatre voisins ; cell : taille d'une case en studs.
function MapMath.hillshade(
	hW: number,
	hE: number,
	hN: number,
	hS: number,
	cell: number,
	exaggeration: number?
): number
	local gx = (hE - hW) / (2 * cell)
	local gz = (hS - hN) / (2 * cell)
	local lit = (gx + gz) * 0.7071
	return MapMath.clamp(1 + lit * (exaggeration or 1.8), 0.55, 1.4)
end

-- Couleur du sol sur le parchemin : la palette du jeu, adoucie, ombrée selon le relief.
function MapMath.terrainColor(
	material: string,
	height: number,
	shade: number,
	palette: { [string]: RGB }?
): RGB
	local base = (palette and palette[material]) or MapMath.extraColors[material] or GREY
	local soft = MapMath.mix(base, MapMath.PARCHMENT, 0.4)
	local altitude = 1 + MapMath.clamp(height / 2500, 0, 0.1)
	return MapMath.scale(soft, shade * altitude)
end

-- Couleur de l'eau : claire près du rivage (depth 0), plus profonde au large (depth 1).
function MapMath.waterColor(depth: number, water: RGB?): RGB
	local base = water or MapMath.WATER_FALLBACK
	local shallow = MapMath.mix(base, MapMath.PARCHMENT, 0.5)
	local deep = MapMath.scale(MapMath.mix(base, { 40, 96, 140 }, 0.5), 0.9)
	return MapMath.mix(shallow, deep, MapMath.clamp(depth, 0, 1))
end

-- Vrai sur les portions « tracées » d'un pointillé : `dash` pixels pleins puis `gap` pixels vides.
function MapMath.dashOn(distance: number, dash: number, gap: number): boolean
	local period = dash + gap
	if period <= 0 then
		return true
	end
	return distance % period < dash
end

-- Le terrain est de l'eau sous le niveau de la mer (le sol terrestre y est submergé).
function MapMath.isWater(height: number): boolean
	return height < 0
end

-- Hors de ce rayon autour du centre du continent, c'est la pleine mer : inutile d'échantillonner.
function MapMath.isOpenSea(x: number, z: number, radius: number, margin: number): boolean
	return math.sqrt(x * x + z * z) > radius + margin
end

-- Longueur cumulée d'une ligne brisée (points { x, z }) : sert au pointillé.
function MapMath.polylineLength(points: { { number } }): number
	local total = 0
	for i = 2, #points do
		local dx, dz = points[i][1] - points[i - 1][1], points[i][2] - points[i - 1][2]
		total += math.sqrt(dx * dx + dz * dz)
	end
	return total
end

-- Met un identifiant en forme lisible quand aucun nom n'existe ("sylve_grise" -> "Sylve Grise").
function MapMath.prettify(id: string): string
	local words = {}
	for word in string.gmatch(id, "[^_]+") do
		table.insert(words, string.upper(string.sub(word, 1, 1)) .. string.sub(word, 2))
	end
	return table.concat(words, " ")
end

return MapMath
