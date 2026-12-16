--!strict
-- Choix des cibles d'une compétence. Le client n'envoie que l'identifiant : le serveur vise
-- lui-même (ennemi le plus proche, de préférence devant ; allié le plus blessé pour un soin).
-- Logique pure, dans le plan (x, z).

export type Point = { x: number, z: number }
export type Foe = { index: number, x: number, z: number }
-- `ratio` : part des points de vie restants (1 = indemne). `self` : le lanceur.
export type Ally = { index: number, x: number, z: number, ratio: number, self: boolean }

export type Plan = {
	-- Distance transmise à Skills.use ; nil = pas de cible.
	distance: number?,
	aim: Point,
	-- Index (dans les listes reçues) des cibles touchées.
	foes: { number },
	allies: { number },
}

local SkillTargeting = {}

-- Portée de visée libre quand aucune cible n'est là (le sort part devant soi).
local FREE_AIM = 20

local function distance(a: Point, b: Point): number
	return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
end

-- Ennemi le plus proche dans la portée ; ceux dans le dos comptent double.
local function nearestFoe(origin: Point, facing: Point, foes: { Foe }, range: number): Foe?
	local best: Foe? = nil
	local bestScore = math.huge
	for _, foe in foes do
		local d = distance(origin, foe)
		if d > range then
			continue
		end
		local front = (foe.x - origin.x) * facing.x + (foe.z - origin.z) * facing.z
		local score = if front < 0 then d * 2 else d
		if score < bestScore then
			best, bestScore = foe, score
		end
	end
	return best
end

-- `skills` : module Skills instancié ; `def` : définition de la compétence ; `facing` : unitaire.
function SkillTargeting.plan(
	skills: {
		inArea: (skillId: any, origin: any, aim: any, target: any) -> boolean,
	},
	def: any,
	tolerance: number,
	origin: Point,
	facing: Point,
	foes: { Foe },
	allies: { Ally }
): Plan
	local shape = def.shape
	local plan: Plan = { distance = nil, aim = origin, foes = {}, allies = {} }

	local function selfOnly()
		for _, ally in allies do
			if ally.self then
				table.insert(plan.allies, ally.index)
			end
		end
	end

	if shape.kind == "self" then
		selfOnly()
		return plan
	end

	if def.kind == "heal" then
		if shape.kind == "single" then
			local best: Ally? = nil
			for _, ally in allies do
				if distance(origin, ally) > shape.range + tolerance then
					continue
				end
				if
					best == nil
					or ally.ratio < best.ratio - 1e-3
					or (ally.self and ally.ratio <= best.ratio + 1e-3)
				then
					best = ally
				end
			end
			if best then
				plan.distance = distance(origin, best)
				plan.aim = { x = best.x, z = best.z }
				table.insert(plan.allies, best.index)
			end
			return plan
		end
		plan.distance = 0
		for _, ally in allies do
			if distance(origin, ally) <= (shape.radius or 0) then
				table.insert(plan.allies, ally.index)
			end
		end
		return plan
	end

	-- Dégâts (ou renfort visant des ennemis).
	if shape.kind == "single" then
		local target = nearestFoe(origin, facing, foes, shape.range + tolerance)
		if target then
			plan.distance = distance(origin, target)
			plan.aim = { x = target.x, z = target.z }
			table.insert(plan.foes, target.index)
		end
		return plan
	end

	local range: number = shape.range or 0
	if shape.kind == "circle" and range == 0 then
		plan.distance = 0
	else
		local target = nearestFoe(origin, facing, foes, range)
		if target and distance(origin, target) > 0.01 then
			plan.aim = { x = target.x, z = target.z }
		else
			local reach = math.min(range, FREE_AIM)
			plan.aim = { x = origin.x + facing.x * reach, z = origin.z + facing.z * reach }
		end
		plan.distance = distance(origin, plan.aim)
	end
	for _, foe in foes do
		if skills.inArea(def.id, origin, plan.aim, foe) then
			table.insert(plan.foes, foe.index)
		end
	end
	return plan
end

-- Rayon (autour du lanceur) au-delà duquel aucune cible ne peut être touchée.
function SkillTargeting.reach(def: any, tolerance: number): number
	local shape = def.shape
	return (shape.range or 0) + (shape.radius or 0) + tolerance
end

-- Les montants des compétences sont en unités de stat ; la vie d'un joueur est une jauge Roblox.
-- `pool` : nombre d'unités que représente la jauge entière.
function SkillTargeting.toHealth(units: number, pool: number, maxHealth: number): number
	if pool <= 0 then
		return 0
	end
	return units / pool * maxHealth
end

function SkillTargeting.toUnits(health: number, pool: number, maxHealth: number): number
	if maxHealth <= 0 then
		return 0
	end
	return health / maxHealth * pool
end

return SkillTargeting
