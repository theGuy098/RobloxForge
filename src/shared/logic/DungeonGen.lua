--!strict
-- Génération des donjons instanciés (logique pure, sans API Roblox, déterministe) : à partir d'une
-- définition de DungeonData, d'une graine et d'une difficulté, produit un plan de salles reliées par
-- des couloirs rectilignes. Le même triplet donne toujours le même plan, sur tous les serveurs et en test.
--
-- Principe de disposition : les salles occupent des cases d'une grille de pas PITCH studs, et chaque
-- couloir relie deux cases voisines. Deux cases voisines ne se chevauchent jamais, car un côté de salle
-- ne dépasse pas MAX_SIDE < PITCH : le plan est sans chevauchement par construction. `validate` le
-- vérifie quand même, géométriquement, pour détecter toute régression future.
--
-- Structure : un chemin principal (entrée, combats, énigme, repos, boss) tracé par une marche aléatoire
-- sans retour sur soi ; des branches qui se terminent toujours par une salle de trésor (seul cul-de-sac
-- autorisé) ; quelques boucles qui relient des salles du chemin principal.

local Seeded = (require :: any)(
	if game ~= nil
		then game:GetService("ReplicatedStorage")
			:WaitForChild("Shared")
			:WaitForChild("logic")
			:WaitForChild("Seeded")
		else "./Seeded"
)
local Bestiary = (require :: any)(
	if game ~= nil
		then game:GetService("ReplicatedStorage")
			:WaitForChild("Shared")
			:WaitForChild("data")
			:WaitForChild("Bestiary")
		else "../data/Bestiary"
)
local DungeonData = (require :: any)(
	if game ~= nil
		then game:GetService("ReplicatedStorage")
			:WaitForChild("Shared")
			:WaitForChild("data")
			:WaitForChild("DungeonData")
		else "../data/DungeonData"
)

export type Monster = { species: string, level: number, elite: boolean, boss: boolean }

export type Room = {
	id: string,
	index: number, -- position dans la liste des salles (1 = entrée)
	kind: string, -- entree, combat, elite, enigme, tresor, repos, boss
	gx: number, -- case de la grille
	gz: number,
	x: number, -- centre de la salle en studs
	z: number,
	w: number, -- côtés en X et en Z
	d: number,
	mainIndex: number?, -- rang sur le chemin principal ; nil pour une branche
	danger: number, -- de 0 (entrée) à 1 (boss), croissant sur le chemin principal
	feature: string?, -- depart, repos, coffre, enigme, boss
	puzzle: string?, -- mécanique d'énigme, pour les salles enigme seulement
	monsters: { Monster },
}

export type Corridor = {
	from: string,
	to: string,
	x1: number,
	z1: number,
	x2: number,
	z2: number,
	width: number,
}

export type Plan = {
	dungeonId: string,
	zone: string,
	difficulty: string,
	seed: string,
	rooms: { Room },
	corridors: { Corridor },
	mainPath: { string },
	entrance: string,
	boss: string,
	bossId: string,
	puzzle: string,
	rewardMul: number,
	levelMin: number,
	levelMax: number, -- borne haute, boss compris (relevée par la difficulté)
	bounds: { minX: number, minZ: number, maxX: number, maxZ: number },
}

type Cell = { gx: number, gz: number }
type Chain = { attach: number, cells: { Cell }, kinds: { string } }
type Layout = { main: { Cell }, chains: { Chain }, loops: { { number } } }

-- Pas de la grille : centre à centre. Une salle de 36 studs laisse 24 studs de couloir au minimum.
local PITCH = 60
local CORRIDOR_WIDTH = 6
local MIN_ROOMS = 7
local MAX_ROOMS = 14
local MAIN_MIN = 5 -- entrée, au moins deux combats, énigme, repos, boss
local MAIN_MAX = 8
local MIN_SIDE = 12 -- côtés de salle acceptés par la validation de la définition
local MAX_SIDE = 36
local BRANCH_MAX_LENGTH = 3
local MAX_LOOPS = 2
local LOOP_CHANCE = 0.5
local ELITE_CHANCE = 0.35
local ELITE_LEVEL_BONUS = 2 -- un élite est plus haut d'autant que ses camarades
local MAX_ATTEMPTS = 80 -- tirages de disposition avant d'abandonner (une graine sur des milliers)
local EPSILON = 0.01

