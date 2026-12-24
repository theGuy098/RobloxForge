--!strict
-- Donjons. Le client demande à entrer ou à sortir ; portes, combats, butin et choix sont décidés par le serveur, à
-- partir de la position du joueur et des repères qu'il touche dans le monde.

type Validator = (value: any) -> (boolean, string?)
type Definition = {
	name: string,
	kind: string,
	args: { Validator },
	rate: { capacity: number, refill: number },
}

return function(validators: any): { Definition }
	return {
		-- (donjon, difficulté) -> { ok, reason? }. Refusé loin de l'entrée.
		{
			name = "DungeonEnter",
			kind = "function",
			args = {
				validators.string(1, 40),
				validators.oneOf({ "histoire", "normale", "heroique" }),
			},
			rate = { capacity = 2, refill = 0.3 },
		},
		-- « sortie » garde la place un moment, « abandon » la rend.
		{
			name = "DungeonLeave",
			kind = "function",
			args = { validators.oneOf({ "sortie", "abandon" }) },
			rate = { capacity = 2, refill = 0.3 },
		},
		-- État de la partie (DungeonRun.view), ou { closed = true }.
		{
			name = "DungeonState",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 4, refill = 2 },
		},
		-- { key, args?, sound?, gesture? } : une phrase courte, un son, un geste du boss.
		{
			name = "DungeonNotice",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 8, refill = 4 },
		},
	}
end
