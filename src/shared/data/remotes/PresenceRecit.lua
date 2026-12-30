--!strict
-- Remote de la présence des personnages (drapeau `presenceRecit`). Module « builder » de RemoteDefinitionsExtra.

type Definition = {
	name: string,
	kind: string,
	args: { (value: any) -> (boolean, string?) },
	rate: { capacity: number, refill: number },
}

return function(_validators: any): { Definition }
	return {
		-- Personnages proches, pour ce joueur et maintenant : { [npcId] = "ici" | "cache" | "forge" }.
		{
			name = "PresenceState",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 4, refill = 2 },
		},
	}
end
