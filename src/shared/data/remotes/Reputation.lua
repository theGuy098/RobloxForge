--!strict
-- Remotes de la page Liens (réputation, faction, amis). Le client n'envoie que des intentions et sa langue : les
-- prix, rangs, paliers et textes réservés sont décidés par ReputationService.

type Validator = (value: any) -> (boolean, string?)
type Definition = {
	name: string,
	kind: string,
	args: { Validator },
	rate: { capacity: number, refill: number }?,
}

return function(validators: any): { Definition }
	local lang = validators.oneOf({ "fr", "en" })
	local id = validators.string(1, 64)
	return {
		-- (langue) -> { ok, vue } : villes, factions, amis.
		{
			name = "LiensEtat",
			kind = "function",
			args = { lang },
			rate = { capacity = 4, refill = 1 },
		},
		-- (« entrer » ou « quitter », faction) -> { ok, reason? }.
		{
			name = "LiensFaction",
			kind = "function",
			args = { validators.oneOf({ "entrer", "quitter" }), id },
			rate = { capacity = 3, refill = 0.5 },
		},
		-- (habitant, objet) -> { ok, reaction?, reason? } : un cadeau.
		{
			name = "LiensCadeau",
			kind = "function",
			args = { id, id },
			rate = { capacity = 3, refill = 0.5 },
		},
		-- (carte, choix, langue) -> { ok, reason?, text? } : répondre à ce que le serveur a proposé.
		{
			name = "LiensRepondre",
			kind = "function",
			args = { id, id, lang },
			rate = { capacity = 3, refill = 0.5 },
		},
		-- Poussé par le serveur : quelque chose a changé, la page redemande son état (aucun contenu).
		{
			name = "LiensChange",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 4, refill = 2 },
		},
	}
end
