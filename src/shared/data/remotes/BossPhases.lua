--!strict
-- Remotes d'annonce des boss (serveur vers client) : changement de phase et télégraphe d'une compétence.
-- Déclaré via RemoteDefinitionsExtra (liste `builders`). Aucune entrée client : le serveur décide seul
-- de la phase et des zones annoncées.

type Validator = (value: any) -> (boolean, string?)
type Definition = {
	name: string,
	kind: string,
	args: { Validator },
	rate: { capacity: number, refill: number },
}

return function(_validators: any): { Definition }
	return {
		-- Passage à une nouvelle phase : { boss, phase, text, endsAt }.
		{
			name = "BossPhaseChanged",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 1, refill = 1 },
		},
		-- Télégraphe d'une compétence : { boss, skill, name, danger, startedAt, endsAt, zones }.
		{
			name = "BossTelegraph",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 1, refill = 1 },
		},
	}
end
