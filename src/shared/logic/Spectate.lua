--!strict
-- Mode spectateur après la mort et options de relance. Logique pure : la liste des joueurs et leurs
-- distances sont fournies par l'appelant (le service lit les positions, pas ce module) ; les durées sont
-- des secondes injectées. Un même jeu de données donne toujours le même ordre.

local Spectate = {}

-- Valeurs de conception, à valider en jeu : portée des alliés spectables, délais des relances, plafond
-- du minuteur affiché. Elles sont regroupées ici pour être ajustées sans toucher à la logique.
Spectate.RANGE = 150 -- studs : au-delà, un allié n'est pas proposé (sauf s'il est du groupe)
Spectate.REST_DELAY = 5 -- secondes avant la relance au dernier point de repos
Spectate.TOWN_DELAY = 15 -- secondes avant la relance à la ville
Spectate.ON_SITE_DELAY = 20 -- secondes de mort avant la relance sur place (boss, groupe vivant)
Spectate.MAX_TIMER = 120 -- plafond d'un minuteur affiché, en secondes

export type Mate = {
	id: string,
	alive: boolean?,
	distance: number?,
}

export type Candidate = {
	id: string,
	source: string, -- "groupe" | "allie"
	distance: number?,
}

export type Context = {
	restPoint: string?, -- nom du dernier point de repos atteint, absent si aucun
	secondsDead: number?,
	boss: boolean?,
	groupAlive: boolean?,
}

export type Option = {
	id: string,
	label: string,
	delaySeconds: number,
}

local function isFinite(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

-- Ordre stable : distance croissante (les inconnues en dernier), puis identifiant.
local function sortByProximity(list: { Candidate })
	table.sort(list, function(a, b)
		local da = a.distance or math.huge
		local db = b.distance or math.huge
		if da ~= db then
			return da < db
		end
		return a.id < b.id
	end)
end

-- Joueurs que le mort peut regarder : d'abord son groupe (vivant, même lointain), puis les alliés vivants
-- à portée. Le mort n'apparaît jamais dans sa propre liste ; aucun identifiant n'apparaît deux fois.
function Spectate.candidates(
	deadPlayer: { id: string },
	allies: { Mate },
	groupMembers: { Mate }
): { Candidate }
	local deadId = deadPlayer.id
	local seen: { [string]: boolean } = { [deadId] = true }
	local group: { Candidate } = {}
	local nearby: { Candidate } = {}

	for _, member in groupMembers do
		if member.alive == true and not seen[member.id] then
			seen[member.id] = true
			table.insert(group, { id = member.id, source = "groupe", distance = member.distance })
		end
	end
	for _, ally in allies do
		if
			ally.alive == true
			and not seen[ally.id]
			and isFinite(ally.distance)
			and (ally.distance :: number) <= Spectate.RANGE
		then
			seen[ally.id] = true
			table.insert(nearby, { id = ally.id, source = "allie", distance = ally.distance })
		end
	end

	sortByProximity(group)
	sortByProximity(nearby)
	local result: { Candidate } = {}
	for _, candidate in group do
		table.insert(result, candidate)
	end
	for _, candidate in nearby do
		table.insert(result, candidate)
	end
	return result
end

local function indexOf(list: { Candidate }, id: string?): number?
	if id == nil then
		return nil
	end
	for index, candidate in list do
		if candidate.id == id then
			return index
		end
	end
	return nil
end

-- Joueur suivant dans la liste, en bouclant. Sans position connue, on prend le premier.
function Spectate.next(list: { Candidate }, currentId: string?): string?
	if #list == 0 then
		return nil
	end
	local index = indexOf(list, currentId)
	if index == nil then
		return list[1].id
	end
	return list[index % #list + 1].id
end

-- Joueur précédent dans la liste, en bouclant. Sans position connue, on prend le dernier.
function Spectate.prev(list: { Candidate }, currentId: string?): string?
	if #list == 0 then
		return nil
	end
	local index = indexOf(list, currentId)
	if index == nil then
		return list[#list].id
	end
	return list[(index - 2) % #list + 1].id
end

local function clampTimer(seconds: number): number
	return math.clamp(seconds, 0, Spectate.MAX_TIMER)
end

-- Temps restant avant une relance dont le délai de base est `base`, après `dead` secondes de mort.
local function remaining(base: number, dead: number): number
	return clampTimer(base - dead)
end

-- Options de relance disponibles, de la plus rapide à la plus contraignante, avec le temps restant.
--  - « repos » : au dernier point de repos, s'il existe ;
--  - « ville » : toujours disponible ;
--  - « sur_place » : uniquement contre un boss, groupe vivant, et après ON_SITE_DELAY secondes de mort.
function Spectate.respawnOptions(context: Context): { Option }
	local dead = if isFinite(context.secondsDead) and (context.secondsDead :: number) > 0
		then context.secondsDead :: number
		else 0
	local options: { Option } = {}

	if context.restPoint ~= nil and context.restPoint ~= "" then
		table.insert(options, {
			id = "repos",
			label = `Dernier point de repos : {context.restPoint}`,
			delaySeconds = remaining(Spectate.REST_DELAY, dead),
		})
	end
	table.insert(options, {
		id = "ville",
		label = "Ville",
		delaySeconds = remaining(Spectate.TOWN_DELAY, dead),
	})
	if context.boss == true and context.groupAlive == true and dead >= Spectate.ON_SITE_DELAY then
		table.insert(options, {
			id = "sur_place",
			label = "Sur place, avec le groupe",
			delaySeconds = 0,
		})
	end
	return options
end

return Spectate
