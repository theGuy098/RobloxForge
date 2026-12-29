--!strict
-- Passeurs : voyage payant entre villes connues, au poids et à la distance, qui prend du temps. Logique pure.
-- Le prix de base et les villes visitées viennent de logic/Travel, le poids de logic/Transport. Rien n'est débité au
-- départ : on paie à l'arrivée, donc une coupure en route ne fait rien perdre.

local MarketLedger = require("./MarketLedger")
local Travel = require("./Travel")

export type Quote = {
	to: string,
	km: number,
	cost: number,
	seconds: number,
}
export type Trip = { from: string, to: string, cost: number, readyAt: number }

local Passeurs = {}

function Passeurs.new(config: any, towns: { any }, transport: any)
	local travel = Travel.new(towns, config.rates)
	local byId: { [string]: any } = {}
	for _, town in towns do
		byId[town.id] = town
	end
	local trips: { [string]: Trip } = {}
	local book = {}

	function book.discover(data: any, x: number, z: number): { string }
		local discovered = data.discovered or {}
		data.discovered = discovered
		return travel.discover(discovered, x, z)
	end

	-- Devis pour `toId` depuis `fromId`, avec le chargement actuel. (devis, nil) ou (nil, raison).
	function book.quote(data: any, fromId: any, toId: any, bonus: number): (Quote?, string?)
		local from, to = byId[fromId], byId[toId]
		if from == nil or to == nil then
			return nil, "unknown_place"
		end
		if from == to then
			return nil, "same_place"
		end
		if data.discovered == nil or not data.discovered[toId] then
			return nil, "not_discovered"
		end
		local status = transport.status(MarketLedger.goods(data), data.classId, bonus)
		if not status.canFastTravel then
			return nil, "overloaded"
		end
		local km = math.sqrt((from.x - to.x) ^ 2 + (from.z - to.z) ^ 2) / 1000
		local weight = math.ceil(status.load * km * config.weightCostPerKm)
		local cost = (travel.cost(fromId, toId) :: number) + weight
		local seconds = math.min(
			config.duration.max,
			math.ceil(config.duration.base + km * config.duration.perKm)
		)
		return { to = toId, km = km, cost = cost, seconds = seconds }, nil
	end

	function book.trip(playerId: string): Trip?
		return trips[playerId]
	end

	-- Réserve le voyage. `here` : ville où le SERVEUR voit le joueur.
	function book.depart(
		playerId: string,
		data: any,
		here: string?,
		fromId: any,
		toId: any,
		bonus: number,
		now: number
	): (Trip?, string?)
		if here == nil or fromId ~= here then
			return nil, "not_here"
		end
		if trips[playerId] ~= nil then
			return nil, "busy"
		end
		local quote, reason = book.quote(data, fromId, toId, bonus)
		if quote == nil then
			return nil, reason
		end
		if data.ecus < quote.cost then
			return nil, "not_enough_ecus"
		end
		local trip =
			{ from = fromId, to = quote.to, cost = quote.cost, readyAt = now + quote.seconds }
		trips[playerId] = trip
		return trip, nil
	end

	function book.cancel(playerId: string): boolean
		local had = trips[playerId] ~= nil
		trips[playerId] = nil
		return had
	end

	-- Débite et termine le voyage, après que `move` a déplacé le joueur. Tout refus annule le voyage sans rien
	-- prendre, sauf « too_early » qui le laisse courir. `move` ne doit pas suspendre l'exécution.
	function book.arrive(
		playerId: string,
		data: any,
		here: string?,
		bonus: number,
		now: number,
		move: (toId: string) -> boolean
	): (boolean, string?, number)
		local trip = trips[playerId]
		if trip == nil then
			return false, "no_trip", 0
		end
		if now < trip.readyAt then
			return false, "too_early", 0
		end
		trips[playerId] = nil
		if here ~= trip.from then
			return false, "left_town", 0
		end
		local quote, reason = book.quote(data, trip.from, trip.to, bonus)
		if quote == nil then
			return false, reason, 0
		end
		if quote.cost > trip.cost then
			return false, "load_changed", 0
		end
		-- Travel.pay travaille sur une copie : les écus ne bougent que si le départ a vraiment lieu.
		local traveller = { discovered = data.discovered, ecus = data.ecus }
		local extra = quote.cost - (travel.cost(trip.from, trip.to) :: number)
		local ok, refusal, price = travel.pay(traveller, trip.from, trip.to, extra)
		if not ok then
			return false, refusal, 0
		end
		if not move(trip.to) then
			return false, "travel_failed", 0
		end
		data.ecus = traveller.ecus
		return true, nil, price
	end

	return book
end

return Passeurs