local REQUIRED_TYPES = { "combat", "enigme", "tresor", "repos", "boss" }
local THEMES: { [string]: boolean } =
	{ cave = true, forteresse = true, ruine = true, marais = true, glace = true }
local DIRECTIONS = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }
local FEATURE_OF_KIND: { [string]: string } = {
	entree = "depart",
	repos = "repos",
	tresor = "coffre",
	enigme = "enigme",
	boss = "boss",
}

local DungeonGen = {}

local function cellKey(gx: number, gz: number): string
	return `{gx}:{gz}`
end

local function findZone(zoneId: string): any?
	for _, zone in Bestiary.zones do
		if zone.id == zoneId then
			return zone
		end
	end
	return nil
end

local function findBoss(zone: any, bossId: string): any?
	for _, boss in zone.bosses or {} do
		if boss.id == bossId then
			return boss
		end
	end
	return nil
end

local function hasType(def: any, kind: string): boolean
	for _, candidate in def.roomTypes do
		if candidate == kind then
			return true
		end
	end
	return false
end

-- Liste des problèmes de la définition (vide si elle est utilisable).
function DungeonGen.validateDefinition(def: any): { string }
	local problems: { string } = {}
	local function bad(message: string)
		table.insert(problems, message)
	end
	if type(def) ~= "table" then
		return { "définition de donjon absente" }
	end
	if type(def.id) ~= "string" or def.id == "" then
		bad("donjon : identifiant manquant")
		return problems
	end
	if type(def.name) ~= "string" or def.name == "" then
		bad(`{def.id} : nom manquant`)
	end
	if type(def.roomTypes) ~= "table" then
		bad(`{def.id} : liste des types de salles absente`)
		return problems
	end
	if not THEMES[def.theme] then
		bad(`{def.id} : thème inconnu {tostring(def.theme)}`)
	end
	local zone = findZone(def.zone)
	if zone == nil then
		bad(`{def.id} : zone inconnue {tostring(def.zone)}`)
		return problems
	end
	if
		type(def.levelMin) ~= "number"
		or type(def.levelMax) ~= "number"
		or def.levelMin > def.levelMax
		or def.levelMin < zone.minLevel
		or def.levelMax > zone.maxLevel
	then
		bad(`{def.id} : niveaux hors de la zone {zone.id}`)
	end
	local size = def.roomSize
	if type(size) ~= "table" or type(size.min) ~= "number" or type(size.max) ~= "number" then
		bad(`{def.id} : tailles de salles manquantes`)
	elseif size.min < MIN_SIDE or size.max > MAX_SIDE or size.min > size.max then
		bad(`{def.id} : tailles de salles hors de [{MIN_SIDE} ; {MAX_SIDE}]`)
	end
	for _, kind in REQUIRED_TYPES do
		if not hasType(def, kind) then
			bad(`{def.id} : type de salle requis absent ({kind})`)
		end
	end
	for _, kind in def.roomTypes do
		if table.find(DungeonData.roomTypes, kind) == nil then
			bad(`{def.id} : type de salle inconnu ({tostring(kind)})`)
		end
	end
	if DungeonData.puzzles[def.puzzle] == nil then
		bad(`{def.id} : énigme inconnue {tostring(def.puzzle)}`)
	end
	if def.boss == nil or findBoss(zone, def.boss.id) == nil then
		bad(`{def.id} : boss absent de la zone {zone.id}`)
	end
	if
		def.playersMin == nil
		or def.playersMin < 1
		or def.playersMax > 5
		or def.playersMin > def.playersMax
	then
		bad(`{def.id} : taille de groupe hors de 1 à 5 joueurs`)
	end
	local target = def.targetMinutes
	if target == nil or target.min < 15 or target.max > 35 or target.min > target.max then
		bad(`{def.id} : durée cible hors de 15 à 35 minutes`)
	end
	for _, difficulty in { "normal", "heroique" } do
		local table_ = if def.loot then def.loot[difficulty] else nil
		if table_ == nil or #table_ == 0 then
			bad(`{def.id} : butin « {difficulty} » absent`)
		else
			for _, entry in table_ do
				if type(entry.material) ~= "string" or entry.material == "" then
					bad(`{def.id} : matériau de butin manquant`)
				end
				if entry.chance == nil or entry.chance <= 0 or entry.chance > 1 then
					bad(`{def.id} : chance de butin hors de ]0 ; 1]`)
				end
				if
					entry.min == nil
					or entry.max == nil
					or entry.min < 1
					or entry.max < entry.min
				then
					bad(`{def.id} : quantité de butin invalide`)
				end
			end
		end
	end
	return problems
