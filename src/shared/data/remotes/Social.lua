--!strict
-- Remotes des groupes (parties) et du chat. Module « builder » attendu par RemoteDefinitionsExtra :
-- `(validators) -> { Definition }`. Les noms et la forme suivent RemoteDefinitions.lua.
--
-- Le client n'envoie jamais d'identifiant de groupe ni de canal de destination pour le chat :
-- le serveur les déduit de son propre état. Seuls les arguments ci-dessous sont acceptés.

local SocialConfig = (require :: any)(
	if game ~= nil then script.Parent.Parent.SocialConfig else "../SocialConfig"
)

type Validator = (value: any) -> (boolean, string?)
type Definition = {
	name: string,
	kind: string,
	args: { Validator },
	rate: { capacity: number, refill: number },
}

-- Un caractère UTF-8 occupe jusqu'à 4 octets : la limite en octets couvre donc tous les messages
-- de SocialConfig.chat.maxLength caractères. Le module ChatChannels fait la vraie vérification.
local UTF8_MAX_BYTES_PER_CHAR = 4
local CHAT_MAX_BYTES = SocialConfig.chat.maxLength * UTF8_MAX_BYTES_PER_CHAR

return function(validators: any): { Definition }
	return {
		-- Inviter un joueur (identifiant utilisateur) dans le groupe de l'invitant.
		{
			name = "PartyInvite",
			kind = "event",
			args = { validators.integer(1) },
			rate = { capacity = 5, refill = 0.5 },
		},
		-- Répondre à l'invitation la plus récente : true pour accepter, false pour refuser.
		{
			name = "PartyRespond",
			kind = "event",
			args = { validators.boolean() },
			rate = { capacity = 5, refill = 0.5 },
		},
		-- Quitter son groupe.
		{
			name = "PartyLeave",
			kind = "event",
			args = {},
			rate = { capacity = 2, refill = 0.2 },
		},
		-- Exclure un membre (réservé au chef, vérifié côté serveur).
		{
			name = "PartyKick",
			kind = "event",
			args = { validators.integer(1) },
			rate = { capacity = 5, refill = 0.5 },
		},
		-- Passer la direction à un membre (réservé au chef, vérifié côté serveur).
		{
			name = "PartyPromote",
			kind = "event",
			args = { validators.integer(1) },
			rate = { capacity = 3, refill = 0.2 },
		},
		-- État du groupe du joueur (serveur vers client) : membres, chef, butin, invitation reçue.
		{
			name = "PartyState",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 1, refill = 1 },
		},
		-- Message de chat envoyé par le joueur. Le serveur le filtre avant toute diffusion.
		{
			name = "ChatSend",
			kind = "event",
			args = { validators.string(1, CHAT_MAX_BYTES) },
			rate = { capacity = 6, refill = 1 },
		},
		-- Message de chat diffusé par le serveur (texte déjà filtré, canal inclus).
		{
			name = "ChatMessage",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 1, refill = 1 },
		},
	}
end
