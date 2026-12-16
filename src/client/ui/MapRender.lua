--!strict
-- Rendu de la carte du monde : échantillonne le MÊME relief que le terrain serveur (Relief, ContinentData,
-- MapLayout) et peint une carte manuscrite sur parchemin : relief ombré, côtes encrées en double trait,
-- hachures de montagnes, petits arbres, fleuve, routes en pointillés, bordure, rose des vents.
-- Le tracé se fait dans un tampon RGBA, par tranches, dans une tâche asynchrone (aucun gel) ; le
-- résultat est écrit dans une EditableImage (voir `createSurface`) ou, à défaut, transformé en cadres.

local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MapMath = require(Shared.logic.MapMath)

type RGB = MapMath.RGB

export type Options = {
	size: number, -- côté de l'image en pixels
	cx: number, -- centre de la fenêtre dans le monde
	cz: number,
	span: number, -- étendue du monde couverte (studs)
	world: boolean, -- vrai : carte entière avec bordure, rose des vents et cartouche
	lineScale: number, -- épaisseur et pas des traits (1 = image de 1024 pixels sur le continent)
	decor: boolean, -- vrai : arbres, hachures de montagnes, vagues
	budget: number?, -- secondes de calcul par image avant de rendre la main
}

export type Sink = {
	band: ((y0: number, rows: number, data: buffer) -> ())?,
	progress: ((fraction: number) -> ())?,
	finish: (pixels: buffer, size: number) -> (),
}

export type Handle = {
	cancel: () -> (),
	isDone: () -> boolean,
}

local MapRender = {}

