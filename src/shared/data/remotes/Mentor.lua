--!strict
-- Remotes du maître et de l'apprenti (PD §17.2). Module « builder » attendu par RemoteDefinitionsExtra :
-- `(validators) -> { Definition }`. Le client n'envoie que des intentions.

type Validator = (value: any) -> (boolean, string?)
type Definition = {
	name: string,
	kind: string,
	args: { Validator },
	rate: { capacity: number, refill: number },
}

return function(validators: any): { Definition }
	local userId = validators.integer(1)
	local function define(
		name: string,
		args: { Validator },
		capacity: number,
		refill: number
	): Definition
		return {
			name = name,
			kind = "function",
			args = args,
			rate = { capacity = capacity, refill = refill },
		}
	end
	return {
		define("MentorState", {}, 4, 1),
		-- Le maître propose, l'apprenti accepte.
		define("MentorOffer", { userId }, 3, 0.2),
		define("MentorAccept", { userId }, 3, 0.5),
		define("MentorTeach", { userId, validators.string(1, 64) }, 3, 0.5),
		-- Rompre : l'identifiant de l'autre, même absent.
		define("MentorEnd", { userId }, 3, 0.5),
		-- Serveur vers apprenti : { userId, name }.
		{
			name = "MentorOffered",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 3, refill = 1 },
		},
	}
end
