--!strict
-- Géométrie plane des plans de ville : rectangles orientés, courbes, index spatial. Logique pure.
-- Convention des orientations : celle de CFrame.Angles(0, yaw, 0) ; l'avant d'un bâtiment regarde vers -Z local.

export type Point = { x: number, z: number }
export type Rect = { x: number, z: number, w: number, d: number, yaw: number }
export type Index<T> = {
	ajouter: (x: number, z: number, objet: T) -> (),
	pres: (x: number, z: number, rayon: number, visite: (T) -> boolean?) -> boolean,
}

local VilleGeo = {}

function VilleGeo.dist(ax: number, az: number, bx: number, bz: number): number
	return math.sqrt((ax - bx) ^ 2 + (az - bz) ^ 2)
end

-- Rectangles des éléments conservés (yaw donné en degrés dans les données).
function VilleGeo.rects(fixes: { any }): { Rect }
	local sortie: { Rect } = {}
	for _, f in fixes do
		table.insert(sortie, { x = f.x, z = f.z, w = f.w, d = f.d, yaw = math.rad(f.yaw) })
	end
	return sortie
end

-- Remplissage par voisins d'une grille n x n (clé = i * n + k + 1). `entrer` marque la case et dit si on y entre.
function VilleGeo.inonder(n: number, depart: number, entrer: (number) -> boolean)
	local pile = { depart }
	while #pile > 0 do
		local c = table.remove(pile) :: number
		local i, k = (c - 1) // n, (c - 1) % n
		if i > 0 and entrer(c - n) then
			table.insert(pile, c - n)
		end
		if i < n - 1 and entrer(c + n) then
			table.insert(pile, c + n)
		end
		if k > 0 and entrer(c - 1) then
			table.insert(pile, c - 1)
		end
		if k < n - 1 and entrer(c + 1) then
			table.insert(pile, c + 1)
		end
	end
end

-- Yaw d'un bâtiment dont la façade regarde la direction (dx, dz).
function VilleGeo.yawVers(dx: number, dz: number): number
	return math.atan2(-dx, -dz)
end

-- Axes monde du rectangle : droite (X local), puis arrière (Z local).
function VilleGeo.axes(yaw: number): (number, number, number, number)
	local c, s = math.cos(yaw), math.sin(yaw)
	return c, -s, s, c
end

function VilleGeo.versMonde(r: Rect, lx: number, lz: number): (number, number)
	local ux, uz, vx, vz = VilleGeo.axes(r.yaw)
	return r.x + ux * lx + vx * lz, r.z + uz * lx + vz * lz
end

function VilleGeo.versLocal(r: Rect, x: number, z: number): (number, number)
	local ux, uz, vx, vz = VilleGeo.axes(r.yaw)
	local dx, dz = x - r.x, z - r.z
	return dx * ux + dz * uz, dx * vx + dz * vz
end

-- Distance du point au rectangle, 0 à l'intérieur.
function VilleGeo.distance(r: Rect, x: number, z: number): number
	local lx, lz = VilleGeo.versLocal(r, x, z)
	local ex, ez = math.max(math.abs(lx) - r.w / 2, 0), math.max(math.abs(lz) - r.d / 2, 0)
	return math.sqrt(ex * ex + ez * ez)
end

-- Vrai si les deux rectangles sont à moins de `marge` (axes séparateurs).
function VilleGeo.chevauche(a: Rect, b: Rect, marge: number): boolean
	local dx, dz = b.x - a.x, b.z - a.z
	local ra, rb = (a.w + a.d) / 2, (b.w + b.d) / 2
	if dx * dx + dz * dz > (ra + rb + marge) ^ 2 then
		return false
	end
	local aux, auz, avx, avz = VilleGeo.axes(a.yaw)
	local bux, buz, bvx, bvz = VilleGeo.axes(b.yaw)
	local function separe(nx: number, nz: number): boolean
		local pa = math.abs(aux * nx + auz * nz) * a.w / 2 + math.abs(avx * nx + avz * nz) * a.d / 2
		local pb = math.abs(bux * nx + buz * nz) * b.w / 2 + math.abs(bvx * nx + bvz * nz) * b.d / 2
		return math.abs(dx * nx + dz * nz) >= pa + pb + marge
	end
	return not (separe(aux, auz) or separe(avx, avz) or separe(bux, buz) or separe(bvx, bvz))
