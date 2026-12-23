--!strict
-- La fêlure d'or, motif commun de l'interface (plan directeur, §1.5) : une ligne brisée calculée, avec ses petites
-- branches. Logique pure (aucun service Roblox) : le même dessin sert au cadre des légendaires, à la fenêtre d'or, à
-- la marque du menu, et aux aperçus de tools/apercus/.
-- Repère : pixels, x vers la droite, y vers le bas.

local Fissure = {}

export type Segment = { x1: number, y1: number, x2: number, y2: number, width: number }

export type Options = {
	seed: number, -- même graine, même dessin
	steps: number?, -- nombre de cassures de la ligne principale
	spread: number?, -- écart latéral maximal, en part de la longueur
	width: number?, -- épaisseur au départ ; elle s'affine jusqu'au bout
	branches: number?, -- petites branches de côté
}

local DEFAULT_STEPS, DEFAULT_SPREAD, DEFAULT_WIDTH, DEFAULT_BRANCHES = 6, 0.09, 3, 2
local THINNEST = 0.35 -- part de l'épaisseur restant au bout de la ligne
local BRANCH_LENGTH = 0.24 -- longueur d'une branche, en part de la ligne principale

-- Suite pseudo-aléatoire de Park et Miller : identique sous Lune et sous Roblox.
local function generator(seed: number): () -> number
	local state = math.floor(math.abs(seed)) % 2147483646 + 1
	return function()
		state = state * 16807 % 2147483647
		return state / 2147483647
	end
end

local function line(
	out: { Segment },
	random: () -> number,
	x1: number,
	y1: number,
	x2: number,
	y2: number,
	steps: number,
	spread: number,
	width: number
): { { number } }
	local dx, dy = x2 - x1, y2 - y1
	local length = math.sqrt(dx * dx + dy * dy)
	local points = { { x1, y1 } }
	if length < 1e-3 then
		return points
	end
	local nx, ny = -dy / length, dx / length
	local side = if random() < 0.5 then -1 else 1
	for i = 1, steps do
		-- Pas inégaux : une cassure régulière ressemble à une dent de scie, pas à une fêlure.
		local a = (i + (if i < steps then (random() - 0.5) * 0.55 else 0)) / steps
		local shift = if i < steps then side * length * spread * (0.35 + 0.65 * random()) else 0
		side = -side
		points[i + 1] = { x1 + dx * a + nx * shift, y1 + dy * a + ny * shift }
	end
	for i = 1, steps do
		local from, to = points[i], points[i + 1]
		table.insert(out, {
			x1 = from[1],
			y1 = from[2],
			x2 = to[1],
			y2 = to[2],
			width = width * (1 - (1 - THINNEST) * (i - 1) / math.max(1, steps - 1)),
		})
	end
	return points
end

-- Fêlure de (x1, y1) à (x2, y2) : la ligne principale d'abord, puis les branches.
function Fissure.build(
	x1: number,
	y1: number,
	x2: number,
	y2: number,
	options: Options
): { Segment }
	local random = generator(options.seed)
	local steps = math.max(1, math.floor(options.steps or DEFAULT_STEPS))
	local width = options.width or DEFAULT_WIDTH
	local segments: { Segment } = {}
	local points =
		line(segments, random, x1, y1, x2, y2, steps, options.spread or DEFAULT_SPREAD, width)
	local dx, dy = x2 - x1, y2 - y1
	local reach = math.sqrt(dx * dx + dy * dy) * BRANCH_LENGTH
	local heading = math.atan2(dy, dx)
	for i = 1, math.max(0, math.floor(options.branches or DEFAULT_BRANCHES)) do
		if #points < 3 then
			break
		end
		local from = points[2 + math.floor(random() * (#points - 2))]
		local angle = heading + (if i % 2 == 0 then 1 else -1) * (0.55 + random() * 0.5)
		local length = reach * (0.55 + 0.45 * random())
		line(
			segments,
			random,
			from[1],
			from[2],
			from[1] + math.cos(angle) * length,
			from[2] + math.sin(angle) * length,
			2,
			0.12,
			width * 0.55
		)
	end
	return segments
end

-- Cadre fêlé de la fenêtre d'or : huit lignes partent du milieu des bords haut et bas et font le tour jusqu'aux
-- milieux des côtés. Dans l'ordre du tracé, pour que la fêlure coure à l'ouverture. Reste dans `inset` pixels du bord.
Fissure.BORDER_INSET = 10
function Fissure.border(width: number, height: number, seed: number): { Segment }
	local m = Fissure.BORDER_INSET / 2
	local paths = {
		{ { width / 2, m }, { width - m, m }, { width - m, height / 2 } },
		{ { width / 2, m }, { m, m }, { m, height / 2 } },
		{ { width / 2, height - m }, { width - m, height - m }, { width - m, height / 2 } },
		{ { width / 2, height - m }, { m, height - m }, { m, height / 2 } },
	}
	local out: { Segment } = {}
	for leg = 1, 2 do
		for index, path in paths do
			local a, b = path[leg], path[leg + 1]
			local length = math.max(1, math.abs(a[1] - b[1]) + math.abs(a[2] - b[2]))
			local pieces = Fissure.build(a[1], a[2], b[1], b[2], {
				seed = seed * 13 + index * 5 + leg,
				steps = math.max(3, math.floor(length / 34)),
				spread = m / length * 0.9,
				branches = 0,
				width = if leg == 1 then 3 else 2.2,
			})
			for _, piece in pieces do
				table.insert(out, piece)
			end
		end
	end
	return out
end

return Fissure
