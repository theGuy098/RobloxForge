--!strict
-- Où pousse chaque arbre du Val d'Aube : haies du bocage, bosquets, rives boisées, bords de route, un vrai bois avec
-- son sous-bois, arbres isolés. Logique pure à graine fixe ; le sol réel est fourni par l'appelant
-- (tools/studio/planter_zone.luau). Trois densités (REFONTE_CARTE §7.3) : forte, moyenne, sauvage.
-- Les essences sont celles de la bibliothèque d'arbres (80 modèles, « essence_âge », âge 01 jeune à 04 vieux).

export type Sorte = "pre" | "eau" | "route" | "roche"
-- Altitude du sol fini et sa sorte ; nil hors du terrain.
export type Sol = (x: number, z: number) -> (number?, Sorte?)
export type Cercle = { x: number, z: number, r: number }
export type Zone = {
	x0: number,
	x1: number,
	z0: number,
	z1: number,
	graine: number,
	village: Cercle, -- rien n'y pousse, sauf `place`
	place: { { number } }, -- grands arbres du village : { x, z }
	bois: Cercle, -- le bois dense
	forets: { Cercle }?, -- pays boisé : beaucoup de bosquets, peu de haies
	reserves: { Cercle }, -- lieux à laisser libres (Colosse, clairières...)
}
export type Plant = {
	x: number,
	y: number,
	z: number,
	modele: string,
	echelle: number,
	genre: string,
}

local CASE = 8 -- studs : finesse de la lecture du sol
local LOIN = 1e6

local HAIE_CASE = 310 -- studs entre deux coins de parcelle
local HAIE_ECART = 75 -- studs : décalage des coins, aucune parcelle carrée
local HAIE_PAS = 17 -- studs entre deux plants
local HAIE_PASSAGE = 34 -- studs ouverts au milieu d'une haie : un joueur et une charrette passent
local PART_HAIE = { forte = 0.62, moyenne = 0.5, foret = 0.12, sauvage = 0.2 }
local PART_BOSQUET = { forte = 0.16, moyenne = 0.18, foret = 0.8, sauvage = 0.12 }

local ROUTE_MARGE = 17 -- studs entre un tronc et la chaussée
local ROUTE_BORD = 30 -- studs : rangée du bord de route
local ROUTE_PAS = 88 -- studs entre deux arbres d'alignement
local EAU_MARGE = 7 -- studs entre un tronc et l'eau
local RIVE = 38 -- studs : largeur de la rive boisée
local RIVE_PAS = 19
local MOYENNE_ROUTE = 420 -- studs : au-delà d'une route, le pays devient sauvage
local FORTE_VILLAGE = 380 -- studs autour du village
local BOIS_PAS = 15 -- studs entre deux troncs du bois
local ECART_MIN = 7.5 -- studs entre deux troncs, partout

local HAIE_JEUNES = { "pommier_01", "erable_fourchu_01", "chene_01", "orme_01", "cerisier_01" }
local HAIE_GRANDS = { "chene_03", "orme_02", "frene_02", "noyer_03", "chene_02" }
local BOSQUET =
	{ "chene_03", "hetre_02", "chataignier_02", "erable_fourchu_03", "frene_03", "bouleau_02" }
local RIVES = { "saule_03", "frene_02", "peuplier_02", "saule_02", "bouleau_03", "saule_04" }
local ROUTES = { "peuplier_03", "orme_03", "noyer_02", "chataignier_03" }
local ISOLES = { "chene_04", "orme_04", "chataignier_04", "noyer_04" }
local BOIS_HAUT =
	{ "chene_04", "hetre_03", "hetre_04", "chene_03", "chataignier_03", "frene_03", "bouleau_03" }
local BOIS_BAS = { "hetre_01", "chene_01", "bouleau_01", "chataignier_01", "erable_fourchu_01" }
local PLACE = { "chene_04", "chataignier_04", "orme_04" }

local PlanVegetation = {}
PlanVegetation.ECART_MIN = ECART_MIN
PlanVegetation.ROUTE_MARGE = ROUTE_MARGE

-- Tirage à graine fixe (Park et Miller), le même hors ligne et dans Studio.
type Tirage = { nombre: (a: number?, b: number?) -> number, entier: (n: number) -> number }
local function tirage(graine: number): Tirage
	local etat = math.floor(math.abs(graine)) % 2147483646 + 1
	local function nombre(a: number?, b: number?): number
		etat = etat * 16807 % 2147483647
		local bas, haut = a or 0, b or 1
		return bas + (haut - bas) * (etat / 2147483647)
	end
	nombre() -- les premières valeurs de graines voisines se ressemblent
	nombre()
	return {
		nombre = nombre,
		entier = function(n: number): number
			return math.min(n, math.floor(nombre() * n) + 1)
		end,
	}
end

