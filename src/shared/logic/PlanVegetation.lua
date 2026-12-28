--!strict
-- Où pousse chaque arbre d'un pays : un champ de densité continu décide des bois, de leurs lisières et de leurs clairières
-- (bruit à trois échelles, creux et versants du relief, foyers), puis viennent les rives, les haies qui suivent les courbes
-- de niveau, les bords de route, les vergers, les arbres isolés et les buissons. Aucun cercle, aucune grille, aucune ligne
-- droite : le pays doit être naturel vu du sol comme du ciel.
-- Logique pure à graine fixe ; le sol réel est fourni par l'appelant (tools/studio/planter_zone.luau, ou Lune hors ligne).
-- Modèles : bibliothèque des arbres à petites feuilles (« essence_forme », formes a, b adultes et j jeune) et buissons.

export type Sorte = "pre" | "eau" | "route" | "roche"
-- Altitude du sol fini et sa sorte ; nil hors du terrain.
export type Sol = (x: number, z: number) -> (number?, Sorte?)
export type Cercle = { x: number, z: number, r: number }
export type Foyer = { x: number, z: number, r: number, poids: number } -- pays plus boisé (poids > 0) ou plus nu
export type Vue = { x1: number, z1: number, x2: number, z2: number, l: number } -- demi-largeur `l` laissée libre
export type Zone = {
	x0: number,
	x1: number,
	z0: number,
	z1: number,
	graine: number,
	village: Cercle, -- ni bois ni haie : seulement place, vergers et jardins
	place: { { number } }, -- grands arbres du village : { x, z }
	maisons: { Cercle }?, -- aucun tronc sous un toit
	vergers: { Cercle }?,
	foyers: { Foyer }?,
	reserves: { Cercle }, -- lieux à laisser libres (Colosse, clairières...)
	vues: { Vue }?, -- perspectives à garder
	routes: { { demi: number, axe: { number } } }?, -- axes x, z ; lus par l'appelant pour reconnaître un chemin
	partBoisee: number?, -- part du pays couverte par les bois
}
export type Plant = {
	x: number,
	y: number,
	z: number,
	modele: string,
	echelle: number,
	genre: string,
	buisson: boolean,
}

local CASE = 8 -- studs : finesse de la lecture du sol
local LOIN = 1e6

local PART_BOISEE = 0.12
local ECART_MIN = 7.5 -- studs entre deux troncs, partout
local ECART_BOIS = 18 -- studs entre deux grands arbres d'un bois
local ECART_LISIERE = 14
local LISIERE = 0.04 -- largeur de la lisière, en densité
local SEMIS = 0.09 -- au-delà de la lisière, des arbres de plus en plus rares
local ROUTE_MARGE = 17 -- studs entre un tronc et la chaussée
local ROUTE_BUISSON = 9
local EAU_MARGE = 5 -- studs entre un tronc et l'eau
local RIVE = 46 -- studs : largeur de la rive boisée
local ANNEAU = 96 -- studs : un creux se juge à cette distance
local CREUX_MAX = 22 -- studs
local HAIES = 46
local HAIE_PAS = 11 -- studs entre deux plants d'une haie
local BUISSON_ROUTE, BUISSON_VILLAGE = 230, 520 -- studs : plus loin, personne ne voit un buisson
local ISOLE_ECART = 105 -- studs entre un arbre isolé et tout autre arbre

