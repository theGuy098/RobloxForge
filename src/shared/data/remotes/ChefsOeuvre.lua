--!strict
-- Remotes des chefs-d'œuvre (drapeau `chefsOeuvre`). Le client désigne une pièce ; le serveur vérifie et paie.

type Validator = (value: any) -> (boolean, string?)
type Definition = {
	name: string,
	kind: string,
	args: { Validator },
	rate: { capacity: number, refill: number },
}

return function(validators: any): { Definition }
	return {
		{
			name = "ChefOeuvreEtat",
			kind = "function",
			args = {},
			rate = { capacity = 4, refill = 1 },
		},
		{
			name = "ChefOeuvreFaire",
			kind = "function",
			args = { validators.string(1, 64) },
			rate = { capacity = 2, refill = 0.5 },
		},
	}
end
