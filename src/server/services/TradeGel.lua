--!strict
-- Ce qu'un joueur propose dans un échange, pour les services qui vendent, consomment ou déposent. Aucune
-- dépendance : les demander n'embarque pas les échanges dans la place. TradeService se branche à son démarrage ;
-- sans lui (drapeau « trade » éteint), tout vaut zéro.

export type Source = {
	frozenQuantity: (player: Player, itemKey: string) -> number,
	frozenEcus: (player: Player) -> number,
}

local TradeGel = {}

local source: Source? = nil

function TradeGel.brancher(nouvelle: Source)
	source = nouvelle
end

function TradeGel.frozenQuantity(player: Player, itemKey: string): number
	local current = source
	return if current then current.frozenQuantity(player, itemKey) else 0
end

function TradeGel.frozenEcus(player: Player): number
	local current = source
	return if current then current.frozenEcus(player) else 0
end

return TradeGel
