--!strict
-- Remote d'état des évènements mondiaux (serveur vers client) : boss mondial en préparation ou en cours,
-- saisons actives et prochaine saison. Déclaré via RemoteDefinitionsExtra (liste `builders`). Aucune entrée
-- client : le serveur décide seul de ce qui est annoncé.

type Validator = (value: any) -> (boolean, string?)
type Definition = {
	name: string,
	kind: string,
	args: { Validator },
	rate: { capacity: number, refill: number },
}

return function(_validators: any): { Definition }
	return {
		-- Instantané complet : { boss, seasons, nextSeason } (voir logic/WorldEventFlow.Snapshot).
		-- Envoyé à la connexion, puis à chaque changement d'empreinte (phase, minute affichée, saison).
		{
			name = "WorldEventState",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 2, refill = 1 },
		},
	}
end
