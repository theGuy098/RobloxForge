--!strict
-- Fêtes de saison : progression et paiement des activités. Logique pure, sur le champ facultatif
-- `profile.fetes` ({ [id de la fête] = { an, faits = { [activité] = n }, paye = { [activité] = true }, tout } }).
-- Un champ abîmé n'est ni réécrit ni payé.

local shared = game ~= nil
local FetesData = (require :: any)(
	if shared then script.Parent.Parent.data.FetesData else "../data/FetesData"
)
local SeasonEvents = (require :: any)(
	if shared then script.Parent.SeasonEvents else "./SeasonEvents"
)

export type Gain = { fete: string, activite: string?, ecus: number }

local Fetes = {}

-- Année où l'occurrence en cours a commencé (le solstice passe le nouvel an).
local function annee(event: any, now: number): number
	local year, month, day = SeasonEvents.dateOf(now)
	local start = event.startMonth * 100 + event.startDay
	local wraps = start > event.endMonth * 100 + event.endDay
	return if wraps and month * 100 + day < start then year - 1 else year
end

-- Activités possibles : la cuisine ne compte que si elle est allumée.
function Fetes.activites(id: string, cuisine: boolean): { { id: string, but: number } }
	local goals: any = FetesData.activites[id] or {}
	local out: { { id: string, but: number } } = {}
	for _, kind in FetesData.ordre :: { string } do
		if goals[kind] ~= nil and (kind ~= "cuisine" or cuisine) then
			local activite: { id: string, but: number } =
				{ id = kind :: string, but = goals[kind] :: number }
			table.insert(out, activite)
		end
	end
	return out
end

local function entry(profile: any, event: any, now: number, create: boolean): any
	local all = profile.fetes
	if all == nil then
		all = {}
		if create then
			profile.fetes = all
		end
	end
	if type(all) ~= "table" then
		return nil
	end
	local state = all[event.id]
	local year = annee(event, now)
	if
		state == nil or (type(state) == "table" and type(state.an) == "number" and state.an < year)
	then
		state = { an = year, faits = {}, paye = {} }
		if create then
			all[event.id] = state
		end
	end
	if type(state) ~= "table" or type(state.faits) ~= "table" or type(state.paye) ~= "table" then
		return nil
	end
	return state
end

-- Un fait compte pour chaque fête en cours. Rend les écus à donner, déjà notés comme payés.
function Fetes.compter(profile: any, now: number, kind: string, cuisine: boolean): { Gain }
	local gains: { Gain } = {}
	for _, event in SeasonEvents.active(now) do
		local goals = Fetes.activites(event.id, cuisine)
		local goal = nil
		for _, activity in goals do
			if activity.id == kind then
				goal = activity.but
			end
		end
		local state = if goal ~= nil then entry(profile, event, now, true) else nil
		if state ~= nil and not state.paye[kind] then
			local done = (tonumber(state.faits[kind]) or 0) + 1
			state.faits[kind] = math.min(done, goal :: number)
			if done >= (goal :: number) then
				state.paye[kind] = true
				table.insert(
					gains,
					{ fete = event.id, activite = kind, ecus = FetesData.ecusActivite }
				)
				local all = true
				for _, activity in goals do
					all = all and state.paye[activity.id] == true
				end
				if all and not state.tout then
					state.tout = true
					table.insert(gains, { fete = event.id, ecus = FetesData.ecusTout })
				end
			end
		end
	end
	return gains
end

-- Calendrier : les fêtes en cours d'abord, puis les prochaines.
function Fetes.calendrier(profile: any, now: number, cuisine: boolean): { any }
	local out = {}
	local running: { [string]: boolean } = {}
	for _, event in SeasonEvents.active(now) do
		running[event.id] = true
		local state = entry(profile, event, now, false)
		local activities = {}
		for _, activity in Fetes.activites(event.id, cuisine) do
			table.insert(activities, {
				id = activity.id,
				but = activity.but,
				fait = if state then tonumber(state.faits[activity.id]) or 0 else 0,
				paye = state ~= nil and state.paye[activity.id] == true,
			})
		end
		table.insert(out, {
			id = event.id,
			encours = true,
			jusquaMois = event.endMonth,
			jusquaJour = event.endDay,
			activites = activities,
		})
	end
	for _, next in SeasonEvents.upcoming(now) do
		if not running[next.id] then
			local _, month, day = SeasonEvents.dateOf(next.startsAt)
			local _, endMonth, endDay = SeasonEvents.dateOf(next.endsAt - 1)
			table.insert(out, {
				id = next.id,
				encours = false,
				mois = month,
				jour = day,
				jusquaMois = endMonth,
				jusquaJour = endDay,
				activites = {},
			})
		end
	end
	return out
end

return Fetes
