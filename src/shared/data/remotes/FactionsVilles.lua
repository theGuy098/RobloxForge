--!strict
-- Remotes des factions des villes (drapeau `factionsVilles`). La bannière du joueur vient du magasin et la ville où
-- il se tient de sa position, jamais du client. Réponse : { ok, reason?, vue? }.

type Validator = (value: any) -> (boolean, string?)
type Definition = {
	name: string,
	kind: string,
	args: { Validator },
	rate: { capacity: number, refill: number },
}

return function(validators: any): { Definition }
	local function action(name: string, args: { Validator }): Definition
		return { name = name, kind = "function", args = args, rate = { capacity = 4, refill = 0.5 } }
	end
	return {
		action("BanniereEtat", {}),
		action("BanniereRejoindre", { validators.string(1, 40) }),
		action("BanniereQuitter", {}),
		-- « ecus » ou « material:<id> », et la quantité.
		action("BanniereDonner", { validators.string(1, 64), validators.integer(1, 100000) }),
		action("BanniereSolde", {}),
		action("BanniereEntrer", {}),
		action("BanniereSortir", {}),
	}
end
