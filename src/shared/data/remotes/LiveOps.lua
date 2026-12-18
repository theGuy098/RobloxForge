--!strict
-- Remotes des notes de patch et des retours joueurs. Module « builder » attendu par RemoteDefinitionsExtra :
-- `(validators) -> { Definition }`.
--
-- Le client n'envoie que des intentions : « j'ai lu la version X » et « voici mon retour (catégorie, texte) ».
-- Il n'envoie jamais son identifiant, ni le contexte technique : LiveOpsService les déduit lui-même.
-- Les réponses de PatchNotesRequest et de FeedbackSend sont des tables ; PatchNotesPending est poussé par le serveur.

-- Les limites viennent de la logique pure, pour que le remote et le service ne divergent jamais.
local LiveOpsFlow = (require :: any)(
	if game ~= nil then script.Parent.Parent.Parent.logic.LiveOpsFlow else "../../logic/LiveOpsFlow"
)

type Validator = (value: any) -> (boolean, string?)
type Definition = {
	name: string,
	kind: string,
	args: { Validator },
	rate: { capacity: number, refill: number },
}

-- Longueur d'une version « M.m.p » : au plus 32 caractères, comme le champ patchNotesSeen du profil.
local MAX_VERSION_CHARS = 32

return function(validators: any): { Definition }
	return {
		-- Demande les notes non vues (client vers serveur, sans argument) : { versions, hidden } ou rien si le
		-- profil n'est pas encore chargé. Le client s'abonne aussi à PatchNotesPending, qui arrive au chargement.
		{
			name = "PatchNotesRequest",
			kind = "function",
			args = {},
			rate = { capacity = 2, refill = 0.2 },
		},
		-- Notes non vues (serveur vers client) : { versions = { "M.m.p", ... }, hidden = nombre }, la plus récente en premier.
		{
			name = "PatchNotesPending",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 1, refill = 1 },
		},
		-- Le joueur a lu la version donnée (client vers serveur). Le serveur ne la retient que si elle est connue et plus récente.
		{
			name = "PatchNotesSeen",
			kind = "event",
			args = { validators.string(1, MAX_VERSION_CHARS) },
			rate = { capacity = 2, refill = 0.2 },
		},
		-- Retour joueur (client vers serveur) : catégorie parmi la liste fixe, puis texte. Réponse : { ok, reason? }.
		-- La limite d'octets couvre LiveOpsFlow.MAX_TEXT_CHARS caractères ; le texte exact est contrôlé par LiveOpsFlow.
		{
			name = "FeedbackSend",
			kind = "function",
			args = {
				validators.oneOf(LiveOpsFlow.CATEGORIES),
				validators.string(1, LiveOpsFlow.MAX_TEXT_BYTES),
			},
			rate = { capacity = 2, refill = 0.05 },
		},
	}
end
