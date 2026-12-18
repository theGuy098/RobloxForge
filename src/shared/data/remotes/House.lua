--!strict
-- Remotes de la maison et du coffre. Module « builder » attendu par RemoteDefinitionsExtra :
-- `(validators) -> { Definition }`, avec les mêmes noms et la même forme que RemoteDefinitions.lua.
--
-- Le client n'envoie que des intentions. Chaque argument est borné ici, puis le serveur (HouseService)
-- valide le reste : existence du meuble, place dans la pièce, ressources, capacité du coffre.

type Validator = (value: any) -> (boolean, string?)
type Definition = {
	name: string,
	kind: string,
	args: { Validator },
	rate: { capacity: number, refill: number },
}

-- Bornes des arguments. Elles protègent le serveur des valeurs aberrantes sans connaître le catalogue.
-- La largeur d'une pièce reste sous 64 cases (la clé de cellule de HousePlan suppose cette borne) ;
-- un meuble est au plus 60 (HouseData.MAX_ITEMS). Les bornes sont larges : HouseFlow refuse le reste.
local MAX_CELL = 63
local MAX_ROTATION = 3
local MAX_ITEMS = 60
local MAX_NAME_LENGTH = 64
-- Borne large sur une quantité par action : la capacité réelle du coffre est vérifiée par HouseFlow.
local MAX_AMOUNT = 99999

return function(validators: any): { Definition }
	local itemId = validators.string(1, MAX_NAME_LENGTH)
	local cell = validators.integer(0, MAX_CELL)
	local rotation = validators.integer(0, MAX_ROTATION)
	local index = validators.integer(1, MAX_ITEMS)
	local objectKey = validators.string(1, MAX_NAME_LENGTH)
	local amount = validators.integer(1, MAX_AMOUNT)
	return {
		-- Poser un meuble (client vers serveur) : identifiant, cellule du coin inférieur-gauche, rotation.
		{
			name = "HousePlace",
			kind = "event",
			args = { itemId, cell, cell, rotation },
			rate = { capacity = 4, refill = 1 },
		},
		-- Retirer le meuble d'indice donné (client vers serveur). Aucun remboursement.
		{
			name = "HouseRemove",
			kind = "event",
			args = { index },
			rate = { capacity = 4, refill = 1 },
		},
		-- Ranger des objets du sac dans le coffre (client vers serveur) : objet, quantité.
		{
			name = "StorageDeposit",
			kind = "event",
			args = { objectKey, amount },
			rate = { capacity = 4, refill = 1 },
		},
		-- Sortir des objets du coffre vers le sac (client vers serveur) : objet, quantité.
		{
			name = "StorageWithdraw",
			kind = "event",
			args = { objectKey, amount },
			rate = { capacity = 4, refill = 1 },
		},
		-- État de la maison et du coffre (serveur vers client), envoyé après chaque action et à la connexion.
		{
			name = "HouseState",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 2, refill = 1 },
		},
	}
end
