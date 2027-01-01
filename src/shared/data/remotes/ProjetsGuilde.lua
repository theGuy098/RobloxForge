--!strict
-- Remote des projets de guilde (drapeau `projetsGuilde`) : lecture seule. Réponse : { ok, reason?, vue? }.

type Validator = (value: any) -> (boolean, string?)
type Definition = {
	name: string,
	kind: string,
	args: { Validator },
	rate: { capacity: number, refill: number },
}

return function(_: any): { Definition }
	return {
		{
			name = "ProjetsGuildeEtat",
			kind = "function",
			args = {},
			rate = { capacity = 3, refill = 0.5 },
		},
	}
end
