--!strict
-- Le ciel fendu, calcul pur : le tracé du continent, brisé finement, est projeté sur une sphère autour de la caméra et
-- découpé en rubans. Le nombre de rubans suit la qualité ; loin, plusieurs brisures n'en font qu'une.
-- Aucun appel Roblox : positions en nombres (x est, y haut, z sud), angles en degrés, temps en secondes.

export type Line = {
	index: number, -- 0 pour le tronc, 1 à 8 pour les branches
	x: { number },
	z: { number },
	-- Largeur réelle en chaque point (studs), extrémités affinées.
	width: { number },
	-- Avancement (0 à 1) auquel ce point s'ouvre quand le ciel se fend.
	open: { number },
}

export type Segment = {
	line: number,
	x0: number,
	y0: number,
	z0: number,
	x1: number,
	y1: number,
	z1: number,
	width0: number,
	width1: number,
	-- Part visible à chaque bout : horizon, ouverture.
	alpha0: number,
	alpha1: number,
	-- Rang stable le long de la ligne (0 à 1) : retard de la respiration.
	at: number,
}

export type Light = {
	opacity: number,
	emission: number,
	brightness: number,
	color: { number },
}

local CielFendu = {}

-- Suite de Park et Miller : même fêlure pour tous les joueurs, sous Lune comme sous Roblox.
local function generator(seed: number): () -> number
	local state = math.floor(math.abs(seed)) % 2147483646 + 1
	return function()
		state = state * 16807 % 2147483647
		return state / 2147483647
	end
end

local function parse(text: string): ({ number }, { number })
	local xs, zs = {}, {}
	for x, z in string.gmatch(text, "([^,;]+),([^,;]+)") do
		table.insert(xs, tonumber(x) :: number)
		table.insert(zs, tonumber(z) :: number)
	end
	return xs, zs
end

