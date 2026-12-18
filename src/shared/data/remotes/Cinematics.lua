--!strict
-- Remotes des cinématiques. Module « builder » attendu par RemoteDefinitionsExtra :
-- `(validators) -> { Definition }`.
--
-- CinematicPlay (serveur vers client) porte { id, anchor, yaw, context } : le client n'a pas à
-- décider quoi jouer. CinematicSeen (client vers serveur) ne porte que l'identifiant d'une
-- cinématique livrée ; le serveur refuse tout autre texte.

local CinematicData = (require :: any)(
	if game ~= nil then script.Parent.Parent.CinematicData else "../CinematicData"
)

type Validator = (value: any) -> (boolean, string?)
type Definition = {
	name: string,
	kind: string,
	args: { Validator },
	rate: { capacity: number, refill: number },
}

-- Identifiants livrés, calculés une fois : une cinématique absente des données est refusée.
local knownIds: { string } = {}
for _, def in CinematicData.list do
	table.insert(knownIds, def.id)
end

return function(validators: any): { Definition }
	return {
		-- Lecture d'une cinématique : { id, anchor (Vector3), yaw (degrés), context? }.
		{
			name = "CinematicPlay",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 1, refill = 1 },
		},
		-- Fin de lecture (vue, passée ou interrompue) : l'identifiant de la cinématique.
		{
			name = "CinematicSeen",
			kind = "event",
			args = { validators.oneOf(knownIds) },
			rate = { capacity = 4, refill = 1 },
		},
	}
end
