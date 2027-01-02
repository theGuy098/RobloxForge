--!strict
-- Hospice (drapeau `hospice`). Logique pure sur `data.hospice = { blessure?, jour?, aides?, total? }`, facultatif.
-- `blessure` est l'instant (os.time) où elle sera guérie : le temps hors du jeu compte.

local Data = (require :: any)(
	if game ~= nil then script.Parent.Parent.data.HospiceData else "../data/HospiceData"
)

local Hospice = {}

local needs: { [string]: boolean } = {}
for _, need in Data.needs do
	needs[need] = true
end

local function stateOf(data: any): any
	if type(data.hospice) ~= "table" then
		data.hospice = {}
	end
	return data.hospice
end

function Hospice.remaining(data: any, now: number): number
	local state = data.hospice
	local untilTime = type(state) == "table" and state.blessure
	return if type(untilTime) == "number"
		then math.clamp(untilTime - now, 0, Data.durationSeconds)
		else 0
end

-- Une chute laisse une blessure longue. Jamais deux à la fois, jamais sous le niveau minimal, jamais en duel.
function Hospice.wound(data: any, cause: string, now: number): boolean
	if cause == "player" or (tonumber(data.level) or 0) < Data.minLevel then
		return false
	end
	if Hospice.remaining(data, now) > 0 then
		return false
	end
	stateOf(data).blessure = now + Data.durationSeconds
	return true
end

function Hospice.price(data: any, now: number): number
	local left = Hospice.remaining(data, now)
	if left <= 0 then
		return 0
	end
	local full = Data.ecusPerLevelHour * (tonumber(data.level) or 1)
	return math.max(Data.minPrice, math.ceil(full * left / 3600))
end

-- Soin payé. `frozen` : écus déjà proposés dans un échange. Renvoie nil, ou la raison du refus.
function Hospice.pay(data: any, now: number, frozen: number): string?
	local price = Hospice.price(data, now)
	if price <= 0 then
		return "gueri"
	end
	if data.ecus - frozen < price then
		return "ecus"
	end
	data.ecus -= price
	stateOf(data).blessure = nil
	return nil
end

function Hospice.helpsToday(data: any, day: number): number
	local state = data.hospice
	return if type(state) == "table" and state.jour == day then tonumber(state.aides) or 0 else 0
end

-- Aide un malade : le bon geste compte, un mauvais ne coûte rien.
function Hospice.help(data: any, need: string, answer: any, now: number, day: number): string?
	if needs[answer] ~= true then
		return "inconnu"
	end
	local done = Hospice.helpsToday(data, day)
	if done >= Data.helpsPerDay then
		return "assez"
	end
	if answer ~= need then
		return "mauvais"
	end
	local state = stateOf(data)
	state.jour, state.aides = day, done + 1
	state.total = (tonumber(state.total) or 0) + 1
	if Hospice.remaining(data, now) > 0 then
		state.blessure -= Data.helpSeconds
	end
	return nil
end

return Hospice
