--!strict
-- Compétences actives et règles de combat : déblocage, utilisation (recharge, énergie, portée),
-- zones, dégâts, soins et effets temporaires.
-- Logique pure et déterministe : les données (shared/data/SkillData.lua) sont injectées et le temps
-- (`now`, en secondes) est toujours fourni par l'appelant. Toute entrée invalide est refusée sans
-- modifier l'état.

export type Point = { x: number, z: number }

-- Valeurs effectives des stats du lanceur (avancements et bonus de classe déjà inclus).
export type Values = { [string]: number }

export type Caster = {
	resource: number,
	updatedAt: number,
	readyAt: { [string]: number },
}

export type Request = {
	classId: string,
	level: number,
	skillId: string,
	now: number,
	-- Distance à la cible ou au centre visé ; obligatoire si la compétence a une portée de visée.
	distance: number?,
}

export type Active = {
	type: string,
	skillId: string,
	expiresAt: number,
	magnitude: number,
	-- Montant par pulsation (bleed, burn, regen) ou points restants (shield).
	amount: number,
	interval: number,
	nextTickAt: number,
}

-- Effets en cours sur une entité (joueur ou monstre).
export type Effects = { Active }

export type Outcome = {
	damage: number,
	healing: number,
	selfHealing: number,
}

export type Skills = {
	get: (skillId: any) -> any,
	forClass: (classId: any) -> { any },
	unlocked: (classId: any, level: any) -> { any },
	newCaster: (now: number) -> Caster,
	regen: (caster: Caster, now: any) -> boolean,
	canUse: (caster: Caster, request: Request, casterEffects: Effects?) -> (boolean, string?),
	use: (caster: Caster, request: Request, casterEffects: Effects?) -> (boolean, string?),
	cooldownRemaining: (caster: Caster, skillId: string, now: number) -> number,
	inArea: (skillId: any, origin: any, aim: any, target: any) -> boolean,
	damage: (skillId: any, values: any, casterEffects: Effects?, now: any) -> (number?, string?),
	healing: (skillId: any, values: any, missingHealth: any) -> (number?, string?),
	resolve: (
		skillId: any,
		values: any,
		casterEffects: Effects,
		targetEffects: Effects,
		now: any
	) -> (Outcome?, string?),
	tick: (effects: Effects, now: any) -> (number, number),
	mitigate: (effects: Effects, amount: any, now: any) -> number,
	isStunned: (effects: Effects, now: number) -> boolean,
	speedMultiplier: (effects: Effects, now: number) -> number,
}

local KINDS = { damage = true, heal = true, support = true }
local HARMFUL = { stun = true, slow = true, bleed = true, burn = true }
-- Champs numériques exigés par type d'effet. Liste fermée : aucun effet hors combat n'est possible.
local EFFECT_FIELDS: { [string]: { string } } = {
	stun = { "duration" },
	slow = { "duration", "magnitude" },
	bleed = { "duration", "multiplier", "interval" },
	burn = { "duration", "multiplier", "interval" },
	shield = { "duration", "multiplier" },
	regen = { "duration", "multiplier", "interval" },
	power = { "duration", "magnitude" },
	guard = { "duration", "magnitude" },
	lifesteal = { "magnitude" },
}
local SHAPE_FIELDS: { [string]: { string } } = {
	self = {},
	single = { "range" },
	cone = { "range", "angle" },
	line = { "range", "width" },
	circle = { "radius" },
}

local Skills = {}

-- Nombre fini et positif ou nul.
local function isAmount(value: any): boolean
	return type(value) == "number" and value == value and value >= 0 and value < math.huge
end

