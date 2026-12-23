--!strict
-- Plan d'une partie de donjon (logique pure, déterministe). Deux sources, un seul format de sortie :
--   build         : fiche avec ses pièces nommées (data/donjons/) ; première visite dans l'ordre du récit, puis
--                   salles tirées au sort entre l'entrée et le boss ;
--   fromGenerated : plan de DungeonGen (grille), pour un donjon sans pièces dessinées.
-- Disposition de `build` : le chemin avance vers +Z, chaque salle centrée sur X = 0 ; les salles facultatives sont sur
-- les côtés. Origine d'une salle : milieu de sa porte d'entrée, au sol.

local function sibling(name: string): any
	return (require :: any)(
		if game ~= nil
			then game:GetService("ReplicatedStorage")
				:WaitForChild("Shared")
				:WaitForChild("logic")
				:WaitForChild(name)
			else `./{name}`
	)
end
local Seeded = sibling("Seeded")

export type Foe = { key: string, species: string, elite: boolean, wave: number }
export type Room = {
	id: string,
	kind: string, -- entree, combat, elite, enigme, tresor, voie, repos, boss
	nameKey: string?,
	piece: string?,
	x: number, -- milieu de la porte d'entrée
	z: number,
	w: number,
	d: number,
	h: number,
	side: number, -- 0 : sur le chemin ; -1 ou 1 : salle facultative ouverte à gauche ou à droite
	from: string?, -- salle à finir avant d'entrer
	required: boolean,
	waves: { { Foe } },
	puzzle: any?,
	way: string?,
	spec: any?,
}
export type Plan = {
	dungeonId: string,
	difficulty: string,
	seed: string,
	story: boolean,
	rooms: { Room },
	byId: { [string]: Room },
	path: { string },
	boss: string,
}

local DungeonRooms = {}

-- Couloir entre deux salles, et entre une salle et sa salle facultative.
local CORRIDOR = 14
DungeonRooms.CORRIDOR = CORRIDOR

-- Ennemis d'une salle : effectif des vagues selon la difficulté et le nombre de joueurs.
function DungeonRooms.waves(
	spec: any,
	extra: number,
	perPlayer: number,
	players: number
): { { Foe } }
	local waves: { { Foe } } = {}
	for index, wave in spec.waves or {} do
		local count = math.floor((wave[2] + extra) * (1 + perPlayer * (players - 1)) + 0.5)
		local foes: { Foe } = {}
		for i = 1, count do
			table.insert(foes, {
				key = `{spec.id}:{index}:{i}`,
				species = wave[1],
				elite = spec.kind == "elite" and index == #spec.waves and i == 1,
				wave = index,
			})
		end
		table.insert(waves, foes)
	end
	return waves
end

