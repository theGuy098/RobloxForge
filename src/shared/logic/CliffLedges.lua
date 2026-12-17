--!strict
-- Corniches de la falaise du plateau : petits rochers en saillie, disposés en échelles pour qu'un
-- joueur puisse grimper en sautant. Logique pure et déterministe : même résultat sur tous les
-- serveurs et en test. La hauteur vient de `relief.sample` (le relief réel), la géométrie du plateau
-- vient de PlateauData.
--
-- Disposition : une colonne (échelle) tous les ~21,5 studs le long de l'anneau de falaise (rayon 7150),
-- jitter de colonne compris entre 18 et 25 studs de la suivante. Dans chaque colonne, on monte du
-- pied au dessus par paliers : deux corniches successives sont séparées de 11 studs au plus en
-- horizontal (et de 3 studs de décalage tangentiel au plus) et de 7 studs au plus en vertical.
-- Les colonnes proches des rampes (axes cardinaux) sont omises.

local Seeded = require("./Seeded")
local PlateauData = (require :: any)(
	if game ~= nil
		then game:GetService("ReplicatedStorage")
			:WaitForChild("Shared")
			:WaitForChild("data")
			:WaitForChild("PlateauData")
		else "../data/PlateauData"
)

export type Ledge = {
	x: number, -- centre de la marche, sur la surface de la falaise
	y: number, -- dessus de la corniche (hauteur de marche)
	z: number,
	size: { number }, -- { largeur tangentielle, hauteur, saillie radiale }
	rot: number, -- angle de la colonne (degrés, comme atan2(z, x))
	column: number,
	r: number, -- distance au centre du plateau
}

local CliffLedges = {}

CliffLedges.RING_RADIUS = 7150 -- milieu de la bande de falaise
CliffLedges.RING_INNER = PlateauData.topRadius -- 7000 : bord du dessus
CliffLedges.RING_OUTER = PlateauData.footRadius -- 7300 : pied
CliffLedges.SPACING = 21.5 -- espacement moyen des colonnes, en studs d'arc
CliffLedges.COLUMNS = math.ceil(2 * math.pi * CliffLedges.RING_RADIUS / CliffLedges.SPACING)
CliffLedges.MAX_GAP = 7 -- saut possible : dénivelé maximal entre deux corniches
CliffLedges.MAX_OFFSET = 11 -- décalage horizontal maximal entre deux corniches
CliffLedges.RAMP_CLEARANCE = 280 -- studs d'arc de part et d'autre de chaque axe de rampe
CliffLedges.COLUMNS_PER_SLICE = 6 -- une tranche (unité de streaming) = six colonnes, ~130 studs
local START_R = 7292
local MIN_R = CliffLedges.RING_INNER + 2
local STEPS = { 11, 10, 9, 8, 7, 6, 5 } -- pas radial essayés, du plus grand au plus petit
local CARDINALS = { 0, math.pi / 2, math.pi, -math.pi / 2 }

-- Angle (radians) d'une colonne : position nominale plus un petit jitter déterministe.
local function columnAngle(k: number): number
	local u = Seeded.new(`corniche:{k}`)()
	return 2 * math.pi * (k + 0.07 * (2 * u - 1)) / CliffLedges.COLUMNS
end

-- Abscisse d'arc (studs, sur l'anneau de rayon RING_RADIUS) de la colonne k.
function CliffLedges.columnArc(k: number): number
	return CliffLedges.RING_RADIUS * columnAngle(k)
end

-- Vrai si l'angle (radians) tombe dans une bande autour d'un axe de rampe.
function CliffLedges.nearRamp(angle: number): boolean
	for _, c in CARDINALS do
		local d = (angle - c + math.pi) % (2 * math.pi) - math.pi
		if math.abs(d) * CliffLedges.RING_RADIUS < CliffLedges.RAMP_CLEARANCE then
			return true
		end
	end
	return false
end

-- Corniches d'une colonne, du pied vers le dessus. `relief.sample(x, z)` donne la hauteur du terrain.
function CliffLedges.column(relief: any, k: number): { Ledge }
	local ledges: { Ledge } = {}
	local angle = columnAngle(k)
	if CliffLedges.nearRamp(angle) then
		return ledges
	end
	local ux, uz = math.cos(angle), math.sin(angle)
	local tx, tz = -uz, ux
	local rng = Seeded.new(`corniche:{k}:marches`)
	local r, j = START_R, 0.0
	local y = relief.sample(r * ux, r * uz) + 1
	table.insert(ledges, {
		x = r * ux,
		y = y,
		z = r * uz,
		size = { 5 + 3 * rng(), 2.2 + rng(), 3 + 2 * rng() },
		rot = math.deg(angle),
		column = k,
		r = r,
	})
	while y < PlateauData.topY - 6 do
		local nj = math.clamp(j + (2 * rng() - 1) * 3, -10, 10)
		local size = { 5 + 3 * rng(), 2.2 + rng(), 3 + 2 * rng() }
		local found = false
		for _, dr in STEPS do
			local nr = r - dr
			if nr < MIN_R then
				break
			end
			local x = nr * ux + nj * tx
			local z = nr * uz + nj * tz
			local ny = relief.sample(x, z) + 1
			local gap = ny - y
			-- Un petit recul (1 stud) est toléré : au pied et au sommet la pente est presque nulle et le bruit
			-- peut faire descendre la marche suivante ; la progression vers le centre reste garantie.
			if gap >= -1 and gap <= CliffLedges.MAX_GAP then
				table.insert(ledges, {
					x = x,
					y = ny,
					z = z,
					size = size,
					rot = math.deg(angle),
					column = k,
					r = nr,
				})
				r, j, y = nr, nj, ny
				found = true
				break
			end
		end
		if not found then
			break
		end
	end
	return ledges
end

-- Tranche de colonnes s (à partir de 0) : unité de streaming, au plus ~200 corniches.
function CliffLedges.sliceCount(): number
	return math.ceil(CliffLedges.COLUMNS / CliffLedges.COLUMNS_PER_SLICE)
end

function CliffLedges.sliceCenter(s: number): (number, number)
	local k = s * CliffLedges.COLUMNS_PER_SLICE + CliffLedges.COLUMNS_PER_SLICE / 2
	local angle = 2 * math.pi * k / CliffLedges.COLUMNS
	return CliffLedges.RING_RADIUS * math.cos(angle), CliffLedges.RING_RADIUS * math.sin(angle)
end

function CliffLedges.slice(relief: any, s: number): { Ledge }
	local out: { Ledge } = {}
	local first = s * CliffLedges.COLUMNS_PER_SLICE
	for k = first, math.min(first + CliffLedges.COLUMNS_PER_SLICE, CliffLedges.COLUMNS) - 1 do
		for _, ledge in CliffLedges.column(relief, k) do
			table.insert(out, ledge)
		end
	end
	return out
end

return CliffLedges
