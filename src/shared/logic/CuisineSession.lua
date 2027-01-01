--!strict
-- Ce qu'un joueur fait en cuisine, sans service Roblox : commencer, finir, garder un plat prêt, le poser, manger.
-- Le profil (sac, métiers, collection) et l'horloge viennent de l'appelant. Aucun plat n'entre dans le sac : il est
-- « prêt » en mémoire quelques minutes, puis posé sur une table, donc il ne peut ni se vendre ni se voler.

local Cuisine = require("./Cuisine")
local Repas = require("./Repas")
local CuisineData = require("../data/CuisineData")

export type Ready = { n: number, dish: string, result: any, expiresAt: number }
export type Buff = {
	dish: string,
	stats: { { stat: string, amount: number } },
	statusId: string?,
	startedAt: number,
	expiresAt: number,
}
export type Cooking = {
	selection: Cuisine.Selection,
	startedAt: number,
	basket: boolean,
	seconds: number,
}
export type Session = {
	cooking: Cooking?,
	ready: { Ready },
	buff: Buff?,
	lastBegin: number,
	basketAt: number,
	counter: number,
}
export type Profile = {
	materials: { [string]: number },
	skills: { [string]: Cuisine.Skill },
	collection: { [string]: boolean },
	level: number,
}
export type Finished = {
	ready: Ready,
	new: boolean,
	xp: number,
	skillXp: number,
	levels: number,
}

local CuisineSession = {}

function CuisineSession.new(): Session
	return { cooking = nil, ready = {}, buff = nil, lastBegin = -1e9, basketAt = -1e9, counter = 0 }
end

local function skillOf(profile: Profile): Cuisine.Skill
	local entry = profile.skills[CuisineData.activity]
	if entry == nil then
		entry = { level = 1, xp = 0, windowStart = 0, windowXp = 0 }
		profile.skills[CuisineData.activity] = entry
	end
	return entry
end

-- Ingrédients à payer : tous, sauf ceux du panier (choix `basket`) quand il est utilisé au foyer du village.
local function needs(selection: Cuisine.Selection, basket: boolean): { Cuisine.Need }
	if not basket then
		return Cuisine.inputs(selection)
	end
	local paid: Cuisine.Selection = {}
	for _, step in CuisineData.steps do
		local id = (selection :: any)[step]
		local choice = if type(id) == "string" then CuisineData.choice(step, id) else nil
		if choice ~= nil and choice.basket ~= true then
			(paid :: any)[step] = id
		end
	end
	return Cuisine.inputs(paid)
end

local function expire(session: Session, now: number)
	local kept: { Ready } = {}
	for _, entry in session.ready do
		if now < entry.expiresAt then
			table.insert(kept, entry)
		end
	end
	session.ready = kept
	if session.buff ~= nil and now >= session.buff.expiresAt then
		session.buff = nil
	end
end