-- Emplacements (fractions de l'image) des ornements de la carte du monde ; l'interface y pose ses textes.
MapRender.CARTOUCHE = { x0 = 0.045, y0 = 0.04, x1 = 0.335, y1 = 0.115 }
MapRender.ROSE = { x = 0.865, y = 0.865, r = 0.075 }

local SEA_MARGIN = 3200 -- au-delà du rayon du continent + cette marge : pleine mer, sans calcul
local SEA_DEPTH = 34 -- profondeur (studs) à partir de laquelle l'eau est la plus sombre
local LAG = 3 -- lignes d'avance nécessaires à l'ombrage et aux côtes
local BAND_ROWS = 32

local INK = MapMath.INK
local PARCHMENT = MapMath.PARCHMENT
local CREAM: RGB = { 247, 240, 222 }
local ROAD_INK: RGB = { 112, 78, 48 }
local PATH_INK: RGB = { 120, 92, 66 }
local TREE_GREEN: RGB = { 84, 122, 64 }
local TREE_LIGHT: RGB = { 120, 156, 84 }
local ROCK_SHADE: RGB = { 126, 110, 98 }
local SNOW_LIT: RGB = { 250, 248, 240 }

-- Image modifiable : nil si l'API n'est pas disponible (ou refusée) ; le repli utilise des cadres.
function MapRender.createSurface(size: number): any?
	local ok, created = pcall(function()
		return AssetService:CreateEditableImage({ Size = Vector2.new(size, size) })
	end)
	local image: any = created
	if not ok or image == nil then
		return nil
	end
	local probe = pcall(function()
		(image :: any):WritePixelsBuffer(Vector2.new(0, 0), Vector2.new(1, 1), buffer.create(4))
	end)
	if not probe then
		pcall(function()
			(image :: any):Destroy()
		end)
		return nil
	end
	return image
end

-- Vrai si les images modifiables sont utilisables (résultat mémorisé après le premier essai).
local supportsCache: boolean? = nil
function MapRender.supportsImages(): boolean
	if supportsCache == nil then
		local probe = MapRender.createSurface(1)
		supportsCache = probe ~= nil
		MapRender.destroy(probe)
	end
	return supportsCache :: boolean
end

-- Contenu d'image pour un ImageLabel (nil si refusé).
function MapRender.content(image: any): Content?
	local ok, content = pcall(function()
		return Content.fromObject(image)
	end)
	if ok then
		return content
	end
	return nil
end

function MapRender.write(image: any, y0: number, rows: number, size: number, data: buffer): boolean
	local ok = pcall(function()
		image:WritePixelsBuffer(Vector2.new(0, y0), Vector2.new(size, rows), data)
	end)
	return ok
end

function MapRender.destroy(image: any?)
	if image ~= nil then
		pcall(function()
			(image :: any):Destroy()
		end)
	end
end

-- Agrandit un tampon carré par plus proche voisin (aperçu rapide avant le tracé fin).
function MapRender.upscale(source: buffer, fromSize: number, toSize: number): buffer
	local out = buffer.create(toSize * toSize * 4)
	local ratio = fromSize / toSize
	for y = 0, toSize - 1 do
		local sy = math.min(fromSize - 1, math.floor(y * ratio))
		for x = 0, toSize - 1 do
			local sx = math.min(fromSize - 1, math.floor(x * ratio))
			buffer.writeu32(
				out,
				(y * toSize + x) * 4,
				buffer.readu32(source, (sy * fromSize + sx) * 4)
			)
		end
	end
	return out
end

-- Repli sans EditableImage : cadres de couleur, une ligne à la fois, couleurs quantifiées (4 bits par
-- canal) pour fusionner les plages identiques. Le conteneur occupe tout son parent (échelle relative).
-- Il est créé invisible et construit par tranches (aucun gel) ; l'appelant le rend visible.
-- `alive` (facultatif) : si elle renvoie faux, la construction s'arrête et renvoie nil.
function MapRender.buildFrames(
	parent: Instance,
	pixels: buffer,
	size: number,
	alive: (() -> boolean)?
): Frame?
	local root = Instance.new("Frame")
	root.Name = "MapFrames"
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.Size = UDim2.fromScale(1, 1)
	root.Visible = false
	root.Parent = parent
	local function key(x: number, y: number): number
		local o = (y * size + x) * 4
		return bit32.lshift(bit32.rshift(buffer.readu8(pixels, o), 4), 8)
			+ bit32.lshift(bit32.rshift(buffer.readu8(pixels, o + 1), 4), 4)
			+ bit32.rshift(buffer.readu8(pixels, o + 2), 4)
	end
	local function emit(x0: number, x1: number, y: number, k: number)
		local frame = Instance.new("Frame")
		frame.BorderSizePixel = 0
		frame.BackgroundColor3 = Color3.fromRGB(
			bit32.rshift(k, 8) * 16 + 8,
			bit32.band(bit32.rshift(k, 4), 15) * 16 + 8,
			bit32.band(k, 15) * 16 + 8
		)
		frame.Position = UDim2.fromScale(x0 / size, y / size)
		frame.Size = UDim2.fromScale((x1 - x0 + 1) / size, 1.05 / size)
		frame.Parent = root
	end
	for y = 0, size - 1 do
		local start = 0
		local current = key(0, y)
		for x = 1, size do
			local k = if x < size then key(x, y) else -1
			if k ~= current then
				emit(start, x - 1, y, current)
				start, current = x, k
			end
		end
		if y % 8 == 7 then
			task.wait()
			if alive ~= nil and not alive() then
				root:Destroy()
				return nil
			end
		end
	end
	return root
end

-- Lance le tracé. `relief` : Relief.new(ContinentData, MapLayout).
function MapRender.run(relief: any, continent: any, layout: any, opts: Options, sink: Sink): Handle
	local size = opts.size
	local span = opts.span
	local cx, cz = opts.cx, opts.cz
	local cell = span / size
	local budget = opts.budget or 0.008
	local scale = opts.lineScale
	local cancelled = false
	local finished = false

	local palette: { [string]: RGB } = {}
	for name, rgb in continent.style.materials do
		palette[name] = { rgb[1], rgb[2], rgb[3] }
	end
	local waterRgb: RGB =
		{ continent.style.water[1], continent.style.water[2], continent.style.water[3] }

	local heights = buffer.create(size * size * 4)
	local mats = buffer.create(size * size)
	local pixels = buffer.create(size * size * 4)
	local matNames: { string } = {}
	local matIds: { [string]: number } = {}

	local frameStart = os.clock()
	-- Rend la main à Roblox quand le budget de l'image est dépensé ; faux si le tracé est annulé.
	local function pace(): boolean
		if os.clock() - frameStart >= budget then
			task.wait()
			frameStart = os.clock()
		end
		return not cancelled
	end

	local function lw(base: number): number
		return math.max(1, math.floor(base * scale + 0.5))
	end

	local function heightAt(x: number, y: number): number
		x = math.clamp(x, 0, size - 1)
		y = math.clamp(y, 0, size - 1)
		return buffer.readf32(heights, (y * size + x) * 4)
	end

	local function materialAt(x: number, y: number): string
		local id = buffer.readu8(mats, y * size + x)
		return matNames[id] or ""
	end

	-- Tampon : un point, mélangé au fond avec l'opacité `a`.
	local function plot(x: number, y: number, c: RGB, a: number)
		x, y = math.floor(x), math.floor(y)
		if x < 0 or y < 0 or x >= size or y >= size then
			return
		end
		local o = (y * size + x) * 4
		if a >= 0.999 then
			buffer.writeu8(pixels, o, math.floor(c[1] + 0.5))
			buffer.writeu8(pixels, o + 1, math.floor(c[2] + 0.5))
			buffer.writeu8(pixels, o + 2, math.floor(c[3] + 0.5))
		else
			for i = 0, 2 do
				local old = buffer.readu8(pixels, o + i)
				buffer.writeu8(pixels, o + i, math.floor(old + (c[i + 1] - old) * a + 0.5))
			end
		end
		buffer.writeu8(pixels, o + 3, 255)
	end

	local function disc(x: number, y: number, radius: number, c: RGB, a: number)
		local reach = math.ceil(radius)
		for dy = -reach, reach do
			for dx = -reach, reach do
				if dx * dx + dy * dy <= radius * radius + 0.25 then
					plot(x + dx, y + dy, c, a)
				end
			end
		end
	end

	local function blob(x: number, y: number, width: number, c: RGB, a: number)
		if width <= 1 then
			plot(x, y, c, a)
		else
			disc(x, y, width / 2 - 0.2, c, a)
		end
	end

	local function toPx(x: number, z: number): (number, number)
		return MapMath.worldToPixel(x, z, cx, cz, span, size)
	end

	local function line(
		x0: number,
		y0: number,
		x1: number,
		y1: number,
		width: number,
		c: RGB,
		a: number
	)
		local length = math.sqrt((x1 - x0) ^ 2 + (y1 - y0) ^ 2)
		local steps = math.max(1, math.ceil(length))
		for s = 0, steps do
			local t = s / steps
			blob(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, width, c, a)
		end
	end

	local function fillTriangle(
		x0: number,
		y0: number,
		x1: number,
		y1: number,
		x2: number,
		y2: number,
		c: RGB,
		a: number
	)
		local minX = math.max(0, math.floor(math.min(x0, x1, x2)))
		local maxX = math.min(size - 1, math.ceil(math.max(x0, x1, x2)))
		local minY = math.max(0, math.floor(math.min(y0, y1, y2)))
		local maxY = math.min(size - 1, math.ceil(math.max(y0, y1, y2)))
		local area = (x1 - x0) * (y2 - y0) - (x2 - x0) * (y1 - y0)
		if math.abs(area) < 1e-6 then
			return
		end
		for y = minY, maxY do
			for x = minX, maxX do
				local px, py = x + 0.5, y + 0.5
				local w0 = ((x1 - px) * (y2 - py) - (x2 - px) * (y1 - py)) / area
				local w1 = ((x2 - px) * (y0 - py) - (x0 - px) * (y2 - py)) / area
				local w2 = 1 - w0 - w1
				if w0 >= 0 and w1 >= 0 and w2 >= 0 then
					plot(x, y, c, a)
				end
			end
		end
	end

	-- Ligne brisée (points du monde), pleine ou en pointillé.
	local function strokePath(
		points: { { number } },
		width: number,
		c: RGB,
		a: number,
		dash: number?,
		gap: number?
	)
		local travelled = 0
		for i = 2, #points do
			local x0, y0 = toPx(points[i - 1][1], points[i - 1][2])
			local x1, y1 = toPx(points[i][1], points[i][2])
			local length = math.sqrt((x1 - x0) ^ 2 + (y1 - y0) ^ 2)
			local outside = math.max(x0, x1) < -4
				or math.min(x0, x1) > size + 4
				or math.max(y0, y1) < -4
				or math.min(y0, y1) > size + 4
			if not outside then
				local steps = math.max(1, math.ceil(length))
				for s = 0, steps - 1 do
					local d = travelled + length * s / steps
					if dash == nil or gap == nil or MapMath.dashOn(d, dash, gap) then
						local t = s / steps
						blob(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, width, c, a)
					end
				end
			end
			travelled += length
		end
	end

	-- Montagne hachurée : face éclairée à gauche, face ombrée à droite, contour à l'encre.
	local function stampPeak(px: number, py: number, r: number, snowy: boolean)
		local apexX, apexY = px, py - r
		local leftX, leftY = px - r, py + r * 0.6
		local rightX, rightY = px + r, py + r * 0.6
		local baseY = py + r * 0.6
		fillTriangle(apexX, apexY, leftX, leftY, px, baseY, if snowy then SNOW_LIT else CREAM, 0.9)
		fillTriangle(apexX, apexY, rightX, rightY, px, baseY, ROCK_SHADE, 0.85)
		line(apexX, apexY, leftX, leftY, 1, INK, 0.85)
		line(apexX, apexY, rightX, rightY, 1, INK, 0.85)
		-- hachures sur la face ombrée
		for k = 1, math.floor(r / 2) do
			local f = k / (math.floor(r / 2) + 1)
			line(
				px + r * f * 0.9,
				baseY - r * 0.2 * (1 - f),
				px + r * f * 0.35,
				py - r * (1 - f) * 0.55,
				1,
				INK,
				0.5
			)
		end
	end

	local function stampTree(px: number, py: number, r: number)
		plot(px, py + r, INK, 0.8)
		disc(px, py, r + 0.6, INK, 0.55)
		disc(px, py, r, TREE_GREEN, 0.95)
		plot(px - r * 0.4, py - r * 0.4, TREE_LIGHT, 0.9)
	end

	-- Ombre, couleur et traits d'une ligne de pixels (les LAG lignes suivantes sont déjà échantillonnées).
	local function shadeRow(r: number)
		for x = 0, size - 1 do
			local h = heightAt(x, r)
			local color: RGB
			if MapMath.isWater(h) then
				color = MapMath.waterColor(-h / SEA_DEPTH, waterRgb)
				-- Second trait de côte, en mer, à trois pixels du premier.
				local landAt3 = heightAt(x - 3, r) >= 0
					or heightAt(x + 3, r) >= 0
					or heightAt(x, r - 3) >= 0
					or heightAt(x, r + 3) >= 0
				if landAt3 then
					local near = heightAt(x - 1, r) >= 0
						or heightAt(x + 1, r) >= 0
						or heightAt(x, r - 1) >= 0
						or heightAt(x, r + 1) >= 0
						or heightAt(x - 2, r) >= 0
						or heightAt(x + 2, r) >= 0
						or heightAt(x, r - 2) >= 0
						or heightAt(x, r + 2) >= 0
					if not near then
						color = MapMath.mix(color, INK, 0.38)
					end
				end
			else
				local shade = MapMath.hillshade(
					heightAt(x - 1, r),
					heightAt(x + 1, r),
					heightAt(x, r - 1),
					heightAt(x, r + 1),
					cell,
					1.8
				)
				color = MapMath.terrainColor(materialAt(x, r), h, shade, palette)
				if
					MapMath.isWater(heightAt(x - 1, r))
					or MapMath.isWater(heightAt(x + 1, r))
					or MapMath.isWater(heightAt(x, r - 1))
					or MapMath.isWater(heightAt(x, r + 1))
				then
					color = MapMath.mix(color, INK, 0.8)
				end
			end
			-- Grain du papier.
			local grain = 1 + (MapMath.hash(x, r, 7) - 0.5) * 0.05
			local o = (r * size + x) * 4
			buffer.writeu8(pixels, o, math.clamp(math.floor(color[1] * grain + 0.5), 0, 255))
			buffer.writeu8(pixels, o + 1, math.clamp(math.floor(color[2] * grain + 0.5), 0, 255))
			buffer.writeu8(pixels, o + 2, math.clamp(math.floor(color[3] * grain + 0.5), 0, 255))
			buffer.writeu8(pixels, o + 3, 255)
		end
	end

	local lastBand = 0
	local function emitBand(upTo: number)
		local rows = upTo - lastBand + 1
		if rows <= 0 then
			return
		end
		if sink.band ~= nil then
			local data = buffer.create(rows * size * 4)
			buffer.copy(data, 0, pixels, lastBand * size * 4, rows * size * 4)
			sink.band(lastBand, rows, data)
		end
		lastBand = upTo + 1
	end

	local function decorate(): boolean
		local trees, peaks = opts.decor, opts.decor
		-- Fleuve, routes et chemins de montagne.
		strokePath(continent.river, lw(2.6), MapMath.waterColor(0.55, waterRgb), 0.95, nil, nil)
		for _, road in continent.roads do
			strokePath(road, lw(1.5), ROAD_INK, 0.92, lw(3), lw(2.4))
		end
		for _, path in layout.paths do
			strokePath(path.points, lw(1.2), PATH_INK, 0.85, lw(2), lw(2.4))
		end
		if not pace() then
			return false
		end

		local treeStep = math.max(5, math.floor(9 * scale))
		local peakStep = math.max(6, math.floor(8 * scale))
		local treeRadius = math.max(1, math.floor(1.8 * scale + 0.5))
		local peakRadius = math.max(2, math.floor(3 * scale + 0.5))

		if peaks then
			for gy = 0, size // peakStep do
				if not pace() then
					return false
				end
				for gx = 0, size // peakStep do
					local px = math.floor(gx * peakStep + MapMath.hash(gx, gy, 11) * peakStep)
					local py = math.floor(gy * peakStep + MapMath.hash(gx, gy, 12) * peakStep)
					if px < size and py < size then
						local h = heightAt(px, py)
						local m = materialAt(px, py)
						if h > 170 and (m == "Rock" or m == "Snow" or m == "Slate") then
							if MapMath.hash(gx, gy, 13) < 0.85 then
								local big = if h > 600 then 1 else 0
								stampPeak(px, py, peakRadius + big, m == "Snow")
							end
						end
					end
				end
			end
		end

		if trees then
			for gy = 0, size // treeStep do
				if not pace() then
					return false
				end
				for gx = 0, size // treeStep do
					local px = math.floor(gx * treeStep + MapMath.hash(gx, gy, 21) * treeStep)
					local py = math.floor(gy * treeStep + MapMath.hash(gx, gy, 22) * treeStep)
					if px < size and py < size then
						local h = heightAt(px, py)
						local m = materialAt(px, py)
						if h > 4 then
							local chance = if m == "LeafyGrass"
								then 0.72
								elseif m == "Grass" then 0.05
								else 0
							if chance > 0 and MapMath.hash(gx, gy, 23) < chance then
								stampTree(px, py, treeRadius)
							end
						end
					end
				end
			end

			-- Vagues : petits « ~ » semés au large.
			local waveStep = math.max(18, math.floor(34 * scale))
			local waveInk = MapMath.mix(INK, waterRgb, 0.35)
			local wave = {
				{ -3, 0 },
				{ -2, -1 },
				{ -1, -1 },
				{ 0, 0 },
				{ 1, 1 },
				{ 2, 1 },
				{ 3, 0 },
			}
			for gy = 0, size // waveStep do
				if not pace() then
					return false
				end
				for gx = 0, size // waveStep do
					local px = math.floor(gx * waveStep + MapMath.hash(gx, gy, 31) * waveStep)
					local py = math.floor(gy * waveStep + MapMath.hash(gx, gy, 32) * waveStep)
					if px < size and py < size and heightAt(px, py) < -SEA_DEPTH * 0.6 then
						if MapMath.hash(gx, gy, 33) < 0.6 then
							for _, p in wave do
								plot(px + p[1], py + p[2], waveInk, 0.42)
							end
						end
					end
				end
			end
		end

		-- Villages perchés : petites maisons à l'encre.
		for _, village in layout.villages do
			local px, py = toPx(village.x, village.z)
			plot(px, py, INK, 1)
			disc(px, py, lw(1.6), INK, 1)
			disc(px, py, math.max(0.5, lw(1.6) - 1), CREAM, 1)
		end
		return true
	end

	local function decorateWorld()
		local u = size / 1024
		local function inset(d: number, width: number)
			local lo, hi = d, size - 1 - d
			line(lo, lo, hi, lo, width, INK, 0.9)
			line(hi, lo, hi, hi, width, INK, 0.9)
			line(hi, hi, lo, hi, width, INK, 0.9)
			line(lo, hi, lo, lo, width, INK, 0.9)
		end
		-- Marge de parchemin.
		local margin = math.floor(20 * u)
		for y = 0, size - 1 do
			for x = 0, size - 1 do
				if x < margin or y < margin or x >= size - margin or y >= size - margin then
					local g = 1 + (MapMath.hash(x, y, 5) - 0.5) * 0.05
					plot(x, y, MapMath.scale(PARCHMENT, g), 1)
				end
			end
		end
		inset(math.floor(8 * u), math.max(1, math.floor(2.2 * u)))
		inset(math.floor(15 * u), 1)
		for _, corner in { { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } } do
			local px = if corner[1] == 0 then 12 * u else size - 1 - 12 * u
			local py = if corner[2] == 0 then 12 * u else size - 1 - 12 * u
			disc(px, py, math.max(2, 3.2 * u), INK, 1)
			disc(px, py, math.max(1, 1.6 * u), CREAM, 1)
		end

		-- Cartouche du titre (le texte est posé par l'interface).
		local c = MapRender.CARTOUCHE
		local x0, y0, x1, y1 = c.x0 * size, c.y0 * size, c.x1 * size, c.y1 * size
		for y = math.floor(y0), math.floor(y1) do
			for x = math.floor(x0), math.floor(x1) do
				plot(x, y, MapMath.mix(PARCHMENT, CREAM, 0.35), 0.96)
			end
		end
		line(x0, y0, x1, y0, math.max(1, 2 * u), INK, 0.95)
		line(x1, y0, x1, y1, math.max(1, 2 * u), INK, 0.95)
		line(x1, y1, x0, y1, math.max(1, 2 * u), INK, 0.95)
		line(x0, y1, x0, y0, math.max(1, 2 * u), INK, 0.95)
		local gap = 5 * u
		line(x0 + gap, y0 + gap, x1 - gap, y0 + gap, 1, INK, 0.7)
		line(x1 - gap, y0 + gap, x1 - gap, y1 - gap, 1, INK, 0.7)
		line(x1 - gap, y1 - gap, x0 + gap, y1 - gap, 1, INK, 0.7)
		line(x0 + gap, y1 - gap, x0 + gap, y0 + gap, 1, INK, 0.7)

		-- Rose des vents : quatre pointes longues, quatre courtes, double cercle.
		local rose = MapRender.ROSE
		local rx, ry, rr = rose.x * size, rose.y * size, rose.r * size
		for step = 0, 63 do
			local angle = step / 64 * math.pi * 2
			plot(rx + math.cos(angle) * rr * 0.62, ry + math.sin(angle) * rr * 0.62, INK, 0.85)
			plot(rx + math.cos(angle) * rr * 0.68, ry + math.sin(angle) * rr * 0.68, INK, 0.55)
		end
		for k = 0, 3 do
			local angle = math.pi / 4 + k * math.pi / 2
			local dx, dy = math.cos(angle), math.sin(angle)
			local nx, ny = -dy, dx
			local half = rr * 0.09
			local tipX, tipY = rx + dx * rr * 0.58, ry + dy * rr * 0.58
			fillTriangle(
				tipX,
				tipY,
				rx + nx * half,
				ry + ny * half,
				rx - nx * half,
				ry - ny * half,
				ROCK_SHADE,
				0.7
			)
			line(tipX, tipY, rx + nx * half, ry + ny * half, 1, INK, 0.8)
			line(tipX, tipY, rx - nx * half, ry - ny * half, 1, INK, 0.8)
		end
		for k = 0, 3 do
			local angle = k * math.pi / 2
			local dx, dy = math.cos(angle), math.sin(angle)
			local nx, ny = -dy, dx
			local half = rr * 0.15
			local tipX, tipY = rx + dx * rr, ry + dy * rr
			fillTriangle(tipX, tipY, rx, ry, rx + nx * half, ry + ny * half, INK, 0.95)
			fillTriangle(tipX, tipY, rx, ry, rx - nx * half, ry - ny * half, CREAM, 0.95)
			line(tipX, tipY, rx + nx * half, ry + ny * half, 1, INK, 0.9)
			line(tipX, tipY, rx - nx * half, ry - ny * half, 1, INK, 0.9)
		end
		disc(rx, ry, math.max(1.5, rr * 0.07), INK, 1)
	end

	task.spawn(function()
		local sea = continent.radius
		for y = 0, size - 1 do
			local wz = cz + ((y + 0.5) / size - 0.5) * span
			for x = 0, size - 1 do
				if x % 32 == 0 and not pace() then
					return
				end
				local wx = cx + ((x + 0.5) / size - 0.5) * span
				local h, id = -SEA_DEPTH, 0
				if not MapMath.isOpenSea(wx, wz, sea, SEA_MARGIN) then
					local material: string
					h, material = relief.sample(wx, wz)
					id = matIds[material]
					if id == nil then
						table.insert(matNames, material)
						id = #matNames
						matIds[material] = id
					end
				end
				buffer.writef32(heights, (y * size + x) * 4, h)
				buffer.writeu8(mats, y * size + x, id)
			end
			if y >= LAG then
				shadeRow(y - LAG)
				if (y - LAG + 1) % BAND_ROWS == 0 then
					emitBand(y - LAG)
					if sink.progress ~= nil then
						sink.progress((y + 1) / size * 0.9)
					end
				end
			end
		end
		for r = math.max(0, size - LAG), size - 1 do
			shadeRow(r)
		end
		emitBand(size - 1)
		if not pace() then
			return
		end
		if not decorate() then
			return
		end
		if opts.world then
			decorateWorld()
		end
		if cancelled then
			return
		end
		finished = true
		if sink.progress ~= nil then
			sink.progress(1)
		end
		sink.finish(pixels, size)
	end)

	return {
		cancel = function()
			cancelled = true
		end,
		isDone = function()
			return finished
		end,
	}
end

return MapRender
