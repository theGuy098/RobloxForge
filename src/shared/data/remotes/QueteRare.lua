--!strict
-- Remotes des quêtes rares (PD §12.1). Module « builder » attendu par RemoteDefinitionsExtra. Le client ne
-- demande que la quête déjà ouverte ; il ne peut ni la choisir ni la faire avancer.

type Validator = (value: any) -> (boolean, string?)
type Definition = {
	name: string,
	kind: string,
	args: { Validator },
	rate: { capacity: number, refill: number },
}

return function(_: any): { Definition }
	return {
		{
			name = "QueteRareState",
			kind = "function",
			args = {},
			rate = { capacity = 4, refill = 0.5 },
		},
		-- Serveur vers client : { kind = annonce|suivi|reussie|ratee|expiree|rumeur, ... }.
		{
			name = "QueteRareEvent",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 5, refill = 1 },
		},
	}
end