type Melange = { { string | number } }
-- Peuplements : { modèle, poids }. Le bruit des essences choisit un peuplement par lieu, comme dans un vrai bois.
local PEUPLEMENTS: { Melange } = {
	{ { "hetre_a", 5 }, { "hetre_b", 5 }, { "chene_b", 1 }, { "frene_a", 1 } },
	{
		{ "chene_a", 5 },
		{ "chene_b", 4 },
		{ "chataignier_a", 2 },
		{ "erable_b", 1 },
		{ "bouleau_a", 1 },
	},
	{ { "chataignier_a", 4 }, { "chataignier_b", 4 }, { "chene_a", 2 }, { "orme_a", 1 } },
	{ { "erable_a", 4 }, { "erable_b", 4 }, { "frene_b", 3 }, { "orme_a", 2 }, { "bouleau_b", 1 } },
}
local SOUS_BOIS: Melange = {
	{ "hetre_j", 3 },
	{ "chene_j", 2 },
	{ "chataignier_j", 2 },
	{ "erable_j", 2 },
	{ "bouleau_j", 1 },
}
local LISIERES: Melange = {
	{ "bouleau_a", 3 },
	{ "bouleau_b", 3 },
	{ "bouleau_j", 4 },
	{ "chene_j", 3 },
	{ "erable_j", 3 },
	{ "orme_j", 3 },
	{ "chataignier_j", 2 },
	{ "erable_a", 1 },
	{ "cerisier_a", 0.6 },
}
local RIVES: Melange = {
	{ "saule_a", 6 },
	{ "frene_a", 2 },
	{ "frene_b", 2 },
	{ "peuplier_a", 2 },
	{ "bouleau_a", 1 },
	{ "bouleau_j", 2 },
	{ "orme_j", 1 },
}
local HAIE_ARBRES: Melange = {
	{ "orme_j", 4 },
	{ "erable_j", 4 },
	{ "chene_j", 3 },
	{ "cerisier_a", 1 },
	{ "frene_a", 1 },
	{ "chene_a", 1 },
	{ "noyer_a", 0.6 },
}
local ALLEES: { string } = { "peuplier_a", "orme_a", "noyer_a", "chataignier_b", "frene_b" }
local ISOLES: Melange = {
	{ "chene_a", 4 },
	{ "chene_b", 3 },
	{ "chataignier_a", 2 },
	{ "noyer_a", 2 },
	{ "orme_a", 1 },
}
local VERGER: Melange = { { "pommier_a", 5 }, { "cerisier_a", 2 }, { "noyer_a", 0.6 } }
local PLACE = { "chene_a", "chataignier_a", "orme_a", "chene_b" }

local B_LISIERE: Melange = {
	{ "Buisson_aubepine_01", 2 },
	{ "Buisson_aubepine_02", 2 },
	{ "Buisson_aubepine_03", 2 },
	{ "Buisson_framboisier_01", 1 },
	{ "Buisson_framboisier_03", 1 },
	{ "Buisson_rosier_sauvage_01", 1 },
	{ "Buisson_rosier_sauvage_02", 1 },
	{ "BuissonC_eglantier_01", 1 },
	{ "BuissonC_eglantier_03", 1 },
	{ "BuissonC_troene_01", 1 },
}
local B_SEC: Melange = {
	{ "Buisson_genet_01", 3 },
	{ "Buisson_genet_02", 3 },
	{ "Buisson_genet_03", 3 },
	{ "BuissonC_bruyere_01", 1 },
	{ "BuissonC_bruyere_03", 1 },
	{ "Buisson_aubepine_02", 1 },
}
local B_OMBRE: Melange = {
	{ "BuissonB_fougeres_02", 4 },
	{ "BuissonB_fougeres_03", 4 },
	{ "BuissonC_myrtilles_02", 2 },
	{ "BuissonC_myrtilles_03", 1 },
}
local B_EAU: Melange =
	{ { "BuissonB_roseaux_01", 3 }, { "BuissonB_roseaux_02", 2 }, { "BuissonB_roseaux_03", 3 } }

