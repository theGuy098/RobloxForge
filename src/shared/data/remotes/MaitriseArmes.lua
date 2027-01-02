--!strict
-- Remotes de la maîtrise d'arme (drapeau `maitriseArmes`). Le client ne fait que lire et choisir une traînée ; les
-- points viennent du serveur seul. Réponse : { ok, reason?, vue? }.

type Validator = (value: any) -> (boolean, string?)
type Definition = {
	name: string,
	kind: string,
	args: { Validator },
	rate: { capacity: number, refill: number },
}

return function(validators: any): { Definition }
	local word = validators.string(1, 24)
	return {
		{
			name = "MaitriseArmesEtat",
			kind = "function",
			args = {},
			rate = { capacity = 4, refill = 1 },
		},
		{
			name = "MaitriseArmesTrainee",
			kind = "function",
			args = { word, word },
			rate = { capacity = 4, refill = 1 },
		},
		-- Niveau gagné (serveur vers client).
		{
			name = "MaitriseArmesAvis",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 4, refill = 1 },
		},
	}
end
