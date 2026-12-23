--!strict
-- Escorte d'histoire : une charrette avance le long d'une route tant que le joueur reste près d'elle. Elle
-- s'arrête s'il s'éloigne, et pendant une embuscade. On ne perd jamais l'escorte : elle attend. Logique pure ;
-- le tracé vient de la carte, les positions et le temps de l'appelant.

export type Point = { x: number, z: number }
export type Path = { points: { Point }, lengths: { number }, total: number }
export type Run = {
	progress: number,
	-- "roule", "attend" (joueur trop loin), "embuscade" ou "arrivee".
	state: string,
	-- Nombre d'embuscades déjà déclenchées, et créatures encore à vaincre dans celle en cours.
	ambushes: number,
	foes: number,
	ambushSince: number,
}

local StoryEscort = {}

-- Vitesse d'une mule chargée, un peu plus vite que la marche (studs par seconde).
StoryEscort.SPEED = 15
-- Rayon dans lequel la charrette continue d'avancer (studs).
StoryEscort.NEAR = 45
-- Parts du trajet où l'on se fait surprendre.
StoryEscort.AMBUSH_AT = { 0.38, 0.72 }
StoryEscort.AMBUSH_FOES = 3
-- Une embuscade ne bloque jamais le voyage : au-delà, les créatures sont parties (secondes).
StoryEscort.AMBUSH_MAX_SECONDS = 90
-- Un battement trop long (serveur ralenti) ne fait pas sauter la charrette.
local MAX_STEP = 2

-- Lit « x,z,altitude,largeur;... » (données de route) ou une liste de points. `from`, `to` : parts du tracé.
function StoryEscort.path(source: any, reversed: boolean?): Path
	local points: { Point } = {}
	if type(source) == "string" then
		for chunk in string.gmatch(source, "[^;]+") do
			local parts = string.split(chunk, ",")
			local x, z = tonumber(parts[1]), tonumber(parts[2])
			if x ~= nil and z ~= nil then
				table.insert(points, { x = x, z = z })
			end
		end
	else
		for _, point in source do
			table.insert(points, { x = point.x, z = point.z })
		end
	end
	if reversed then
		local turned: { Point } = {}
		for i = #points, 1, -1 do
			table.insert(turned, points[i])
		end
		points = turned
	end
	local lengths, total = { 0 }, 0
	for i = 2, #points do
		total += math.sqrt(
			(points[i].x - points[i - 1].x) ^ 2 + (points[i].z - points[i - 1].z) ^ 2
		)
		lengths[i] = total
	end
	return { points = points, lengths = lengths, total = total }
end

function StoryEscort.at(path: Path, progress: number): Point
	local points = path.points
	for i = 2, #points do
		if progress <= path.lengths[i] then
			local span = path.lengths[i] - path.lengths[i - 1]
			local t = if span > 0 then (progress - path.lengths[i - 1]) / span else 1
			return {
				x = points[i - 1].x + (points[i].x - points[i - 1].x) * math.max(0, t),
				z = points[i - 1].z + (points[i].z - points[i - 1].z) * math.max(0, t),
			}
		end
	end
	return points[#points]
end

function StoryEscort.start(): Run
	return { progress = 0, state = "attend", ambushes = 0, foes = 0, ambushSince = 0 }
end

-- Une créature de l'embuscade vient de tomber.
function StoryEscort.foeDown(run: Run, count: number?)
	if run.state == "embuscade" then
		run.foes = math.max(0, run.foes - (count or 1))
	end
end

-- Fait avancer la charrette. `player` : position du joueur, nil s'il est absent ou mort. `canAmbush` : quelqu'un
-- sait faire apparaître les créatures ; sinon le voyage se fait sans embuscade.
-- Renvoie « embuscade » ou « arrivee » quand cela vient d'arriver, sinon nil.
function StoryEscort.tick(
	path: Path,
	run: Run,
	dt: number,
	now: number,
	player: Point?,
	canAmbush: boolean
): string?
	if run.state == "arrivee" then
		return nil
	end
	if run.state == "embuscade" then
		if run.foes > 0 and now - run.ambushSince < StoryEscort.AMBUSH_MAX_SECONDS then
			return nil
		end
		run.foes = 0
	end
	local cart = StoryEscort.at(path, run.progress)
	if
		player == nil or (player.x - cart.x) ^ 2 + (player.z - cart.z) ^ 2 > StoryEscort.NEAR ^ 2
	then
		run.state = "attend"
		return nil
	end
	run.state = "roule"
	run.progress =
		math.min(path.total, run.progress + StoryEscort.SPEED * math.clamp(dt, 0, MAX_STEP))
	if run.progress >= path.total then
		run.state = "arrivee"
		return "arrivee"
	end
	local following = StoryEscort.AMBUSH_AT[run.ambushes + 1]
	if following ~= nil and run.progress >= following * path.total then
		run.ambushes += 1
		if canAmbush then
			run.state = "embuscade"
			run.foes = StoryEscort.AMBUSH_FOES
			run.ambushSince = now
			return "embuscade"
		end
	end
	return nil
end

return StoryEscort
