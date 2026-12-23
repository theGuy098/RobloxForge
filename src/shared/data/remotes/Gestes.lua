--!strict
-- Remotes des gestes visibles par les autres joueurs : émotes, phrases toutes faites et gestes d'ouverture.
-- Le client n'envoie qu'un identifiant ; le serveur vérifie qu'il existe et sa cadence (GestureTimeline.canRelay), puis
-- le renvoie aux joueurs proches. Aucun texte libre, aucune position, aucun effet sur le jeu.

type Validator = (value: any) -> (boolean, string?)
type Definition = {
	name: string,
	kind: string,
	args: { Validator },
	rate: { capacity: number, refill: number },
}

local ID_MAX = 24

return function(validators: any): { Definition }
	return {
		-- "salut" (émote), "bonjour" (phrase), "map" (geste d'ouverture), "stop" (le joueur bouge ou range).
		{
			name = "PlayGesture",
			kind = "event",
			args = { validators.string(1, ID_MAX) },
			rate = { capacity = 6, refill = 2 },
		},
		-- { userId, id } : envoyé aux joueurs proches, jamais à l'auteur.
		{
			name = "GesturePlayed",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 1, refill = 1 },
		},
	}
end
