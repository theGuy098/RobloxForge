--!strict
-- Décisions de déplacement d'un monstre : errance, repérage, poursuite, retour.
-- Les attaques sont décidées à part (shared/logic/monstres/Attaques.lua).
-- Logique pure (aucune API Roblox) ; les réglages sont injectés (shared/data/MonsterAIData.lua).
-- Les positions sont en 2D (x, z) : le serveur se charge de coller le monstre au sol.

export type Profile = {
	wanderSpeed: number,
	chaseSpeed: number,
	returnSpeed: number,
	detectRadius: number,
	loseRadius: number,
	leashRadius: number,
	damageScale: number,
	-- Lus par les effets du client seulement (VfxController) ; sans rôle dans les décisions.
	reach: number,
	dodgeSlack: number,
	windupSeconds: number,
}

export type Config = {
	peacefulMaxLevel: number,
	wanderRadius: number,
	wanderPauseMin: number,
	wanderPauseMax: number,
	returnTimeout: number,
	heightReach: number,
	normal: Profile,
	boss: Profile,
	damage: {
		baseFraction: number,
		perLevelGap: number,
		minGapMultiplier: number,
		maxGapMultiplier: number,
		maxFraction: number,
	},
}

export type Mode = "idle" | "chase" | "return"

export type Brain = {
	mode: Mode,
	targetId: number?,
	-- idle : fin de la pause ; return : limite avant replacement.
	timer: number,
	goalX: number?,
	goalZ: number?,
}

export type Target = { id: number, x: number, z: number, heightGap: number, safe: boolean }

export type Context = {
	now: number,
	dt: number,
	x: number,
	z: number,
	homeX: number,
	homeZ: number,
	height: number,
	level: number,
	boss: boolean,
	targets: { Target },
	-- Distance (depuis le centre) à laquelle le monstre s'arrête pour frapper : portée de son M1.
	reach: number,
	-- Allures de l'espèce ; à défaut, celles du profil.
	walkSpeed: number?,
	runSpeed: number?,
	-- Attaque en cours : le monstre suit sa cible du regard sans avancer.
	busy: boolean?,
	-- Réglages d'espèce (MonsterAIComportements) : rayon de repérage, agressivité et immobilité à la place
	-- de ceux du profil et du niveau. Absents : comportement d'origine.
	detectRadius: number?,
	aggressive: boolean?,
	immobile: boolean?,
	isSafe: (x: number, z: number) -> boolean,
	random: () -> number,
}

-- "reset" : rentré chez lui, à soigner.
export type Event = "reset"

export type Decision = {
	x: number,
	z: number,
	faceX: number?,
	faceZ: number?,
	event: Event?,
}

export type MonsterAI = {
	newBrain: () -> Brain,
	profile: (boss: boolean) -> Profile,
	isAggressive: (level: number, boss: boolean) -> boolean,
	step: (brain: Brain, context: Context) -> Decision,
	provoke: (brain: Brain, targetId: number) -> (),
	damageFraction: (
		monsterLevel: number,
		playerLevel: number,
		factor: number,
		boss: boolean
	) -> number,
}

local MonsterAI = {}

local function distance(ax: number, az: number, bx: number, bz: number): number
	return math.sqrt((ax - bx) ^ 2 + (az - bz) ^ 2)
end

-- Avance vers (tx, tz) d'au plus `travel`.
local function toward(
	x: number,
	z: number,
	tx: number,
	tz: number,
	travel: number
): (number, number)
	local length = distance(x, z, tx, tz)
	if length <= travel or length == 0 then
		return tx, tz
	end
	return x + (tx - x) / length * travel, z + (tz - z) / length * travel
end

