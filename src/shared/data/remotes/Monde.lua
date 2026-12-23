--!strict
-- Grands événements. Le serveur annonce ; le client ne fait que demander un geste, vérifié sur place.

type Validator = (value: any) -> (boolean, string?)
type Definition = {
	name: string,
	kind: string,
	args: { Validator },
	rate: { capacity: number, refill: number },
}

return function(validators: any): { Definition }
	return {
		-- { attack: { town, phase, signs, start, gate?, wave? }, rift: { region, phase, start }, closed? }
		{
			name = "WorldNews",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 4, refill = 1 },
		},
		-- Geste pendant l'assaut : "reparer", "cuisiner", "soigner" ou "evacuer" (le combat est compté par
		-- le serveur).
		{
			name = "CityRole",
			kind = "function",
			args = { validators.oneOf({ "reparer", "cuisiner", "soigner", "evacuer" }) },
			rate = { capacity = 2, refill = 0.3 },
		},
		{
			name = "RiftHarvest",
			kind = "function",
			args = { validators.integer(1, 24) },
			rate = { capacity = 4, refill = 1 },
		},
	}
end
