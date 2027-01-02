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
		-- Gestes de l'interface sans équivalent serveur (caméra tournée, inventaire ou carte ouverts) : le client les
		-- signale pour le tutoriel. Aucune récompense directe : le serveur ne fait que présenter l'évènement au
		-- tutoriel, qui l'ignore s'il n'attend pas ce geste.
		{
			name = "TutorialSignal",
			kind = "event",
			args = {
				-- `vu_...` : une phrase des premiers pas a été lue (drapeau `premiersPas`, logic/PremiersPas).
				validators.oneOf({
					"cameraMoved",
					"inventoryOpened",
					"mapOpened",
					"vu_mort",
					"vu_sac",
					"vu_marque",
					"vu_competences",
					"vu_recolte",
					"vu_forge",
					"vu_metiers",
					"vu_cuisine",
					"vu_peche",
					"vu_guilde",
					"vu_guilde_joueurs",
					"vu_monture",
					"vu_courrier",
				}),
			},
			rate = { capacity = 3, refill = 0.2 },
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