end

-- Courbe de Catmull-Rom passant par les points, échantillonnée à `pas` studs environ.
function VilleGeo.courbe(points: { Point }, pas: number, boucle: boolean?): { Point }
	local n = #points
	local sortie: { Point } = {}
	local function p(i: number): Point
		if boucle then
			return points[(i - 1) % n + 1]
		end
		return points[math.clamp(i, 1, n)]
	end
	for i = 1, if boucle then n else n - 1 do
		local a, b, c, d = p(i - 1), p(i), p(i + 1), p(i + 2)
		local segments = math.max(1, math.ceil(math.sqrt((c.x - b.x) ^ 2 + (c.z - b.z) ^ 2) / pas))
		for k = 0, segments - 1 do
			local t = k / segments
			local function f(v0: number, v1: number, v2: number, v3: number): number
				return 0.5
					* (
						2 * v1
						+ (v2 - v0) * t
						+ (2 * v0 - 5 * v1 + 4 * v2 - v3) * t * t
						+ (3 * v1 - v0 - 3 * v2 + v3) * t * t * t
					)
			end
			table.insert(sortie, { x = f(a.x, b.x, c.x, d.x), z = f(a.z, b.z, c.z, d.z) })
		end
	end
	table.insert(sortie, { x = p(if boucle then 1 else n).x, z = p(if boucle then 1 else n).z })
	return sortie
end

