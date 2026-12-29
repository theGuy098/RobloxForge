--!strict
--!native
--!optimize 2
-- Lecteur du continent dessiné : hauteur, eau et biome en tout point (x, z), en studs du jeu.
-- La région d'un point se lit ailleurs : logic/Region.lua.
-- Logique pure et déterministe : la grille (src/shared/data/carte) est injectée, aucun état ne change
-- après `new`. Couches, dans l'ordre : grille de 64,5 studs lue par une cubique (aucune facette),
-- détail fin par bruit (un pré n'est pas lisse, une pente raide est rocheuse), lacs, puis rivières
-- creusées depuis leur tracé, car leur lit est plus fin que la grille.

-- Tracé : « x,z,altitude,largeur;... ». `type` : genre de route, absent pour une rivière.
export type Line = { id: string, points: string, type: string? }

export type Data = {
	taille: number,
	etendue: number,
	-- Extrait rectangulaire de la grille ; absents pour le continent entier.
	lignes: number?,
	case: number?,
	gauche: number?,
	haut: number?,
	pas: number,
	base: number,
	hauteurs: { string },
	biomes: string,
	eaux: {
		rivieres: { Line },
		lacs: { { id: string, x: number, z: number, r: number, y: number } },
	},
	routes: { Line }?,
	-- Terrains à bâtir : les petites bosses du sol s'y effacent.
	-- Rectangles dont le sol ne bouge plus : les rives d'un lac y gardent leur dessin d'origine.
	figes: { { x0: number, x1: number, z0: number, z1: number } }?,
	calmes: { { x0: number, x1: number, z0: number, z1: number } }?,
	nomsBiomes: { string },
}

export type WaterKind = "mer" | "lac" | "riviere"
export type WayKind = "principale" | "secondaire" | "sentier"

export type Reader = {
	extent: number,
	raw: (x: number, z: number) -> (number, number),
	height: (x: number, z: number) -> number,
	-- hauteur, niveau de l'eau (nil au sec), nature de l'eau, pente, distance à la rive la plus proche
	-- (négative dans l'eau, infinie loin de tout lac et de toute rivière), puis la route la plus proche :
	-- distance à son axe, demi-largeur et type (nil au loin)
	sample: (
		x: number,
		z: number
	) -> (number, number?, WaterKind?, number, number, number, number, WayKind?),
	biome: (x: number, z: number) -> string?,
}

-- Codage de tools/carte/exporter_grille.py : à changer des deux côtés à la fois.
local ZERO, RUN, ABSOLUTE, REPEAT, SYMBOLS = 44, 89, 90, 46, 93

local SEA_LEVEL = 0
local HASH = 256 -- côté des cases qui retrouvent les tronçons de rivière proches (studs)
local BANK = 100 -- portée d'une rivière au-delà de son eau (studs)
local LEVEE = 40 -- largeur où la berge reste garantie au-dessus de l'eau (studs)
local FREEBOARD = 1.2 -- hauteur minimale de la berge au-dessus de l'eau (studs)
local LAKE_WARP, RIVER_WARP = 26, 7 -- rives irrégulières (studs)
local RIVER_DEPTH = 6 -- fond minimal au milieu (studs) : moins profonde, l'eau disparaît vue de loin
local BAY, BAY_SCALE = 0.09, 0.55 -- grandes anses d'un lac, en part de son rayon : jamais un cercle parfait
local WIDE_BAY = 0.17 -- supplément loin des terrains figés : criques et presqu'îles, visibles jusque sur la carte
local FROZEN_EDGE = 900 -- distance à un terrain figé où ce supplément atteint sa pleine valeur (studs)
local CALM_EDGE = 250 -- bordure où le sol d'une ville reprend ses bosses (studs)
local CALM = 0.22 -- part des bosses gardée sous une ville
local ISLAND = 150 -- distance à la rive au-delà de laquelle une terre émergée est une île (studs)
local SHOULDER = 90 -- talus de route le plus large (studs)
local BIOME_WARP = 60 -- frontières de biome dentelées, environ une case de grille (studs)
local BIOME_MELT = 75 -- lisière fondue case par case (studs) : pas de ligne nette entre deux sols

-- Table symbole (octet) vers valeur : ASCII imprimable sans guillemet ni barre oblique inverse.
local VALUE = table.create(256, 0)
do
	local index = 0
	for byte = 32, 126 do
		if byte ~= 34 and byte ~= 92 then
			VALUE[byte + 1] = index
			index += 1
		end
	end
end

local CarteRelief = {}

local function smooth(a: number, b: number, v: number): number
	local t = math.clamp((v - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

local function decodeHeights(chunks: { string }, n: number, rows: number): buffer
	local source = buffer.fromstring(table.concat(chunks))
	local out = buffer.create(n * rows * 2)
	local cursor, cell, total, row = 0, 0, n * rows, n * 2
	while cell < total do
		local code = VALUE[buffer.readu8(source, cursor) + 1]
		cursor += 1
		local count, delta = 1, code - ZERO
		if code == RUN then
			count, delta = VALUE[buffer.readu8(source, cursor) + 1], 0
			cursor += 1
		elseif code == ABSOLUTE then
			local high = VALUE[buffer.readu8(source, cursor) + 1]
			local low = VALUE[buffer.readu8(source, cursor + 1) + 1]
			buffer.writeu16(out, cell * 2, high * SYMBOLS + low)
			cursor += 2
			cell += 1
			continue
		end
		for _ = 1, count do
			local at = cell * 2
			local west = if cell % n > 0 then buffer.readu16(out, at - 2) else -1
			local north = if cell >= n then buffer.readu16(out, at - row) else -1
			local guess = 0
			if west >= 0 and north >= 0 then
				guess = west + north - buffer.readu16(out, at - row - 2)
			elseif west >= 0 then
				guess = west
			elseif north >= 0 then
				guess = north
			end
			buffer.writeu16(out, at, guess + delta)
			cell += 1
		end
	end
	return out
end

local function decodeRuns(text: string, total: number): buffer
	local source = buffer.fromstring(text)
	local out = buffer.create(total)
	local cursor, cell = 0, 0
	while cell < total do
		local code = VALUE[buffer.readu8(source, cursor) + 1]
		cursor += 1
		local count = 1
		if code >= REPEAT then
			code -= REPEAT
			count = VALUE[buffer.readu8(source, cursor) + 1]
			cursor += 1
		end
		buffer.fill(out, cell, code, count)
		cell += count
	end
	return out
end

type Segment = {
	x: number,
	z: number,
	y: number,
	w: number,
	dx: number,
	dz: number,
	dy: number,
	dw: number,
	inv: number, -- 1 / longueur² ; 0 pour un tronçon nul
	kind: string?, -- type de route
}

local function key(cx: number, cz: number): number
	return cx * 4096 + cz
end

-- Range chaque tronçon de rivière ou de route dans toutes les cases qu'il peut influencer.
local function indexLines(lines: { Line }, around: number): { [number]: { Segment } }
	local grid: { [number]: { Segment } } = {}
	for _, line in lines do
		local px, pz, py, pw = nil :: number?, 0, 0, 0
		for sx, sz, sy, sw in string.gmatch(line.points, "([^,;]+),([^,;]+),([^,;]+),([^,;]+)") do
			local x, z = tonumber(sx) :: number, tonumber(sz) :: number
			local y, w = tonumber(sy) :: number, tonumber(sw) :: number
			if px then
				local dx, dz = x - px, z - pz
				local square = dx * dx + dz * dz
				local segment: Segment = {
					x = px,
					z = pz,
					y = py,
					w = pw,
					dx = dx,
					dz = dz,
					dy = y - py,
					dw = w - pw,
					inv = if square > 0 then 1 / square else 0,
					kind = line.type,
				}
				local reach = math.max(w, pw) / 2 + around
				for cx = (math.min(x, px) - reach) // HASH, (math.max(x, px) + reach) // HASH do
					for cz = (math.min(z, pz) - reach) // HASH, (math.max(z, pz) + reach) // HASH do
						local list = grid[key(cx, cz)]
						if list then
							table.insert(list, segment)
						else
							grid[key(cx, cz)] = { segment }
						end
					end
				end
			end
			px, pz, py, pw = x, z, y, w
		end
	end
	return grid
end

function CarteRelief.new(data: Data): Reader
	local n, rows, extent = data.taille, data.lignes or data.taille, data.etendue
	local left, top = data.gauche or -extent, data.haut or -extent
	local cell = data.case or 2 * extent / (n - 1)
	local heights = decodeHeights(data.hauteurs, n, rows)
	local biomes = decodeRuns(data.biomes, n * rows)
	local rivers = indexLines(data.eaux.rivieres, BANK + RIVER_WARP)
	local ways = indexLines(data.routes or {}, SHOULDER + 4)
	local lakes = data.eaux.lacs
	local calm: { { x0: number, x1: number, z0: number, z1: number } } = data.calmes or {}
	local step, base, last = data.pas, data.base, n - 1
	local lastRow = rows - 1

	-- Une ligne de quatre valeurs : valeur interpolée et dérivée selon x (Catmull-Rom).
	local function line(
		row: number,
		c0: number,
		c1: number,
		c2: number,
		c3: number,
		t: number
	): (number, number)
		local a = buffer.readu16(heights, row + c0)
		local b = buffer.readu16(heights, row + c1)
		local c = buffer.readu16(heights, row + c2)
		local d = buffer.readu16(heights, row + c3)
		local k1 = c - a
		local k2 = 2 * a - 5 * b + 4 * c - d
		local k3 = 3 * (b - c) + d - a
		return b + 0.5 * t * (k1 + t * (k2 + t * k3)), 0.5 * (k1 + t * (2 * k2 + 3 * t * k3))
	end

	local frozen: { { x0: number, x1: number, z0: number, z1: number } } = data.figes or {}
	-- Écart d'une rive au cercle dessiné : une grande houle, et une seconde plus courte.
	local function shoreline(x: number, z: number, r: number): (number, number)
		local scale = r * BAY_SCALE
		local wave = BAY * math.noise(x / scale, z / scale, 13.7)
		local away = math.huge
		for _, f in frozen do
			local ox = math.max(f.x0 - x, x - f.x1, 0)
			local oz = math.max(f.z0 - z, z - f.z1, 0)
			away = math.min(away, math.max(ox, oz))
		end
		local free = smooth(0, FROZEN_EDGE, away)
		if free > 0 then
			wave += free * WIDE_BAY * (math.noise(x / (r * 0.8), z / (r * 0.8), 21.3) + 0.45 * math.noise(
				x / (r * 0.27),
				z / (r * 0.27),
				27.9
			))
		end
		return r * wave, free
	end

	-- 1 en pleine nature, CALM au milieu d'une ville.
	local function rough(x: number, z: number): number
		local inside = 0
		for _, r in calm do
			local depth = math.min(x - r.x0, r.x1 - x, z - r.z0, r.z1 - z)
			if depth > inside then
				inside = depth
			end
		end
		return if inside > 0 then 1 - (1 - CALM) * smooth(0, CALM_EDGE, inside) else 1
	end

	-- Grille seule : hauteur et pente. Hors de la carte, la mer du bord se prolonge.
	local function raw(x: number, z: number): (number, number)
		local gx = math.clamp((x - left) / cell, 0, last)
		local gz = math.clamp((z - top) / cell, 0, lastRow)
		local j, i = math.min(math.floor(gx), last - 1), math.min(math.floor(gz), lastRow - 1)
		local tx, tz = gx - j, gz - i
		local c0, c1 = math.max(j - 1, 0) * 2, j * 2
		local c2, c3 = c1 + 2, math.min(j + 2, last) * 2
		local row = n * 2
		local h0, d0 = line(math.max(i - 1, 0) * row, c0, c1, c2, c3, tx)
		local h1, d1 = line(i * row, c0, c1, c2, c3, tx)
		local h2, d2 = line((i + 1) * row, c0, c1, c2, c3, tx)
		local h3, d3 = line(math.min(i + 2, lastRow) * row, c0, c1, c2, c3, tx)
		local k1, k2, k3 = h2 - h0, 2 * h0 - 5 * h1 + 4 * h2 - h3, 3 * (h1 - h2) + h3 - h0
		local value = h1 + 0.5 * tz * (k1 + tz * (k2 + tz * k3))
		local alongZ = 0.5 * (k1 + tz * (2 * k2 + 3 * tz * k3))
		local alongX = d1
			+ 0.5
				* tz
				* (d2 - d0 + tz * (2 * d0 - 5 * d1 + 4 * d2 - d3 + tz * (3 * (d1 - d2) + d3 - d0)))
		local slope = math.sqrt(alongX * alongX + alongZ * alongZ) * step / cell
		return value * step + base, slope
	end

	-- Bosses d'un pré (1 à 3 studs) ; mamelons sur les pentes ; arêtes de roche sur les vraies parois.
	-- Les mamelons ont un second rôle : de loin, Roblox allège le terrain par cases de 8 studs et une pente
	-- trop régulière y montre ses courbes de niveau en marches d'escalier. Un relief fin les efface.
	local function detail(x: number, z: number, slope: number): number
		local tilt = math.min(slope / 0.3, 1.7)
		local soft = 3.2 * math.noise(x / 137, z / 137, 11.3)
			+ (2.4 + 3.4 * tilt) * math.noise(x / 45, z / 45, 5.7)
			+ (1 + 1.1 * tilt) * math.noise(x / 19, z / 19, 2.9)
		local rock = smooth(0.75, 1.4, slope)
		if rock > 0 then
			local ridge = 0.5 - math.abs(math.noise(x / 120, z / 120, 31.7)) * 2
			local crag = 0.5 - math.abs(math.noise(x / 38, z / 38, 23.1)) * 2
			soft += rock * (18 * ridge + 6 * crag)
		end
		return soft
	end

	local function sample(
		x: number,
		z: number
	): (number, number?, WaterKind?, number, number, number, number, WayKind?)
		local ground, slope = raw(x, z)
		-- Le détail s'éteint au rivage : la ligne de côte dessinée reste la ligne de côte.
		local h = ground + detail(x, z, slope) * smooth(1, 14, math.abs(ground)) * rough(x, z)
		local level: number?, kind: WaterKind? = nil, nil
		local inLake, shore = false, math.huge

		for _, lake in lakes do
			local dx, dz = x - lake.x, z - lake.z
			local reach = lake.r * (1 + BAY + WIDE_BAY * 1.3) + BANK + LAKE_WARP
			if dx * dx + dz * dz < reach * reach then
				local swell, free = shoreline(x, z, lake.r)
				local out = math.sqrt(dx * dx + dz * dz)
					- lake.r
					+ LAKE_WARP * math.noise(x / 190, z / 190, 3.3)
					+ swell
				inLake = inLake or out < 0
				shore = math.min(shore, out)
				-- Loin des rives, un fond plus haut que l'eau est une île dessinée (Tour de la Guilde).
				-- Plus près, seule une vraie butte compte : la rive pleine de la grille n'est pas une île.
				local isle = if out < -ISLAND - lake.r * (0.2 + 0.15 * free)
					then -3
					else 5 + 5 * free
				if out < -ISLAND and ground > lake.y + isle then
					if h < lake.y then
						level, kind = lake.y, "lac"
					else
						shore = math.huge
					end
				elseif out < 0 then
					-- Fond d'au moins un dixième de la distance à la rive : jamais d'îlot par accident.
					h = math.min(h, lake.y + out * 0.1)
					level, kind = lake.y, "lac"
				else
					h = math.max(
						h,
						lake.y + math.min(out * 0.1, FREEBOARD) - math.max(0, out - LEVEE) * 0.5
					)
				end
			end
		end

		-- Route : plate en travers, raccordée au terrain par un talus d'autant plus large qu'il est haut.
		local cellKey = key(x // HASH, z // HASH)
		local axis, half, wayKind = math.huge, 0, nil :: string?
		local paths = ways[cellKey]
		if paths and not inLake then
			local best, target = math.huge, 0
			for _, s in paths do
				local ox, oz = x - s.x, z - s.z
				local t = math.clamp((ox * s.dx + oz * s.dz) * s.inv, 0, 1)
				local ex, ez = ox - s.dx * t, oz - s.dz * t
				local distance = math.sqrt(ex * ex + ez * ez)
				local out = distance - (s.w + s.dw * t) / 2
				if out < best then
					best, target = out, s.y + s.dy * t
					axis, half, wayKind = distance, (s.w + s.dw * t) / 2, s.kind
				end
			end
			if best < SHOULDER then
				local shoulder = math.clamp(math.abs(h - target) * 2.4, 12, SHOULDER)
				local crown = if best < 0 then 0.35 * (1 - (axis / half) ^ 2) else 0
				h = target + crown + (h - target) * smooth(0, shoulder, best)
			else
				wayKind = nil
			end
		end

		local near = rivers[cellKey]
		if near and not inLake and ground > SEA_LEVEL - 2 then
			local wx = x + RIVER_WARP * math.noise(x / 61, z / 61, 7.9)
			local wz = z + RIVER_WARP * math.noise(x / 61, z / 61, 17.9)
			local out, bed, width = math.huge, 0, 0
			for _, s in near do
				local ox, oz = wx - s.x, wz - s.z
				local t = math.clamp((ox * s.dx + oz * s.dz) * s.inv, 0, 1)
				local ex, ez = ox - s.dx * t, oz - s.dz * t
				local w = s.w + s.dw * t
				local edge = math.sqrt(ex * ex + ez * ez) - w / 2
				if edge < out then
					out, bed, width = edge, s.y + s.dy * t, w
				end
			end
			if out < BANK then
				shore = math.min(shore, out)
				local surface = math.max(bed - 1, SEA_LEVEL)
				if out < 0 then
					local u = 1 + math.max(out / (width / 2), -1) -- 0 au milieu, 1 à la rive
					h = surface - (RIVER_DEPTH + width * 0.05) * (1 - u * u * u * u)
					level, kind = surface, "riviere"
				else
					local floor = surface + FREEBOARD - math.max(0, out - LEVEE) * 0.5
					-- Une gorge reste escarpée, sans mur vertical au ras de l'eau.
					-- Une route garde son remblai jusqu'à la culée du pont, et son altitude hors de la berge.
					local cap = if wayKind then math.huge else surface + 1.5 + out * 1.1
					if not wayKind or out < LEVEE then
						h = math.clamp(h, floor, math.max(floor, cap))
					end
					h = surface + (h - surface) * smooth(0, 12, out)
				end
			end
		end

		if not level and h < SEA_LEVEL then
			level, kind = SEA_LEVEL, "mer"
		end
		return h, level, kind, slope, shore, axis, half, wayKind :: WayKind?
	end

	local function biomeCell(x: number, z: number): number
		local j = math.clamp(math.round((x - left) / cell), 0, last)
		local i = math.clamp(math.round((z - top) / cell), 0, lastRow)
		return buffer.readu8(biomes, i * n + j)
	end

	-- 1 : toutes les cases à portée du bruit ont le même biome ; 2 : non ; 0 : pas encore regardé.
	local uniform = buffer.create(n * rows)
	local around = math.ceil((BIOME_WARP + 14 + BIOME_MELT) / cell + 0.5)
	local function plain(x: number, z: number): boolean
		local j = math.clamp(math.round((x - left) / cell), 0, last)
		local i = math.clamp(math.round((z - top) / cell), 0, lastRow)
		local at = i * n + j
		local known = buffer.readu8(uniform, at)
		if known == 0 then
			known = 1
			local value = buffer.readu8(biomes, at)
			for ii = math.max(i - around, 0), math.min(i + around, lastRow) do
				for jj = math.max(j - around, 0), math.min(j + around, last) do
					if buffer.readu8(biomes, ii * n + jj) ~= value then
						known = 2
					end
				end
			end
			buffer.writeu8(uniform, at, known)
		end
		return known == 1
	end

	-- Frontières dentelées : le point lu est déplacé par un bruit. Sur terre, jamais « mer » par accident.
	-- Loin de toute frontière, le bruit ne peut pas changer de biome : la réponse est directe, et identique.
	local function biome(x: number, z: number): string?
		if plain(x, z) then
			return data.nomsBiomes[biomeCell(x, z)]
		end
		local wx = x
			+ BIOME_WARP * math.noise(x / 110, z / 110, 41.3)
			+ 14 * math.noise(x / 23, z / 23, 47.9)
			+ BIOME_MELT * math.noise(x * 0.293, z * 0.271, 43.1)
		local wz = z
			+ BIOME_WARP * math.noise(x / 110, z / 110, 53.7)
			+ 14 * math.noise(x / 23, z / 23, 59.1)
			+ BIOME_MELT * math.noise(x * 0.271, z * 0.293, 51.7)
		local value = biomeCell(wx, wz)
		return data.nomsBiomes[if value ~= 0 then value else biomeCell(x, z)]
	end

	return {
		extent = extent,
		raw = raw,
		sample = sample,
		height = function(x: number, z: number): number
			return (sample(x, z))
		end,
		biome = biome,
	}
end

return CarteRelief
