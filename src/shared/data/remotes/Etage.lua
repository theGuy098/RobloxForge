--!strict
-- Remotes de l'étage de guilde (drapeau `etageGuilde`). La guilde vient du magasin, jamais du client ; `EtageEntrer`
-- ne nomme une guilde que pour suivre une invitation (texte vide : la sienne). Réponse : { ok, reason?, vue? }.

type Validator = (value: any) -> (boolean, string?)
type Definition = {
	name: string,
	kind: string,
	args: { Validator },
	rate: { capacity: number, refill: number },
}

return function(validators: any): { Definition }
	local function action(name: string, args: { Validator }): Definition
		return { name = name, kind = "function", args = args, rate = { capacity = 4, refill = 1 } }
	end
	local id = validators.string(1, 40)
	local guild = validators.string(0, 64)
	local cell = validators.integer(0, 63)
	local rotation = validators.integer(0, 3)
	-- Négatifs : les joueurs d'essai de Studio.
	local userId = validators.integer(-1000, 1e15)
	return {
		action("EtageEtat", {}),
		action("EtageEntrer", { guild }),
		action("EtageSortir", {}),
		action("EtagePoser", { id, cell, cell, rotation }),
		action("EtageRetirer", { id, cell, cell }),
		action("EtageRendre", { id }),
		action("EtageInviter", { userId }),
		action("EtageExpulser", { userId }),
		-- Invitation reçue ou renvoi (serveur vers client).
		{
			name = "EtageAvis",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 4, refill = 1 },
		},
	}
end
