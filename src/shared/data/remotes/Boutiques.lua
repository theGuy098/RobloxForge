--!strict
-- Remotes des boutiques louées (PD §16.4). La ville vient de la position du joueur côté serveur, jamais du client.
-- Réponse commune : { ok, reason?, vue? }.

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
	local id = validators.string(1, 16)
	local itemKey = validators.string(3, 80)
	local quantity = validators.integer(1, 9999)
	local price = validators.integer(1, 100000000)
	local name = validators.string(1, 96)
	return {
		action("BoutiqueEtat", {}),
		action("BoutiqueLouer", { id, name }),
		action("BoutiquePayer", { id }),
		action("BoutiqueDeposer", { id, itemKey, quantity, price }),
		action("BoutiqueRetirer", { id, id }),
		action("BoutiqueAcheter", { id, id, quantity, price }),
		action("BoutiqueFermer", { id }),
		action("BoutiqueRenommer", { id, name }),
		action("BoutiqueReprendre", { itemKey, quantity }),
	}
end
