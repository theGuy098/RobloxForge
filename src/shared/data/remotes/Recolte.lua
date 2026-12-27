--!strict
-- Remotes de la récolte et de la pêche. Le client demande ; le serveur vérifie la distance, le délai, la cadence et
-- les plafonds, puis décide de tout (qualité, quantité, poisson, expérience). Aucun montant ne vient du client.

type Validator = (value: any) -> (boolean, string?)
type Definition = {
	name: string,
	kind: string,
	args: { Validator },
	rate: { capacity: number, refill: number },
}

local ID_MAX = 64

return function(validators: any): { Definition }
	return {
		-- (identifiant du gisement, version simple) -> { ok, reason?, token?, duration?, sweet?, width?, tool? }
		{
			name = "RecolteCommencer",
			kind = "function",
			args = { validators.string(1, ID_MAX), validators.boolean() },
			rate = { capacity = 3, refill = 1.5 },
		},
		-- (jeton) -> { ok, reason?, material?, units?, tier?, xp?, empty? }
		{
			name = "RecolteTerminer",
			kind = "function",
			args = { validators.integer(1, 2147483647) },
			rate = { capacity = 3, refill = 1.5 },
		},
		-- (version simple) -> { ok, reason?, wait? } : le serveur cherche l'eau dans l'axe du regard.
		{
			name = "PecheLancer",
			kind = "function",
			args = { validators.boolean() },
			rate = { capacity = 2, refill = 0.8 },
		},
		-- () -> { ok, reason? } : ferrer pendant la touche.
		{
			name = "PecheFerrer",
			kind = "function",
			args = {},
			rate = { capacity = 3, refill = 1.5 },
		},
		-- true : tirer ; false : relâcher. Rien d'autre ne vient du client pendant le combat.
		{
			name = "PecheTirer",
			kind = "event",
			args = { validators.boolean() },
			rate = { capacity = 12, refill = 8 },
		},
		{
			name = "PecheAnnuler",
			kind = "event",
			args = {},
			rate = { capacity = 2, refill = 1 },
		},
		-- { phase = "attente"|"touche"|"combat"|"prise"|"casse"|"echappe"|"echappee", tension?, fatigue?, ... }
		{
			name = "PecheEtat",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 1, refill = 1 },
		},
	}
end