-- Carte des distances (studs) à une sorte de sol, par deux balayages.
local function distances(
	sortes: { { string } },
	nx: number,
	nz: number,
	voulue: string
): { { number } }
	local d: { { number } } = {}
	for i = 1, nx do
		d[i] = {}
		for j = 1, nz do
			d[i][j] = if sortes[i][j] == voulue then 0 else LOIN
		end
	end
	local coin = CASE * math.sqrt(2)
	local function tirer(i: number, j: number, a: number, b: number, cout: number)
		if d[a] and d[a][b] and d[a][b] + cout < d[i][j] then
			d[i][j] = d[a][b] + cout
		end
	end
	for i = 1, nx do
		for j = 1, nz do
			tirer(i, j, i - 1, j, CASE)
			tirer(i, j, i, j - 1, CASE)
			tirer(i, j, i - 1, j - 1, coin)
			tirer(i, j, i - 1, j + 1, coin)
		end
	end
	for i = nx, 1, -1 do
		for j = nz, 1, -1 do
			tirer(i, j, i + 1, j, CASE)
			tirer(i, j, i, j + 1, CASE)
			tirer(i, j, i + 1, j + 1, coin)
			tirer(i, j, i + 1, j - 1, coin)
		end
	end
	return d
end

local function dans(c: Cercle, x: number, z: number, marge: number): boolean
	return (x - c.x) ^ 2 + (z - c.z) ^ 2 < (c.r + marge) ^ 2
end

