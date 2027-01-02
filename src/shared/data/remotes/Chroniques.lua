--!strict
-- Remote de la Salle des Chroniques (drapeau `chroniques`) : lecture seule.

type Validator = (value: any) -> (boolean, string?)
type Definition = {
	name: string,
	kind: string,
	args: { Validator },
	rate: { capacity: number, refill: number },
}

return function(_validators: any): { Definition }
	return {
		{
			name = "ChroniquesEtat",
			kind = "function",
			args = {},
			rate = { capacity = 3, refill = 0.5 },
		},
	}
end