end

-- Espèces normales de la zone (boss exclus) et leur poids total.
local function speciesOf(zone: any): ({ any }, number)
	local total = 0
	for _, species in zone.species do
		total += species.weight
	end
	return zone.species, total
end

-- Tire une espèce au poids. Le dernier élément rattrape les arrondis flottants.
local function pickSpecies(rng: () -> number, list: { any }, total: number): string
	local at = rng() * total
	for _, species in list do
		at -= species.weight
		if at < 0 then
			return species.id
		end
	end
	return list[#list].id
end

local function freeNeighbour(occupied: { [string]: boolean }, cell: Cell, rng: () -> number): Cell?
	local options: { Cell } = {}
	for _, dir in DIRECTIONS do
		local gx, gz = cell.gx + dir[1], cell.gz + dir[2]
		if not occupied[cellKey(gx, gz)] then
			table.insert(options, { gx = gx, gz = gz })
		end
	end
	if #options == 0 then
		return nil
	end
	return options[math.floor(rng() * #options) + 1]
end

-- Un tirage de disposition : chemin principal, branches et boucles. nil si une marche se coince.
local function tryLayout(rng: () -> number, mainCount: number, branchCount: number): Layout?
	local occupied: { [string]: boolean } = {}
	local main: { Cell } = {}
	local function place(cell: Cell)
		occupied[cellKey(cell.gx, cell.gz)] = true
	end

	local start: Cell = { gx = 0, gz = 0 }
	place(start)
	table.insert(main, start)
	for _ = 2, mainCount do
		local nextCell = freeNeighbour(occupied, main[#main], rng)
		if nextCell == nil then
			return nil
		end
		place(nextCell)
		table.insert(main, nextCell)
	end

	-- Branches : chaînes qui partent d'une salle intermédiaire et finissent par un trésor.
	local chains: { Chain } = {}
	local remaining = branchCount
	while remaining > 0 do
		local length = math.min(remaining, 1 + math.floor(rng() * BRANCH_MAX_LENGTH))
		-- Rang principal 2 à mainCount - 1 : jamais l'entrée ni le boss.
		local attach = 2 + math.floor(rng() * (mainCount - 2))
		local chain: Chain = { attach = attach, cells = {}, kinds = {} }
		local previous = main[attach]
		for step = 1, length do
			local nextCell = freeNeighbour(occupied, previous, rng)
			if nextCell == nil then
				return nil
			end
			place(nextCell)
			table.insert(chain.cells, nextCell)
			if step == length then
				table.insert(chain.kinds, "tresor")
			elseif rng() < 0.5 then
				table.insert(chain.kinds, "enigme")
			else
				table.insert(chain.kinds, "combat")
			end
			previous = nextCell
		end
		table.insert(chains, chain)
		remaining -= length
	end

	-- Boucles : raccourcis entre deux salles voisines du chemin principal, éloignées d'au moins trois rangs.
	local loops: { { number } } = {}
	for i = 1, mainCount do
		for j = i + 3, mainCount do
			local a, b = main[i], main[j]
			if math.abs(a.gx - b.gx) + math.abs(a.gz - b.gz) == 1 and #loops < MAX_LOOPS then
				if rng() < LOOP_CHANCE then
					table.insert(loops, { i, j })
				end
			end
		end
	end
	return { main = main, chains = chains, loops = loops }
end

-- Segment de couloir entre deux salles voisines, du bord de l'une au bord de l'autre, sur leur axe commun.
local function corridorBetween(a: Room, b: Room): Corridor
	if a.gz == b.gz then
		local s = if b.gx > a.gx then 1 else -1
		return {
			from = a.id,
			to = b.id,
			x1 = a.x + s * a.w / 2,
			z1 = a.z,
			x2 = b.x - s * b.w / 2,
			z2 = b.z,
			width = CORRIDOR_WIDTH,
		}
	end
	local s = if b.gz > a.gz then 1 else -1
	return {
		from = a.id,
		to = b.id,
		x1 = a.x,
		z1 = a.z + s * a.d / 2,
		x2 = b.x,
		z2 = b.z - s * b.d / 2,
		width = CORRIDOR_WIDTH,
	}
end

local function insideRoom(room: any, x: number, z: number): boolean
	return math.abs(x - room.x) <= room.w / 2 + EPSILON
		and math.abs(z - room.z) <= room.d / 2 + EPSILON
end

-- Vrai si le couloir (avec sa largeur) traverse l'intérieur de la salle.
local function corridorCrosses(corridor: Corridor, room: any): boolean
	local half = corridor.width / 2
	local minX, maxX = math.min(corridor.x1, corridor.x2), math.max(corridor.x1, corridor.x2)
	local minZ, maxZ = math.min(corridor.z1, corridor.z2), math.max(corridor.z1, corridor.z2)
	if corridor.z1 == corridor.z2 then
		minZ, maxZ = minZ - half, maxZ + half
	else
		minX, maxX = minX - half, maxX + half
	end
	return minX < room.x + room.w / 2
		and maxX > room.x - room.w / 2
		and minZ < room.z + room.d / 2
		and maxZ > room.z - room.d / 2
end

-- Génère le plan d'un donjon. Renvoie le plan, ou nil et la raison.
function DungeonGen.generate(def: any, seed: string | number, difficulty: string): (Plan?, string?)
	local problems = DungeonGen.validateDefinition(def)
	if #problems > 0 then
		return nil, problems[1]
	end
	local diff = DungeonData.difficulties[difficulty]
	if diff == nil then
		return nil, `difficulté inconnue : {tostring(difficulty)}`
	end
	local zone = findZone(def.zone)
	local species, totalWeight = speciesOf(zone)

	-- Une graine par donjon, difficulté et valeur : deux donjons ne partagent jamais leur plan.
	local rng = Seeded.new(`donjon:{def.id}:{tostring(seed)}:{difficulty}`)
	local roomCount = MIN_ROOMS + math.floor(rng() * (MAX_ROOMS - MIN_ROOMS + 1))
	local mainCount = math.min(roomCount, MAIN_MIN + math.floor(rng() * (MAIN_MAX - MAIN_MIN + 1)))

	local layout: Layout? = nil
	for _ = 1, MAX_ATTEMPTS do
		layout = tryLayout(rng, mainCount, roomCount - mainCount)
		if layout then
			break
		end
	end
	if layout == nil then
		return nil, "disposition impossible pour cette graine"
	end

	-- Types des salles du chemin principal : entrée, repos juste avant le boss, énigme au milieu,
	-- élites parmi les combats si le donjon les autorise.
	local available: { [string]: boolean } = {}
	for _, kind in def.roomTypes do
		available[kind] = true
	end
	local mainKinds: { string } = { "entree" }
	for i = 2, mainCount - 2 do
		mainKinds[i] = "combat"
	end
	mainKinds[mainCount - 1] = "repos"
	mainKinds[mainCount] = "boss"
	local puzzleAt = 2 + math.floor(rng() * (mainCount - 3))
	mainKinds[puzzleAt] = "enigme"
	for i = 2, mainCount - 2 do
		if i ~= puzzleAt and available.elite and rng() < ELITE_CHANCE then
			mainKinds[i] = "elite"
		end
	end

	local function levelAt(danger: number, extra: number): number
		local span = def.levelMax - def.levelMin
		local base = math.floor(def.levelMin + span * danger + 0.5)
		return math.clamp(
			base + diff.levelBonus + extra,
			def.levelMin,
			def.levelMax + diff.levelBonus
		)
	end

	local function roomSide(): number
		return math.floor(def.roomSize.min + rng() * (def.roomSize.max - def.roomSize.min + 1))
	end

	local function monstersFor(kind: string, danger: number): { Monster }
		if kind == "boss" then
			-- Le boss est une entité unique : aucun tirage, niveau au maximum du donjon.
			return { { species = def.boss.id, level = levelAt(1, 0), elite = true, boss = true } }
		end
		local rule = DungeonData.roomRules[kind]
		local bonus = if kind == "combat"
				or kind == "elite"
				or kind == "enigme"
			then diff.monsterBonus
			else 0
		local count = rule.min + math.floor(rng() * (rule.max - rule.min + 1)) + bonus
		local list: { Monster } = {}
		for k = 1, count do
			local elite = kind == "elite" and k == 1
			local extra = if elite then ELITE_LEVEL_BONUS else 0
			table.insert(list, {
				species = pickSpecies(rng, species, totalWeight),
				level = levelAt(danger, extra),
				elite = elite,
				boss = false,
			})
		end
		return list
	end

	local rooms: { Room } = {}
	local indexOf: { [string]: number } = {}
	local function makeRoom(kind: string, cell: Cell, mainIndex: number?, danger: number): number
		local index = #rooms + 1
		local w = roomSide()
		local d = roomSide()
		local monsters = monstersFor(kind, danger)
		local room: Room = {
			id = `salle_{index}`,
			index = index,
			kind = kind,
			gx = cell.gx,
			gz = cell.gz,
			x = cell.gx * PITCH,
			z = cell.gz * PITCH,
			w = w,
			d = d,
			mainIndex = mainIndex,
			danger = danger,
			feature = FEATURE_OF_KIND[kind],
			puzzle = if kind == "enigme" then def.puzzle else nil,
			monsters = monsters,
		}
		table.insert(rooms, room)
		indexOf[cellKey(cell.gx, cell.gz)] = index
		return index
	end

	local mainIds: { string } = {}
	for i, cell in layout.main do
		local danger = (i - 1) / (mainCount - 1)
		makeRoom(mainKinds[i], cell, i, danger)
		table.insert(mainIds, rooms[#rooms].id)
	end
	for _, chain in layout.chains do
		local danger = (chain.attach - 1) / (mainCount - 1)
		for k, cell in chain.cells do
			makeRoom(chain.kinds[k], cell, nil, danger)
		end
	end

	-- Couloirs : chemin principal, branches (salles de la chaîne reliées à leur point d'attache),
	-- puis boucles. Les salles du chemin principal ont pour index leur rang (elles sont créées en premier).
	local pairs_: { { number } } = {}
	for i = 1, mainCount - 1 do
		table.insert(pairs_, { i, i + 1 })
	end
	for _, chain in layout.chains do
		local previous = chain.attach
		for _, cell in chain.cells do
			local index = indexOf[cellKey(cell.gx, cell.gz)]
			table.insert(pairs_, { previous, index })
			previous = index
		end
	end
	for _, loop in layout.loops do
		table.insert(pairs_, { loop[1], loop[2] })
	end
	local corridors: { Corridor } = {}
	for _, pair in pairs_ do
		table.insert(corridors, corridorBetween(rooms[pair[1]], rooms[pair[2]]))
	end

	local bounds = { minX = math.huge, minZ = math.huge, maxX = -math.huge, maxZ = -math.huge }
	for _, room in rooms do
		bounds.minX = math.min(bounds.minX, room.x - room.w / 2)
		bounds.maxX = math.max(bounds.maxX, room.x + room.w / 2)
		bounds.minZ = math.min(bounds.minZ, room.z - room.d / 2)
		bounds.maxZ = math.max(bounds.maxZ, room.z + room.d / 2)
	end

	local plan: Plan = {
		dungeonId = def.id,
		zone = def.zone,
		difficulty = difficulty,
		seed = tostring(seed),
		rooms = rooms,
		corridors = corridors,
		mainPath = mainIds,
		entrance = rooms[1].id,
		boss = mainIds[mainCount],
		bossId = def.boss.id,
		puzzle = def.puzzle,
		rewardMul = diff.rewardMul,
		levelMin = def.levelMin,
		levelMax = def.levelMax + diff.levelBonus,
		bounds = bounds,
	}
	return plan, nil
end

-- Problèmes du plan (liste vide si tout est valide) : taille, chevauchements, couloirs, connexité,
-- boss atteignable, culs-de-sac, repos avant le boss, salles non vides, monstres, difficulté.
function DungeonGen.validate(plan: any): { string }
	local problems: { string } = {}
	local function bad(message: string)
		table.insert(problems, message)
	end
	if type(plan) ~= "table" or type(plan.rooms) ~= "table" then
		return { "plan absent" }
	end
	local rooms: { any } = plan.rooms
	local count = #rooms
	if count < MIN_ROOMS or count > MAX_ROOMS then
		bad(`{count} salles, hors de [{MIN_ROOMS} ; {MAX_ROOMS}]`)
	end

	local byId: { [string]: any } = {}
	for i, room in rooms do
		if byId[room.id] ~= nil then
			bad(`identifiant de salle en double : {room.id}`)
		end
		byId[room.id] = room
		if room.index ~= i then
			bad(`{room.id} : index incohérent`)
		end
		if room.w < MIN_SIDE or room.w > MAX_SIDE or room.d < MIN_SIDE or room.d > MAX_SIDE then
			bad(`{room.id} : taille hors de [{MIN_SIDE} ; {MAX_SIDE}]`)
		end
	end

	-- Aucune salle ne chevauche une autre (intérieurs).
	for i = 1, count do
		for j = i + 1, count do
			local a, b = rooms[i], rooms[j]
			if
				math.abs(a.x - b.x) < (a.w + b.w) / 2 - EPSILON
				and math.abs(a.z - b.z) < (a.d + b.d) / 2 - EPSILON
			then
				bad(`salles {a.id} et {b.id} se chevauchent`)
			end
		end
	end

	-- Couloirs : entre salles voisines, rectilignes, accrochés aux bons bords, sans traverser une autre salle.
	local adjacency: { [string]: { string } } = {}
	for _, room in rooms do
		adjacency[room.id] = {}
	end
	for _, corridor in plan.corridors or {} do
		local a, b = byId[corridor.from], byId[corridor.to]
		if a == nil or b == nil then
			bad("couloir vers une salle inconnue")
		else
			if math.abs(a.gx - b.gx) + math.abs(a.gz - b.gz) ~= 1 then
				bad(`couloir {a.id}-{b.id} entre salles non voisines`)
			end
			if corridor.x1 ~= corridor.x2 and corridor.z1 ~= corridor.z2 then
				bad(`couloir {a.id}-{b.id} non rectiligne`)
			end
			if
				not insideRoom(a, corridor.x1, corridor.z1)
				or not insideRoom(b, corridor.x2, corridor.z2)
			then
				bad(`couloir {a.id}-{b.id} ne part pas des bords des salles`)
			end
			for _, room in rooms do
				if room ~= a and room ~= b and corridorCrosses(corridor, room) then
					bad(`couloir {a.id}-{b.id} traverse {room.id}`)
				end
			end
			table.insert(adjacency[a.id], b.id)
			table.insert(adjacency[b.id], a.id)
		end
	end

	local entrance = plan.entrance
	local function reachableFrom(start: string): { [string]: boolean }
		local reached: { [string]: boolean } = { [start] = true }
		local queue = { start }
		local head = 1
		while head <= #queue do
			local neighbours: { string } = adjacency[queue[head]] or {}
			for _, neighbour in neighbours do
				if not reached[neighbour] then
					reached[neighbour] = true
					table.insert(queue, neighbour)
				end
			end
			head += 1
		end
		return reached
	end
	local reached = reachableFrom(entrance)
	for _, room in rooms do
		if not reached[room.id] then
			bad(`{room.id} inaccessible depuis l'entrée`)
		end
		-- Un cul-de-sac n'est admis que pour un trésor, ou pour le boss qui clôt le donjon.
		local deadEndOk = room.kind == "tresor" or room.kind == "boss"
		if room.id ~= entrance and #adjacency[room.id] == 1 and not deadEndOk then
			bad(`{room.id} : cul-de-sac inutile ({room.kind})`)
		end
	end

	-- Chemin principal : suite de salles reliées deux à deux, finissant par le boss.
	local mainPath: { string } = plan.mainPath or {}
	for i = 1, #mainPath - 1 do
		local a, b = mainPath[i], mainPath[i + 1]
		if not table.find(adjacency[a] or {}, b) then
			bad(`chemin principal coupé entre {a} et {b}`)
		end
	end
	if #mainPath == 0 or mainPath[#mainPath] ~= plan.boss then
		bad("le chemin principal ne finit pas au boss")
	elseif not reached[plan.boss] then
		bad("boss inatteignable")
	end
	local lastDanger = -math.huge
	local restBeforeBoss = false
	for i, id in mainPath do
		local room = byId[id]
		if room == nil then
			bad(`salle du chemin principal inconnue : {id}`)
			continue
		end
		if room.danger < lastDanger then
			bad(`difficulté décroissante au rang {i}`)
		end
		lastDanger = room.danger
		if room.feature == "repos" and i < #mainPath then
			restBeforeBoss = true
		end
	end
	if not restBeforeBoss then
		bad("aucune salle de repos avant le boss")
	end

	-- Contenu : chaque salle a des monstres ou une fonction ; les effectifs suivent les règles du donjon.
	local data = DungeonData
	local diff = data.difficulties[plan.difficulty]
	local zone = nil
	for _, candidate in Bestiary.zones do
		if candidate.id == plan.zone then
			zone = candidate
		end
	end
	if diff == nil then
		bad(`difficulté inconnue : {tostring(plan.difficulty)}`)
	end
	if zone == nil then
		bad(`zone inconnue : {tostring(plan.zone)}`)
	end
	for _, room in rooms do
		local rule = data.roomRules[room.kind]
		if rule == nil then
			bad(`{room.id} : type de salle inconnu ({tostring(room.kind)})`)
			continue
		end
		local bonus = if room.kind == "combat"
				or room.kind == "elite"
				or room.kind == "enigme"
			then (diff and diff.monsterBonus) or 0
			else 0
		local n = #room.monsters
		if n == 0 and room.feature == nil then
			bad(`{room.id} : salle vide`)
		end
		if n < rule.min or n > rule.max + bonus then
			bad(`{room.id} : {n} monstres hors des bornes du type {room.kind}`)
		end
		for _, monster in room.monsters do
			if monster.boss then
				if monster.species ~= plan.bossId then
					bad(`{room.id} : boss inattendu {tostring(monster.species)}`)
				end
			elseif zone ~= nil then
				local known = false
				for _, species in zone.species do
					if species.id == monster.species then
						known = true
					end
				end
				if not known then
					bad(`{room.id} : espèce {tostring(monster.species)} absente de la zone`)
				end
			end
			if diff ~= nil and (monster.level < plan.levelMin or monster.level > plan.levelMax) then
				bad(
					`{room.id} : niveau {monster.level} hors de [{plan.levelMin} ; {plan.levelMax}]`
				)
			end
		end
	end
	return problems
end

return DungeonGen
