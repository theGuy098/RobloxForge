--!strict
-- Trajectoires de caméra pures : des points clés `{ t, pos, look, fov }` reliés par une spline
-- Catmull-Rom (position, cible et champ de vision), avec une courbe d'accélération par segment.
-- Aucun appel Roblox : les vecteurs sont des tables `{ x, y, z }`, les durées en secondes, les
-- distances en studs. Le client convertit le résultat en CFrame et en FieldOfView.
--
-- Chaque point clé peut porter :
--   ease : courbe du segment qui part de ce point ("linear" par défaut, "easeInOut", "easeOut")
--   cut  : vrai si la caméra saute ici (nouveau plan). Le segment qui mène à ce point est alors
--          tenu sur son point de départ : aucun balayage, et la continuité n'est pas exigée.

export type Vec = { x: number, y: number, z: number }

export type Key = {
	t: number,
	pos: Vec,
	look: Vec,
	fov: number,
	ease: string?,
	cut: boolean?,
}

export type Path = { Key }

export type Frame = { pos: Vec, look: Vec, fov: number }

local CameraPath = {}

-- Bornes du champ de vision (degrés) : au-dessous, l'image se déforme ; au-dessus, c'est l'effet « fisheye ».
local FOV_MIN = 20
local FOV_MAX = 100

-- Saut de position toléré entre deux points consécutifs sans `cut` (studs). Au-delà, la
-- caméra traverserait le monde : il faut le marquer comme plan coupé.
local MAX_JUMP = 400

-- Distance minimale entre la caméra et sa cible : en dessous, le look-at n'a pas de sens.
local MIN_LOOK_DISTANCE = 0.01

-- Nombre de pas utilisés pour mesurer la longueur d'un segment courbe.
local LENGTH_STEPS = 32

local function linear(u: number): number
	return u
end

-- Accélération douce au départ et à l'arrivée (cubique).
local function easeInOut(u: number): number
	if u < 0.5 then
		return 4 * u * u * u
	end
	local v = -2 * u + 2
	return 1 - v * v * v / 2
end

-- Départ franc, arrivée douce : pour un mouvement qui se pose.
local function easeOut(u: number): number
	local v = 1 - u
	return 1 - v * v * v
end

local EASES: { [string]: (number) -> number } = {
	linear = linear,
	easeInOut = easeInOut,
	easeOut = easeOut,
}

local function isFinite(value: any): boolean
	return type(value) == "number" and value == value and value > -math.huge and value < math.huge
end

local function isVec(value: any): boolean
	return type(value) == "table" and isFinite(value.x) and isFinite(value.y) and isFinite(value.z)
end

local function copyVec(v: Vec): Vec
	return { x = v.x, y = v.y, z = v.z }
end

local function distance(a: Vec, b: Vec): number
	local dx, dy, dz = a.x - b.x, a.y - b.y, a.z - b.z
	return math.sqrt(dx * dx + dy * dy + dz * dz)
end

-- Catmull-Rom uniforme sur un composant : passe exactement par p1 (u = 0) et p2 (u = 1).
local function catmull(p0: number, p1: number, p2: number, p3: number, u: number): number
	local u2 = u * u
	local u3 = u2 * u
	return 0.5
		* (
			2 * p1
			+ (-p0 + p2) * u
			+ (2 * p0 - 5 * p1 + 4 * p2 - p3) * u2
			+ (-p0 + 3 * p1 - 3 * p2 + p3) * u3
		)
end

local function catmullVec(p0: Vec, p1: Vec, p2: Vec, p3: Vec, u: number): Vec
	return {
		x = catmull(p0.x, p1.x, p2.x, p3.x, u),
		y = catmull(p0.y, p1.y, p2.y, p3.y, u),
		z = catmull(p0.z, p1.z, p2.z, p3.z, u),
	}
end

local function frameOf(key: Key): Frame
	return { pos = copyVec(key.pos), look = copyVec(key.look), fov = key.fov }
end

-- Point fantôme symétrique de `q` par rapport à `p` : prolonge la trajectoire en ligne droite au
-- bord d'un segment sans voisin utilisable. Un segment isolé reste ainsi exactement rectiligne
-- (une copie du point, au contraire, le courberait en S).
local function reflect(p: Vec, q: Vec): Vec
	return { x = 2 * p.x - q.x, y = 2 * p.y - q.y, z = 2 * p.z - q.z }
end

-- Quatre points de contrôle de la spline pour le segment i -> i+1, pour position (`field` = "pos")
-- ou cible ("look"). Un point coupé ne sert pas de tangente à son voisin : on prolonge alors le
-- segment par réflexion, pour ne pas tirer la courbe vers l'ancien plan.
local function controlPoints(path: Path, i: number, field: string): (Vec, Vec, Vec, Vec)
	local p1: Vec = (path[i] :: any)[field]
	local p2: Vec = (path[i + 1] :: any)[field]
	local p0: Vec = if i > 1 and not path[i].cut
		then (path[i - 1] :: any)[field]
		else reflect(p1, p2)
	local p3: Vec = if i + 2 <= #path and not path[i + 2].cut
		then (path[i + 2] :: any)[field]
		else reflect(p2, p1)
	return p0, p1, p2, p3
end

