--!strict
-- Remote de la console d'administration. Module « builder » attendu par RemoteDefinitionsExtra :
-- `(validators) -> { Definition }`, avec la même forme que RemoteDefinitions.lua.
--
-- Le client envoie une seule chose : une ligne de commande en texte (ex. « /heal »). Le serveur
-- (AdminService) décide de tout : droits par UserId, analyse, exécution, journal.
--
-- Aucun remote n'est déclaré tant que la console est inactive : c'est le cas si le drapeau
-- `features.admin` est faux (ServerConfig) ou si AdminConfig ne contient aucun UserId. Le remote n'existe
-- alors pas sur le serveur, et un client ne peut rien appeler.

local AdminPolicy = (require :: any)(
	if game ~= nil then script.Parent.Parent.Parent.logic.AdminPolicy else "../../logic/AdminPolicy"
)
local AdminConfig = (require :: any)(
	if game ~= nil then script.Parent.Parent.AdminConfig else "../AdminConfig"
)
local ServerConfig = (require :: any)(
	if game ~= nil then script.Parent.Parent.ServerConfig else "../ServerConfig"
)

type Validator = (value: any) -> (boolean, string?)
type Definition = {
	name: string,
	kind: string,
	args: { Validator },
	rate: { capacity: number, refill: number },
}

-- Longueur maximale d'une ligne envoyée par le client. Plus stricte que l'analyse (300 caractères) :
-- une commande d'administration légitime tient largement dans 200.
local MAX_COMMAND_LENGTH = 200

return function(validators: any): { Definition }
	local featureOn = ServerConfig.features ~= nil and ServerConfig.features.admin == true
	if not featureOn or not AdminPolicy.commandsEnabled(AdminConfig) then
		return {}
	end
	return {
		-- Exécuter une commande d'administration (client vers serveur, fonction) : { ok, reason? }, ou rien
		-- pour un joueur sans droit (refus silencieux). Cadence basse : un administrateur n'en a pas besoin
		-- de plus de quelques par seconde.
		{
			name = "AdminCommand",
			kind = "function",
			args = { validators.string(1, MAX_COMMAND_LENGTH) },
			rate = { capacity = 3, refill = 0.5 },
		},
	}
end
