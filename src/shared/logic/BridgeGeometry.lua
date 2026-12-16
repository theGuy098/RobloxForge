--!strict
-- Géométrie et calendrier d'assemblage d'un pont de pierre à arches. Logique pure.
-- Repère du pont : s le long du pont (0 en A, `length` en B), l en travers, y = hauteur monde.

export type Spec = {
	length: number,
	width: number,
	startY: number,
	endY: number,
	rise: number,
}

export type Stone = {
	kind: string,
	s: number,
	l: number,
	y: number,
	-- travers, hauteur, longueur
	sx: number,
	sy: number,
	sz: number,
	pitch: number,
}

export type Segment = { s: number, y: number, length: number, pitch: number }

local SPEED = 38 -- studs de pont assemblés par seconde
local FLIGHT = 0.7 -- durée du vol d'une pierre
local DISMANTLE_SPREAD = 1.2
local DELAYS: { [string]: number } = {
	pier = 0,
	arch = 0.1,
	fill = 0.18,
	deck = 0.28,
	post = 0.28,
	rail = 0.48,
	lantern = 0.75,
}
local ROW = 5
local DECK_THICKNESS = 1.6
local SEGMENT = 10
local RIVER_BED = -11
-- Positions (fraction de la longueur) des deux piles ; une grande arche entre elles.
local PIERS = { 0.28, 0.72 }
local PIER_LENGTH = 8

local BridgeGeometry = {}

-- Hauteur du dessus du tablier : pente entre les deux rives plus un bombement.
function BridgeGeometry.deckY(spec: Spec, s: number): number
	local t = math.clamp(s / spec.length, 0, 1)
	return spec.startY + (spec.endY - spec.startY) * t + spec.rise * math.sin(math.pi * t)
end

local function slope(spec: Spec, s0: number, s1: number): number
	return math.atan2(BridgeGeometry.deckY(spec, s1) - BridgeGeometry.deckY(spec, s0), s1 - s0)
end

local function arches(spec: Spec): { { from: number, to: number } }
	local first, second = PIERS[1] * spec.length, PIERS[2] * spec.length
	local half = PIER_LENGTH / 2
	return {
		{ from = 6, to = first - half },
		{ from = first + half, to = second - half },
		{ from = second + half, to = spec.length - 6 },
	}
end

-- Hauteur du dessous d'une arche en `s`, ou nil hors des arches.
function BridgeGeometry.archY(spec: Spec, s: number): number?
	for _, arch in arches(spec) do
		if s >= arch.from and s <= arch.to then
			local middle = (arch.from + arch.to) / 2
			local x = (s - middle) / ((arch.to - arch.from) / 2)
			local crown = BridgeGeometry.deckY(spec, middle) - DECK_THICKNESS - 2
			local depth = math.max(0, math.min(crown - 0.5, (arch.to - arch.from) * 0.5))
			return crown - depth * (1 - math.sqrt(math.max(0, 1 - x * x)))
		end
	end
	return nil
end

function BridgeGeometry.stones(spec: Spec): { Stone }
	local list: { Stone } = {}
	local function add(
		kind: string,
		s: number,
		l: number,
		y: number,
		sx: number,
		sy: number,
		sz: number,
		pitch: number
	)
		table.insert(
			list,
			{ kind = kind, s = s, l = l, y = y, sx = sx, sy = sy, sz = sz, pitch = pitch }
		)
	end
	local rows = math.ceil(spec.length / ROW)
	local row = spec.length / rows
	for i = 1, rows do
		local s = (i - 0.5) * row
		local y = BridgeGeometry.deckY(spec, s)
		local pitch = slope(spec, s - row / 2, s + row / 2)
		local lane = spec.width / 3
		for k = -1, 1 do
			-- Une pierre sur deux est très légèrement plus basse : les joints se voient.
			local sink = ((i + k) % 2) * 0.08
			local center = y - DECK_THICKNESS / 2 - sink
			add("deck", s, k * lane, center, lane - 0.12, DECK_THICKNESS, row + 0.1, pitch)
		end
		for _, side in { -1, 1 } do
			add("rail", s, side * (spec.width / 2 + 0.6), y + 1.2, 1.3, 2.6, row - 0.15, pitch)
		end
		local under = BridgeGeometry.archY(spec, s)
		if under then
			local top = y - DECK_THICKNESS
			local bottom = under + 1.4
			if top - bottom > 0.6 then
				add("fill", s, 0, (top + bottom) / 2, spec.width - 0.6, top - bottom, row, 0)
			end
		end
	end
	for _, arch in arches(spec) do
		local count = math.max(4, math.ceil((arch.to - arch.from) / 4.5))
		local step = (arch.to - arch.from) / count
		for i = 1, count do
			local s0 = arch.from + (i - 1) * step
			local s1 = s0 + step
			local y0 = BridgeGeometry.archY(spec, s0 + 0.01) :: number
			local y1 = BridgeGeometry.archY(spec, s1 - 0.01) :: number
			local chord = math.sqrt(step * step + (y1 - y0) ^ 2)
			local pitch = math.atan2(y1 - y0, step)
			local center = (y0 + y1) / 2 + 0.7
			add("arch", (s0 + s1) / 2, 0, center, spec.width + 0.8, 1.5, chord + 0.3, pitch)
		end
	end
	for _, fraction in PIERS do
		local s = fraction * spec.length
		local top = BridgeGeometry.deckY(spec, s) - DECK_THICKNESS
		local blocks = math.max(1, math.ceil((top - RIVER_BED) / 6))
		local height = (top - RIVER_BED) / blocks
		for i = 1, blocks do
			local wide = spec.width + (if i == 1 then 3 else 1.6)
			add("pier", s, 0, RIVER_BED + (i - 0.5) * height, wide, height, PIER_LENGTH + 0.4, 0)
		end
	end
	for _, s in { 1.5, spec.length - 1.5 } do
		local y = BridgeGeometry.deckY(spec, s)
		for _, side in { -1, 1 } do
			local l = side * (spec.width / 2 + 1.8)
			add("post", s, l, y + 0.5, 3, 7, 3, 0)
			add("post", s, l, y + 4.4, 3.8, 0.8, 3.8, 0)
			add("lantern", s, l, y + 5.9, 1.7, 2.2, 1.7, 0)
		end
	end
	return list
