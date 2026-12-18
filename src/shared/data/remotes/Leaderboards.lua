--!strict
-- Remotes des classements. Module « builder » attendu par RemoteDefinitionsExtra :
-- `(validators) -> { Definition }`.
--
-- Le client ne demande qu'un classement (parmi la liste fixe de LeaderboardFlow.BOARDS). Il n'envoie jamais
-- son identifiant ni un score : LeaderboardService lit le magasin et renvoie les lignes par LeaderboardData.

-- La liste des classements vient de la logique pure, pour que le remote et le service ne divergent jamais.
local LeaderboardFlow = (require :: any)(
	if game ~= nil
		then script.Parent.Parent.Parent.logic.LeaderboardFlow
		else "../../logic/LeaderboardFlow"
)

type Validator = (value: any) -> (boolean, string?)
type Definition = {
	name: string,
	kind: string,
	args: { Validator },
	rate: { capacity: number, refill: number },
}

return function(validators: any): { Definition }
	return {
		-- Demande le top d'un classement (client vers serveur) : { ok, reason? }. Les lignes arrivent ensuite
		-- dans LeaderboardData. Une seule demande par dizaine de secondes ; le serveur garde en plus un cache de 120 s.
		{
			name = "LeaderboardRequest",
			kind = "function",
			args = { validators.oneOf(LeaderboardFlow.BOARDS) },
			rate = { capacity = 1, refill = 0.1 },
		},
		-- Lignes du classement demandé (serveur vers client) : { board, period, rows = { { rank, name, score } } },
		-- au plus 50 lignes. Le nom est le Player.Name filtré par LeaderboardFlow.displayName.
		{
			name = "LeaderboardData",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 1, refill = 1 },
		},
	}
end
