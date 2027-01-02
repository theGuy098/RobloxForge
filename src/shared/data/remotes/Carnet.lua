--!strict
-- Remotes des fêtes de saison et du carnet de découvertes. Lecture seule : le client ne demande que l'état.

type Definition = {
	name: string,
	kind: string,
	args: { any },
	rate: { capacity: number, refill: number },
}

return function(validators: any): { Definition }
	local function state(name: string): Definition
		return { name = name, kind = "function", args = {}, rate = { capacity = 4, refill = 0.5 } }
	end
	local function push(name: string): Definition
		return { name = name, kind = "serverEvent", args = {}, rate = { capacity = 3, refill = 1 } }
	end
	return {
		-- () -> { fetes, ecus }
		state("FetesEtat"),
		-- ("acheter" | "porter" | "retirer", tenue) -> { ok, raison?, etat }
		{
			name = "FetesAction",
			kind = "function",
			args = {
				validators.oneOf({ "acheter", "porter", "retirer" }),
				validators.string(1, 48),
			},
			rate = { capacity = 5, refill = 1 },
		},
		-- { arrivee = { id } } ou { gains = { { fete, activite?, ecus } } }
		push("FetesAvis"),
		-- () -> { trouvees = { id }, ecus }
		state("DecouvertesEtat"),
		-- { id, ecus }
		push("DecouverteAvis"),
	}
end