local function isFinite(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

local function isPoint(value: any): boolean
	return type(value) == "table" and isFinite(value.x) and isFinite(value.z)
end

local function validate(def: any, resourceMax: number)
	local id = tostring(def.id)
	assert(KINDS[def.kind], "unknown kind: " .. id)
	assert(isAmount(def.cost) and def.cost <= resourceMax, "invalid cost: " .. id)
	assert(isAmount(def.cooldown) and def.cooldown > 0, "invalid cooldown: " .. id)
	assert(isAmount(def.multiplier), "invalid multiplier: " .. id)
	assert(isAmount(def.level) and def.level >= 1, "invalid level: " .. id)
	local shapeFields = SHAPE_FIELDS[def.shape.kind]
	assert(shapeFields, "unknown shape: " .. id)
	for _, field in shapeFields do
		assert(isAmount(def.shape[field]) and def.shape[field] > 0, "invalid shape: " .. id)
	end
	for _, effect in def.effects do
		local fields = EFFECT_FIELDS[effect.type]
		assert(fields, "unknown effect: " .. id)
		for _, field in fields do
			assert(isAmount(effect[field]) and effect[field] > 0, "invalid effect: " .. id)
		end
	end
end

function Skills.new(data: any): Skills
	local byId: { [string]: any } = {}
	for classId, list in data.classes do
		local previous = 0
		for _, def in list do
			assert(byId[def.id] == nil, "duplicate skill id: " .. def.id)
			assert(def.classId == classId, "wrong class for skill: " .. def.id)
			validate(def, data.resource.max)
			assert(def.level >= previous, "skills not sorted by level: " .. def.id)
			previous = def.level
			byId[def.id] = def
		end
	end

	local function get(skillId: any): any
		if type(skillId) ~= "string" then
			return nil
		end
		return byId[skillId]
	end

	-- Liste vide pour une classe sans compétences (métier, hybride, inconnue ou aucune).
	local function forClass(classId: any): { any }
		if type(classId) ~= "string" then
			return {}
		end
		return data.classes[classId] or {}
	end

	local function unlocked(classId: any, level: any): { any }
		local result = {}
		if not isAmount(level) then
			return result
		end
		for _, def in forClass(classId) do
			if level >= def.level then
				table.insert(result, def)
			end
		end
		return result
	end

	local function newCaster(now: number): Caster
		return { resource = data.resource.max, updatedAt = now, readyAt = {} }
	end

	local function resourceAt(caster: Caster, now: number): number
		local elapsed = math.max(0, now - caster.updatedAt)
		return math.min(data.resource.max, caster.resource + elapsed * data.resource.regenPerSecond)
	end

	local function regen(caster: Caster, now: any): boolean
		if not isFinite(now) or now < caster.updatedAt then
			return false
		end
		caster.resource = resourceAt(caster, now)
		caster.updatedAt = now
		return true
	end

	local function cooldownRemaining(caster: Caster, skillId: string, now: number): number
		return math.max(0, (caster.readyAt[skillId] or now) - now)
	end

	local function isStunned(effects: Effects, now: number): boolean
		for _, active in effects do
			if active.type == "stun" and now < active.expiresAt then
				return true
			end
		end
		return false
	end

	-- Plus forte valeur active d'un type d'effet (les effets de même type ne se cumulent pas).
	local function strongest(effects: Effects, effectType: string, now: number): number
		local best = 0
		for _, active in effects do
			if active.type == effectType and now < active.expiresAt then
				best = math.max(best, active.magnitude)
			end
		end
		return best
	end

	local function speedMultiplier(effects: Effects, now: number): number
		if isStunned(effects, now) then
			return 0
		end
		return math.max(0, 1 - strongest(effects, "slow", now))
	end

	-- Longueur de visée autorisée, nil si la compétence ne vise pas un point.
	local function aimRange(def: any): number?
		local kind = def.shape.kind
		if kind == "single" or (kind == "circle" and (def.shape.range or 0) > 0) then
			return def.shape.range
		end
		return nil
	end

	local function canUse(
		caster: Caster,
		request: Request,
		casterEffects: Effects?
	): (boolean, string?)
		local input = request :: any
		if type(input) ~= "table" or not isFinite(input.now) or not isAmount(input.level) then
			return false, "invalid_input"
		end
		if input.now < caster.updatedAt then
			return false, "invalid_input"
		end
		if input.distance ~= nil and not isAmount(input.distance) then
			return false, "invalid_input"
		end
		local def = get(input.skillId)
		if def == nil then
			return false, "unknown_skill"
		end
		if def.classId ~= input.classId then
			return false, "wrong_class"
		end
		if input.level < def.level then
			return false, "level_too_low"
		end
		if casterEffects ~= nil and isStunned(casterEffects, input.now) then
			return false, "stunned"
		end
		if cooldownRemaining(caster, def.id, input.now) > 0 then
			return false, "cooldown"
		end
		if resourceAt(caster, input.now) < def.cost then
			return false, "not_enough_resource"
		end
		local range = aimRange(def)
		if range ~= nil then
			if input.distance == nil then
				return false, "no_target"
			end
			if input.distance > range + data.rangeTolerance then
				return false, "out_of_range"
			end
		end
		return true, nil
	end

	-- Vérifie puis débite l'énergie et lance la recharge. Ne modifie rien en cas de refus.
	local function use(
		caster: Caster,
		request: Request,
		casterEffects: Effects?
	): (boolean, string?)
		local ok, reason = canUse(caster, request, casterEffects)
		if not ok then
			return false, reason
		end
		local def = byId[request.skillId]
		regen(caster, request.now)
		caster.resource -= def.cost
		caster.readyAt[def.id] = request.now + def.cooldown
		return true, nil
	end

	-- Vrai si `target` est dans la zone, pour un lanceur en `origin` qui vise `aim` (plan x, z).
	local function inArea(skillId: any, origin: any, aim: any, target: any): boolean
		local def = get(skillId)
		if def == nil or not isPoint(origin) or not isPoint(aim) or not isPoint(target) then
			return false
		end
		local shape = def.shape
		local tolerance = data.rangeTolerance
		local tx, tz = target.x - origin.x, target.z - origin.z
		local distance = math.sqrt(tx * tx + tz * tz)
		if shape.kind == "self" then
			return distance < 0.001
		end
		local ax, az = aim.x - origin.x, aim.z - origin.z
		local aimLength = math.sqrt(ax * ax + az * az)
		if shape.kind == "single" then
			-- La cible visée : `aim` et `target` désignent le même point.
			local dx, dz = target.x - aim.x, target.z - aim.z
			return distance <= shape.range + tolerance and math.sqrt(dx * dx + dz * dz) <= tolerance
		end
		if shape.kind == "circle" then
			local range = shape.range or 0
			if range == 0 then
				return distance <= shape.radius
			end
			local dx, dz = target.x - aim.x, target.z - aim.z
			return aimLength <= range + tolerance and math.sqrt(dx * dx + dz * dz) <= shape.radius
		end
		-- cône et ligne : une direction de visée est obligatoire.
		if aimLength < 0.001 then
			return false
		end
		local along = (tx * ax + tz * az) / aimLength
		if shape.kind == "cone" then
			if distance > shape.range + tolerance then
				return false
			end
			return distance < 0.001
				or along / distance >= math.cos(math.rad(shape.angle / 2)) - 1e-9
		end
		local across = math.abs(tx * az - tz * ax) / aimLength
		return along >= 0 and along <= shape.range + tolerance and across <= shape.width / 2
	end

	local function statOf(def: any, values: any): number?
		if type(values) ~= "table" or not isAmount(values[def.stat]) then
			return nil
		end
		return values[def.stat]
	end

	-- Dégâts directs sur une cible, avant la protection de celle-ci (voir `mitigate`).
	local function damage(
		skillId: any,
		values: any,
		casterEffects: Effects?,
		now: any
	): (number?, string?)
		local def = get(skillId)
		if def == nil then
			return nil, "unknown_skill"
		end
		local stat = statOf(def, values)
		if stat == nil or not isFinite(now) then
			return nil, "invalid_input"
		end
		if def.kind ~= "damage" then
			return 0, nil
		end
		local bonus = if casterEffects then strongest(casterEffects, "power", now) else 0
		return stat * def.multiplier * (1 + bonus), nil
	end

	-- Soin direct, borné par les points de vie manquants.
	local function healing(skillId: any, values: any, missingHealth: any): (number?, string?)
		local def = get(skillId)
		if def == nil then
			return nil, "unknown_skill"
		end
		local stat = statOf(def, values)
		if stat == nil or not isAmount(missingHealth) then
			return nil, "invalid_input"
		end
		if def.kind ~= "heal" then
			return 0, nil
		end
		return math.min(missingHealth, stat * def.multiplier), nil
	end

	-- Relancer le même effet remplace l'ancien (durée rafraîchie, aucun cumul).
	local function addEffect(effects: Effects, def: any, effect: any, stat: number, now: number)
		local interval = effect.interval or 0
		local active: Active = {
			type = effect.type,
			skillId = def.id,
			expiresAt = now + effect.duration,
			magnitude = effect.magnitude or 0,
			amount = (effect.multiplier or 0) * stat,
			interval = interval,
			nextTickAt = now + interval,
		}
		for index, existing in effects do
			if existing.type == active.type and existing.skillId == active.skillId then
				-- Une relance ne repousse pas la pulsation déjà attendue.
				if interval > 0 and now < existing.expiresAt then
					active.nextTickAt = existing.nextTickAt
				end
				effects[index] = active
				return
			end
		end
		table.insert(effects, active)
	end

	-- Applique une compétence à une cible : montants directs et effets. Pour une zone, appeler une
	-- fois par cible. Pour un "heal" ou un "support" sur soi, passer la même liste en lanceur et cible.
	-- Les dégâts renvoyés ne tiennent pas compte de la protection de la cible (voir `mitigate`).
	local function resolve(
		skillId: any,
		values: any,
		casterEffects: Effects,
		targetEffects: Effects,
		now: any
	): (Outcome?, string?)
		local def = get(skillId)
		if def == nil then
			return nil, "unknown_skill"
		end
		local stat = statOf(def, values)
		if
			stat == nil
			or not isFinite(now)
			or type(casterEffects) ~= "table"
			or type(targetEffects) ~= "table"
		then
			return nil, "invalid_input"
		end
		local outcome: Outcome = { damage = 0, healing = 0, selfHealing = 0 }
		outcome.damage = damage(skillId, values, casterEffects, now) or 0
		if def.kind == "heal" then
			outcome.healing = stat * def.multiplier
		end
		for _, effect in def.effects do
			if effect.type == "lifesteal" then
				outcome.selfHealing += outcome.damage * effect.magnitude
			elseif HARMFUL[effect.type] then
				addEffect(targetEffects, def, effect, stat, now)
			else
				local receiver = if def.kind == "heal" then targetEffects else casterEffects
				addEffect(receiver, def, effect, stat, now)
			end
		end
		return outcome, nil
	end

	-- Fait avancer les effets : renvoie (dégâts périodiques, soins périodiques) et retire les effets
	-- expirés ou les boucliers épuisés.
	local function tick(effects: Effects, now: any): (number, number)
		local hurt, heal = 0, 0
		if not isFinite(now) then
			return hurt, heal
		end
		for index = #effects, 1, -1 do
			local active = effects[index]
			if active.interval > 0 then
				local limit = math.min(now, active.expiresAt)
				while active.nextTickAt <= limit + 1e-9 do
					if active.type == "regen" then
						heal += active.amount
					else
						hurt += active.amount
					end
					active.nextTickAt += active.interval
				end
			end
			if now >= active.expiresAt or (active.type == "shield" and active.amount <= 0) then
				table.remove(effects, index)
			end
		end
		return hurt, heal
	end

	-- Dégâts réellement subis : réduction de garde, puis absorption par les boucliers (consommés).
	local function mitigate(effects: Effects, amount: any, now: any): number
		if not isAmount(amount) or not isFinite(now) then
			return 0
		end
		local remaining = amount * math.max(0, 1 - strongest(effects, "guard", now))
		for _, active in effects do
			if active.type == "shield" and now < active.expiresAt then
				local absorbed = math.min(active.amount, remaining)
				active.amount -= absorbed
				remaining -= absorbed
			end
		end
		return remaining
	end

	return {
		get = get,
		forClass = forClass,
		unlocked = unlocked,
		newCaster = newCaster,
		regen = regen,
		canUse = canUse,
		use = use,
		cooldownRemaining = cooldownRemaining,
		inArea = inArea,
		damage = damage,
		healing = healing,
		resolve = resolve,
		tick = tick,
		mitigate = mitigate,
		isStunned = isStunned,
		speedMultiplier = speedMultiplier,
	}
end

return Skills