-- Brise chaque segment en deux, `levels` fois : le milieu s'écarte de côté, de moins en moins.
local function shatter(
	xs: { number },
	zs: { number },
	levels: number,
	jag: number,
	random: () -> number
): ({ number }, { number })
	for _ = 1, levels do
		local nx, nz = {}, {}
		for i = 1, #xs - 1 do
			local dx, dz = xs[i + 1] - xs[i], zs[i + 1] - zs[i]
			local shift = (random() * 2 - 1) * jag
			table.insert(nx, xs[i])
			table.insert(nz, zs[i])
			-- Milieu décalé aussi en long : des cassures régulières feraient une dent de scie.
			local along = 0.5 + (random() - 0.5) * 0.3
			table.insert(nx, xs[i] + dx * along - dz * shift)
			table.insert(nz, zs[i] + dz * along + dx * shift)
		end
		table.insert(nx, xs[#xs])
		table.insert(nz, zs[#zs])
		xs, zs = nx, nz
	end
	return xs, zs
end

-- Prépare les neuf lignes une fois pour toutes.
function CielFendu.compile(trace: any, data: any): { Line }
	local settings, widths = data.trace, data.width
	local random = generator(settings.seed)
	local lines: { Line } = {}

	local function add(index: number, text: string, levels: number, base: number, openAt: number)
		local xs, zs = parse(text)
		xs, zs = shatter(xs, zs, levels, settings.jag, random)
		local lengths, total = { 0 }, 0
		for i = 2, #xs do
			total += math.sqrt((xs[i] - xs[i - 1]) ^ 2 + (zs[i] - zs[i - 1]) ^ 2)
			lengths[i] = total
		end
		local width, open = {}, {}
		for i in xs do
			local at = lengths[i] / total
			-- Les bouts s'affinent ; une branche naît à la largeur de son tronc et ne s'affine qu'à la fin.
			local tail = math.clamp((1 - at) / 0.35, 0, 1)
			local head = if index == 0 then math.clamp(at / 0.03, 0, 1) else 1
			local taper = widths.tip + (1 - widths.tip) * math.min(tail, head)
			width[i] = base * taper * (widths.low + (widths.high - widths.low) * random())
			open[i] = openAt + (1 - openAt) * at
		end
		table.insert(lines, { index = index, x = xs, z = zs, width = width, open = open })
	end

	add(0, trace.tronc, settings.trunkLevels, widths.trunk, 0)
	local trunk = lines[1]
	for i, text in trace.branches do
		-- Une branche s'ouvre quand le trait atteint son départ sur le tronc.
		local bx, bz = string.match(text, "^([^,;]+),([^,;]+)")
		local x, z = tonumber(bx) :: number, tonumber(bz) :: number
		local best, openAt = math.huge, 0
		for j in trunk.x do
			local d = (trunk.x[j] - x) ^ 2 + (trunk.z[j] - z) ^ 2
			if d < best then
				best, openAt = d, trunk.open[j]
			end
		end
		add(i, text, settings.branchLevels, widths.branch, math.min(openAt, 0.85))
	end
	return lines
end

local function smooth(a: number, b: number, v: number): number
	local t = math.clamp((v - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

export type View = {
	x: number,
	y: number,
	z: number,
	-- Ouverture du ciel, 0 à 1.
	growth: number,
	-- Branches refermées, par numéro.
	closed: { [number]: boolean }?,
}

-- Un trait au plus `limit` rubans. `angle` : longueur visée (degrés). `only` : tronc seul.
local function cut(
	lines: { Line },
	view: View,
	data: any,
	altitude: number,
	angle: number,
	trunkOnly: boolean
): { Segment }
	local out: { Segment } = {}
	local radius, widths, horizon = data.radius, data.width, data.horizon
	local up = altitude - view.y
	local perStud = math.rad(angle)
	local minWidth, maxWidth =
		math.rad(widths.minDegrees) * radius, math.rad(widths.maxDegrees) * radius
	local chunk = data.trace.chunk

	for _, line in lines do
		if line.index > 0 and (trunkOnly or (view.closed ~= nil and view.closed[line.index])) then
			continue
		end
		local n = #line.x
		local px, py, pz, pw, pa, previous = 0, 0, 0, 0, 0, false
		local i = 1
		while i <= n do
			local dx, dz = line.x[i] - view.x, line.z[i] - view.z
			local flat = math.sqrt(dx * dx + dz * dz)
			local distance = math.sqrt(flat * flat + up * up)
			local elevation = math.deg(math.atan2(up, flat))
			local alpha = smooth(horizon.from, horizon.to, elevation)
				* smooth(0, 0.02, view.growth - line.open[i] + (if view.growth >= 1 then 1 else 0))
			local k = radius / distance
			local x, y, z = dx * k, up * k, dz * k
			local w = math.clamp(line.width[i] * k, minWidth, maxWidth)
			if previous and (alpha > 0 or pa > 0) then
				table.insert(out, {
					line = line.index,
					x0 = px,
					y0 = py,
					z0 = pz,
					x1 = x,
					y1 = y,
					z1 = z,
					width0 = pw,
					width1 = w,
					alpha0 = pa,
					alpha1 = alpha,
					at = i / n,
				})
			end
			px, py, pz, pw, pa, previous = x, y, z, w, alpha, true
			if i == n then
				break
			end
			-- Pas : puissance de deux, aligné sur le tronçon ; un point commun reste donc toujours au même endroit.
			local length = math.sqrt(
				(line.x[i + 1] - line.x[i]) ^ 2 + (line.z[i + 1] - line.z[i]) ^ 2
			)
			local wanted = distance * perStud / math.max(length, 1)
			local step = 1
			while step * 2 <= chunk and step * 2 <= wanted and (i - 1) % (step * 2) == 0 do
				step *= 2
			end
			i = math.min(n, i + step)
		end
	end
	return out
end

-- Rubans à dessiner. `limit` n'est jamais dépassé : on allonge les rubans jusqu'à y tenir.
function CielFendu.segments(
	lines: { Line },
	view: View,
	data: any,
	altitude: number,
	limit: number,
	angle: number,
	trunkOnly: boolean?
): { Segment }
	if limit <= 0 or view.growth <= 0 then
		return {}
	end
	local current = angle
	local found = cut(lines, view, data, altitude, current, trunkOnly == true)
	for _ = 1, 12 do
		if #found <= limit then
			return found
		end
		current *= 1.35
		found = cut(lines, view, data, altitude, current, trunkOnly == true)
	end
	-- Encore trop (palier minuscule) : le tronc d'abord, dans l'ordre.
	while #found > limit do
		table.remove(found)
	end
	return found
end

local function luminance(c: { number }): number
	return (0.2126 * c[1] + 0.7152 * c[2] + 0.0722 * c[3]) / 255
end

-- Clarté à l'écran d'un point du trait : mélange de Roblox (LightEmission 0 : recouvre, 1 : s'ajoute au ciel).
function CielFendu.luma(light: Light, sky: number): number
	return sky * (1 - light.opacity * (1 - light.emission))
		+ luminance(light.color) * light.brightness * light.opacity
end

-- Lumière du trait à une heure de jeu. `pulse` : respiration et éclat (1 au repos). La clarté finale ne passe jamais
-- `whiteMax` (LightingData.blancMax) : c'est la force qui baisse, pas la couleur.
function CielFendu.light(hour: number, pulse: number, data: any, whiteMax: number): Light
	local keys = data.hours
	local h = hour % 24
	local a, b = keys[1], keys[#keys]
	for i = 1, #keys - 1 do
		if h >= keys[i][1] and h <= keys[i + 1][1] then
			a, b = keys[i], keys[i + 1]
			break
		end
	end
	local t = if b[1] > a[1] then (h - a[1]) / (b[1] - a[1]) else 0
	local function mix(field: number): number
		return a[field] + (b[field] - a[field]) * t
	end
	local gold, pale, sky = data.colors.gold, data.colors.pale, mix(5)
	local share = mix(4)
	local light: Light = {
		opacity = mix(2),
		emission = mix(3),
		brightness = pulse,
		color = {
			pale[1] + (gold[1] - pale[1]) * share,
			pale[2] + (gold[2] - pale[2]) * share,
			pale[3] + (gold[3] - pale[3]) * share,
		},
	}
	local base = sky * (1 - light.opacity * (1 - light.emission))
	local room = math.max(0, whiteMax - base) / (luminance(light.color) * light.opacity)
	light.brightness = math.min(light.brightness, room)
	return light
end

-- Force de la respiration à l'instant `now`, pour un ruban au rang `at`. `calm` : immobile.
function CielFendu.breath(now: number, at: number, data: any, calm: boolean): number
	if calm then
		return 1
	end
	local b = data.breath
	return 1 + b.amount * math.sin((now / b.period - at * b.lag) * 2 * math.pi)
end

-- Éclat d'âge `age` : monte vite, retombe doucement ; 0 en dehors.
function CielFendu.spark(age: number, data: any): number
	local s = data.spark
	if age < 0 or age >= s.life then
		return 0
	end
	local t = age / s.life
	return s.gain * (if t < 0.25 then smooth(0, 0.25, t) else 1 - smooth(0.25, 1, t))
end

-- Branches refermées lues dans l'attribut « 1,3 » du joueur.
function CielFendu.closedOf(text: any): { [number]: boolean }
	local closed: { [number]: boolean } = {}
	if type(text) == "string" then
		for number in string.gmatch(text, "%d+") do
			closed[tonumber(number) :: number] = true
		end
	end
	return closed
end

return CielFendu
