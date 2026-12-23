--!strict
-- Remote du choix de skin d'arme. Module « builder » attendu par RemoteDefinitionsExtra :
-- `(validators) -> { Definition }`.
--
-- Le client n'envoie qu'un numéro de skin (1 à 3). Le serveur (LoadoutService.setSkin) vérifie l'arme
-- tenue et le droit sur le skin : le client n'écrit jamais l'attribut « WeaponSkin » lui-même.

type Validator = (value: any) -> (boolean, string?)
type Definition = {
	name: string,
	kind: string,
	args: { Validator },
	rate: { capacity: number, refill: number },
}

-- Nombre de skins par arme : doit rester égal à WeaponSkin.COUNT (vérifié par tests/WeaponSkin.spec.lua).
local SKIN_COUNT = 3

return function(validators: any): { Definition }
	return {
		-- Choisir le skin de l'arme tenue (client vers serveur, fonction) : { ok, index, reason? }.
		-- Choix rare (écran d'inventaire) : 4 appels d'avance, un toutes les 2 secondes ensuite.
		{
			name = "WeaponSkinSelect",
			kind = "function",
			args = { validators.integer(1, SKIN_COUNT) },
			rate = { capacity = 4, refill = 0.5 },
		},
	}
end
