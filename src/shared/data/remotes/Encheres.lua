--!strict
-- Remotes de l'hôtel des ventes. Le client n'envoie que des intentions (ville affichée, lot, somme) ; le serveur
-- vérifie la ville, la possession et l'argent, et le document de la ville décide du reste.

type Validator = (value: any) -> (boolean, string?)
type Definition = {
	name: string,
	kind: string,
	args: { Validator },
	rate: { capacity: number, refill: number },
}

local ID_MAX = 100

return function(validators: any): { Definition }
	local id = validators.string(1, ID_MAX)
	local quantity = validators.integer(1, 999)
	local price = validators.integer(1, 1000000)
	local function call(
		name: string,
		args: { Validator },
		capacity: number,
		refill: number
	): Definition
		return {
			name = name,
			kind = "function",
			args = args,
			rate = { capacity = capacity, refill = refill },
		}
	end
	return {
		-- () -> lots, biens vendables et dépôt de la ville où l'on se tient.
		call("EncheresEtat", {}, 4, 0.5),
		-- (ville, clé « genre:identifiant », quantité, mise de départ pour le lot, durée 1-3)
		call("EnchereVendre", { id, id, quantity, price, validators.integer(1, 3) }, 3, 0.25),
		-- (ville, lot, mise)
		call("EnchereMiser", { id, id, price }, 3, 0.5),
		-- (ville, lot) : seulement sans mise.
		call("EnchereAnnuler", { id, id }, 3, 0.25),
		-- (ville, clé au dépôt, quantité)
		call("EnchereRetirer", { id, id, quantity }, 4, 1),
		-- { ecus } : une vente, un achat ou un remboursement est arrivé.
		{
			name = "EnchereNouvelle",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 1, refill = 1 },
		},
	}
end
