--!strict
-- Relief analytique du monde local (3072 studs), copie pure de la fonction `sample` de tools/monde_gen/01_terrain.lua.
-- math.noise est déterministe : Lune et Studio donnent la même hauteur, donc le même plan de ville. Vérifié sur
-- 144 points contre le terrain posé : écart constant de DECALAGE studs (remplissage des voxels), 1 stud au plus près.
-- Ne voit pas les retouches faites après coup (talus des routes) ; la pose dans Studio relève le sol réel.

local ReliefLocal = {}

local DECALAGE = 2 -- studs : écart mesuré entre la formule et la surface réelle

type Point = { number }
local TOWNS = { { 0, 250, 110, 12 }, { -620, 640, 120, 5 }, { 430, -720, 150, 34 } } -- x, z, rayon plat, altitude
local CAMPS = { { 230, 200, 60, 13 }, { 330, 640, 60, 3 }, { -420, -330, 70, 20 } }
local ROADS: { Point } = {
	{ -620, 640 },
	{ -420, 520 },
	{ -180, 380 },
	{ 0, 250 },
	{ 60, 20 },
	{ 40, -220 },
	{ 180, -460 },
	{ 430, -720 },
}
local RIVER: { Point } =
	{ { 820, -1536 }, { 760, -900 }, { 860, -300 }, { 700, 200 }, { 760, 560 }, { 720, 900 } }

local function segDist(px: number, pz: number, line: { Point }): number
	local best = math.huge
	for i = 1, #line - 1 do
		local ax, az, bx, bz = line[i][1], line[i][2], line[i + 1][1], line[i + 1][2]
		local dx, dz = bx - ax, bz - az
		local t = math.clamp(((px - ax) * dx + (pz - az) * dz) / (dx * dx + dz * dz), 0, 1)
		best = math.min(best, math.sqrt((px - ax - dx * t) ^ 2 + (pz - az - dz * t) ^ 2))
	end
	return best
end

local function smooth(a: number, b: number, x: number): number
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

local function n(x: number, z: number, s: number, o: number): number
	return math.noise(x / s + o, z / s - o, 0.37)
end

-- Altitude du sol (studs) au point (x, z).
function ReliefLocal.hauteur(x: number, z: number): number
	local h = 18 + n(x, z, 420, 3.1) * 26 + n(x, z, 140, 7.7) * 9 + n(x, z, 45, 1.3) * 2
	local edge = math.max(smooth(-950, -1450, z), smooth(-1050, -1500, x), smooth(1100, 1500, x))
	h += edge * (95 + math.abs(n(x, z, 190, 9.2)) * 190 + n(x, z, 60, 2.2) * 22)
	local road = segDist(x, z, ROADS)
	if road < 40 then
		local calm = 18 + n(x, z, 420, 3.1) * 18
		h += (calm - h) * (1 - smooth(10, 40, road))
	end
	for _, c in CAMPS do
		local d = math.sqrt((x - c[1]) ^ 2 + (z - c[2]) ^ 2)
		h += (c[4] - h) * (1 - smooth(c[3], c[3] + 60, d))
	end
	for _, t in TOWNS do
		local d = math.sqrt((x - t[1]) ^ 2 + (z - t[2]) ^ 2)
		h += (t[4] - h) * (1 - smooth(t[3], t[3] + 110, d))
	end
	h += (-8 - h) * (1 - smooth(18, 75, segDist(x, z, RIVER)))
	local coast = 730 + n(x, 0, 260, 5.5) * 120
	h += (3 - h) * smooth(coast - 130, coast - 30, z) * (1 - edge)
	h += (-34 - h) * smooth(coast - 20, coast + 110, z)
	return h + DECALAGE
end

return ReliefLocal
