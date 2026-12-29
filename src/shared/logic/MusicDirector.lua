--!strict
-- Direction musicale (logique pure, sans aucune API Roblox, déterministe).
--
-- À chaque appel, `decide` reçoit le contexte du joueur (région, ville, grotte, nuit, combat, boss,
-- menu, victoire) et la mémoire de la décision précédente, puis renvoie la piste à jouer et la nouvelle
-- mémoire. La mémoire porte l'hystérésis : le combat qui retombe après 8 s, un délai de 12 s entre deux
-- changements de piste (sauf pour le boss) et un silence déterministe entre deux pistes d'exploration.
--
-- Priorité des états, de la plus forte à la plus faible : menu, victoire, boss, combat, grotte, ville,
-- nuit, exploration. Le contrôleur (MusicController) fournit le contexte et joue les pistes ; ce module
-- ne touche à aucun son.

local MusicData = (require :: any)(
	if game ~= nil
		then game:GetService("ReplicatedStorage")
			:WaitForChild("Shared")
			:WaitForChild("data")
			:WaitForChild("MusicData")
		else "../data/MusicData"
)
local RegionMap = (require :: any)(
	if game ~= nil
		then game:GetService("ReplicatedStorage")
			:WaitForChild("Shared")
			:WaitForChild("data")
			:WaitForChild("RegionMap")
		else "../data/RegionMap"
)
local Seeded = (require :: any)(
	if game ~= nil
		then game:GetService("ReplicatedStorage")
			:WaitForChild("Shared")
			:WaitForChild("logic")
			:WaitForChild("Seeded")
		else "./Seeded"
)