-- Suite des salles du chemin principal.
local function pathOf(def: any, story: boolean, rng: () -> number): { string }
	if story or def.replay == nil then
		return table.clone(def.story)
	end
	local replay = def.replay
	local pool = table.clone(replay.pool)
	for i = #pool, 2, -1 do
		local j = math.floor(rng() * i) + 1
		pool[i], pool[j] = pool[j], pool[i]
	end
	local path = table.clone(replay.head)
	for i = 1, math.min(replay.draw, #pool) do
		table.insert(path, pool[i])
		if i == replay.puzzleAfter then
			table.insert(path, replay.puzzle)
		end
	end
	for _, id in replay.tail do
		table.insert(path, id)
	end
	return path
end

function DungeonRooms.build(def: any, seed: string, difficulty: string, story: boolean): Plan
	local rng =
		Seeded.new(`donjon:{def.id}:{seed}:{difficulty}:{if story then "recit" else "suite"}`)
	local path = pathOf(def, story, rng)
	local rooms: { Room } = {}
	local byId: { [string]: Room } = {}
	local function add(id: string, x: number, z: number, side: number, from: string?): Room
		local spec = def.rooms[id]
		local room: Room = {
			id = id,
			kind = spec.kind,
			nameKey = spec.nameKey,
			piece = spec.piece,
			x = x,
			z = z,
			w = spec.w,
			d = spec.d,
			h = spec.h,
			side = side,
			from = from,
			required = side == 0,
			waves = {},
			puzzle = spec.puzzle,
			way = spec.way,
			spec = spec,
		}
		table.insert(rooms, room)
		byId[id] = room
		return room
	end
	local z = 0
	for i, id in path do
		local room = add(id, 0, z, 0, path[i - 1])
		z += room.d + CORRIDOR
	end
	-- Une salle facultative s'ouvre au milieu d'un mur latéral ; un côté chacune, jamais deux du même côté de suite.
	for i, branch in def.branches or {} do
		local host = byId[path[math.min(branch.on, #path - 2)]]
		local side = if i % 2 == 1 then 1 else -1
		local spec = def.rooms[branch.room]
		add(
			branch.room,
			side * (host.w / 2 + CORRIDOR + spec.w / 2),
			host.z + host.d / 2 - spec.d / 2,
			side,
			host.id
		)
	end
	return {
		dungeonId = def.id,
		difficulty = difficulty,
		seed = seed,
		story = story,
		rooms = rooms,
		byId = byId,
		path = path,
		boss = path[#path],
	}
end

-- Plan de DungeonGen au format commun. La dernière salle au trésor devient la salle à voie `way`.
function DungeonRooms.fromGenerated(generated: any, way: string?, height: number?): Plan
	local before: { [string]: string } = {}
	local onPath: { [string]: boolean } = {}
	for i, id in generated.mainPath do
		onPath[id] = true
		if i > 1 then
			before[id] = generated.mainPath[i - 1]
		end
	end
	for _, corridor in generated.corridors do
		if before[corridor.to] == nil and not onPath[corridor.to] then
			before[corridor.to] = corridor.from
		end
	end
	local rooms: { Room } = {}
	local byId: { [string]: Room } = {}
	local lastTreasure: Room? = nil
	for _, source in generated.rooms do
		local foes: { Foe } = {}
		for i, monster in source.monsters do
			if not monster.boss then
				table.insert(foes, {
					key = `{source.id}:1:{i}`,
					species = monster.species,
					elite = monster.elite,
					wave = 1,
				})
			end
		end
		local room: Room = {
			id = source.id,
			kind = source.kind,
			x = source.x,
			z = source.z - source.d / 2,
			w = source.w,
			d = source.d,
			h = height or 16,
			side = if onPath[source.id] then 0 else 1,
			from = before[source.id],
			required = onPath[source.id] == true,
			waves = if #foes > 0 then { foes } else {},
			puzzle = if source.kind == "enigme"
				then { kind = "ordre", keys = { "repere_1", "repere_2", "repere_3" } }
				else nil,
		}
		if room.kind == "tresor" then
			lastTreasure = room
		end
		table.insert(rooms, room)
		byId[room.id] = room
	end
	if lastTreasure ~= nil and way ~= nil then
		lastTreasure.kind = "voie"
		lastTreasure.way = way
	end
	return {
		dungeonId = generated.dungeonId,
		difficulty = generated.difficulty,
		seed = generated.seed,
		story = false,
		rooms = rooms,
		byId = byId,
		path = table.clone(generated.mainPath),
		boss = generated.boss,
	}
end

-- Défauts d'un plan de `build` : chevauchement, salle requise sans suite, boss mal placé.
function DungeonRooms.problems(plan: Plan): { string }
	local problems: { string } = {}
	if plan.byId[plan.boss] == nil or plan.byId[plan.boss].kind ~= "boss" then
		table.insert(problems, "le chemin ne finit pas par un boss")
	end
	local before = plan.path[#plan.path - 1]
	if plan.byId[before] == nil or plan.byId[before].kind ~= "repos" then
		table.insert(problems, "pas de repos avant le boss")
	end
	for i, a in plan.rooms do
		if a.from ~= nil and plan.byId[a.from] == nil then
			table.insert(problems, `{a.id} : salle précédente inconnue`)
		end
		if not a.required and a.id == plan.boss then
			table.insert(problems, "boss facultatif")
		end
		for j = i + 1, #plan.rooms do
			local b = plan.rooms[j]
			if math.abs(a.x - b.x) < (a.w + b.w) / 2 and a.z < b.z + b.d and b.z < a.z + a.d then
				table.insert(problems, `{a.id} et {b.id} se chevauchent`)
			end
		end
	end
	return problems
end

return DungeonRooms
