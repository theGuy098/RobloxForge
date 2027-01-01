--!strict
-- Remotes du courrier. Lecture seule : le client ne dit que jusqu'où il a lu.

type Validator = (value: any) -> (boolean, string?)
type Definition = {
	name: string,
	kind: string,
	args: { Validator },
	rate: { capacity: number, refill: number },
}

return function(validators: any): { Definition }
	local function event(name: string): Definition
		return { name = name, kind = "serverEvent", args = {}, rate = { capacity = 3, refill = 1 } }
	end
	return {
		-- () -> { lignes, lu, attente, ecus }
		{
			name = "CourrierEtat",
			kind = "function",
			args = {},
			rate = { capacity = 4, refill = 0.5 },
		},
		-- (numéro de la dernière ligne montrée)
		{
			name = "CourrierLu",
			kind = "event",
			args = { validators.integer(0, 1000000000) },
			rate = { capacity = 4, refill = 0.5 },
		},
		-- { nonLus, attente } : au retour, une seule fois.
		event("CourrierAvis"),
		-- { nonLus } : une ligne est arrivée pendant la partie (pastille seulement).
		event("CourrierPastille"),
	}
end
