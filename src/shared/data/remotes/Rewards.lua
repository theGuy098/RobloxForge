--!strict
-- Remotes de la récompense quotidienne et des succès. Module « builder » attendu par RemoteDefinitionsExtra :
-- `(validators) -> { Definition }`, avec les mêmes noms et la même forme que RemoteDefinitions.lua.
--
-- Le client n'envoie ni montant ni jour : `DailyRewardClaim` n'a aucun argument, le serveur décide de tout.

type Validator = (value: any) -> (boolean, string?)
type Definition = {
	name: string,
	kind: string,
	args: { Validator },
	rate: { capacity: number, refill: number },
}

-- Le paramètre `validators` est reçu pour respecter la signature commune des builders, sans être utilisé ici :
-- ces remotes n'ont aucun argument à valider.
return function(_validators: any): { Definition }
	return {
		-- Réclamer la récompense du jour (client vers serveur, sans argument). Le serveur répond en poussant
		-- DailyRewardState, ce qui évite une RemoteFunction et son attente côté client.
		{
			name = "DailyRewardClaim",
			kind = "event",
			args = {},
			rate = { capacity = 2, refill = 0.2 },
		},
		-- État de la récompense quotidienne (serveur vers client) : disponibilité, délai, série, aperçu.
		{
			name = "DailyRewardState",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 1, refill = 1 },
		},
		-- Succès débloqué (serveur vers client) : identifiant, palier, écus, titre et cosmétique éventuels.
		{
			name = "AchievementUnlocked",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 1, refill = 1 },
		},
		-- Progression des succès (serveur vers client) : liste compacte {id, current, target, obtained}, bornée
		-- à 300 entrées. Envoyée à la connexion puis au plus une fois toutes les 2 s (cadence dans RewardService).
		{
			name = "AchievementProgress",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 1, refill = 0.5 },
		},
	}
end
