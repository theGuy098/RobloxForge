--!strict
-- Remotes du voyage libre (profil « balade » : essais du créateur) et des villes découvertes (drapeau `voyage`).

-- Bornes du continent (studs) : toute demande au-delà est refusée avant d'atteindre le service.
local LIMIT = 36000

return function(validators: any): { any }
	return {
		-- () -> { villes = { id } } : villes découvertes par ce joueur.
		{
			name = "VoyageEtat",
			kind = "function",
			args = {},
			rate = { capacity = 4, refill = 0.5 },
		},
		-- () -> { { id, x, z } } : lieux présents dans la place.
		{
			name = "VoyageLieux",
			kind = "function",
			args = {},
			rate = { capacity = 4, refill = 0.5 },
		},
		-- (id) ou ("", x, z) -> { ok, reason? } ; reason : attente, eau, vide, inconnu, perso.
		{
			name = "VoyageAller",
			kind = "function",
			args = {
				validators.string(0, 40),
				validators.optional(validators.number(-LIMIT, LIMIT)),
				validators.optional(validators.number(-LIMIT, LIMIT)),
			},
			rate = { capacity = 3, refill = 0.5 },
		},
	}
end
