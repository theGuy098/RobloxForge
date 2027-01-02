--!strict
-- Remotes de la gravure et de la Réserve interdite (drapeau `reserveGravure`). Le client envoie des identifiants
-- seulement, jamais de texte ; le serveur vérifie tout. Réponse : { ok, reason?, vue? }.

type Validator = (value: any) -> (boolean, string?)
type Definition = {
	name: string,
	kind: string,
	args: { Validator },
	rate: { capacity: number, refill: number },
}

return function(validators: any): { Definition }
	local word = validators.string(1, 64)
	return {
		{
			name = "ReserveGravureEtat",
			kind = "function",
			args = {},
			rate = { capacity = 4, refill = 1 },
		},
		{
			name = "ReserveGravureLivre",
			kind = "function",
			args = { word },
			rate = { capacity = 3, refill = 0.5 },
		},
		-- « arme » ou « livre », identifiant de l'objet ou du livre, formule.
		{
			name = "ReserveGravureGraver",
			kind = "function",
			args = { word, word, word },
			rate = { capacity = 4, refill = 1 },
		},
	}
end
