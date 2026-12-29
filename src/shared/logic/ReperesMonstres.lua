--!strict
-- Placement des repaires de monstres d'une région, calculé par graine sur le relief réel.
-- Logique pure et déterministe : la même graine donne les mêmes repaires. Le relief (CarteRelief) et les
-- obstacles (troncs, rochers) sont injectés ; les règles viennent de data/ReperesMonstresData.lua.
-- Un repaire n'est jamais dans l'eau, sur une pente impraticable, contre un tronc, dans le village,
-- dans une réserve ni à moins de 150 studs d'un point d'arrivée.

local Data = require("../data/ReperesMonstresData")

export type Sampler = (
	x: number,
	z: number
) -> (number, number?, string?, number, number, number, number, string?)

export type Reader = {
	sample: Sampler,
	biome: (x: number, z: number) -> string?,
}

-- Vrai si un obstacle (tronc, rocher, bâtiment) occupe le disque de rayon `r` autour de (x, z).
export type Obstacle = (x: number, z: number, r: number) -> boolean

export type Trace = { genre: string, x: number, y: number, z: number, yaw: number }

export type Repaire = {
	id: string,
	espece: string,
	x: number,
	y: number,
	z: number,
	yaw: number,
	niveau: number,
	-- Positions des monstres du repaire (la première est celle du repaire lui-même).
	membres: { { x: number, y: number, z: number } },
	traces: { Trace },
}

export type Rapport = { voulus: number, poses: number, parEspece: { [string]: number } }

local ReperesMonstres = {}

local function multiplier(a: number, b: number): number
	local low = (a % 65536) * b
	local high = ((math.floor(a / 65536) * b) % 65536) * 65536
	return (low + high) % 4294967296
end

