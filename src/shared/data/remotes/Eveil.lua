--!strict
-- Remotes de l'éveil (drapeau `eveil`). Le client ne fait que lire et choisir une voie ; les progrès viennent du
-- serveur seul. Réponse : { ok, reason?, vue? }.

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
		{ name = "EveilEtat", kind = "function", args = {}, rate = { capacity = 4, refill = 1 } },
		{
			name = "EveilChoisir",
			kind = "function",
			args = { word, word },
			rate = { capacity = 2, refill = 0.5 },
		},
		-- Épreuve réussie (serveur vers client).
		{
			name = "EveilAvis",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 4, refill = 1 },
		},
	}
end
