--!strict
-- Remotes de la cuisine et du repas partagé. Le client envoie des intentions (choix, « je m'assois ») ;
-- le serveur vérifie le lieu, le sac, les places et l'horloge, et décide de tout.

local CuisineData = require("../CuisineData")

type Validator = (value: any) -> (boolean, string?)
type Definition = {
	name: string,
	kind: string,
	args: { Validator },
	rate: { capacity: number, refill: number },
}

local function ids(step: string): { string }
	local list: { string } = {}
	for _, choice in CuisineData.choices[step] do
		table.insert(list, choice.id)
	end
	return list
end

return function(validators: any): { Definition }
	return {
		-- () -> { discovered, ready, near = { feu, table }, basket } : état de la cuisine du joueur.
		{
			name = "CuisineEtat",
			kind = "function",
			args = {},
			rate = { capacity = 4, refill = 1 },
		},
		-- (base, garniture, cuisson, touche, panier) -> { ok, reason?, seconds? } : commence à cuire.
		{
			name = "CuisineCommencer",
			kind = "function",
			args = {
				validators.oneOf(ids("base")),
				validators.oneOf(ids("garniture")),
				validators.oneOf(ids("cuisson")),
				validators.oneOf(ids("touche")),
				validators.boolean(),
			},
			rate = { capacity = 2, refill = 0.2 },
		},
		-- () -> { ok, reason?, dish?, new? } : le plat est prêt (après le temps de cuisson).
		{
			name = "CuisineFinir",
			kind = "function",
			args = {},
			rate = { capacity = 2, refill = 0.2 },
		},
		-- (numéro du plat prêt) -> { ok, reason? } : pose un plat sur la table la plus proche.
		{
			name = "RepasPoser",
			kind = "function",
			args = { validators.integer(1, CuisineData.readyMax) },
			rate = { capacity = 3, refill = 0.5 },
		},
		-- () -> { ok, reason?, seat? } : s'asseoir à la table la plus proche.
		{
			name = "RepasAsseoir",
			kind = "function",
			args = {},
			rate = { capacity = 3, refill = 0.5 },
		},
		-- () -> { ok } : se lever.
		{
			name = "RepasLever",
			kind = "function",
			args = {},
			rate = { capacity = 3, refill = 0.5 },
		},
		-- () -> { ok, reason? } : seul à table, ne pas attendre.
		{
			name = "RepasServir",
			kind = "function",
			args = {},
			rate = { capacity = 2, refill = 0.3 },
		},
		-- Poussés par le serveur : état de cuisine, état de la table, phrase d'habitant, événement nommé (son).
		{
			name = "CuisineChanged",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 1, refill = 1 },
		},
		{
			name = "RepasTable",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 1, refill = 1 },
		},
		{
			name = "RepasMeal",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 1, refill = 1 },
		},
		{
			name = "CuisineSon",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 1, refill = 1 },
		},
	}
end
