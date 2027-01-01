--!strict
-- Remotes de l'arbre de la marque. Le client n'envoie qu'un identifiant de nœud ou un numéro de branche : le
-- serveur vérifie tout (nœud existant, lien acquis, points, écus). Réponse commune : { ok, reason?, vue? }.

type Validator = (value: any) -> (boolean, string?)
type Definition = {
	name: string,
	kind: string,
	args: { Validator },
	rate: { capacity: number, refill: number },
}

local ID_MAX = 12 -- « 5000.12.3 »

return function(validators: any): { Definition }
	local function action(name: string, args: { Validator }): Definition
		return { name = name, kind = "function", args = args, rate = { capacity = 5, refill = 2 } }
	end
	return {
		action("ArbreEtat", {}),
		action("ArbreAcheter", { validators.string(5, ID_MAX) }),
		-- 0 : tout l'arbre ; 1 à 12 : une branche.
		action("ArbreReinitialiser", { validators.integer(0, 12) }),
	}
end
