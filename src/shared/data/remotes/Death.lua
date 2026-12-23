--!strict
-- Remote du résumé de mort (serveur vers client). Module « builder » attendu par RemoteDefinitionsExtra :
-- `(validators) -> { Definition }`.
--
-- Aucune entrée client : la pénalité est décidée et appliquée seule par le serveur (DeathService). Le client
-- ne fait qu'afficher le résumé reçu ; il ne peut ni réclamer une tombe ni annuler une pénalité.

type Validator = (value: any) -> (boolean, string?)
type Definition = {
	name: string,
	kind: string,
	args: { Validator },
	rate: { capacity: number, refill: number },
}

return function(_validators: any): { Definition }
	return {
		-- Résumé de la dernière mort : { cause, xpLost, levelsLost, durabilityLossPct, damagedItems, brokenItems,
		-- droppedItems }.
		-- Poussé une fois par mort appliquée, jamais en réponse à une requête du client.
		{
			name = "DeathState",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 2, refill = 1 },
		},
	}
end
