--!strict
-- Combat entre joueurs. Le client ne choisit que son mode attaque ; les coups passent par CombatIntent.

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
			name = "PvpSetHostile",
			kind = "event",
			args = { validators.boolean() },
			rate = { capacity = 3, refill = 0.5 },
		},
		-- { zone, hostile, inCombat, refusal? }
		{
			name = "PvpState",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 4, refill = 2 },
		},
	}
end
