--!strict
-- Remote de la page Boss (drapeau pageBoss). Aucun argument : le serveur renvoie ce que CE joueur connaît, et rien
-- (ni identifiant ni nom) des boss qu'il n'a pas rencontrés.

type Validator = (value: any) -> (boolean, string?)
type Definition = {
	name: string,
	kind: string,
	args: { Validator },
	rate: { capacity: number, refill: number },
}

return function(_validators: any): { Definition }
	return {
		{ name = "BossListe", kind = "function", args = {}, rate = { capacity = 4, refill = 1 } },
	}
end
