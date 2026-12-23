--!strict
-- Réactions des habitants au joueur (logique pure, côté client, sans effet de jeu) : un salut quand il s'approche,
-- un pas de côté quand il les bouscule, un regard vers le combat proche. Les réglages viennent de
-- NpcMarcheData.reactions, passés en paramètre ; rien n'est écrit sur le corps ici.

local Reactions = {}

export type Options = {
	greetRange: number,
	greetRearm: number,
	greetSeconds: number,
	greetCooldown: number,
	bumpRange: number,
	sidestepMax: number,
	sidestepSpeed: number,
	combatRange: number,
	combatWindow: number,
}
-- Salut en cours : `since` est l'instant du début (-math.huge : aucun), `armed` dit si le joueur s'est éloigné
-- depuis le dernier salut (un joueur qui reste à côté n'est pas salué en boucle).
export type Greeting = { armed: boolean, since: number }
export type Pose = { [string]: number }

-- Durées de montée et de descente du bras, en secondes.
local RAISE_SECONDS = 0.3
local LOWER_SECONDS = 0.4
-- Levée du bras (degrés de pose) et balancement de l'avant-bras : fréquence en radians par seconde.
local WAVE_SHOULDER = 120
local WAVE_OUT = 18
local WAVE_ELBOW = 55
local WAVE_SWING = 22
local WAVE_RATE = 9
local WAVE_NOD = 7

function Reactions.newGreeting(): Greeting
	return { armed = true, since = -math.huge }
end

-- Force du salut (0 à 1) à l'instant `now`, pour un joueur à `distance` studs. Met l'état à jour.
function Reactions.greet(state: Greeting, distance: number, now: number, options: Options): number
	if distance > options.greetRearm then
		state.armed = true
	end
	local elapsed = now - state.since
	if
		state.armed
		and distance <= options.greetRange
		and elapsed >= options.greetSeconds + options.greetCooldown
	then
		state.since = now
		state.armed = false
		elapsed = 0
	end
	if elapsed < 0 or elapsed >= options.greetSeconds then
		return 0
	end
	return math.clamp(
		math.min(elapsed / RAISE_SECONDS, (options.greetSeconds - elapsed) / LOWER_SECONDS),
		0,
		1
	)
end

-- Ajoute le geste de salut à une pose de repos : main levée qui balance, tête qui s'incline.
function Reactions.applyGreeting(pose: Pose, strength: number, time: number)
	if strength <= 0 then
		return
	end
	pose.shoulderR = (pose.shoulderR or 0) + strength * WAVE_SHOULDER
	pose.armOutR = (pose.armOutR or 0) + strength * WAVE_OUT
	pose.elbowR = (pose.elbowR or 0)
		+ strength * (WAVE_ELBOW + math.sin(time * WAVE_RATE) * WAVE_SWING)
	pose.headPitch = (pose.headPitch or 0) + strength * WAVE_NOD
end

-- Pas de côté voulu (studs) d'un PNJ en (0, 0) pour un joueur à (dx, dz) : nul au-delà de bumpRange, puis de plus en
-- plus grand à mesure que le joueur entre dans sa place, au plus sidestepMax, dans la direction opposée au joueur.
function Reactions.sidestep(dx: number, dz: number, options: Options): (number, number)
	local distance = math.sqrt(dx * dx + dz * dz)
	if distance >= options.bumpRange then
		return 0, 0
	end
	if distance < 0.05 then
		-- Pile dessus : cap arbitraire mais stable.
		return options.sidestepMax, 0
	end
	local push = options.sidestepMax * (1 - distance / options.bumpRange)
	return -dx / distance * push, -dz / distance * push
end

-- Approche (xy) de `goal` en au plus `step` studs : lisse le pas de côté dans les deux sens.
function Reactions.approach(current: number, goal: number, step: number): number
	return current + math.clamp(goal - current, -step, step)
end

-- Un combat vient-il d'avoir lieu (dernier signal à `last`) et le joueur est-il assez près pour que le PNJ le regarde ?
function Reactions.watchesFight(
	last: number,
	now: number,
	distance: number,
	options: Options
): boolean
	return now - last <= options.combatWindow and distance <= options.combatRange
end

return Reactions
