--!strict
-- Remotes de l'hospice (drapeau `hospice`). Le serveur décide. Réponse : { ok, reason?, vue? }.

type Validator = (value: any) -> (boolean, string?)
type Definition = {
	name: string,
	kind: string,
	args: { Validator },
	rate: { capacity: number, refill: number },
}

return function(validators: any): { Definition }
	local word = validators.string(1, 24)
	return {
		{ name = "HospiceEtat", kind = "function", args = {}, rate = { capacity = 4, refill = 1 } },
		{
			name = "HospicePayer",
			kind = "function",
			args = {},
			rate = { capacity = 2, refill = 0.5 },
		},
		{
			name = "HospiceAider",
			kind = "function",
			args = { word },
			rate = { capacity = 4, refill = 1 },
		},
		-- Blessé (serveur vers client).
		{
			name = "HospiceAvis",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 2, refill = 1 },
		},
	}
end
