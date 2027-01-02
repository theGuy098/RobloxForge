--!strict
-- Remotes des guildes de joueurs (PD §17.3). Module « builder » attendu par RemoteDefinitionsExtra.
-- Le client n'envoie que des intentions ; le serveur juge tout.

type Validator = (value: any) -> (boolean, string?)
type Definition = {
	name: string,
	kind: string,
	args: { Validator },
	rate: { capacity: number, refill: number },
}

return function(validators: any): { Definition }
	local userId = validators.integer(1)
	local key = validators.string(1, 80)
	local quantity = validators.integer(1, 1000000)
	local function define(
		name: string,
		args: { Validator },
		capacity: number,
		refill: number
	): Definition
		return {
			name = "GuildeJoueurs" .. name,
			kind = "function",
			args = args,
			rate = { capacity = capacity, refill = refill },
		}
	end
	local function event(name: string): Definition
		return {
			name = "GuildeJoueurs" .. name,
			kind = "serverEvent",
			args = {},
			rate = { capacity = 3, refill = 1 },
		}
	end
	return {
		define("Etat", {}, 4, 0.5),
		-- 60 octets : 20 lettres accentuées au plus (le module vérifie la vraie longueur).
		define("Fonder", { validators.string(3, 60) }, 2, 0.1),
		define("Inviter", { userId }, 5, 0.5),
		define("Repondre", { validators.string(1, 64), validators.boolean() }, 4, 0.5),
		define("Partir", {}, 2, 0.1),
		define(
			"Membre",
			{ validators.oneOf({ "promote", "demote", "kick", "transfer" }), userId },
			5,
			0.5
		),
		-- 560 octets pour 140 caractères.
		define("Message", { validators.string(0, 560) }, 2, 0.1),
		-- « ecus » ou la clé d'une marchandise du sac ou du coffre.
		define("Deposer", { key, quantity }, 4, 0.5),
		define("Retirer", { key, quantity }, 4, 0.5),
		event("Changed"),
		event("Invite"),
	}
end
