--!strict
-- Emplois du temps des PNJ (logique pure, aucune API Roblox). Un rôle se déroule sur une journée de
-- 1 440 minutes, découpée en tronçons (activité, lieu, durée, échoppe ouverte ou non) : voir
-- shared/data/NpcScheduleData.lua. Le résultat ne dépend que de l'heure du jeu et de l'identifiant du PNJ,
-- donc le serveur et chaque client calculent la même position sans rien échanger.

-- Chargement d'un module voisin, dans Roblox comme dans les tests Lune.
local function load(group: string, name: string): any
	if game ~= nil then
		return (require :: any)((script :: any).Parent.Parent[group][name])
	end
	return (require :: any)("../" .. group .. "/" .. name)
end

local DayNight = load("logic", "DayNight")
local Seeded = load("logic", "Seeded")
local NpcScheduleData = load("data", "NpcScheduleData")

export type Segment = {
	activity: string,
	place: string,
	-- Minute du jour (0 à 1 439) où le tronçon commence, après décalage propre au rôle.
	start: number,
	minutes: number,
	shop: boolean,
}

export type Entry = {
	activity: string,
	place: string,
	-- Activité précédente, tant que la transition douce n'est pas finie.
	blendFrom: string?,
	-- Avancement de la transition, de 0 (encore l'ancienne activité) à 1 (nouvelle activité).
	-- Hors transition, la valeur est 1.
	blendT: number,
}

local NpcSchedule = {}

local MINUTES_PER_DAY = 1440
-- Ordre des phases dans la journée, avec leur début (minutes depuis minuit) et leur durée.
-- Les bornes suivent DayNight.phase : aube 5 h-8 h, jour 8 h-17 h, crépuscule 17 h-20 h, nuit 20 h-5 h.
local PHASE_ORDER = { "aube", "jour", "crepuscule", "nuit" }
local PHASE_START = { aube = 300, jour = 480, crepuscule = 1020, nuit = 1200 }
local PHASE_LENGTH = { aube = 180, jour = 540, crepuscule = 180, nuit = 540 }

-- Tronçons de chaque rôle, calculés une fois : la donnée ne change pas pendant une session.
local timelines: { [string]: { Segment } } = {}

local function isFinite(n: any): boolean
	return type(n) == "number" and n == n and n ~= math.huge and n ~= -math.huge
end

-- Heure du jeu (en heures) convertie en minute du jour ; une valeur invalide donne minuit.
local function clockMinutes(clockTime: any): number
	if not isFinite(clockTime) then
		return 0
	end
	return (clockTime * 60) % MINUTES_PER_DAY
end

-- Tronçons d'un rôle, dans l'ordre de la journée à partir de l'aube. nil pour un rôle inconnu.
local function timeline(role: string): { Segment }?
	local cached = timelines[role]
	if cached ~= nil then
		return cached
	end
	local data = NpcScheduleData.roles[role]
	if data == nil then
		return nil
	end
	local out: { Segment } = {}
	for _, phase in PHASE_ORDER do
		local cursor = PHASE_START[phase]
		for _, part in data.phases[phase] or {} do
			table.insert(out, {
				activity = part.activity,
				place = part.place,
				start = cursor % MINUTES_PER_DAY,
				minutes = part.minutes,
				shop = part.shop,
			})
			cursor += part.minutes
		end
	end
	timelines[role] = out
	return out
end

-- Tronçon en cours à une minute donnée, avec le temps déjà passé dans ce tronçon.
local function locate(segments: { Segment }, minute: number): (number?, number)
	for index, segment in segments do
		local elapsed = (minute - segment.start) % MINUTES_PER_DAY
		if elapsed < segment.minutes then
			return index, elapsed
		end
	end
	return nil, 0
end

-- Courbe de Hermite : la transition démarre et finit en douceur, sans à-coup.
local function smoothstep(t: number): number
	return t * t * (3 - 2 * t)
end

-- Décalage du PNJ, en minutes, tiré de son identifiant : entre -varianceMinutes et +varianceMinutes.
-- Même identifiant, même décalage, sur tous les serveurs et en test.
function NpcSchedule.offset(npcId: string): number
	local span = NpcScheduleData.varianceMinutes
	local random = Seeded.new(npcId .. ":horaire")
	return math.floor(random() * (2 * span + 1)) - span
end

-- Activité d'un PNJ à une heure du jeu. nil si le rôle est inconnu ou si l'identifiant n'est pas un texte.
-- L'activité précédente est signalée pendant la transition (`blendFrom`) ; `blendT` monte de 0 à 1.
function NpcSchedule.at(npcId: string, role: string, clockTime: number): Entry?
	if type(npcId) ~= "string" then
		return nil
	end
	local segments = timeline(role)
	if segments == nil then
		return nil
	end
	local minute = (clockMinutes(clockTime) - NpcSchedule.offset(npcId)) % MINUTES_PER_DAY
	local index, elapsed = locate(segments, minute)
	if index == nil then
		return nil
	end
	local current = segments[index]
	local entry: Entry = { activity = current.activity, place = current.place, blendT = 1 }

	local blend = NpcScheduleData.blendMinutes
	if elapsed < blend and #segments > 1 then
		local previous = segments[if index == 1 then #segments else index - 1]
		if previous.activity ~= current.activity then
			entry.blendFrom = previous.activity
			entry.blendT = smoothstep(elapsed / blend)
		end
	end
	return entry
end

-- Vrai si l'échoppe du rôle est ouverte à cette heure (sans décalage : c'est la boutique, pas le PNJ).
-- Une boutique est fermée la nuit, sauf pour les rôles dont `nightOpen` est vrai (aubergiste, garde).
function NpcSchedule.shopOpen(role: string, clockTime: number): boolean
	local data = NpcScheduleData.roles[role]
	local segments = timeline(role)
	if data == nil or segments == nil or not data.sells then
		return false
	end
	local index = locate(segments, clockMinutes(clockTime))
	if index == nil or not segments[index].shop then
		return false
	end
	local hour = if isFinite(clockTime) then clockTime % 24 else 0
	if DayNight.phase(hour) == "nuit" and not data.nightOpen then
		return false
	end
	return true
end

-- Tronçons d'un rôle (copie), pour l'affichage et les tests. Liste vide pour un rôle inconnu.
function NpcSchedule.segments(role: string): { Segment }
	local segments = timeline(role)
	if segments == nil then
		return {}
	end
	return table.clone(segments)
end

-- Liste les défauts des données, triés. Une liste vide signifie que tous les emplois du temps sont valides :
-- quatre phases par rôle, durées qui couvrent exactement chaque phase, lieux connus, transition plus courte
-- que le plus court tronçon.
function NpcSchedule.validate(): { string }
	local problems: { string } = {}
	local knownPlaces: { [string]: boolean } = {}
	for _, place in NpcScheduleData.places do
		knownPlaces[place] = true
	end
	if NpcScheduleData.varianceMinutes < 0 then
		table.insert(problems, "variation négative")
	end

	local shortest = math.huge
	for role, data in NpcScheduleData.roles do
		for _, phase in PHASE_ORDER do
			local parts = data.phases[phase]
			if parts == nil then
				table.insert(problems, role .. " : phase « " .. phase .. " » absente")
				continue
			end
			local total = 0
			for _, part in parts do
				total += part.minutes
				shortest = math.min(shortest, part.minutes)
				if type(part.activity) ~= "string" or part.activity == "" then
					table.insert(problems, role .. " : activité vide en " .. phase)
				end
				if not knownPlaces[part.place] then
					table.insert(
						problems,
						role .. " : lieu inconnu « " .. tostring(part.place) .. " »"
					)
				end
				if part.minutes <= 0 or math.floor(part.minutes) ~= part.minutes then
					table.insert(problems, role .. " : durée invalide en " .. phase)
				end
			end
			if total ~= PHASE_LENGTH[phase] then
				table.insert(
					problems,
					role
						.. " : "
						.. phase
						.. " couvre "
						.. total
						.. " min au lieu de "
						.. PHASE_LENGTH[phase]
				)
			end
		end
	end
	if shortest ~= math.huge and NpcScheduleData.blendMinutes > shortest then
		table.insert(problems, "transition plus longue que le plus court tronçon")
	end

	table.sort(problems)
	return problems
end

return NpcSchedule
