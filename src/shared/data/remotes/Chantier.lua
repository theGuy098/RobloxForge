--!strict
-- Grands chantiers. Le client demande ; le serveur vérifie le lieu, le sac et les quantités.

type Validator = (value: any) -> (boolean, string?)
type Definition = {
	name: string,
	kind: string,
	args: { Validator },
	rate: { capacity: number, refill: number },
}

return function(validators: any): { Definition }
	local id = validators.string(1, 40)
	return {
		-- (chantier) -> { progress, plaque: { top, othersCount } } | { ok = false, reason }
		{
			name = "ChantierInfo",
			kind = "function",
			args = { id },
			rate = { capacity = 3, refill = 0.5 },
		},
		-- (chantier, besoin, objet, quantité) -> { ok, reason?, accepted? }
		{
			name = "ChantierGive",
			kind = "function",
			args = { id, id, validators.string(1, 80), validators.integer(1, 500) },
			rate = { capacity = 4, refill = 0.5 },
		},
		-- Un coup de main sur place.
		{
			name = "ChantierWork",
			kind = "function",
			args = { id },
			rate = { capacity = 1, refill = 0.2 },
		},
		-- Caisse : "prendre" dans une ville, "livrer" au chantier.
		{
			name = "ChantierCrate",
			kind = "function",
			args = { id, validators.oneOf({ "prendre", "livrer" }) },
			rate = { capacity = 2, refill = 0.2 },
		},
	}
end