export type Context = {
	-- Horloge en secondes (déjà ramenée à un temps continu, comme os.clock ou l'heure serveur).
	now: number,
	menu: boolean,
	victory: boolean,
	boss: boolean,
	-- Monstre hostile à moins de 40 studs, ou action de combat constatée ce tick.
	combat: boolean,
	inCave: boolean,
	inTown: boolean,
	night: boolean,
	-- Identifiant de région (ContinentData.regions) ; nil hors continent.
	region: string?,
}

export type Memory = {
	-- Piste en cours, nil tant qu'aucune n'a été lancée.
	track: string?,
	-- État réellement joué (pas forcément celui du contexte quand un changement est retenu).
	state: string,
	-- Instant du dernier changement de piste.
	switchedAt: number,
	-- Dernier instant où le combat a été constaté ; -inf si jamais.
	lastCombatAt: number,
	-- Nombre de changements de piste, source du silence déterministe.
	changes: number,
}

export type Decision = {
	state: string,
	-- Toujours une clé de MusicData.tracks. Le contrôleur ignore la piste si son assetId est nil.
	trackKey: string,
	-- Fondu d'entrée de la piste retenue, en secondes.
	fadeIn: number,
	-- Fondu de sortie de la piste qui se termine (ou de la piste retenue si rien ne jouait).
	fadeOut: number,
	volume: number,
	loop: boolean,
	-- Silence avant de lancer la piste, en secondes ; 0 sauf entre deux pistes d'exploration.
	startAfter: number,
}

local MusicDirector = {}

local TIMING = MusicData.timing

-- Un instant invalide (NaN, infini, absent) ramène à la dernière valeur connue, pour ne rien casser.
local function finiteOr(value: any, fallback: number): number
	if type(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
		return fallback
	end
	return value
end

-- Mémoire initiale : aucune piste, état « menu », jamais de combat.
function MusicDirector.initial(now: number): Memory
	return {
		track = nil,
		state = "menu",
		switchedAt = finiteOr(now, 0) - math.huge,
		lastCombatAt = -math.huge,
		changes = 0,
	}
end

-- Clé de piste d'un état. L'exploration dépend de la région ; une région inconnue prend la piste générique.
function MusicDirector.trackFor(state: string, region: string?): string
	if state == "exploration" then
		-- `region` : une région de l'ancien continent, ou un lieu de la nouvelle carte (voir lieuAt).
		local byRegion = if region
			then MusicData.exploration[region] or MusicData.lieux[region]
			else nil
		return byRegion or MusicData.fallbackExploration
	end
	return MusicData.states[state] or MusicData.fallbackExploration
end

-- Point à soumettre à Spawning.zoneAt pour retrouver la région sous le joueur. Le monde local de la place est le
-- coin de départ du continent, décalé de `start` (ContinentData.start) : on l'y ramène ; sinon la recherche tombe
-- sur la région la plus proche de l'origine du continent (la couronne antique), sans rapport avec la place.
function MusicDirector.regionPoint(
	continent: boolean,
	x: number,
	z: number,
	start: { x: number, z: number }
): (number, number)
	if continent then
		return x, z
	end
	return x + start.x, z + start.z
end

-- Lieu de la nouvelle carte sous le point (x, z) : une des villes qui ont leur clé de piste, sinon « route ».
function MusicDirector.lieuAt(x: number, z: number): string
	for _, town in RegionMap.towns do
		if
			MusicData.lieux[town.id] ~= nil
			and (x - town.x) ^ 2 + (z - town.z) ^ 2 <= town.radius ^ 2
		then
			return town.id
		end
	end
	return "route"
end

-- Vrai dans la Cave qui respire (nouvelle carte).
function MusicDirector.inCave(x: number, z: number): boolean
	return x < MusicData.cave.maxX and z < MusicData.cave.maxZ
end

-- État demandé par le contexte, avant hystérésis. L'ordre est celui de la priorité du module.
-- `combatHeld` est vrai pendant les 8 s qui suivent le dernier combat constaté.
function MusicDirector.rawState(context: Context, combatHeld: boolean): string
	if context.menu then
		return "menu"
	elseif context.victory then
		return "victoire"
	elseif context.boss then
		return "boss"
	elseif combatHeld then
		return "combat"
	elseif context.inCave then
		return "grotte"
	elseif context.inTown then
		return "ville"
	elseif context.night then
		return "nuit"
	end
	return "exploration"
end

-- Silence avant une piste d'exploration : déterministe pour une région et un rang de changement donnés,
-- compris entre silenceMinSeconds et silenceMaxSeconds (bornes incluses).
function MusicDirector.silenceFor(region: string?, changes: number): number
	local rng = Seeded.new(`musique:silence:{region or "aucune"}:{changes}`)
	local span = TIMING.silenceMaxSeconds - TIMING.silenceMinSeconds
	return TIMING.silenceMinSeconds + span * rng()
end

-- Décide de la piste à jouer. Renvoie la décision et la nouvelle mémoire ; `previous` n'est pas modifiée.
function MusicDirector.decide(context: Context, previous: Memory): (Decision, Memory)
	local now = finiteOr(context.now, finiteOr(previous.switchedAt, 0))
	local lastCombatAt = previous.lastCombatAt
	if context.combat then
		lastCombatAt = now
	end
	-- Avec lastCombatAt = -inf, la différence vaut +inf : pas de combat retenu.
	local combatHeld = now - lastCombatAt < TIMING.combatHoldSeconds
	local wanted = MusicDirector.rawState(context, combatHeld)
	local wantedTrack = MusicDirector.trackFor(wanted, context.region)

	local sinceSwitch = now - previous.switchedAt
	local changing = wantedTrack ~= previous.track
	-- Le boss coupe la piste en cours tout de suite ; les autres changements attendent 12 s.
	local holding = changing and wanted ~= "boss" and sinceSwitch < TIMING.switchCooldownSeconds

	local nextMemory: Memory = {
		track = previous.track,
		state = previous.state,
		switchedAt = previous.switchedAt,
		lastCombatAt = lastCombatAt,
		changes = previous.changes,
	}

	if holding then
		-- Changement retenu : la piste en cours continue, et l'état joué ne change pas.
		local keep = previous.track or wantedTrack
		local track = MusicData.tracks[keep]
		return {
			state = previous.state,
			trackKey = keep,
			fadeIn = track.fadeIn,
			fadeOut = track.fadeOut,
			volume = track.volume,
			loop = track.loop,
			startAfter = 0,
		},
			nextMemory
	end

	local incoming = MusicData.tracks[wantedTrack]
	local outgoing = if previous.track then MusicData.tracks[previous.track] else nil
	-- Silence seulement entre deux pistes d'exploration (changement de région), jamais au premier lancement.
	local betweenExplorations = changing
		and previous.track ~= nil
		and previous.state == "exploration"
		and wanted == "exploration"
	local startAfter = if betweenExplorations
		then MusicDirector.silenceFor(context.region, previous.changes + 1)
		else 0

	if changing then
		nextMemory.track = wantedTrack
		nextMemory.switchedAt = now
		nextMemory.changes = previous.changes + 1
	end
	nextMemory.state = wanted

	return {
		state = wanted,
		trackKey = wantedTrack,
		fadeIn = incoming.fadeIn,
		fadeOut = if changing and outgoing then outgoing.fadeOut else incoming.fadeOut,
		volume = incoming.volume,
		loop = incoming.loop,
		startAfter = startAfter,
	},
		nextMemory
end

return MusicDirector
