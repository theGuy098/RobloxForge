--!strict
-- Remotes de la Tour de la Guilde. Le client ne fournit qu'un identifiant de contrat : le serveur retrouve le
-- contrat, vérifie tout et décide de la prime. Réponse commune : { ok, reason?, vue?, paie? }.

type Validator = (value: any) -> (boolean, string?)
type Definition = {
	name: string,
	kind: string,
	args: { Validator },
	rate: { capacity: number, refill: number },
}

local ID_MAX = 16

return function(validators: any): { Definition }
	local function action(name: string, args: { Validator }): Definition
		return { name = name, kind = "function", args = args, rate = { capacity = 4, refill = 1 } }
	end
	local id = validators.string(1, ID_MAX)
	return {
		action("GuildeEtat", {}),
		action("GuildeInscrire", {}),
		action("GuildeMonter", {}),
		action("GuildePrendre", { id }),
		action("GuildeAbandonner", { id }),
		action("GuildeRendre", { id }),
		-- La vue complète, poussée quand un contrat avance.
		{
			name = "GuildeChanged",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 1, refill = 1 },
		},
	}
end