local ROCHERS = 26
local ROCHES: Melange = {
	{ "rocher_moyen_a", 3 },
	{ "rocher_gros_a", 1 },
	{ "dalles_empilees", 2 },
	{ "rocher_petit_a", 2 },
}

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
	local g = zone.graine % 97 + 0.37
	local nx, nz = (zone.x1 - zone.x0) // CASE, (zone.z1 - zone.z0) // CASE
	local sortes: { { string } } = {}
	local hauteurs: { { number } } = {}
	for i = 1, nx do
		sortes[i], hauteurs[i] = {}, {}
		for j = 1, nz do
			local y, s = sol(zone.x0 + (i - 0.5) * CASE, zone.z0 + (j - 0.5) * CASE)
			sortes[i][j], hauteurs[i][j] = s or "roche", y or 0
		end
	end
	local versEau = distances(sortes, nx, nz, "eau")
	local versRoute = distances(sortes, nx, nz, "route")
	local function lire(carte: { { number } }, x: number, z: number): number
		local colonne = carte[(x - zone.x0) // CASE + 1]
		return colonne and colonne[(z - zone.z0) // CASE + 1] or -1 -- hors zone : interdit
	end
	local function haut(x: number, z: number): number
		local i = math.clamp((x - zone.x0) // CASE + 1, 1, nx)
		local j = math.clamp((z - zone.z0) // CASE + 1, 1, nz)
		return hauteurs[i][j]
	end
	-- Pente (dérivées en x et z) sur une cinquantaine de studs.
	local function pente(x: number, z: number): (number, number)
		return (haut(x + 24, z) - haut(x - 24, z)) / 48, (haut(x, z + 24) - haut(x, z - 24)) / 48
	end
	-- Profondeur d'un creux : positive dans un vallon, négative sur une crête (studs).
	local function creux(x: number, z: number): number
		local s = 0
		for k = 0, 7 do
			s += haut(
				x + ANNEAU * math.cos(k * math.pi / 4),
				z + ANNEAU * math.sin(k * math.pi / 4)
			)
		end
		return math.clamp(s / 8 - haut(x, z), -CREUX_MAX, CREUX_MAX)
	end

	-- 1. Le champ de densité, une valeur par case de 16 studs.
	local foyers: { Foyer } = zone.foyers or {}
	local function brut(x: number, z: number): number
		-- Le lieu lu est d'abord déplacé par un bruit : les contours deviennent sinueux, avec des langues et des anses.
		local wx = x
			+ 90 * math.noise(x / 260, z / 260, g + 11)
			+ 34 * math.noise(x / 85, z / 85, g + 23)
		local wz = z
			+ 90 * math.noise(x / 260, z / 260, g + 37)
			+ 34 * math.noise(x / 85, z / 85, g + 51)
		local f = 0.62 * math.noise(wx / 720, wz / 720, g)
			+ 0.40 * math.noise(wx / 270, wz / 270, g + 5)
			+ 0.17 * math.noise(wx / 105, wz / 105, g + 9)
		local px, pz = pente(x, z)
		local raide = math.sqrt(px * px + pz * pz)
		-- Les prés prennent le plat ; les bois restent aux creux et aux versants, surtout au nord (z petit : nord).
		f += 0.011 * creux(x, z) + 0.45 * math.min(raide, 0.4) * (1 + 0.35 * math.clamp(
			pz * 4,
			-1,
			1
		))
		for _, c in foyers do
			local d = ((x - c.x) ^ 2 + (z - c.z) ^ 2) / (c.r * c.r)
			f += c.poids * math.exp(-d)
		end
		local v = zone.village
		f -= 0.55 * math.exp(-((x - v.x) ^ 2 + (z - v.z) ^ 2) / (v.r * v.r * 2.2))
		return f
	end
	local PAS = 16
	local mx, mz = (zone.x1 - zone.x0) // PAS, (zone.z1 - zone.z0) // PAS
	local champ: { { number } }, tri: { number } = {}, {}
	for i = 0, mx do
		champ[i] = {}
		for j = 0, mz do
			local f = brut(zone.x0 + i * PAS, zone.z0 + j * PAS)
			champ[i][j] = f
			table.insert(tri, f)
		end
	end
	table.sort(tri)
	local seuil = tri[math.max(1, math.floor(#tri * (1 - (zone.partBoisee or PART_BOISEE))))]
	local function densite(x: number, z: number): number
		local u, v = (x - zone.x0) / PAS, (z - zone.z0) / PAS
		local i, j = math.clamp(u // 1, 0, mx - 1), math.clamp(v // 1, 0, mz - 1)
		u, v = math.clamp(u - i, 0, 1), math.clamp(v - j, 0, 1)
		local a = champ[i][j] + (champ[i + 1][j] - champ[i][j]) * u
		local b = champ[i][j + 1] + (champ[i + 1][j + 1] - champ[i][j + 1]) * u
		return a + (b - a) * v - seuil
	end

	local plants: { Plant } = {}
	local cases: { [number]: { Plant } } = {}
	local MAILLE = 16
	local function cle(x: number, z: number): number
		return (x // MAILLE) * 65536 + z // MAILLE
	end
	-- Un tronc à moins de `ecart` studs ? Les buissons ne gênent que de très près.
	local function serre(x: number, z: number, ecart: number, avecBuissons: boolean?): boolean
		local portee = math.ceil(ecart / MAILLE)
		for a = -portee, portee do
			for b = -portee, portee do
				local voisins: { Plant } = cases[cle(x + a * MAILLE, z + b * MAILLE)] or {}
				for _, p in voisins do
					local e = if p.buisson then (if avecBuissons then 5 else 3.5) else ecart
					if (p.x - x) ^ 2 + (p.z - z) ^ 2 < e * e then
						return true
					end
				end
			end
		end
		return false
	end
	local maisons: { Cercle } = zone.maisons or {}
	local vues: { Vue } = zone.vues or {}
	local function libre(x: number, z: number, buisson: boolean): boolean
		for _, c in zone.reserves do
			if dans(c, x, z, 0) then
				return false
			end
		end
		for _, c in maisons do
			if dans(c, x, z, if buisson then 1 else 9) then
				return false
			end
		end
		if not buisson then
			for _, v in vues do
				local dx, dz = v.x2 - v.x1, v.z2 - v.z1
				local t =
					math.clamp(((x - v.x1) * dx + (z - v.z1) * dz) / (dx * dx + dz * dz), 0, 1)
				if (x - v.x1 - dx * t) ^ 2 + (z - v.z1 - dz * t) ^ 2 < v.l * v.l then
					return false
				end
			end
		end
		return true
	end
	local function tirer(choix: Melange): string
		local total = 0
		for _, c in choix do
			total += c[2] :: number
		end
		local u = rng.nombre() * total
		for _, c in choix do
			u -= c[2] :: number
			if u <= 0 then
				return c[1] :: string
			end
		end
		return choix[1][1] :: string
	end
	local function planter(
		x: number,
		z: number,
		modele: string,
		mini: number,
		maxi: number,
		genre: string,
		ecart: number?
	): boolean
		local buisson = string.sub(modele, 1, 7) == "Buisson"
		local e, r = lire(versEau, x, z), lire(versRoute, x, z)
		if
			e < (if buisson then 0.5 else EAU_MARGE)
			or r < (if buisson then ROUTE_BUISSON else ROUTE_MARGE)
			or serre(x, z, ecart or ECART_MIN, buisson)
			or not libre(x, z, buisson)
		then
			return false
		end
		local y, sorte = sol(x, z)
		if y == nil or sorte ~= "pre" then
			return false
		end
		local p: Plant = {
			x = x,
			y = y,
			z = z,
			modele = modele,
			echelle = rng.nombre(mini, maxi),
			genre = genre,
			buisson = buisson,
		}
		table.insert(plants, p)
		local k = cle(x, z)
		cases[k] = cases[k] or {}
		table.insert(cases[k], p)
		return true
	end
	-- Un buisson ne se pose que là où quelqu'un passe.
	local function vu(x: number, z: number): boolean
		local r = lire(versRoute, x, z)
		return (r >= 0 and r < BUISSON_ROUTE)
			or dans(zone.village, x, z, BUISSON_VILLAGE - zone.village.r)
	end

	-- 2. Grands arbres de la place, puis vergers : ils ont priorité sur tout.
	for i, p in zone.place do
		planter(p[1], p[2], PLACE[(i - 1) % #PLACE + 1], 0.92, 1.04, "place")
	end
	local vergers: { Cercle } = zone.vergers or {}
	for _, c in vergers do
		-- Des rangs plantés jadis, puis des morts et des replants : l'alignement ne se devine plus qu'à moitié.
		local a = rng.nombre(0, math.pi)
		for u = -c.r, c.r, 21 do
			for v = -c.r, c.r, 19 do
				local ju, jv = u + rng.nombre(-4.5, 4.5), v + rng.nombre(-4.5, 4.5)
				local x, z =
					c.x + ju * math.cos(a) - jv * math.sin(a),
					c.z + ju * math.sin(a) + jv * math.cos(a)
				local bord = math.sqrt(ju * ju + jv * jv) / c.r
					+ 0.5 * math.noise(x / 40, z / 40, g)
				if bord < 0.95 and rng.nombre() < 0.78 then
					planter(x, z, tirer(VERGER), 0.85, 1.12, "verger", 13)
				end
			end
		end
	end

	-- 3. Rives : saules et frênes en bouquets, avec de vraies trouées pour voir l'eau ; roseaux au ras de l'eau.
	for i = 1, nx do
		for j = 1, nz do
			local e = versEau[i][j]
			if e > 0 and e < RIVE then
				local x = zone.x0 + (i - 0.5 + rng.nombre(-0.5, 0.5)) * CASE
				local z = zone.z0 + (j - 0.5 + rng.nombre(-0.5, 0.5)) * CASE
				local n = math.noise(x / 125, z / 125, g + 3.1)
					+ 0.5 * math.noise(x / 46, z / 46, g + 4.7)
				local pousse = math.clamp(0.30 + 1.5 * n, 0, 1) * (1 - e / RIVE) * 0.42
				if rng.nombre() < pousse then
					planter(x, z, tirer(RIVES), 0.72, 1.12, "rive", 12)
				elseif e < 14 and vu(x, z) and n > 0.02 and rng.nombre() < 0.30 then
					planter(x, z, tirer(B_EAU), 0.8, 1.2, "roseaux")
				elseif n > 0.1 and vu(x, z) and rng.nombre() < 0.03 then
					planter(x, z, tirer(B_LISIERE), 0.8, 1.15, "buisson")
				end
			end
		end
	end

	-- 4. Bois, lisières et semis : des candidats tirés dans un ordre quelconque, écartés selon leur place dans le bois.
	local MAILLE_BOIS = 9
	local candidats: { { number } } = {}
	for x = zone.x0 + 12, zone.x1 - 12, MAILLE_BOIS do
		for z = zone.z0 + 12, zone.z1 - 12, MAILLE_BOIS do
			local cx, cz =
				x + rng.nombre(-0.5, 0.5) * MAILLE_BOIS, z + rng.nombre(-0.5, 0.5) * MAILLE_BOIS
			if densite(cx, cz) > -SEMIS then
				table.insert(candidats, { cx, cz })
			end
		end
	end
	for i = #candidats, 2, -1 do
		local j = rng.entier(i)
		candidats[i], candidats[j] = candidats[j], candidats[i]
	end
	for _, c in candidats do
		local x, z = c[1], c[2]
		if dans(zone.village, x, z, 0) then
			continue
		end
		local d = densite(x, z)
		if d > LISIERE then
			local n = math.noise(x / 230, z / 230, g + 61)
				+ 0.3 * math.noise(x / 60, z / 60, g + 67)
			local peuplement = PEUPLEMENTS[math.clamp(
				math.floor((n + 0.42) / 0.84 * #PEUPLEMENTS) + 1,
				1,
				#PEUPLEMENTS
			)]
			local u = rng.nombre()
			if u < 0.79 then
				-- Des arbres plus hauts au coeur, plus bas vers le bord : la cime du bois est bombée.
				local coeur = math.clamp((d - LISIERE) / 0.25, 0, 1)
				planter(
					x,
					z,
					tirer(peuplement),
					0.78 + 0.12 * coeur,
					1.02 + 0.16 * coeur,
					"bois",
					ECART_BOIS
				)
			elseif u < 0.88 then
				planter(x, z, tirer(SOUS_BOIS), 0.7, 1.15, "sousbois", 10)
			elseif u < 0.95 and vu(x, z) then
				planter(x, z, tirer(B_OMBRE), 0.75, 1.15, "buisson")
			end
		elseif d > 0 then
			local u = rng.nombre()
			if u < 0.60 then
				planter(x, z, tirer(LISIERES), 0.68, 1.12, "lisiere", ECART_LISIERE)
			elseif u < 0.86 and vu(x, z) then
				planter(x, z, tirer(B_LISIERE), 0.75, 1.25, "buisson")
			end
		else
			local proche = 1 + d / SEMIS -- 1 contre la lisière, 0 au loin
			local u = rng.nombre()
			if u < 0.075 * proche * proche then
				planter(x, z, tirer(LISIERES), 0.6, 1.05, "semis", 15)
			elseif u < 0.17 * proche * proche and vu(x, z) then
				planter(x, z, tirer(B_LISIERE), 0.7, 1.1, "buisson")
			end
		end
	end

	-- 5. Haies : elles partent d'un pré, suivent la courbe de niveau, s'interrompent et s'arrêtent contre un bois ou l'eau.
	local traces: { { number } } = {}
	local faites, essais = 0, 0
	while faites < HAIES and essais < HAIES * 40 do
		essais += 1
		local x, z = rng.nombre(zone.x0 + 60, zone.x1 - 60), rng.nombre(zone.z0 + 60, zone.z1 - 60)
		local r = lire(versRoute, x, z)
		-- Le bocage tient aux chemins et au village ; le reste du pays est ouvert.
		if r < 45 or r > 620 or dans(zone.village, x, z, 20) or densite(x, z) > -SEMIS * 1.4 then
			continue
		end
		local seul = true
		for _, t in traces do
			if (t[1] - x) ^ 2 + (t[2] - z) ^ 2 < 95 * 95 then
				seul = false
				break
			end
		end
		if not seul then
			continue
		end
		faites += 1
		local sens = rng.nombre(0, 2 * math.pi)
		local long, trou = rng.nombre(130, 380), rng.nombre(0, 100)
		for s = 0, long, HAIE_PAS do
			local px, pz = pente(x, z)
			local raide = math.sqrt(px * px + pz * pz)
			if raide > 0.02 then -- tourne vers la courbe de niveau, du côté où elle allait déjà
				local a = math.atan2(px, -pz)
				if math.cos(a - sens) < 0 then
					a += math.pi
				end
				local ecart = (a - sens + math.pi) % (2 * math.pi) - math.pi
				sens += ecart * math.min(0.35, raide * 2.2)
			end
			sens += 0.10 * math.noise(s / 40, faites * 7.3, g)
			x += math.cos(sens) * HAIE_PAS
			z += math.sin(sens) * HAIE_PAS
			local e = lire(versEau, x, z)
			if e < 14 or lire(versRoute, x, z) < 14 or densite(x, z) > 0 then
				break
			end
			table.insert(traces, { x, z })
			if math.noise((s + trou) / 48, faites * 3.1, g + 5) < -0.16 then
				continue -- brèche : on passe d'un pré à l'autre
			end
			local hx, hz = x + rng.nombre(-3, 3), z + rng.nombre(-3, 3)
			local u = rng.nombre()
			if u < 0.34 then
				planter(hx, hz, tirer(HAIE_ARBRES), 0.55, 0.92, "haie", 9)
			elseif u < 0.95 and vu(x, z) then
				planter(hx, hz, tirer(B_LISIERE), 0.85, 1.3, "haie")
			elseif u < 0.62 then
				planter(hx, hz, tirer(HAIE_ARBRES), 0.4, 0.6, "haie", 9)
			end
		end
	end

	-- 6. Bords de route : par tronçons d'une même essence, d'un côté puis de l'autre, avec de longs vides.
	for i = 1, nx do
		for j = 1, nz do
			local r = versRoute[i][j]
			if r >= 18 and r < 30 then
				local x = zone.x0 + (i - 0.5 + rng.nombre(-0.4, 0.4)) * CASE
				local z = zone.z0 + (j - 0.5 + rng.nombre(-0.4, 0.4)) * CASE
				local n = math.noise(x / 170, z / 170, g + 71)
				if n > -0.02 and rng.nombre() < 0.2 and not dans(zone.village, x, z, 0) then
					local k = math.clamp(
						math.floor((math.noise(x / 400, z / 400, g + 83) + 0.4) / 0.8 * #ALLEES) + 1,
						1,
						#ALLEES
					)
					planter(x, z, ALLEES[k], 0.8, 1.08, "route", 34)
				elseif rng.nombre() < 0.022 then
					planter(x, z, tirer(if n > 0 then B_LISIERE else B_SEC), 0.7, 1.1, "buisson")
				end
			end
		end
	end

	-- 7. Arbres isolés et petits groupes au milieu des prés ; genêts sur les pentes sèches et les crêtes.
	for _ = 1, 900 do
		local x, z = rng.nombre(zone.x0 + 40, zone.x1 - 40), rng.nombre(zone.z0 + 40, zone.z1 - 40)
		local c = creux(x, z)
		if dans(zone.village, x, z, 0) or densite(x, z) > 0 then
			continue
		elseif vu(x, z) and c < -2 and math.noise(x / 90, z / 90, g + 91) > 0.12 then
			for _ = 1, 2 + rng.entier(4) do
				planter(
					x + rng.nombre(-16, 16),
					z + rng.nombre(-16, 16),
					tirer(B_SEC),
					0.8,
					1.25,
					"buisson"
				)
			end
		elseif
					-- De grands prés restent nus ; ailleurs, les vieux arbres vont par familles.
			math.noise(x / 520, z / 520, g + 101)
					+ 0.4 * math.noise(x / 150, z / 150, g + 103)
				> 0.02
			and not serre(x, z, ISOLE_ECART)
		then
			if planter(x, z, tirer(ISOLES), 0.95, 1.22, "isole") and rng.nombre() < 0.42 then
				for _ = 1, 1 + rng.entier(4) do
					local a, q = rng.nombre(0, 2 * math.pi), rng.nombre(13, 34)
					planter(
						x + math.cos(a) * q,
						z + math.sin(a) * q,
						tirer(LISIERES),
						0.65,
						1.05,
						"bouquet",
						12
					)
				end
			end
		end
	end

	-- 8. Rochers : ils affleurent sur les crêtes et les versants raides, par familles, jamais au milieu d'un pré plat.
	local pierres = 0
	for _ = 1, 4000 do
		local x, z = rng.nombre(zone.x0 + 40, zone.x1 - 40), rng.nombre(zone.z0 + 40, zone.z1 - 40)
		local px, pz = pente(x, z)
		local raide = math.sqrt(px * px + pz * pz)
		if
			pierres < ROCHERS
			and (raide > 0.24 or creux(x, z) < -5)
			and math.noise(x / 210, z / 210, g + 131) > 0.12
			and not dans(zone.village, x, z, 0)
			and planter(x, z, tirer(ROCHES), 0.5, 1.0, "rocher", 24)
		then
			pierres += 1
			for _ = 1, rng.entier(3) do
				planter(
					x + rng.nombre(-22, 22),
					z + rng.nombre(-22, 22),
					"rocher_petit_a",
					0.35,
					0.8,
					"rocher",
					9
				)
			end
		end
	end

	-- 9. Jardins : autour des maisons, un fruitier et quelques buissons, jamais devant une rue.
	for _, m in maisons do
		for _ = 1, 3 do
			local a, q = rng.nombre(0, 2 * math.pi), m.r + rng.nombre(11, 24)
			local x, z = m.x + math.cos(a) * q, m.z + math.sin(a) * q
			if rng.nombre() < 0.34 then
				planter(x, z, tirer(VERGER), 0.8, 1.05, "jardin", 16)
			else
				planter(x, z, tirer(B_LISIERE), 0.65, 1.0, "jardin")
			end
		end
	end
	return plants
end

-- Distance (studs) au bord du chemin le plus proche, négative sur le chemin.
function PlanVegetation.versChemin(zone: Zone, x: number, z: number): number
	local mieux = LOIN
	local routes: { { demi: number, axe: { number } } } = zone.routes or {}
	for _, r in routes do
		local axe = r.axe
		for i = 1, #axe - 3, 2 do
			local ax, az, dx, dz = axe[i], axe[i + 1], axe[i + 2] - axe[i], axe[i + 3] - axe[i + 1]
			local t = math.clamp(((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz), 0, 1)
			mieux =
				math.min(mieux, math.sqrt((x - ax - dx * t) ^ 2 + (z - az - dz * t) ^ 2) - r.demi)
		end
	end
	return mieux
end

return PlanVegetation