end

-- Dalles invisibles qui portent les joueurs (le dessus suit le tablier).
function BridgeGeometry.segments(spec: Spec): { Segment }
	local count = math.ceil(spec.length / SEGMENT)
	local step = spec.length / count
	local list: { Segment } = {}
	for i = 1, count do
		local s0 = (i - 1) * step
		local s1 = s0 + step
		local y0, y1 = BridgeGeometry.deckY(spec, s0), BridgeGeometry.deckY(spec, s1)
		table.insert(list, {
			s = (s0 + s1) / 2,
			y = (y0 + y1) / 2,
			length = math.sqrt(step * step + (y1 - y0) ^ 2),
			pitch = slope(spec, s0, s1),
		})
	end
	return list
end

-- Instant où une pierre est en place. startA / startB : lancement depuis chaque rive (0 = non).
function BridgeGeometry.arrival(
	spec: Spec,
	s: number,
	kind: string,
	startA: number,
	startB: number
): number?
	local best: number? = nil
	local delay = (DELAYS[kind] or 0) + FLIGHT
	if startA > 0 then
		best = startA + s / SPEED + delay
	end
	if startB > 0 then
		local other = startB + (spec.length - s) / SPEED + delay
		best = if best then math.min(best, other) else other
	end
	return best
end

-- 0 : pas encore partie, 1 : posée.
function BridgeGeometry.progress(now: number, arrival: number?): number
	if arrival == nil then
		return 0
	end
	return math.clamp(1 - (arrival - now) / FLIGHT, 0, 1)
end

-- Démontage : 1 = encore posée, 0 = partie. Le milieu part avant les rives.
function BridgeGeometry.dismantle(
	spec: Spec,
	s: number,
	kind: string,
	now: number,
	fall: number
): number
	local fromMiddle = math.abs(s / spec.length - 0.5) * 2
	local delay = fromMiddle * DISMANTLE_SPREAD + (0.75 - (DELAYS[kind] or 0)) * 0.5
	return 1 - math.clamp((now - fall - delay) / FLIGHT, 0, 1)
end

-- Décalage (l, y, s) et rotation d'une pierre en vol ; tout vaut 0 quand p = 1.
function BridgeGeometry.flightOffset(index: number, p: number): (number, number, number, number)
	local rest = (1 - math.clamp(p, 0, 1)) ^ 2
	local side = if index % 2 == 0 then 1 else -1
	local l = side * (6 + (index * 7) % 11)
	local y = -8 + (index * 13) % 23
	local s = ((index * 5) % 13) - 6
	local spin = side * (1 + (index % 5) * 0.5)
	return l * rest, y * rest, s * rest, spin * rest
end

-- Coordonnées (s, l) d'un point du monde par rapport au pont A -> B.
function BridgeGeometry.project(
	ax: number,
	az: number,
	bx: number,
	bz: number,
	px: number,
	pz: number
): (number, number)
	local dx, dz = bx - ax, bz - az
	local length = math.sqrt(dx * dx + dz * dz)
	local ux, uz = dx / length, dz / length
	return (px - ax) * ux + (pz - az) * uz, (pz - az) * ux - (px - ax) * uz
end

-- Distance horizontale d'un point à l'axe du pont.
function BridgeGeometry.distance(spec: Spec, s: number, l: number): number
	local along = s - math.clamp(s, 0, spec.length)
	return math.sqrt(along * along + l * l)
end

-- Quelles rives un joueur placé en (s, l) fait-il bâtir ?
function BridgeGeometry.triggers(
	spec: Spec,
	s: number,
	l: number,
	reach: number
): (boolean, boolean)
	local a = math.sqrt(s * s + l * l) <= reach
	local b = math.sqrt((s - spec.length) ^ 2 + l * l) <= reach
	-- Quelqu'un à côté du milieu (à la nage) : bâtir depuis la rive la plus proche.
	if not a and not b and BridgeGeometry.distance(spec, s, l) <= reach / 2 then
		a = s <= spec.length / 2
		b = not a
	end
	return a, b
end

return BridgeGeometry
