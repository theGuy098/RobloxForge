--!strict
-- Emplacement des points de récolte (logique pure, déterministe) : deux tentatives par case de
-- GatherData.cellSize, évitant villes et routes, sorte tirée selon le relief de la région
-- (montagne : minerais ; forêt : arbres, champignons ; plaine : champs, herbes).

local ItemStats = require("./ItemStats")
local Seeded = require("./Seeded")

local GatherPlan = {}

export type Node = {
	id: string,
	kind: string,
	x: number,
	z: number,
	yaw: number,
	region: string,
	seed: number,
}

function GatherPlan.new(chestPlan: any, config: any)
	local size = config.cellSize
	local cache: { [string]: { Node } } = {}

	local function cell(cx: number, cz: number): { Node }
		local key = `{cx}:{cz}`
		local found = cache[key]
		if found then
			return found
		end
		local list: { Node } = {}
		cache[key] = list
		local rng = Seeded.new(`gather:{key}`)
		for attempt = 1, config.attempts do
			local x, z = (cx + rng()) * size, (cz + rng()) * size
			local roll, pick, yaw, seed = rng(), rng(), rng() * math.pi * 2, math.floor(rng() * 1e6)
			if roll > config.chancePerAttempt then
				continue
			end
			if
				not chestPlan.onLand(x, z)
				or chestPlan.inTown(x, z, config.townMargin)
				or chestPlan.roadDistance(x, z) < config.roadMargin
			then
				continue
			end
			local region = chestPlan.regionAt(x, z)
			if region == nil then
				continue
			end
			local rugged = region.peaks > 0
			local forest = string.find(region.id, "sylve", 1, true) ~= nil
				or string.find(region.id, "brume", 1, true) ~= nil
			local terrain = if forest then "forest" elseif rugged then "rugged" else "plain"
			local total = 0
			for _, kind in config.order do
				total += config.kinds[kind][terrain]
			end
			local at = pick * total
			for _, kind in config.order do
				at -= config.kinds[kind][terrain]
				if at <= 0 then
					table.insert(list, {
						id = `{kind}:{key}:{attempt}`,
						kind = kind,
						x = x,
						z = z,
						yaw = yaw,
						region = region.id,
						seed = seed,
					})
					break
				end
			end
		end
		return list
	end

	return { cell = cell, cellSize = size }
end

-- Matériau récolté sur un point : source de la sorte, région du point (ou matériau sans région),
-- niveau plafonné par la région. `bySource` vient de MaterialData. nil si rien ne convient.
function GatherPlan.pick(
	config: any,
	bySource: { [string]: { any } },
	kind: string,
	region: string,
	rng: () -> number
): any?
	local spec = config.kinds[kind]
	local cap = (config.regionLevel[region] or 1) + 1
	local pool = {}
	local candidates: { any } = bySource[spec.source] or {}
	for _, material in candidates do
		local fits = material.region == region or (material.region == nil and material.level <= cap)
		-- Les arbres donnent du bois (famille bois / bois_enchante), les champs des cultures, etc.
		if fits and GatherPlan.matches(kind, material.family) then
			table.insert(pool, material)
		end
	end
	if #pool == 0 then
		return nil
	end
	return ItemStats.pickByRarity(pool, rng)
end

local FAMILIES: { [string]: { [string]: boolean } } = {
	minerai = { minerai = true, pierre = true, gemme = true },
	arbre = { bois = true, bois_enchante = true },
	herbe = { herbe = true, fleur = true, fruit = true, reactif = true },
	champignon = { champignon = true },
	champ = { cereale = true, fibre = true, legume = true, condiment = true, fruit = true },
}

function GatherPlan.matches(kind: string, family: string): boolean
	return FAMILIES[kind] ~= nil and FAMILIES[kind][family] == true
end

return GatherPlan
