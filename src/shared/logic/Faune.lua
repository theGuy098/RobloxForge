--!strict
-- Faune sauvage (logique pure, sans API Roblox) : où elle apparaît dans le monde local, en quelle compagnie, et comment
-- elle se comporte (brouter, lever la tête, fuir ; seuls les animaux « qui se défendent » ripostent). Le serveur
-- (WorldService) fournit les mesures (matériau du sol, positions des joueurs, heure du jeu via GameClock) et applique
-- les décisions ; les gestes visibles (brouter, lever la tête, galop de fuite, envol) sont ceux du client
-- (shared/logic/monstres/Gestes, data/monstres/gestes_animaux), déduits du mouvement du Part : rien à envoyer au client.

local Faune = {}

export type Place = { x: number, z: number, radius: number }
export type Species = {
	id: string,
	animal: string,
	weight: number,
	minLevel: number,
	maxLevel: number,
	flying: boolean,
	biomes: { string },
	group: { number },
	defends: boolean,
	run: number,
}
export type Mode = "brouter" | "alerte" | "fuite" | "riposte"

Faune.BIOMES = { "prairie", "lisiere", "rivage", "ciel" }

Faune.config = {
	cell = 120, -- côté d'une case de peuplement, studs
	spawnCells = 1, -- cases remplies autour de chaque joueur (1 = 3 x 3)
	despawnDistance = 420, -- au-delà, la faune d'une case est retirée
	cityMargin = 110, -- distance minimale (au-delà du rayon) d'une ville
	campMargin = 60, -- distance minimale (au-delà du rayon) d'un camp de monstres
	startMargin = 90, -- distance minimale de l'apparition des joueurs
	capBase = 8, -- faune simultanée de base (mobile) ...
	capPerPlayer = 12, -- ... par joueur en plus ...
	capMax = 44, -- ... plafond global du serveur
	candidatesPerCell = 7, -- points tirés par case avant de chercher un biome valable
	groupSpread = 14, -- étalement d'un groupe autour de son point central, studs
	alertRadius = 42, -- un joueur plus près : la tête se lève
	fleeRadius = 24, -- un joueur plus près : l'animal s'enfuit
	fleeRelease = 60, -- distance à laquelle la fuite s'arrête
	fleeMax = 6, -- durée maximale d'une fuite continue, secondes
	provokedFlee = 8, -- durée de fuite d'un animal blessé qui ne se défend pas
	watchRadius = 90, -- le serveur ne regarde que la faune plus proche que ça d'un joueur
	nightRestFactor = 0.5, -- au repos (nuit pour les diurnes), les rayons d'alerte et de fuite sont réduits
	waterProbe = 28, -- distance de sondage de l'eau pour le rivage
}

-- Animaux actifs la nuit, et ceux du crépuscule (actifs à la tombée du jour, de nuit et à l'aube).
local NOCTURNES: { [string]: boolean } = { hibou = true, blaireau = true }
local CREPUSCULAIRES: { [string]: boolean } =
	{ renard = true, loup = true, lynx = true, puma = true }

-- Matériau du sol (Enum.Material.Name) -> biome ; nil : pas de faune (eau, pierre, route, sol nu, neige).
function Faune.materialBiome(material: string, nearWater: boolean): string?
	if material == "Grass" then
		return "prairie"
	elseif material == "LeafyGrass" then
		return "lisiere"
	elseif material == "Sand" and nearWater then
		return "rivage"
	end
	return nil
end

-- Le jour va de 6 h à 20 h ; la nuit de 21 h à 5 h (heure de jeu, GameClock.hour).
local function isNight(hour: number): boolean
	return hour >= 21 or hour < 5
end

local function isDusk(hour: number): boolean
	return (hour >= 5 and hour < 7) or (hour >= 19 and hour < 21)
end

-- Facteur d'activité (0 à 1) d'un animal à une heure donnée : pondère l'apparition et réduit l'alerte au repos.
function Faune.activity(animal: string, hour: number): number
	if NOCTURNES[animal] then
		if isNight(hour) then
			return 1
		end
		return if isDusk(hour) then 0.6 else 0.12
	elseif CREPUSCULAIRES[animal] then
		return if isDusk(hour) or isNight(hour) then 1 else 0.6
	end
	return if isNight(hour) then 0.35 else 1
end

-- Un animal « au repos » (diurne la nuit, nocturne le jour) réagit moins vite.
function Faune.resting(animal: string, hour: number): boolean
	return Faune.activity(animal, hour) < 0.5
end

local function hasBiome(species: Species, biome: string): boolean
	return table.find(species.biomes, biome) ~= nil
end

-- Choix pondéré d'une espèce pour un biome (poids de WildlifeData x activité à l'heure). `roll` dans [0, 1).
-- Les oiseaux du ciel (biome « ciel ») ne se tirent que pour ce biome ; les oiseaux de terre dans leurs biomes.
function Faune.pickSpecies(list: { Species }, biome: string, roll: number, hour: number): Species?
	local total = 0
	local weights: { number } = {}
	for i, species in list do
		local w = 0
		if hasBiome(species, biome) then
			w = species.weight * Faune.activity(species.animal, hour)
		end
		weights[i] = w
		total += w
	end
	if total <= 0 then
		return nil
	end
	local at = roll * total
	for i, species in list do
		at -= weights[i]
		if at < 0 then
			return species
		end
	end
	return nil