-- Position, cible et champ de vision à l'instant `t` (secondes). Avant le premier point ou après
-- le dernier, la caméra reste sur la borne. Un temps non numérique revient au premier point.
function CameraPath.sample(path: Path, t: number): Frame
	local n = #path
	if t ~= t or t <= path[1].t then
		return frameOf(path[1])
	end
	if t >= path[n].t then
		return frameOf(path[n])
	end

	local i = 1
	while i < n - 1 and t >= path[i + 1].t do
		i += 1
	end
	local a = path[i]
	local b = path[i + 1]
	if b.cut or b.t <= a.t then
		return frameOf(a)
	end

	local u = (t - a.t) / (b.t - a.t)
	local eased = EASES[a.ease or "linear"](u)
	local p0, p1, p2, p3 = controlPoints(path, i, "pos")
	local l0, l1, l2, l3 = controlPoints(path, i, "look")
	return {
		pos = catmullVec(p0, p1, p2, p3, eased),
		look = catmullVec(l0, l1, l2, l3, eased),
		fov = a.fov + (b.fov - a.fov) * eased,
	}
end

-- Durée totale de la trajectoire (temps du dernier point clé, premier point à t = 0).
function CameraPath.duration(path: Path): number
	return path[#path].t
end

-- Longueur parcourue par la caméra (studs), en ignorant les sauts de plan.
function CameraPath.length(path: Path): number
	local total = 0
	for i = 1, #path - 1 do
		local b = path[i + 1]
		local a = path[i]
		if not b.cut and b.t > a.t then
			local previous = CameraPath.sample(path, a.t).pos
			for step = 1, LENGTH_STEPS do
				local t = a.t + (b.t - a.t) * step / LENGTH_STEPS
				local current = CameraPath.sample(path, t).pos
				total += distance(previous, current)
				previous = current
			end
		end
	end
	return total
end

-- Vrai ou faux, et la raison en français si la trajectoire ne peut pas être jouée telle quelle.
function CameraPath.validate(path: any): (boolean, string?)
	if type(path) ~= "table" or #path < 2 then
		return false, "une trajectoire doit compter au moins deux points clés"
	end
	for i, key in path do
		if type(key) ~= "table" then
			return false, `point {i} : n'est pas une table`
		end
		if not isFinite(key.t) then
			return false, `point {i} : temps invalide`
		end
		if not isVec(key.pos) or not isVec(key.look) then
			return false, `point {i} : position ou cible invalide`
		end
		if not isFinite(key.fov) or key.fov < FOV_MIN or key.fov > FOV_MAX then
			return false, `point {i} : champ de vision hors de {FOV_MIN}-{FOV_MAX}`
		end
		if key.ease ~= nil and EASES[key.ease] == nil then
			return false, `point {i} : courbe « {tostring(key.ease)} » inconnue`
		end
		if key.cut ~= nil and type(key.cut) ~= "boolean" then
			return false, `point {i} : cut doit être un booléen`
		end
		if distance(key.pos, key.look) < MIN_LOOK_DISTANCE then
			return false, `point {i} : cible confondue avec la caméra`
		end
		if i > 1 and key.t <= path[i - 1].t then
			return false, `point {i} : le temps doit croître strictement`
		end
		if i > 1 and not key.cut then
			local jump = distance(path[i - 1].pos, key.pos)
			if jump > MAX_JUMP then
				return false,
					`saut de {math.floor(jump)} studs entre les points {i - 1} et {i} (maximum {MAX_JUMP}, ou cut = true)`
			end
		end
	end
	if path[1].t ~= 0 then
		return false, "le premier point doit être à t = 0"
	end
	return true
end

-- Place une trajectoire écrite autour de l'origine (sujet en 0, 0, 0 face à -Z) dans le monde.
-- `yaw` en degrés, rotation autour de Y dans le sens de CFrame.Angles(0, yaw, 0).
-- Retourne une nouvelle trajectoire ; l'originale n'est jamais modifiée.
function CameraPath.relativeTo(path: Path, origin: Vec, yaw: number): Path
	local radians = math.rad(yaw)
	local c, s = math.cos(radians), math.sin(radians)

	local function place(v: Vec): Vec
		return {
			x = origin.x + v.x * c + v.z * s,
			y = origin.y + v.y,
			z = origin.z - v.x * s + v.z * c,
		}
	end

	local result: Path = {}
	for _, key in path do
		table.insert(result, {
			t = key.t,
			pos = place(key.pos),
			look = place(key.look),
			fov = key.fov,
			ease = key.ease,
			cut = key.cut,
		})
	end
	return result
end

-- Tronque la trajectoire à l'instant `t` : les points antérieurs sont gardés, et un dernier point
-- est calculé exactement à `t`. Sert à la version courte d'une cinématique.
function CameraPath.trim(path: Path, t: number): Path
	local result: Path = {}
	for _, key in path do
		if key.t < t then
			table.insert(result, {
				t = key.t,
				pos = copyVec(key.pos),
				look = copyVec(key.look),
				fov = key.fov,
				ease = key.ease,
				cut = key.cut,
			})
		end
	end
	local frame = CameraPath.sample(path, t)
	table.insert(result, { t = t, pos = frame.pos, look = frame.look, fov = frame.fov })
	return result
end

return CameraPath
