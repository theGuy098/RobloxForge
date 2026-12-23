--!strict
-- Jauge de la règle de région (serveur vers client). Aucune entrée client : le serveur calcule tout.

type Validator = (value: any) -> (boolean, string?)
type Definition = {
	name: string,
	kind: string,
	args: { Validator },
	rate: { capacity: number, refill: number },
}

return function(_validators: any): { Definition }
	return {
		-- { kind?, ratio, stage, message?, flags, windAngle? }. Envoyé seulement quand quelque chose change.
		{
			name = "HazardState",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 4, refill = 2 },
		},
	}
end