-- Commence un plat. `village` : le foyer est celui du village (panier d'Odile possible).
function CuisineSession.begin(
	session: Session,
	profile: Profile,
	selection: Cuisine.Selection,
	useBasket: boolean,
	village: boolean,
	now: number
): (boolean, string?, number?)
	expire(session, now)
	if session.cooking ~= nil then
		return false, "already_cooking", nil
	end
	if now - session.lastBegin < CuisineData.cookCooldown then
		return false, "already_cooking", nil
	end
	-- Trois plats attendent déjà : on n'en cuit pas un quatrième, aucun ne disparaît.
	if #session.ready >= CuisineData.readyMax then
		return false, "ready_full", nil
	end
	if not Cuisine.isComplete(selection) then
		return false, "invalid", nil
	end
	local dish = Cuisine.dishOf(selection.base :: string, selection.garniture :: string)
	if dish == nil then
		return false, "invalid", nil
	end
	if skillOf(profile).level < dish.level then
		return false, "skill_too_low", nil
	end
	local basket = useBasket and village
	if basket and now - session.basketAt < CuisineData.basketCooldown then
		return false, "basket_wait", nil
	end
	if #Cuisine.missing(needs(selection, basket), profile.materials) > 0 then
		return false, "missing_ingredients", nil
	end
	local result = Cuisine.result(selection, 1)
	local seconds = if result ~= nil then result.seconds else 10
	local cooking: Cooking = {
		selection = table.clone(selection),
		startedAt = now,
		basket = basket,
		seconds = seconds,
	}
	session.cooking = cooking
	session.lastBegin = now
	return true, nil, seconds
end

-- Finit le plat : débite, donne l'expérience, garde le plat prêt. `xpPerMinute` : expérience par minute de combat au
-- niveau du joueur ; `params` : CraftingData. `frozen` : quantité d'un matériau proposée à un échange ; elle n'est pas
-- cuite (« in_trade »), le plat reste au feu.
function CuisineSession.finish(
	session: Session,
	profile: Profile,
	now: number,
	params: any,
	xpPerMinute: number,
	frozen: ((materialKey: string) -> number)?
): (boolean, string?, Finished?)
	expire(session, now)
	local cooking = session.cooking
	if cooking == nil then
		return false, "not_cooking", nil
	end
	if now - cooking.startedAt < cooking.seconds * CuisineData.finishTolerance then
		return false, "too_early", nil
	end
	local selection = cooking.selection
	local paid = needs(selection, cooking.basket)
	if #Cuisine.missing(paid, profile.materials) > 0 then
		session.cooking = nil
		return false, "missing_ingredients", nil
	end
	if frozen ~= nil then
		local after = table.clone(profile.materials)
		Cuisine.take(paid, after)
		for key, count in after do
			if count < (profile.materials[key] or 0) and count < frozen(key) then
				return false, "in_trade", nil
			end
		end
	end
	Cuisine.take(paid, profile.materials)
	session.cooking = nil
	local dish =
		Cuisine.dishOf(selection.base :: string, selection.garniture :: string) :: CuisineData.Dish
	local skill = skillOf(profile)
	local quality = if cooking.basket then 1 else Cuisine.quality(dish.level, skill.level)
	local result = Cuisine.result(selection, quality)
	local paidCount = 0
	for _, need in paid do
		paidCount += need.count
	end
	-- Un plat dont le panier a fourni des ingrédients ne rapporte ni métier ni expérience de cuisine.
	local waived = cooking.basket and Cuisine.cost(selection) > paidCount
	local gain = { skillXp = 0, levels = 0, factor = 0 }
	if not waived then
		gain = Cuisine.gainXp(skill, dish.level, now, params)
	end
	local key = "plat_" .. dish.id
	local isNew = profile.collection[key] ~= true
	profile.collection[key] = true
	local xp = Cuisine.characterXp(xpPerMinute, gain.factor)
	if isNew then
		xp += math.floor(CuisineData.discoveryGestures * xpPerMinute)
	end
	if cooking.basket then
		session.basketAt = now
	end
	session.counter += 1
	local entry: Ready = {
		n = session.counter,
		dish = dish.id,
		result = result,
		expiresAt = now + CuisineData.readySeconds,
	}
	table.insert(session.ready, entry)
	return true,
		nil,
		{ ready = entry, new = isNew, xp = xp, skillXp = gain.skillXp, levels = gain.levels }
end

-- Retire le plat prêt n° `n` pour le poser sur une table (le plat appartient alors à la table).
function CuisineSession.take(session: Session, n: number, now: number): Ready?
	expire(session, now)
	for position, entry in session.ready do
		if entry.n == n then
			table.remove(session.ready, position)
			return entry
		end
	end
	return nil
end

-- Remet un plat prêt (pose refusée par la table).
function CuisineSession.putBack(session: Session, entry: Ready)
	table.insert(session.ready, entry)
end

-- Mange : un seul bonus de repas à la fois, le nouveau remplace l'ancien (aucun cumul).
function CuisineSession.eat(session: Session, served: Repas.Served, now: number): Buff
	local applied = Repas.apply(served.dish.result, served.amountBonus, served.durationBonus)
	local buff: Buff = {
		dish = applied.dish,
		stats = applied.stats,
		statusId = applied.statusId,
		startedAt = now,
		expiresAt = now + applied.duration,
	}
	session.buff = buff
	return buff
end

-- Bonus de statistiques en cours : { [stat] = fraction } (vide sans repas actif).
function CuisineSession.bonus(session: Session, now: number): { [string]: number }
	expire(session, now)
	local out: { [string]: number } = {}
	local buff = session.buff
	if buff ~= nil then
		for _, entry in buff.stats do
			out[entry.stat] = (out[entry.stat] or 0) + entry.amount
		end
	end
	return out
end

function CuisineSession.readyList(session: Session, now: number): { Ready }
	expire(session, now)
	return session.ready
end

return CuisineSession
