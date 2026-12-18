--!strict
-- Remotes du mannequin d'entraînement et du mode spectateur. Module « builder » attendu par
-- RemoteDefinitionsExtra : `(validators) -> { Definition }`, avec les mêmes noms et la même forme que
-- RemoteDefinitions.lua.
--
-- Le client n'envoie que des intentions : un identifiant de cible, ou rien. Le serveur (TrainingFlow via
-- SpectateService) vérifie tout le reste : existence de la cible, groupe, vie, donjon privé.

type Validator = (value: any) -> (boolean, string?)
type Definition = {
	name: string,
	kind: string,
	args: { Validator },
	rate: { capacity: number, refill: number },
}

return function(validators: any): { Definition }
	return {
		-- Relevé du mannequin pour le joueur (serveur vers client) : DPS, total, bilan du combat précédent.
		{
			name = "TrainingStats",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 2, refill = 1 },
		},
		-- Demander à regarder un membre vivant de son groupe (client vers serveur). Réservé à un joueur mort.
		{
			name = "SpectateRequest",
			kind = "event",
			args = { validators.integer(1) },
			rate = { capacity = 3, refill = 0.5 },
		},
		-- Quitter le mode spectateur (client vers serveur).
		{
			name = "SpectateStop",
			kind = "event",
			args = {},
			rate = { capacity = 3, refill = 0.5 },
		},
		-- État du mode spectateur (serveur vers client) : actif ou non, cible, raison de refus ou d'arrêt.
		{
			name = "SpectateState",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 2, refill = 1 },
		},
	}
end
