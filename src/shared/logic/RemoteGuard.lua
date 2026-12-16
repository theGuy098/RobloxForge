--!strict
-- Garde des remotes : existence, nombre d'arguments, validation, cadence, et comptage des violations.
-- Logique pure : l'horloge et la fabrique de limiteurs sont injectées.

type Validator = (value: any) -> (boolean, string?)

export type Definition = {
	name: string,
	kind: string,
	args: { Validator },
	rate: { capacity: number, refill: number },
}

export type Limiter = {
	allow: (self: Limiter, key: any, now: number) -> boolean,
	forget: (self: Limiter, key: any) -> (),
}

-- maxStrikes / strikeWindowSeconds : requêtes invalides (type, arguments, remote inconnu).
-- maxDrops / dropWindowSeconds : requêtes ignorées pour excès de cadence (clics rapides légitimes
-- comprises) ; seul un déluge très supérieur à l'usage humain entraîne une expulsion.
export type Config = {
	maxStrikes: number,
	strikeWindowSeconds: number,
	maxDrops: number,
	dropWindowSeconds: number,
}

export type Guard = {
	check: (
		self: Guard,
		name: string,
		userId: number,
		now: number,
		args: { any },
		argc: number
	) -> (boolean, string?),
	strike: (self: Guard, userId: number, now: number) -> boolean,
	drop: (self: Guard, userId: number, now: number) -> boolean,
	forget: (self: Guard, userId: number) -> (),
}

local RemoteGuard = {}

function RemoteGuard.new(
	definitions: { Definition },
	newLimiter: (capacity: number, refill: number) -> Limiter,
	config: Config
): Guard
	local byName: { [string]: Definition } = {}
	local limiters: { [string]: Limiter } = {}
	for _, definition in definitions do
		assert(byName[definition.name] == nil, "duplicate remote definition: " .. definition.name)
		byName[definition.name] = definition
		limiters[definition.name] = newLimiter(definition.rate.capacity, definition.rate.refill)
	end

	local strikes: { [number]: { number } } = {}
	local drops: { [number]: { number } } = {}

	local guard = {} :: Guard

	function guard.check(
		_: Guard,
		name: string,
		userId: number,
		now: number,
		args: { any },
		argc: number
	)
		local definition = byName[name]
		if definition == nil then
			return false, "unknown_remote"
		end
		-- La cadence est contrôlée d'abord : une requête invalide coûte quand même un jeton.
		if not limiters[name]:allow(userId, now) then
			return false, "rate_limited"
		end
		if argc ~= #definition.args then
			return false, "bad_arity"
		end
		for index, validator in definition.args do
			local ok, reason = validator(args[index])
			if not ok then
				return false, string.format("bad_arg_%d:%s", index, reason or "invalid")
			end
		end
		return true, nil
	end

	function guard.strike(_: Guard, userId: number, now: number): boolean
		local list = strikes[userId]
		if list == nil then
			list = {}
			strikes[userId] = list
		end
		table.insert(list, now)
		local recent: { number } = {}
		for _, t in list do
			if now - t <= config.strikeWindowSeconds then
				table.insert(recent, t)
			end
		end
		strikes[userId] = recent
		return #recent >= config.maxStrikes
	end

	function guard.drop(_: Guard, userId: number, now: number): boolean
		local recent: { number } = {}
		local previous: { number } = drops[userId] or {}
		for _, t in previous do
			if now - t <= config.dropWindowSeconds then
				table.insert(recent, t)
			end
		end
		table.insert(recent, now)
		drops[userId] = recent
		return #recent >= config.maxDrops
	end

	function guard.forget(_: Guard, userId: number)
		strikes[userId] = nil
		drops[userId] = nil
		for _, limiter in limiters do
			limiter:forget(userId)
		end
	end

	return guard
end

return RemoteGuard
