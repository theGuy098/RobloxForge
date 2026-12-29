--!strict
-- Repas partagé : une table, huit places, des plats posés, un bonus qui grandit avec les convives et les plats
-- différents. Logique pure, horloge fournie (`now`, en secondes). Le serveur seul tient la table.
--
-- Déroulé : idle -> gathering (premier plat posé et premier convive assis ; on attend les autres) -> eating (les
-- convives sont figés, personne ne s'ajoute) -> fin : les convives encore assis reçoivent leur bonus, les plats
-- sont mangés, tout le monde se lève. Personne ne peut gêner : un siège n'est donné que par le serveur, un convive ne
-- peut être levé que par lui-même (ou par sa déconnexion), un plat posé ne peut pas être repris.

local CuisineData = require("../data/CuisineData")

export type Dish = {
	id: string,
	-- Qui l'a posé (affichage seulement : aucun droit sur le plat).
	cook: number,
	placedAt: number,
	-- Le résultat de cuisine complet, recopié par le serveur (statistiques, durée).
	result: any,
}
export type Seat = { userId: number, index: number, since: number }
export type Table = {
	id: string,
	village: boolean,
	phase: string,
	dishes: { Dish },
	seats: { Seat },
	-- Instant où le repas commence (gathering) ou finit (eating).
	at: number,
	-- Convives figés au début du repas.
	guests: { number },
	bonus: Bonus?,
	villagers: { string },
}
export type Bonus = {
	amount: number,
	duration: number,
	guests: number,
	dishes: number,
	regions: number,
}
export type Served = {
	userId: number,
	dish: Dish,
	amountBonus: number,
	durationBonus: number,
}
export type Event = {
	kind: string,
	userId: number?,
	index: number?,
	served: { Served }?,
	villagers: { string }?,
	bonus: Bonus?,
	reason: string?,
}

local Repas = {}

local T = CuisineData.table

function Repas.new(id: string, village: boolean?): Table
	return {
		id = id,
		village = village == true,
		phase = "idle",
		dishes = {},
		seats = {},
		at = 0,
		guests = {},
		villagers = {},
	}
end

function Repas.seatOf(t: Table, userId: number): Seat?
	for _, seat in t.seats do
		if seat.userId == userId then
			return seat
		end
	end
	return nil
end

function Repas.freeSeat(t: Table): number?
	local taken: { [number]: boolean } = {}
	for _, seat in t.seats do
		taken[seat.index] = true
	end
	for index = 1, T.seats do
		if not taken[index] then
			return index
		end
	end
	return nil
end

-- Positions des sièges autour de `center` (x, z) : cercle de rayon T.seatRadius, la table au milieu.
function Repas.seatPosition(cx: number, cz: number, index: number): (number, number)
	local angle = (index - 1) / T.seats * 2 * math.pi
	return cx + math.cos(angle) * T.seatRadius, cz + math.sin(angle) * T.seatRadius
end

local function distinct(t: Table): (number, number)
	local ids: { [string]: boolean } = {}
	local regions: { [string]: boolean } = {}
	local dishCount, regionCount = 0, 0
	for _, dish in t.dishes do
		if not ids[dish.id] then
			ids[dish.id] = true
			dishCount += 1
		end
		local region = (dish.result and dish.result.region) or CuisineData.region
		if not regions[region] then
			regions[region] = true
			regionCount += 1
		end
	end
	return dishCount, regionCount
end

-- Bonus d'une table pour `people` convives (les villageois comptent à demi) : modeste, plafonné.
function Repas.bonusFor(people: number, dishes: number, regions: number): Bonus
	local B = CuisineData.bonus
	local extraPeople = math.max(0, people - 1)
	local extraDishes = math.max(0, dishes - 1)
	local extraRegions = math.max(0, regions - 1)
	return {
		amount = math.min(
			B.maxAmount,
			B.perGuestAmount * extraPeople
				+ B.perDishAmount * extraDishes
				+ B.perRegionAmount * extraRegions
		),
		duration = math.min(
			B.maxDuration,
			B.perGuestDuration * extraPeople
				+ B.perDishDuration * extraDishes
				+ B.perRegionDuration * extraRegions
		),
		guests = people,
		dishes = dishes,
		regions = regions,
	}
end

local function pushEvent(events: { Event }, event: Event)
	table.insert(events, event)
end

-- Démarre l'attente si un plat est posé et quelqu'un est assis ; la table pleine ne fait pas attendre.
local function maybeGather(t: Table, now: number, events: { Event })
	if t.phase ~= "idle" or #t.dishes == 0 or #t.seats == 0 then
		return
	end
	t.phase = "gathering"
	t.at = now + T.gatherSeconds
	pushEvent(events, { kind = "gathering" })
end

-- Un joueur s'assoit. Refusé pendant le repas, table pleine, ou déjà assis.
function Repas.sit(t: Table, userId: number, now: number): (boolean, string?, { Event })
	local events: { Event } = {}
	if Repas.seatOf(t, userId) ~= nil then
		return false, "already_seated", events
	end
	if t.phase == "eating" then
		return false, "meal_started", events
	end
	local index = Repas.freeSeat(t)
	if index == nil then
		return false, "full", events
	end
	table.insert(t.seats, { userId = userId, index = index, since = now })
	pushEvent(events, { kind = "seated", userId = userId, index = index })
	maybeGather(t, now, events)
	return true, nil, events
end

-- Un joueur se lève (ou se déconnecte). Rien ne bloque : le repas continue sans lui.
function Repas.leave(t: Table, userId: number, _now: number): { Event }
	local events: { Event } = {}
	for position, seat in t.seats do
		if seat.userId == userId then
			table.remove(t.seats, position)
			pushEvent(events, { kind = "stood", userId = userId, index = seat.index })
			break
		end
	end
	if t.phase == "gathering" and #t.seats == 0 then
		-- Plus personne : l'attente s'arrête, les plats restent jusqu'à ce qu'ils refroidissent.
		t.phase = "idle"
	end
	return events
end

-- Pose un plat. Refusé si la table est pleine de plats ou si le repas a commencé. Le plat posé appartient à la table.
function Repas.place(
	t: Table,
	userId: number,
	id: string,
	result: any,
	now: number
): (boolean, string?, { Event })
	local events: { Event } = {}
	if t.phase == "eating" then
		return false, "meal_started", events
	end
	if #t.dishes >= T.maxDishes then
		return false, "table_full_of_dishes", events
	end
	table.insert(t.dishes, { id = id, cook = userId, placedAt = now, result = result })
	pushEvent(events, { kind = "placed", userId = userId })
	maybeGather(t, now, events)
	return true, nil, events
end

-- Les villageois s'assoient quand un seul joueur est à table (table du village seulement).
local function chooseVillagers(t: Table): { string }
	if not t.village or #t.seats ~= 1 then
		return {}
	end
	return table.clone(CuisineData.villagers.ids)
end

local function startMeal(t: Table, now: number, events: { Event })
	t.phase = "eating"
	t.at = now + T.mealSeconds
	t.guests = {}
	for _, seat in t.seats do
		table.insert(t.guests, seat.userId)
	end
	t.villagers = chooseVillagers(t)
	local people = #t.guests + #t.villagers * CuisineData.villagers.weight
	local dishes, regions = distinct(t)
	t.bonus = Repas.bonusFor(people, dishes, regions)
	pushEvent(events, { kind = "meal", bonus = t.bonus, villagers = t.villagers })
end

local function finishMeal(t: Table, events: { Event })
	local served: { Served } = {}
	local bonus = t.bonus or Repas.bonusFor(1, 1, 1)
	-- Un plat par convive, dans l'ordre des places : chacun goûte un plat différent quand il y en a plusieurs.
	local ordered = table.clone(t.seats)
	table.sort(ordered, function(a: Seat, b: Seat): boolean
		return a.index < b.index
	end)
	for position, seat in ordered do
		local dish = t.dishes[((position - 1) % math.max(1, #t.dishes)) + 1]
		if dish ~= nil then
			table.insert(served, {
				userId = seat.userId,
				dish = dish,
				amountBonus = bonus.amount,
				durationBonus = bonus.duration,
			})
		end
	end
	pushEvent(events, { kind = "served", served = served, bonus = bonus })
	for _, seat in t.seats do
		pushEvent(
			events,
			{ kind = "stood", userId = seat.userId, index = seat.index, reason = "end" }
		)
	end
	t.dishes = {}
	t.seats = {}
	t.guests = {}
	t.villagers = {}
	t.bonus = nil
	t.phase = "idle"
	t.at = 0
end

-- Fait avancer la table jusqu'à `now` ; renvoie ce qui s'est passé.
function Repas.step(t: Table, now: number): { Event }
	local events: { Event } = {}
	if t.phase == "eating" then
		if now >= t.at then
			finishMeal(t, events)
		end
		return events
	end
	-- Plats refroidis.
	local kept: { Dish } = {}
	for _, dish in t.dishes do
		if now - dish.placedAt < T.dishSeconds then
			table.insert(kept, dish)
		else
			pushEvent(events, { kind = "cold", userId = dish.cook })
		end
	end
	t.dishes = kept
	if t.phase == "gathering" then
		if #t.dishes == 0 then
			t.phase = "idle"
		elseif now >= t.at or #t.seats >= T.seats then
			startMeal(t, now, events)
			return events
		end
	end
	-- Une place ne se garde pas : sans plat sur la table, on se lève après un temps.
	if t.phase == "idle" and #t.dishes == 0 then
		for position = #t.seats, 1, -1 do
			local seat = t.seats[position]
			if now - seat.since >= T.seatHoldSeconds then
				table.remove(t.seats, position)
				pushEvent(
					events,
					{ kind = "stood", userId = seat.userId, index = seat.index, reason = "idle" }
				)
			end
		end
	end
	return events
end

-- Seul à table, on peut ne pas attendre : personne d'autre n'est assis, donc personne n'y perd.
function Repas.hurry(t: Table, userId: number, now: number): (boolean, { Event })
	local events: { Event } = {}
	if t.phase ~= "gathering" or #t.seats ~= 1 or t.seats[1].userId ~= userId then
		return false, events
	end
	startMeal(t, now, events)
	return true, events
end

-- Table pleine pendant l'attente : le repas peut commencer sans attendre la fin du délai.
function Repas.isFull(t: Table): boolean
	return #t.seats >= T.seats
end

-- Parts : statistiques d'un bonus de repas pour un convive, plafonnées comme la cuisine.
-- `amountBonus` et `durationBonus` sont des fractions ajoutées (0,1 = +10 %).
function Repas.apply(result: any, amountBonus: number, durationBonus: number): any
	local stats = {}
	for _, entry in result.stats do
		table.insert(stats, {
			stat = entry.stat,
			amount = math.min(CuisineData.statMax, entry.amount * (1 + amountBonus)),
		})
	end
	return {
		dish = result.dish,
		stats = stats,
		statusId = result.statusId,
		duration = math.min(CuisineData.mealBuffMax, result.duration * (1 + durationBonus)),
	}
end

return Repas
