--!strict
-- Remotes du tutoriel et de la quête principale. Module « builder » attendu par RemoteDefinitionsExtra :
-- `(validators) -> { Definition }`. Les noms et la forme suivent RemoteDefinitions.lua.
--
-- Le client n'envoie jamais d'étape validée : il ne peut que passer le tutoriel ou choisir la quête suivie.
-- Tout ce qu'il envoie est validé ici (forme) puis contrôlé côté serveur (QuestService).

type Validator = (value: any) -> (boolean, string?)
type Definition = {
	name: string,
	kind: string,
	args: { Validator },
	rate: { capacity: number, refill: number },
}

-- Longueur maximale d'un identifiant de quête ; une chaîne vide signifie « ne plus suivre ».
local QUEST_ID_MAX_LENGTH = 64

return function(validators: any): { Definition }
	return {
		-- État complet et compact de l'intrigue et du tutoriel (serveur vers client).
		{
			name = "QuestState",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 2, refill = 1 },
		},
		-- Passer l'étape en cours (« step ») ou le tutoriel entier (« tutorial »). Le serveur refuse
		-- « step » tant que le bouton n'est pas proposé.
		{
			name = "TutorialSkip",
			kind = "event",
			args = { validators.oneOf({ "step", "tutorial" }) },
			rate = { capacity = 3, refill = 0.5 },
		},
		-- Suivre une quête du journal (identifiant), ou ne plus rien suivre (chaîne vide).
		{
			name = "QuestTrack",
			kind = "event",
			args = { validators.string(0, QUEST_ID_MAX_LENGTH) },
			rate = { capacity = 5, refill = 1 },
		},
	}
end