function MonsterAI.new(config: Config): MonsterAI
	local function profileOf(boss: boolean): Profile
		return if boss then config.boss else config.normal
	end

	local function isAggressive(level: number, boss: boolean): boolean
		return boss or level > config.peacefulMaxLevel
	end

	local function goHome(brain: Brain, now: number)
		brain.mode = "return"
		brain.targetId = nil
		brain.goalX, brain.goalZ = nil, nil
		brain.timer = now + config.returnTimeout
	end

	local function findTarget(context: Context, id: number?): Target?
		for _, target in context.targets do
			if target.id == id then
				return target
			end
		end
		return nil
	end

	local function nearest(context: Context, radius: number): Target?
		local best: Target? = nil
		local bestDistance = radius
		for _, target in context.targets do
			local d = distance(context.x, context.z, target.x, target.z)
			local reachable = math.abs(target.heightGap) <= context.height / 2 + config.heightReach
			if not target.safe and reachable and d <= bestDistance then
				best, bestDistance = target, d
			end
		end
		return best
	end

	local function step(brain: Brain, context: Context): Decision
		local profile = profileOf(context.boss)
		local x, z = context.x, context.z
		local decision: Decision = { x = x, z = z }
		local reach = context.reach
		local walkSpeed = context.walkSpeed or profile.wanderSpeed

		local aggressive = context.aggressive
		if aggressive == nil then
			aggressive = isAggressive(context.level, context.boss)
		end
		if brain.mode == "idle" and aggressive then
			local spotted = nearest(context, context.detectRadius or profile.detectRadius)
			if spotted then
				brain.mode = "chase"
				brain.targetId = spotted.id
				brain.goalX, brain.goalZ = nil, nil
			end
		end

		if brain.mode == "idle" then
			if context.immobile then
				brain.goalX, brain.goalZ = nil, nil
				return decision
			end
			local goalX, goalZ = brain.goalX, brain.goalZ
			if goalX and goalZ then
				decision.x, decision.z = toward(x, z, goalX, goalZ, walkSpeed * context.dt)
				decision.faceX, decision.faceZ = goalX, goalZ
				-- brain.timer limite la durée d'un trajet bloqué (eau, vide).
				if (decision.x == goalX and decision.z == goalZ) or context.now >= brain.timer then
					brain.goalX, brain.goalZ = nil, nil
					brain.timer = context.now
						+ config.wanderPauseMin
						+ context.random() * (config.wanderPauseMax - config.wanderPauseMin)
				end
			elseif context.now >= brain.timer then
				local angle = context.random() * math.pi * 2
				local radius = context.random() * config.wanderRadius
				local nextX = context.homeX + math.cos(angle) * radius
				local nextZ = context.homeZ + math.sin(angle) * radius
				if not context.isSafe(nextX, nextZ) then
					brain.goalX, brain.goalZ = nextX, nextZ
					brain.timer = context.now + 2 * config.wanderRadius / walkSpeed
				end
			end
			return decision
		end

		if brain.mode == "return" then
			decision.x, decision.z =
				toward(x, z, context.homeX, context.homeZ, profile.returnSpeed * context.dt)
			decision.faceX, decision.faceZ = context.homeX, context.homeZ
			local home = decision.x == context.homeX and decision.z == context.homeZ
			if home or context.now >= brain.timer then
				decision.x, decision.z = context.homeX, context.homeZ
				decision.event = "reset"
				brain.mode = "idle"
				brain.timer = context.now + config.wanderPauseMin
			end
			return decision
		end

		local target = findTarget(context, brain.targetId)
		if target == nil or target.safe then
			goHome(brain, context.now)
			return decision
		end
		local gap = distance(x, z, target.x, target.z)
		decision.faceX, decision.faceZ = target.x, target.z

		if
			gap > profile.loseRadius
			or distance(x, z, context.homeX, context.homeZ) > profile.leashRadius
		then
			goHome(brain, context.now)
			return decision
		end
		if context.busy or gap <= reach then
			return decision
		end
		local speed = context.runSpeed or profile.chaseSpeed
		local travel = math.min(speed * context.dt, gap - reach * 0.8)
		local nextX, nextZ = toward(x, z, target.x, target.z, travel)
		if context.isSafe(nextX, nextZ) then
			goHome(brain, context.now)
			return decision
		end
		decision.x, decision.z = nextX, nextZ
		return decision
	end

	return {
		newBrain = function(): Brain
			return { mode = "idle", timer = 0 }
		end,
		profile = profileOf,
		isAggressive = isAggressive,
		step = step,
		-- Un monstre frappé riposte, même pacifique. Pendant un retour, il ignore les coups.
		provoke = function(brain: Brain, targetId: number)
			if brain.mode == "idle" then
				brain.mode = "chase"
				brain.targetId = targetId
				brain.goalX, brain.goalZ = nil, nil
			end
		end,
		damageFraction = function(
			monsterLevel: number,
			playerLevel: number,
			factor: number,
			boss: boolean
		): number
			local tuning = config.damage
			local gap = math.clamp(
				1 + (monsterLevel - playerLevel) * tuning.perLevelGap,
				tuning.minGapMultiplier,
				tuning.maxGapMultiplier
			)
			local fraction = tuning.baseFraction * factor * gap * profileOf(boss).damageScale
			return math.min(fraction, tuning.maxFraction)
		end,
	}
end

return MonsterAI
