--!strict
-- Remotes des montures et du planeur. Module « builder » attendu par RemoteDefinitionsExtra :
-- `(validators) -> { Definition }`.
--
-- Le client n'envoie que des intentions : quelle monture invoquer (identifiant livré), descendre,
-- ouvrir ou fermer le planeur. Il n'envoie jamais de vitesse, de position ni d'état : le serveur
-- décide de tout (MountService). Les réponses des fonctions sont { ok, reason? }.

local MountData = (require :: any)(
	if game ~= nil then script.Parent.Parent.MountData else "../MountData"
)

type Validator = (value: any) -> (boolean, string?)
type Definition = {
	name: string,
	kind: string,
	args: { Validator },
	rate: { capacity: number, refill: number },
}

-- Identifiants de monture livrés : une monture absente des données est refusée dès la réception.
local knownMountIds: { string } = {}
for _, mount in MountData.list do
	table.insert(knownMountIds, mount.id)
end

return function(validators: any): { Definition }
	return {
		-- Invoquer une monture (client vers serveur, fonction) : { ok, reason? }.
		{
			name = "MountSummon",
			kind = "function",
			args = { validators.oneOf(knownMountIds) },
			rate = { capacity = 4, refill = 1 },
		},
		-- Descendre la monture, ou annuler son invocation (client vers serveur, fonction) : { ok, reason? }.
		{
			name = "MountDismiss",
			kind = "function",
			args = {},
			rate = { capacity = 4, refill = 1 },
		},
		-- Ouvrir ou fermer le planeur (client vers serveur, fonction) : { ok, reason? }.
		{
			name = "GliderToggle",
			kind = "function",
			args = {},
			rate = { capacity = 4, refill = 2 },
		},
		-- État des montures (serveur vers client) : { mounted, summoning, gliding, endurance, owned }.
		{
			name = "MountChanged",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 4, refill = 2 },
		},
	}
end