-- Tangente unitaire au point i d'une ligne.
function VilleGeo.tangente(points: { Point }, i: number): (number, number)
	local a, b = points[math.max(1, i - 1)], points[math.min(#points, i + 1)]
	local dx, dz = b.x - a.x, b.z - a.z
	local l = math.max(math.sqrt(dx * dx + dz * dz), 1e-6)
	return dx / l, dz / l
end

function VilleGeo.longueur(points: { Point }): number
	local total = 0
	for i = 2, #points do
		total += math.sqrt(
			(points[i].x - points[i - 1].x) ^ 2 + (points[i].z - points[i - 1].z) ^ 2
		)
	end
	return total
end

-- Index spatial par cases : `pres` visite les objets des cases à portée ; la visite s'arrête si elle rend vrai.
function VilleGeo.index<T>(cote: number): Index<T>
	local cases: { [number]: { T } } = {}
	local LIGNE = 100003 -- plus grand que le nombre de cases d'une ligne
	local self = {}
	function self.ajouter(x: number, z: number, objet: T)
		local cle = math.floor(x / cote) * LIGNE + math.floor(z / cote)
		local liste = cases[cle]
		if liste == nil then
			liste = {}
			cases[cle] = liste
		end
		table.insert(liste, objet)
	end
	function self.pres(x: number, z: number, rayon: number, visite: (T) -> boolean?): boolean
		for ix = math.floor((x - rayon) / cote), math.floor((x + rayon) / cote) do
			for iz = math.floor((z - rayon) / cote), math.floor((z + rayon) / cote) do
				local liste = cases[ix * LIGNE + iz]
				if liste ~= nil then
					for _, objet in liste do
						if visite(objet) then
							return true
						end
					end
				end
			end
		end
		return false
	end
	return self
end

-- Adoucit le relief d'un lieu : moyenne gaussienne sur une grille, raccordée au relief d'origine hors du rayon.
-- Le plan est calculé sur cette surface et la pose l'écrit dans le terrain : une seule source pour les deux.
-- La grève (sous 6 studs) n'est pas touchée.
function VilleGeo.terrasser(
	hauteur: (number, number) -> number,
	cx: number,
	cz: number,
	rayon: number
): (number, number) -> number
	local CASE, FLOU = 8, 4 -- studs ; écart-type en cases (32 studs)
	local R = rayon * 1.35
	local n = math.ceil(2 * R / CASE) + 1
	local x0, z0 = cx - R, cz - R
	local brut = table.create(n * n, 0)
	for i = 0, n - 1 do
		for k = 0, n - 1 do
			brut[i * n + k + 1] = hauteur(x0 + i * CASE, z0 + k * CASE)
		end
	end
	local poids = {}
	for o = 0, 3 * FLOU do
		poids[o] = math.exp(-0.5 * (o / FLOU) ^ 2)
	end
	local function flou(source: { number }, di: number, dk: number): { number }
		local cible = table.create(n * n, 0)
		for i = 0, n - 1 do
			for k = 0, n - 1 do
				local somme, total = 0, 0
				for o = -3 * FLOU, 3 * FLOU do
					local ii, kk =
						math.clamp(i + o * di, 0, n - 1), math.clamp(k + o * dk, 0, n - 1)
					local p = poids[math.abs(o)]
					somme += p * source[ii * n + kk + 1]
					total += p
				end
				cible[i * n + k + 1] = somme / total
			end
		end
		return cible
	end
	local lisse = flou(flou(brut, 1, 0), 0, 1)
	for i = 0, n - 1 do
		for k = 0, n - 1 do
			local c = i * n + k + 1
			local d = VilleGeo.dist(x0 + i * CASE, z0 + k * CASE, cx, cz)
			local t = math.clamp((R * 0.97 - d) / (R * 0.97 - rayon), 0, 1)
			local a = t * t * (3 - 2 * t) * math.clamp((brut[c] - 3) / 3, 0, 1)
			lisse[c] = brut[c] + (lisse[c] - brut[c]) * a
		end
	end
	return function(x: number, z: number): number
		local fx, fz = (x - x0) / CASE, (z - z0) / CASE
		local i, k = math.floor(fx), math.floor(fz)
		if i < 0 or k < 0 or i >= n - 1 or k >= n - 1 then
			return hauteur(x, z)
		end
		local a, b = fx - i, fz - k
		local c = i * n + k + 1
		local bas = lisse[c] * (1 - b) + lisse[c + 1] * b
		local haut = lisse[c + n] * (1 - b) + lisse[c + n + 1] * b
		return bas * (1 - a) + haut * a
	end
end

-- Rectangle d'un parvis (yaw en degrés dans les données ; -Z local regarde la ville).
function VilleGeo.rectParvis(p: any): Rect
	return { x = p.x, z = p.z, w = p.cote, d = p.cote, yaw = math.rad(p.yaw) }
end

-- Sol d'un lieu : relief adouci, puis parvis mis à plat à l'altitude de leur bord côté ville, talus autour.
function VilleGeo.solDe(lieu: any, hauteur: (number, number) -> number): (number, number) -> number
	local TALUS = 34 -- studs de raccord autour d'un parvis
	local doux = VilleGeo.terrasser(hauteur, lieu.centre.x, lieu.centre.z, lieu.rayon)
	local parvis: { { r: Rect, y: number } } = {}
	for _, p in lieu.parvis do
		local r = VilleGeo.rectParvis(p)
		local x, z = VilleGeo.versMonde(r, 0, -r.d / 2)
		table.insert(parvis, { r = r, y = doux(x, z) })
	end
	return function(x: number, z: number): number
		local h = doux(x, z)
		for _, p in parvis do
			local d = VilleGeo.distance(p.r, x, z)
			if d < TALUS then
				local t = d / TALUS
				t = t * t * (3 - 2 * t)
				h = p.y + (h - p.y) * t
			end
		end
		return h
	end
end

return VilleGeo
