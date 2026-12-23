--!strict
-- Le souffle d'un lieu vivant : un cycle inspire, retient, expire, se repose. Logique pure : le serveur et le client
-- calculent la même phase à partir de l'instant de départ, rien n'est à envoyer en continu.

export type Cycle = {
	inspire: number,
	retient: number,
	expire: number,
	repos: number,
	push: number?, -- vitesse de l'expiration, en studs par seconde
}
export type Moment = {
	phase: string, -- inspire, retient, expire, repos
	ratio: number, -- avancée dans la phase, de 0 à 1
	left: number, -- secondes avant la phase suivante
	push: number, -- positif : vers l'entrée ; négatif : vers le fond
}

local DungeonBreath = {}

local ORDER = { "inspire", "retient", "expire", "repos" }
-- L'inspiration attire bien moins que l'expiration ne repousse.
local PULL_SHARE = 0.25

function DungeonBreath.period(cycle: Cycle): number
	return cycle.inspire + cycle.retient + cycle.expire + cycle.repos
end

function DungeonBreath.at(cycle: Cycle, startedAt: number, now: number): Moment
	local rest = (now - startedAt) % DungeonBreath.period(cycle)
	for _, phase in ORDER do
		local length = (cycle :: any)[phase]
		if rest < length then
			local force = cycle.push or 0
			return {
				phase = phase,
				ratio = rest / length,
				left = length - rest,
				push = if phase == "expire"
					then force
					elseif phase == "inspire" then -force * PULL_SHARE
					else 0,
			}
		end
		rest -= length
	end
	return { phase = "repos", ratio = 1, left = 0, push = 0 }
end

-- Vrai si (x, z), en repère de la salle, est à l'abri : dans un renfoncement, à moins de `radius` studs.
function DungeonBreath.sheltered(
	shelters: { { number } }?,
	x: number,
	z: number,
	radius: number
): boolean
	for _, shelter in (shelters or {}) :: { { number } } do
		if (x - shelter[1]) ^ 2 + (z - shelter[2]) ^ 2 <= radius ^ 2 then
			return true
		end
	end
	return false
end

return DungeonBreath
