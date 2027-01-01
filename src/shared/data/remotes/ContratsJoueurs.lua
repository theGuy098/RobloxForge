--!strict
-- Remotes des contrats entre joueurs. Le client n'envoie que des intentions (ville affichée, contrat, quantité,
-- prix voulu) ; le serveur vérifie la ville, la possession et l'argent, et le document de la ville décide du reste.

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
	local text = validators.string(0, ID_MAX)
	local quantity = validators.integer(1, 999)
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
		-- () -> contrats et dépôt de la ville où l'on se tient.
		call("ContratsJoueursEtat", {}, 4, 0.5),
		-- (ville, genre, identifiant, quantité, prix unitaire, durée 1-3, rareté min, niveau min)
		call("ContratPoster", {
			id,
			validators.oneOf({ "material", "consumable", "item" }),
			id,
			quantity,
			validators.integer(1, 100000),
			validators.integer(1, 3),
			text,
			validators.integer(0, 1000),
		}, 3, 0.25),
		-- (ville, contrat, quantité, identifiant de l'objet livré ou "")
		call("ContratRemplir", { id, id, quantity, text }, 3, 0.5),
		-- (ville, contrat)
		call("ContratAnnuler", { id, id }, 3, 0.25),
		-- (ville, clé « genre:identifiant » au dépôt, quantité)
		call("ContratRetirer", { id, id, quantity }, 4, 1),
		-- { ecus } : un contrat a payé, remboursé ou livré pendant qu'on était ailleurs.
		{
			name = "ContratNouvelle",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 1, refill = 1 },
		},
	}
end
