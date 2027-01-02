--!strict
-- Remotes de la chambre (drapeau `chambre`). Réponse des fonctions : { ok, reason?, vue? }. `ChambreEntrer` ne
-- nomme un propriétaire que pour suivre une invitation (0 : soi).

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
	local cell = validators.integer(0, 63)
	local rotation = validators.integer(0, 3)
	-- Négatifs : les joueurs d'essai de Studio.
	local userId = validators.integer(-1000, 1e15)
	return {
		action("ChambreEtat", {}),
		action("ChambreEntrer", { userId }),
		action("ChambreSortir", {}),
		action("ChambrePoser", { id, cell, cell, rotation }),
		action("ChambreRetirer", { id, cell, cell }),
		action("ChambreAmeliorer", { validators.integer(2, 4) }),
		action("ChambreStyle", { validators.integer(1, 8) }),
		action("ChambreJardin", {}),
		action("ChambreInviter", { userId }),
		action("ChambreExpulser", { userId }),
		-- Invitation, renvoi, repos, cueillette, échec de voyage (serveur vers client).
		{
			name = "ChambreAvis",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 4, refill = 1 },
		},
	}
end
