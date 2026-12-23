--!strict
-- Partir en plein combat (PD §14.1 et §14.2) : le corps reste 20 secondes. S'il tombe, la mort est comptée
-- une seule fois ; s'il tient, rien ne se passe. Revenir reprend le corps avec la vie qui lui restait.
-- Logique pure : le temps vient de l'appelant.

local PvpData = (require :: any)(
	if game ~= nil then script.Parent.Parent.data.PvpData else "../data/PvpData"
)

export type Body = {
	userId: number,
	-- Part de vie, de 0 à 1.
	health: number,
	level: number,
	expiresAt: number,
}

export type State = {
	fought: { [number]: number },
	bodies: { [number]: Body },
}

local CombatLogout = {}

local function finite(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

function CombatLogout.new(): State
	return { fought = {}, bodies = {} }
end

-- Un coup entre joueurs : les deux sont « en combat ».
function CombatLogout.touch(state: State, userId: number, now: number)
	if finite(now) then
		state.fought[userId] = now
	end
end

function CombatLogout.inCombat(state: State, userId: number, now: number): boolean
	local at = state.fought[userId]
	return at ~= nil and finite(now) and now - at >= 0 and now - at < PvpData.combatSeconds
end

-- À la déconnexion. Renvoie le corps laissé, ou nil (pas en combat, ou déjà mort : déjà compté).
function CombatLogout.leave(
	state: State,
	userId: number,
	now: number,
	health: number,
	level: number
): Body?
	local fighting = CombatLogout.inCombat(state, userId, now)
	state.fought[userId] = nil
	if not fighting or not finite(health) or health <= 0 or not finite(level) then
		return nil
	end
	local body = {
		userId = userId,
		health = math.min(1, health),
		level = level,
		expiresAt = now + PvpData.bodySeconds,
	}
	state.bodies[userId] = body
	return body
end

function CombatLogout.body(state: State, userId: number, now: number): Body?
	local body = state.bodies[userId]
	if body == nil or not finite(now) or now >= body.expiresAt then
		return nil
	end
	return body
end

-- Un coup sur le corps (`damage` en part de vie). Renvoie « alive », « dead » (une seule fois, le corps
-- disparaît : à l'appelant de compter la mort) ou nil s'il n'y a plus de corps.
function CombatLogout.hit(state: State, userId: number, damage: number, now: number): string?
	local body = CombatLogout.body(state, userId, now)
	if body == nil or not finite(damage) or damage <= 0 then
		return nil
	end
	body.health -= damage
	if body.health > 0 then
		return "alive"
	end
	state.bodies[userId] = nil
	return "dead"
end

-- Retour du joueur : la part de vie à lui rendre, ou nil s'il n'y a plus de corps.
function CombatLogout.rejoin(state: State, userId: number, now: number): number?
	local body = CombatLogout.body(state, userId, now)
	state.bodies[userId] = nil
	return body and body.health
end

-- Retire et renvoie les corps dont le temps est passé (le profil peut être fermé).
function CombatLogout.expire(state: State, now: number): { number }
	local done: { number } = {}
	for userId, body in state.bodies do
		if now >= body.expiresAt then
			table.insert(done, userId)
		end
	end
	for _, userId in done do
		state.bodies[userId] = nil
	end
	table.sort(done)
	return done
end

return CombatLogout
