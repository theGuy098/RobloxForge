--!strict
-- Lueurs ambrées du feuillage (logique pure, aucune API Roblox) : quelles grappes poser autour du joueur, où, et avec
-- quelle force. Tout se déduit de la position des arbres : la même forêt donne toujours les mêmes lueurs.
-- Réglages dans data/ForestGlowsData.lua.

local Data = require("../data/ForestGlowsData")

export type Tree = {
	key: string,
	x: number,
	y: number,
	z: number,
	height: number,
	radius: number?,
}
export type Cluster = { id: string, x: number, y: number, z: number, seed: number, lit: boolean }
-- Brin : décalage depuis la grappe, longueur, et angles (radians).
export type Strand = {
	x: number,
	y: number,
	z: number,
	length: number,
	yaw: number,
	roll: number,
}

local ForestGlows = {}

-- Générateur congruentiel (constantes de Numerical Recipes) : même graine, même suite, sans API Roblox.
local LCG_A = 1664525
local LCG_C = 1013904223
local LCG_M = 4294967296
local SEED_X = 73856
local SEED_Z = 19349
local ROLL_MAX = 0.4

local function generator(seed: number): (number, number) -> number
	local state = seed % LCG_M
	return function(low: number, high: number): number
		state = (state * LCG_A + LCG_C) % LCG_M
		return low + (high - low) * (state / LCG_M)
	end
end

function ForestGlows.tier(presetId: string?): Data.Tier
	return Data.tiers[presetId or Data.DEFAULT_TIER] or Data.tiers[Data.DEFAULT_TIER]
end

-- Allumage (0 à 1) selon la hauteur du soleil, en degrés.
function ForestGlows.level(sunElevation: number): number
	local t = math.clamp((Data.FADE_START - sunElevation) / (Data.FADE_START - Data.FADE_END), 0, 1)
	return t * t * (3 - 2 * t)
end

-- Grappes à poser : les arbres les plus proches d'abord, PER_TREE par arbre, `tier.clusters` au plus. Les premières
-- grappes d'arbres différents portent les vraies lumières. Rien hors d'une forêt.
function ForestGlows.clusters(trees: { Tree }, px: number, pz: number, tier: Data.Tier): { Cluster }
	local near: { { tree: Tree, distance: number } } = {}
	for _, tree in trees do
		local dx, dz = tree.x - px, tree.z - pz
		local distance = math.sqrt(dx * dx + dz * dz)
		if tree.height >= Data.MIN_TREE_HEIGHT and distance <= Data.RADIUS then
			table.insert(near, { tree = tree, distance = distance })
		end
	end
	local out: { Cluster } = {}
	if #near < Data.MIN_TREES or tier.clusters <= 0 then
		return out
	end
	table.sort(near, function(a, b)
		if a.distance ~= b.distance then
			return a.distance < b.distance
		end
		return a.tree.key < b.tree.key
	end)
	local lights = 0
	for _, entry in near do
		local tree = entry.tree
		local seed = math.abs(math.floor(tree.x) * SEED_X + math.floor(tree.z) * SEED_Z)
		local pick = generator(seed)
		local radius = tree.radius or Data.DEFAULT_RADIUS
		for index = 1, Data.PER_TREE do
			if #out >= tier.clusters then
				return out
			end
			local place = if pick(0, 1) < Data.UNDER_SHARE then Data.under else Data.shell
			local angle = pick(0, 2 * math.pi)
			local reach = radius * pick(place.reachMin, place.reachMax)
			local lit = index == 1 and lights < tier.lights
			if lit then
				lights += 1
			end
			table.insert(out, {
				id = tree.key .. "#" .. index,
				x = tree.x + math.cos(angle) * reach,
				y = tree.y + tree.height * pick(place.heightMin, place.heightMax),
				z = tree.z + math.sin(angle) * reach,
				seed = seed + index,
				lit = lit,
			})
		end
	end
	return out
end

-- Brins d'une grappe : ils pendent l'un sous l'autre, un peu en désordre.
function ForestGlows.strands(seed: number): { Strand }
	local pick = generator(seed)
	pick(0, 1)
	local out: { Strand } = {}
	local y = 0
	for _ = 1, Data.STRANDS do
		y -= pick(Data.DROP_MIN, Data.DROP_MAX)
		table.insert(out, {
			x = pick(-Data.SPREAD, Data.SPREAD),
			y = y,
			z = pick(-Data.SPREAD, Data.SPREAD),
			length = pick(Data.LENGTH_MIN, Data.LENGTH_MAX),
			yaw = pick(0, math.pi),
			roll = pick(-ROLL_MAX, ROLL_MAX),
		})
	end
	return out
end

-- Opacité du halo : allumage, puis respiration (0 à 1).
function ForestGlows.haloAlpha(level: number, breath: number): number
	local wave = 1 - Data.HALO_BREATH * (1 - math.clamp(breath, 0, 1))
	return math.clamp(Data.HALO_ALPHA * math.clamp(level, 0, 1) * wave, 0, 1)
end

return ForestGlows
