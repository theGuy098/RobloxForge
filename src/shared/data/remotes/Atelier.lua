--!strict
-- Remotes de l'atelier : réparer, fondre, améliorer, nommer (PD §15.5 et §15.6). Module « builder » attendu
-- par RemoteDefinitionsExtra : `(validators) -> { Definition }`.
-- Le client n'envoie que des intentions. Prix, chances et résultats sont décidés par RepairService.

type Validator = (value: any) -> (boolean, string?)
type Definition = {
	name: string,
	kind: string,
	args: { Validator },
	rate: { capacity: number, refill: number },
}

local MAX_ITEM_ID = 64
-- Texte brut du nom : le serveur filtre puis limite à 48 octets.
local MAX_NAME = 64

return function(validators: any): { Definition }
	local item = validators.string(1, MAX_ITEM_ID)
	local userId = validators.integer(1)
	local function define(
		name: string,
		args: { Validator },
		capacity: number,
		refill: number
	): Definition
		return {
			name = name,
			kind = "function",
			args = args,
			rate = { capacity = capacity, refill = refill },
		}
	end
	return {
		-- Devis d'un objet : prix, fourchettes et chances, toujours affichés avant d'agir.
		define("AtelierQuote", { item }, 8, 2),
		define("AtelierRepair", { item, validators.oneOf({ "npc", "artisan" }) }, 4, 1),
		define("AtelierMelt", { item }, 4, 1),
		-- Le niveau visé est celui que le joueur a confirmé : un envoi répété est refusé.
		define("AtelierUpgrade", { item, validators.integer(1, 10) }, 4, 1),
		define("AtelierName", { item, validators.string(1, MAX_NAME) }, 2, 0.2),
		-- Réparation par un autre joueur : le propriétaire demande, l'artisan accepte.
		define("AtelierAsk", { userId, item }, 3, 0.5),
		define("AtelierAccept", { userId }, 3, 0.5),
		-- Serveur vers artisan : { userId, name, defId, itemLevel, rarity }.
		{
			name = "AtelierAsked",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 3, refill = 1 },
		},
	}
end
