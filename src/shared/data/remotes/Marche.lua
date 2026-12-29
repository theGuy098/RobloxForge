--!strict
-- Remotes des coffres de ville et des passeurs. Le client demande ; le serveur vérifie où est le joueur, ce qu'il
-- possède, le poids et la place, puis décide de tout. Aucun prix ni résultat ne vient du client.

type Validator = (value: any) -> (boolean, string?)
type Definition = {
	name: string,
	kind: string,
	args: { Validator },
	rate: { capacity: number, refill: number },
}

local ID_MAX = 100
local QUANTITY_MAX = 1000000

return function(validators: any): { Definition }
	local function move(name: string): Definition
		-- (ville affichée, clé « genre:identifiant », quantité) -> { ok, reason?, state }
		return {
			name = name,
			kind = "function",
			args = {
				validators.string(1, ID_MAX),
				validators.string(3, ID_MAX),
				validators.integer(1, QUANTITY_MAX),
			},
			rate = { capacity = 5, refill = 2 },
		}
	end
	return {
		-- () -> état du coffre de la ville où l'on se tient.
		{
			name = "CoffreEtat",
			kind = "function",
			args = {},
			rate = { capacity = 4, refill = 1 },
		},
		move("CoffreDeposer"),
		move("CoffreRetirer"),
		-- () -> villes connues et devis depuis celle où l'on se tient.
		{
			name = "PasseurEtat",
			kind = "function",
			args = {},
			rate = { capacity = 4, refill = 1 },
		},
		-- (ville de départ affichée, destination) -> { ok, reason?, state }
		{
			name = "PasseurPartir",
			kind = "function",
			args = { validators.string(1, ID_MAX), validators.string(1, ID_MAX) },
			rate = { capacity = 3, refill = 0.5 },
		},
		{
			name = "PasseurAnnuler",
			kind = "function",
			args = {},
			rate = { capacity = 3, refill = 0.5 },
		},
		-- { ok, reason?, to?, cost? } : fin du voyage.
		{
			name = "PasseurFin",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 1, refill = 1 },
		},
	}
end