function PlanVegetation.plan(zone: Zone, sol: Sol): { Plant }
	local rng = tirage(zone.graine)
	local nx, nz = (zone.x1 - zone.x0) // CASE, (zone.z1 - zone.z0) // CASE
	local sortes: { { string } } = {}
	for i = 1, nx do
		sortes[i] = {}
		for j = 1, nz do
			local _, s = sol(zone.x0 + (i - 0.5) * CASE, zone.z0 + (j - 0.5) * CASE)
			sortes[i][j] = s or "roche"
		end
	end
	local versEau = distances(sortes, nx, nz, "eau")
	local versRoute = distances(sortes, nx, nz, "route")
	local function lire(carte: { { number } }, x: number, z: number): number
		local colonne = carte[(x - zone.x0) // CASE + 1]
		return colonne and colonne[(z - zone.z0) // CASE + 1] or -1 -- hors zone : interdit
	end

	local plants: { Plant } = {}
	local cases: { [number]: { Plant } } = {}
	local function cle(x: number, z: number): number
		return (x // 16) * 65536 + z // 16
	end
	local function serre(x: number, z: number, ecart: number): boolean
		for a = -1, 1 do
			for b = -1, 1 do
				local voisins: { Plant } = cases[cle(x + a * 16, z + b * 16)] or {}
				for _, p in voisins do
					if (p.x - x) ^ 2 + (p.z - z) ^ 2 < ecart * ecart then
						return true
					end
				end
			end
		end
		return false
	end
	local function planter(
		x: number,
		z: number,
		choix: { string },
		mini: number,
		maxi: number,
		genre: string
	): boolean
		if
			lire(versEau, x, z) < EAU_MARGE
			or lire(versRoute, x, z) < ROUTE_MARGE
			or serre(x, z, ECART_MIN)
		then
			return false
		end
		if genre ~= "place" and dans(zone.village, x, z, 0) then
			return false
		end
		for _, c in zone.reserves do
			if dans(c, x, z, 0) then
				return false
			end
		end
		local y, sorte = sol(x, z)
		if y == nil or sorte ~= "pre" then
			return false
		end
		local p: Plant = {
			x = x,
			y = y,
			z = z,
			modele = choix[rng.entier(#choix)],
			echelle = rng.nombre(mini, maxi),
			genre = genre,
		}
		table.insert(plants, p)
		local k = cle(x, z)
		cases[k] = cases[k] or {}
		table.insert(cases[k], p)
		return true
	end
	local forets: { Cercle } = zone.forets or {}
	local function densite(x: number, z: number): "forte" | "moyenne" | "foret" | "sauvage"
		if dans(zone.village, x, z, FORTE_VILLAGE) then
			return "forte"
		end
		for _, c in forets do
			if dans(c, x, z, 0) then
				return "foret"
			end
		end
		local r = lire(versRoute, x, z)
		return if r >= 0 and r < MOYENNE_ROUTE then "moyenne" else "sauvage"
	end

	-- 1. Grands arbres de la place : ils ont priorité sur tout.
	for i, p in zone.place do
		planter(p[1], p[2], { PLACE[(i - 1) % #PLACE + 1] }, 1, 1.12, "place")
	end

	-- 2. Le bois : troncs serrés, lisière plus basse, jeunes arbres dessous. Aucune haie ne le traverse.
	local b = zone.bois
	local pas = BOIS_PAS
	for gx = -b.r, b.r, pas do
		for gz = -b.r, b.r, pas do
			local x, z =
				b.x + gx + rng.nombre(-0.4, 0.4) * pas, b.z + gz + rng.nombre(-0.4, 0.4) * pas
			local d = math.sqrt((x - b.x) ^ 2 + (z - b.z) ^ 2) / b.r
			-- Bord irrégulier : un cercle parfait se verrait depuis une colline.
			d += 0.22 * math.noise(x / 60, z / 60, zone.graine % 97)
			if d < 0.82 then
				if rng.nombre() < 0.62 then
					planter(x, z, BOIS_HAUT, 0.95, 1.2, "bois")
				else
					planter(x, z, BOIS_BAS, 0.55, 1, "sousbois")
				end
			elseif d < 1 then
				planter(x, z, BOIS_BAS, 0.7, 1.2, "lisiere")
			end
		end
	end
	local reserve: Cercle = { x = b.x, z = b.z, r = b.r + 20 }

	-- 3. Rives : saules et peupliers des deux côtés, avec des trouées pour voir l'eau.
	for x = zone.x0 + RIVE_PAS, zone.x1 - RIVE_PAS, RIVE_PAS do
		for z = zone.z0 + RIVE_PAS, zone.z1 - RIVE_PAS, RIVE_PAS do
			local px, pz = x + rng.nombre(-7, 7), z + rng.nombre(-7, 7)
			local e = lire(versEau, px, pz)
			if
				e >= EAU_MARGE
				and e < RIVE
				and math.noise(px / 140, pz / 140, 3.1) > -0.12
				and rng.nombre() < 0.55
			then
				planter(px, pz, RIVES, 0.85, 1.15, "rive")
			end
		end
	end

	-- 4. Haies : une grille de parcelles aux coins déplacés, des côtés gardés selon la densité.
	local function coinParcelle(i: number, j: number): (number, number)
		local r = tirage(zone.graine + i * 7919 + j * 104729)
		return zone.x0 + i * HAIE_CASE + r.nombre(-HAIE_ECART, HAIE_ECART),
			zone.z0 + j * HAIE_CASE + r.nombre(-HAIE_ECART, HAIE_ECART)
	end
	local function haie(ax: number, az: number, bx: number, bz: number)
		local mx, mz = (ax + bx) / 2, (az + bz) / 2
		if rng.nombre() > PART_HAIE[densite(mx, mz)] then
			return
		end
		local long = math.sqrt((bx - ax) ^ 2 + (bz - az) ^ 2)
		local courbe = rng.nombre(-16, 16) -- une haie n'est jamais tirée au cordeau
		for s = 0, long, HAIE_PAS do
			local t = s / long
			if math.abs(s - long / 2) >= HAIE_PASSAGE / 2 and rng.nombre() < 0.9 then
				local c = courbe * math.sin(math.pi * t) + rng.nombre(-2, 2)
				local x = ax + (bx - ax) * t - (bz - az) / long * c
				local z = az + (bz - az) * t + (bx - ax) / long * c
				if not dans(reserve, x, z, 0) then
					if rng.nombre() < 0.2 then
						planter(x, z, HAIE_GRANDS, 0.8, 1.05, "haie")
					else
						planter(x, z, HAIE_JEUNES, 0.55, 0.9, "haie")
					end
				end
			end
		end
	end
	for i = 0, (zone.x1 - zone.x0) // HAIE_CASE do
		for j = 0, (zone.z1 - zone.z0) // HAIE_CASE do
			local ax, az = coinParcelle(i, j)
			local bx, bz = coinParcelle(i + 1, j)
			local cx, cz = coinParcelle(i, j + 1)
			haie(ax, az, bx, bz)
			haie(ax, az, cx, cz)
			-- 5. Au creux d'une parcelle : un bosquet ou un vieil arbre seul.
			local mx, mz = (bx + cx) / 2, (bz + cz) / 2
			local ici, sort = densite(mx, mz), rng.nombre()
			if dans(reserve, mx, mz, 60) then
				continue
			elseif sort < PART_BOSQUET[ici] then
				local rayon = rng.nombre(30, 58) * (if ici == "foret" then 1.6 else 1)
				for _ = 1, math.floor(rayon / 2.2) do
					local a, q = rng.nombre(0, 2 * math.pi), rayon * math.sqrt(rng.nombre())
					planter(
						mx + math.cos(a) * q,
						mz + math.sin(a) * q,
						BOSQUET,
						0.8,
						1.15,
						"bosquet"
					)
				end
			elseif sort < 0.4 then
				planter(mx, mz, ISOLES, 0.95, 1.2, "isole")
			end
		end
	end

	-- 6. Bords de route : un arbre de loin en loin, pour montrer le chemin.
	for x = zone.x0 + CASE, zone.x1 - CASE, CASE do
		for z = zone.z0 + CASE, zone.z1 - CASE, CASE do
			local r = lire(versRoute, x, z)
			if r >= ROUTE_BORD - CASE and r < ROUTE_BORD and rng.nombre() < 0.2 then
				if not serre(x, z, 15) then
					local proche = false
					for _, p in plants do
						if p.genre == "route" and (p.x - x) ^ 2 + (p.z - z) ^ 2 < ROUTE_PAS ^ 2 then
							proche = true
							break
						end
					end
					if not proche then
						planter(x, z, ROUTES, 0.9, 1.1, "route")
					end
				end
			end
		end
	end
	return plants
end

return PlanVegetation