end

-- Taille d'un groupe : bornes de l'espèce, `roll` dans [0, 1).
function Faune.groupSize(species: Species, roll: number): number
	local low, high = species.group[1], species.group[2]
	return math.clamp(low + math.floor(roll * (high - low + 1)), low, high)
end

-- Vrai si le point est hors de chaque lieu (rayon + marge).
function Faune.farFrom(x: number, z: number, places: { Place }, margin: number): boolean
	for _, place in places do
		local reach = place.radius + margin
		if (x - place.x) ^ 2 + (z - place.z) ^ 2 < reach ^ 2 then
			return false
		end
	end
	return true
end

-- Plafond global de faune simultanée, pour que le mobile tienne.
function Faune.cap(players: number): number
	local cfg = Faune.config
	return math.min(cfg.capMax, cfg.capBase + cfg.capPerPlayer * math.max(0, players))
end

-- Graine stable d'une case (le même monde donne la même faune).
function Faune.cellSeed(cx: number, cz: number): number
	return (cx * 73856093 + cz * 19349663) % 2147483647
end

-- Décision d'un animal terrestre. `distance` : plus proche joueur (plat), en studs, ou math.huge ; `provoked` :
-- il a été frappé ; `resting` : voir Faune.resting. Ceux qui se défendent ripostent s'ils sont frappés (la poursuite
-- est ensuite menée par MonsterService) ; les autres fuient, quelle que soit la distance, tant que dure leur fuite.
function Faune.decide(species: Species, distance: number, provoked: boolean, resting: boolean): Mode
	if provoked then
		return if species.defends then "riposte" else "fuite"
	end
	local cfg = Faune.config
	local k = if resting then cfg.nightRestFactor else 1
	if species.defends then
		-- Un animal qui se défend ne fuit pas : il lève la tête, mais ne riposte que s'il est frappé.
		return if distance < cfg.alertRadius * k then "alerte" else "brouter"
	end
	if distance < cfg.fleeRadius * k then
		return "fuite"
	elseif distance < cfg.alertRadius * k then
		return "alerte"
	end
	return "brouter"
end

-- Direction de fuite : à l'opposé de la menace la plus proche (vecteur plat normalisé). `attempt` > 0 tourne
-- la direction de 45 degrés, alternativement à droite et à gauche, quand le sol manque (eau, vide, falaise).
function Faune.fleeDirection(
	ax: number,
	az: number,
	threats: { { x: number, z: number } },
	attempt: number
): (number, number)
	local best, bx, bz = math.huge, 0, 0
	for _, threat in threats do
		local dx, dz = ax - threat.x, az - threat.z
		local d = dx * dx + dz * dz
		if d < best then
			best, bx, bz = d, dx, dz
		end
	end
	local length = math.sqrt(bx * bx + bz * bz)
	if length < 1e-6 then
		bx, bz, length = 1, 0, 1
	end
	bx, bz = bx / length, bz / length
	if attempt > 0 then
		local step = math.ceil(attempt / 2) * math.rad(45) * (if attempt % 2 == 1 then 1 else -1)
		local c, s = math.cos(step), math.sin(step)
		bx, bz = bx * c - bz * s, bx * s + bz * c
	end
	return bx, bz
end

-- Nombre maximal d'essais de direction avant de renoncer à fuir ce pas.
Faune.fleeAttempts = 5

-- Position de la case de peuplement contenant (x, z) : (cx, cz).
function Faune.cellOf(x: number, z: number): (number, number)
	local cell = Faune.config.cell
	return math.floor(x / cell), math.floor(z / cell)
end

-- Cases à remplir autour d'un point.
function Faune.cellsAround(x: number, z: number): { { number } }
	local cx, cz = Faune.cellOf(x, z)
	local n = Faune.config.spawnCells
	local cells = {}
	for dx = -n, n do
		for dz = -n, n do
			table.insert(cells, { cx + dx, cz + dz })
		end
	end
	return cells
end

return Faune
