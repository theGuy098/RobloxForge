--!strict
-- Remotes de l'ouverture. Module « builder » attendu par RemoteDefinitionsExtra : `(validators) -> { Definition }`.
-- Le client annonce une étape ; le serveur vérifie, protège, déplace et enregistre (logic/OuvertureSession).

type Validator = (value: any) -> (boolean, string?)
type Definition = {
	name: string,
	kind: string,
	args: { Validator },
	rate: { capacity: number, refill: number },
}

-- Plus long identifiant de lieu ou de ruban accepté.
local VALUE_MAX = 24

return function(validators: any): { Definition }
	return {
		-- { lieux, points, compte?, rejouee } : la scène peut commencer ; { vue = true } : rien à jouer.
		{
			name = "OuvertureEtat",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 4, refill = 2 },
		},
		{
			name = "OuvertureGeste",
			kind = "event",
			args = {
				validators.oneOf({ "pret", "ruban", "rejoindre", "fin", "passer", "echec" }),
				validators.optional(validators.string(1, VALUE_MAX)),
			},
			rate = { capacity = 6, refill = 1 },
		},
	}
end