-- Nombre dans [0, 1[ à partir d'une graine et de trois numéros de tirage.
local function tirage(graine: number, a: number, b: number, c: number): number
	local h = (math.floor(graine) + multiplier(a * 7919 + b * 104729 + c * 1299709 + 1, 0x9E3779B9))
		% 4294967296
	h = multiplier(bit32.bxor(h, bit32.rshift(h, 16)), 0x45D9F3B)
	h = multiplier(bit32.bxor(h, bit32.rshift(h, 16)), 0x45D9F3B)
	h = bit32.bxor(h, bit32.rshift(h, 16))
	return h / 4294967296
end
ReperesMonstres.tirage = tirage

local function numero(texte: string): number
	local n = 5381
	for i = 1, #texte do
		n = (n * 33 + string.byte(texte, i)) % 4294967296
	end
	return n
end

local function dans(plage: { number }, v: number): boolean
	return v >= plage[1] and v <= plage[2]
end

local function distance(ax: number, az: number, bx: number, bz: number): number
	return math.sqrt((ax - bx) ^ 2 + (az - bz) ^ 2)
end

-- Vrai si l'heure `h` (0 à 24) tombe dans l'une des fenêtres ; une fenêtre peut passer minuit.
function ReperesMonstres.heureActive(fenetres: { { number } }, h: number): boolean
	h = h % 24
	for _, f in fenetres do
		local debut, fin = f[1], f[2]
		if debut <= fin then
			if h >= debut and h < fin then
				return true
			end
		elseif h >= debut or h < fin then
			return true
		end
	end
	return false
end

-- Niveau d'un repaire selon sa distance au centre : plus on s'éloigne du village, plus c'est fort.
function ReperesMonstres.niveauA(espece: Data.Espece, d: number): number
	local part = math.clamp((d - espece.anneau[1]) / (espece.anneau[2] - espece.anneau[1]), 0, 1)
	local niveau = espece.niveaux[1] + (espece.niveaux[2] - espece.niveaux[1]) * part
	return math.clamp(math.floor(niveau + 0.5), espece.niveaux[1], espece.niveaux[2])
end

-- Le point est-il hors du village, des arrivées et des réserves de la région ?
function ReperesMonstres.horsLieux(region: Data.Region, x: number, z: number): boolean
	for _, v in region.villages do
		if distance(x, z, v.x, v.z) < v.r + Data.marge then
			return false
		end
	end
	for _, a in region.arrivees do
		if distance(x, z, a.x, a.z) < math.max(a.r, Data.arriveeLibre) then
			return false
		end
	end
	for _, r in region.reserves do
		if distance(x, z, r.x, r.z) < r.r + Data.marge then
			return false
		end
	end
	local rectangles: { { x0: number, x1: number, z0: number, z1: number } } = region.rectangles
		or {}
	for _, r in rectangles do
		if x >= r.x0 and x <= r.x1 and z >= r.z0 and z <= r.z1 then
			return false
		end
	end
	return true
end

-- Sol praticable en un point : au sec, sans pente raide, sans obstacle, et sur quatre points autour.
local function solPraticable(
	reader: Reader,
	obstacle: Obstacle?,
	x: number,
	z: number,
	penteMax: number,
	voisins: boolean
): (boolean, number)
	local h, eau, _, pente = reader.sample(x, z)
	if eau ~= nil or pente > penteMax then
		return false, h
	end
	local rayon = Data.degagement
	if obstacle and obstacle(x, z, rayon) then
		return false, h
	end
	if not voisins then
		return true, h
	end
	for _, d in { { rayon, 0 }, { -rayon, 0 }, { 0, rayon }, { 0, -rayon } } do
		local _, eauVoisine, _, penteVoisine = reader.sample(x + d[1], z + d[2])
		if eauVoisine ~= nil or penteVoisine > penteMax * 1.4 then
			return false, h
		end
	end
	return true, h
end

-- Toutes les règles d'une espèce, en un point. Renvoie (vrai, altitude) ou (faux, motif).
function ReperesMonstres.valide(
	region: Data.Region,
	espece: Data.Espece,
	reader: Reader,
	obstacle: Obstacle?,
	x: number,
	z: number
): (boolean, any)
	local d = distance(x, z, region.centre.x, region.centre.z)
	if d < espece.anneau[1] or d > espece.anneau[2] or d > region.centre.r then
		return false, "anneau"
	end
	if not ReperesMonstres.horsLieux(region, x, z) then
		return false, "lieu"
	end
	local h, eau, _, pente, rive, axe, demi = reader.sample(x, z)
	if eau ~= nil then
		return false, "eau"
	end
	local biome = reader.biome(x, z)
	if biome == nil or not table.find(espece.biomes, biome) then
		return false, "biome"
	end
	if not dans(espece.denivele, h - region.hauteurRef) then
		return false, "altitude"
	end
	if rive < espece.eau[1] or rive > espece.eau[2] then
		return false, "rive"
	end
	local bord = axe - demi
	if bord < espece.route[1] or bord > espece.route[2] then
		return false, "route"
	end
	local penteMax = math.min(espece.pente, Data.penteMax)
	if pente > penteMax then
		return false, "pente"
	end
	local ok, altitude = solPraticable(reader, obstacle, x, z, penteMax, true)
	if not ok then
		return false, "sol"
	end
	return true, altitude
end

-- Sol d'un point annexe (membre de groupe, trace) : seulement le sol et les lieux.
local function pointLibre(
	region: Data.Region,
	reader: Reader,
	obstacle: Obstacle?,
	x: number,
	z: number,
	voisins: boolean
): (boolean, number)
	if not ReperesMonstres.horsLieux(region, x, z) then
		return false, 0
	end
	return solPraticable(reader, obstacle, x, z, Data.penteMax, voisins)
end

local function tracesDe(
	region: Data.Region,
	espece: Data.Espece,
	reader: Reader,
	obstacle: Obstacle?,
	graine: number,
	index: number,
	x: number,
	z: number
): { Trace }
	local liste: { Trace } = {}
	-- Les traces s'étirent sur le chemin du village : on les croise avant le repaire.
	local cap = math.atan2(region.centre.z - z, region.centre.x - x)
	for t, modele in espece.traces do
		local n = modele.nombre[1]
			+ math.floor(tirage(graine, index, t, 1) * (modele.nombre[2] - modele.nombre[1] + 1))
		for k = 1, n do
			local d = modele.distance[1]
				+ tirage(graine, index, t * 31 + k, 2)
					* (modele.distance[2] - modele.distance[1])
			local ecart = (tirage(graine, index, t * 31 + k, 3) - 0.5) * 0.9
			local a = cap + ecart
			local tx, tz = x + math.cos(a) * d, z + math.sin(a) * d
			local libre, y = pointLibre(region, reader, obstacle, tx, tz, false)
			if libre then
				table.insert(liste, {
					genre = modele.genre,
					x = tx,
					y = y,
					z = tz,
					yaw = tirage(graine, index, t * 31 + k, 4) * math.pi * 2,
				})
			end
		end
	end
	return liste
end

-- Pose tous les repaires d'une région pour une graine.
function ReperesMonstres.placer(
	region: Data.Region,
	reader: Reader,
	obstacle: Obstacle?,
	graine: number
): ({ Repaire }, Rapport)
	local repaires: { Repaire } = {}
	local rapport: Rapport = { voulus = 0, poses = 0, parEspece = {} }
	for rang, id in region.especes do
		local fiches: { [string]: Data.Espece } = region.fiches or Data.especes
		local espece = fiches[id]
		local sel = numero(id)
		local voulus = espece.reperes[1]
			+ math.floor(tirage(graine, sel, 0, 0) * (espece.reperes[2] - espece.reperes[1] + 1))
		rapport.voulus += voulus
		rapport.parEspece[id] = 0
		for i = 1, voulus do
			for essai = 1, Data.essais do
				local angle = tirage(graine, sel, i, essai * 3) * math.pi * 2
				local fraction = tirage(graine, sel, i, essai * 3 + 1)
				-- Tirage uniforme en surface dans l'anneau.
				local r1, r2 = espece.anneau[1], espece.anneau[2]
				local d = math.sqrt(r1 * r1 + fraction * (r2 * r2 - r1 * r1))
				local x = region.centre.x + math.cos(angle) * d
				local z = region.centre.z + math.sin(angle) * d
				local ok, altitude = ReperesMonstres.valide(region, espece, reader, obstacle, x, z)
				if ok then
					local trop = false
					for _, autre in repaires do
						if distance(x, z, autre.x, autre.z) < region.separation then
							trop = true
							break
						end
					end
					if not trop then
						local nombre = espece.groupe[1]
							+ math.floor(
								tirage(graine, sel, i, 900)
									* (espece.groupe[2] - espece.groupe[1] + 1)
							)
						local membres = { { x = x, y = altitude :: number, z = z } }
						for m = 2, nombre do
							for tentative = 1, 12 do
								local a = tirage(graine, sel, i * 100 + m, tentative * 2)
									* math.pi
									* 2
								local rr = 3
									+ tirage(graine, sel, i * 100 + m, tentative * 2 + 1)
										* espece.groupeRayon
								local mx, mz = x + math.cos(a) * rr, z + math.sin(a) * rr
								local libre, y = pointLibre(region, reader, obstacle, mx, mz, true)
								if libre then
									table.insert(membres, { x = mx, y = y, z = mz })
									break
								end
							end
						end
						table.insert(repaires, {
							id = `{region.id}:{id}:{i}`,
							espece = id,
							x = x,
							y = altitude :: number,
							z = z,
							yaw = math.atan2(region.centre.z - z, region.centre.x - x),
							niveau = ReperesMonstres.niveauA(espece, d),
							membres = membres,
							traces = tracesDe(
								region,
								espece,
								reader,
								obstacle,
								graine,
								rang * 1000 + i,
								x,
								z
							),
						})
						rapport.poses += 1
						rapport.parEspece[id] += 1
						break
					end
				end
			end
		end
	end
	return repaires, rapport
end

return ReperesMonstres
