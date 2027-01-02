--!strict
-- Remotes du marché des informations. Le client ne dit que « acheter ce genre » ou « vendre ce témoignage » ;
-- le serveur vérifie la place, le prix et la vérité.

type Definition = {
	name: string,
	kind: string,
	args: { any },
	rate: { capacity: number, refill: number },
}

return function(validators: any): { Definition }
	return {
		-- () -> etat
		{
			name = "MarcheInfosEtat",
			kind = "function",
			args = {},
			rate = { capacity = 4, refill = 0.5 },
		},
		-- ("acheter" | "vendre", genre ou témoignage) -> { ok, raison?, etat }
		{
			name = "MarcheInfosAction",
			kind = "function",
			args = { validators.oneOf({ "acheter", "vendre" }), validators.string(1, 48) },
			rate = { capacity = 4, refill = 0.5 },
		},
	}
end
