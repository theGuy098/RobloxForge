--!strict
-- Remotes de l'histoire. Module « builder » attendu par RemoteDefinitionsExtra : `(validators) -> { Definition }`.
-- Le client ne dit jamais « j'ai fini » : il touche un objet, et le serveur vérifie que c'est le bon et qu'il
-- est à portée (StoryService).

type Validator = (value: any) -> (boolean, string?)
type Definition = {
	name: string,
	kind: string,
	args: { Validator },
	rate: { capacity: number, refill: number },
}

-- Longueur maximale d'un identifiant de point du monde.
local POINT_ID_MAX_LENGTH = 64

return function(validators: any): { Definition }
	return {
		-- Point du monde à toucher, quand il est proche : { id, position, name, action, radius } ou {}.
		-- `name` et `action` sont des clés de texte.
		{
			name = "StoryState",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 4, refill = 2 },
		},
		-- Le joueur touche ce point.
		{
			name = "StoryInteract",
			kind = "event",
			args = { validators.string(1, POINT_ID_MAX_LENGTH) },
			rate = { capacity = 4, refill = 1 },
		},
	}
end
