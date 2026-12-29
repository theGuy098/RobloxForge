--!strict
-- Voyage entre villes et relais : découverte des lieux, tarif selon la distance, paiement.
-- Logique pure : la liste des lieux (ContinentData.cities) et les tarifs sont injectés.

export type Place = { id: string, x: number, z: number, radius: number }
export type Traveller = { discovered: { [string]: boolean }, ecus: number }
export type Destination = { id: string, km: number, cost: number }

export type Travel = {
	cost: (fromId: string, toId: string) -> number?,
	discover: (discovered: { [string]: boolean }, x: number, z: number) -> { string },
	destinations: (discovered: { [string]: boolean }, fromId: string) -> { Destination },
	pay: (
		traveller: Traveller,
		fromId: string,
		toId: string,
		extra: number?
	) -> (boolean, string?, number),
}

local Travel = {}

-- `rates.free` (facultatif) : lieux du premier cercle, gratuits entre eux (feuille de route :
-- « voyage gratuit vers les premiers relais et la première ville »).
function Travel.new(
	places: { any },
	rates: { baseCost: number, costPerKm: number, free: { string }? }
): Travel
	local byId: { [string]: Place } = {}
	for _, place in places do
		byId[place.id] = place
	end
	local freeCircle: { [string]: boolean } = {}
	local freeIds: { string } = rates.free or {}
	for _, id in freeIds do
		freeCircle[id] = true
	end

	local function kilometres(a: Place, b: Place): number
		return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2) / 1000
	end

	local function cost(fromId: string, toId: string): number?
		local from, to = byId[fromId], byId[toId]
		if from == nil or to == nil then
			return nil
		end
		if fromId ~= toId and freeCircle[fromId] and freeCircle[toId] then
			return 0
		end
		return rates.baseCost + math.floor(kilometres(from, to) * rates.costPerKm + 0.5)
	end

	-- Marque les lieux dont le joueur foule le territoire ; renvoie les nouveaux.
	local function discover(discovered: { [string]: boolean }, x: number, z: number): { string }
		local found = {}
		for _, place in places do
			if
				not discovered[place.id]
				and (place.x - x) ^ 2 + (place.z - z) ^ 2 <= place.radius ^ 2
			then
				discovered[place.id] = true
				table.insert(found, place.id)
			end
		end
		return found
	end

	local function destinations(discovered: { [string]: boolean }, fromId: string): { Destination }
		local list: { Destination } = {}
		local from = byId[fromId]
		if from == nil then
			return list
		end
		for _, place in places do
			if place.id ~= fromId and discovered[place.id] then
				table.insert(list, {
					id = place.id,
					km = kilometres(from, place),
					cost = cost(fromId, place.id) :: number,
				})
			end
		end
		table.sort(list, function(a, b)
			return a.km < b.km
		end)
		return list
	end

	-- Vérifie la destination et débite le prix, plus `extra` (supplément déjà calculé, au poids par exemple).
	-- Renvoie (succès, raison, prix).
	local function pay(
		traveller: Traveller,
		fromId: string,
		toId: string,
		extra: number?
	): (boolean, string?, number)
		local price = cost(fromId, toId)
		if price == nil then
			return false, "unknown_place", 0
		end
		if fromId == toId then
			return false, "same_place", 0
		end
		if not traveller.discovered[toId] then
			return false, "not_discovered", 0
		end
		price += extra or 0
		if traveller.ecus < price then
			return false, "not_enough_ecus", price
		end
		traveller.ecus -= price
		return true, nil, price
	end

	return {
		cost = cost,
		discover = discover,
		destinations = destinations,
		pay = pay,
	}
end

return Travel
