--!strict
-- Plan de plantation du monde local : quel biome à quel endroit, quelle essence remplace un ancien arbre, et où
-- pousse un vrai sous-bois dense dans chaque région. Logique pure à graine fixe ; la pose est faite par
-- tools/studio/installer_arbres.luau, qui fournit le sol réel et les places libres.

export type Lieu = { biome: string, voisin: string?, melange: number? }
export type Choix = { modele: string, biome: string }
export type Plant = {
	x: number,
	z: number,
	y: number,
	modele: string,
	biome: string,
	voisin: string?,
	melange: number?,
}
export type Bosquet = { nom: string, x: number, z: number, plants: { Plant } }
-- Rend l'altitude du sol si un arbre peut y pousser, nil sinon.
export type Libre = (x: number, z: number) -> number?

-- Ancres des régions (docs/zones.md) : un point appartient à la plus proche, `poids` agrandit une région.
local ANCRES = {
	{ biome = "rives", x = 0, z = 250, poids = 1.0 },
	{ biome = "rives", x = -620, z = 640, poids = 1.0 },
	{ biome = "rives", x = 700, z = 600, poids = 1.0 },
	{ biome = "champs_de_sel", x = 430, z = -720, poids = 1.15 },
	{ biome = "champs_de_sel", x = 850, z = -250, poids = 1.0 },
	{ biome = "sylve_grise", x = -420, z = -330, poids = 1.1 },
	{ biome = "sylve_grise", x = -800, z = -560, poids = 1.0 },
}
local MONTAGNE = 42 -- studs : au-dessus, les conifères du Col Noir prennent le relais
local MONTAGNE_FONDU = 14 -- studs de passage progressif
local FRONTIERE = 170 -- studs : largeur du passage entre deux régions

-- Ancien arbre -> essences proches. Les essences d'un biome (BIOMES) s'y ajoutent pour la variété.
local FAMILLES: { [string]: { string } } = {
	noisetier = { "noyer", "chene" },
	charme = { "hetre", "chene" },
	orme = { "orme" },
	pin_noir = { "pin_sylvestre" },
	pin_cembro = { "epicea", "sapin" },
	cedre = { "cedre", "sapin" },
	["if"] = { "chene", "cedre" },
	epicea = { "epicea", "sapin" },
	frene = { "frene" },
	noyer = { "noyer" },
	aulne = { "bouleau", "peuplier" },
	erable = { "erable_fourchu", "erable_elance" },
	chataignier = { "chataignier" },
	marronnier = { "chataignier", "chene" },
	saule = { "saule" },
}
local BIOMES: { [string]: { string } } = {
	rives = {
		"erable_fourchu",
		"chene",
		"orme",
		"cerisier",
		"pommier",
		"saule",
		"frene",
		"erable_fourchu",
	},
	champs_de_sel = {
		"erable_elance",
		"peuplier",
		"noyer",
		"hetre",
		"pommier",
		"chataignier",
		"erable_fourchu",
	},
	sylve_grise = { "chene", "hetre", "bouleau", "sapin", "epicea", "orme", "arbre_mort" },
	col_noir = { "sapin", "epicea", "pin_sylvestre", "epicea", "sapin", "arbre_mort" },
}
local PART_FAMILLE = 0.55 -- le reste prend une essence du biome
local AUTOMNE = { erable_elance = true, hetre = true, frene = true }
local PART_AUTOMNE = 0.45 -- dans les champs, près d'un érable sur deux est déjà roux

-- Sous-bois : zone de recherche du centre et essences du couvert.
local SOUS_BOIS = {
	{
		nom = "rives",
		x = 330,
		z = 330,
		rayon = 420,
		essences = { "erable_fourchu", "chene", "orme", "frene" },
	},
	{
		nom = "champs_de_sel",
		x = 820,
		z = -380,
		rayon = 360,
		essences = { "erable_elance", "chataignier", "hetre", "noyer" },
	},
	{
		nom = "sylve_grise",
		x = -430,
		z = -430,
		rayon = 260,
		essences = { "chene", "hetre", "sapin", "bouleau", "chene" },
	},
	{
		nom = "col_noir",
		x = -300,
		z = -1010,
		rayon = 330,
		essences = { "sapin", "epicea", "epicea", "pin_sylvestre" },
	},
}
local PLANTS = 34 -- arbres par sous-bois
local ECART = 12 -- studs entre troncs : les houppiers (18 à 24 studs) se touchent
local LISIERE = 0.35 -- les derniers arbres s'écartent : une lisière irrégulière, pas un disque
local MINIMUM = 24 -- arbres au moins, sinon ce n'est pas un couvert
local PAS_RECHERCHE = 45 -- studs entre deux centres essayés

local PlanArbres = {}
PlanArbres.MINIMUM = MINIMUM

-- Tirage stable dans [0, 1[ : les nombres restent entiers et sous 2^53, donc identiques sur Lune et Roblox.
local function tirage(graine: number, sel: number): number
	local a = (math.floor(math.abs(graine)) * 48271 + sel * 69621 + 12345) % 2147483647
	-- deux tours non linéaires : sans eux, deux tirages d'un même arbre resteraient liés entre eux
	a = (a * (a % 65521 + 1) + sel * 7919) % 2147483647
	a = (a * (a % 65519 + 1) + 40503) % 2147483647
	return a / 2147483647
end

-- Biome d'un point, et biome voisin avec sa part (0 à 0,5) près d'une frontière.
function PlanArbres.lieu(x: number, z: number, y: number): Lieu
	local meilleur, second = nil :: any, nil :: any
	for _, a in ANCRES do
		local d = math.sqrt((a.x - x) ^ 2 + (a.z - z) ^ 2) / a.poids
		if meilleur == nil or d < meilleur.d then
			if meilleur ~= nil and meilleur.biome ~= a.biome then
				second = meilleur
			end
			meilleur = { biome = a.biome, d = d }
		elseif a.biome ~= meilleur.biome and (second == nil or d < second.d) then
			second = { biome = a.biome, d = d }
		end
	end
	if y > MONTAGNE + MONTAGNE_FONDU then
		return { biome = "col_noir" }
	elseif y > MONTAGNE then
		return {
			biome = "col_noir",
			voisin = meilleur.biome,
			melange = 0.5 * (1 - (y - MONTAGNE) / MONTAGNE_FONDU),
		}
	end
	local ecart = if second ~= nil then second.d - meilleur.d else math.huge
	if ecart < FRONTIERE then
		return {
			biome = meilleur.biome,
			voisin = second.biome,
			melange = 0.5 * (1 - ecart / FRONTIERE),
		}
	end
	return { biome = meilleur.biome }
end

-- Âge : un jeune et un ancien pour cinq adultes environ (variantes 01 jeune, 02 et 03 adultes, 04 ancien).
local function variante(graine: number): string
	local t = tirage(graine, 7)
	return if t < 0.14 then "01" elseif t < 0.50 then "02" elseif t < 0.86 then "03" else "04"
end

-- Modèle et palette d'un arbre. `ancien` : nom de l'arbre remplacé, sans le préfixe « Arbre_ », ou nil.
function PlanArbres.choisir(ancien: string?, biome: string, graine: number): Choix
	local liste = BIOMES[biome] or BIOMES.rives
	if ancien ~= nil and biome ~= "col_noir" and tirage(graine, 3) < PART_FAMILLE then
		for prefixe, essences in FAMILLES do
			if string.sub(ancien, 1, #prefixe) == prefixe then
				liste = essences
				break
			end
		end
	end
	local essence = liste[1 + math.floor(tirage(graine, 5) * #liste)]
	local palette = biome
	if essence == "cerisier" then
		palette = "cerisier"
	elseif biome == "champs_de_sel" and AUTOMNE[essence] and tirage(graine, 11) < PART_AUTOMNE then
		palette = "automne"
	end
	return { modele = essence .. "_" .. variante(graine), biome = palette }
end

local function places(
	cx: number,
	cz: number,
	graine: number,
	libre: Libre
): { { x: number, z: number, y: number } }
	local out = {}
	for i = 0, PLANTS + 9 do
		if #out >= PLANTS then
			break
		end
		local a = i * 2.39996 + tirage(graine, i) * 0.5
		local r = ECART * 0.88 * math.sqrt(i + 0.5) * (1 + LISIERE * (i / PLANTS) ^ 3)
			+ (tirage(graine, i + 100) - 0.5) * 3
		local x, z = cx + math.cos(a) * r, cz + math.sin(a) * r
		local y = libre(x, z)
		if y ~= nil then
			table.insert(out, { x = x, z = z, y = y })
		end
	end
	return out
end

-- Un sous-bois par région, au centre le plus dégagé. Une région sans place suffisante est absente du résultat.
function PlanArbres.sousBois(libre: Libre): { Bosquet }
	local out = {}
	for rang, s in SOUS_BOIS do
		local meilleur, mx, mz = {} :: { any }, s.x, s.z
		local n = math.floor(s.rayon / PAS_RECHERCHE)
		for i = -n, n do
			for j = -n, n do
				local x, z = s.x + i * PAS_RECHERCHE, s.z + j * PAS_RECHERCHE
				if (x - s.x) ^ 2 + (z - s.z) ^ 2 <= s.rayon ^ 2 and libre(x, z) ~= nil then
					local p = places(x, z, rang * 1000, libre)
					-- à nombre égal, le centre le plus proche du point voulu
					local gain = #p * 100 - math.sqrt((x - s.x) ^ 2 + (z - s.z) ^ 2) * 0.5
					local actuel = #meilleur * 100
						- math.sqrt((mx - s.x) ^ 2 + (mz - s.z) ^ 2) * 0.5
					if #meilleur == 0 or gain > actuel then
						meilleur, mx, mz = p, x, z
					end
				end
			end
		end
		if #meilleur >= MINIMUM then
			local plants: { Plant } = {}
			for i, p in meilleur do
				local graine = rang * 1000 + i
				-- le couvert d'un sous-bois est fait d'adultes et d'anciens ; un jeune sur huit pousse dessous
				local age = if i % 8 == 0
					then "01"
					elseif i % 5 == 0 then "04"
					elseif i % 2 == 0 then "02"
					else "03"
				local essence = s.essences[1 + math.floor(tirage(graine, 5) * #s.essences)]
				local palette = s.nom
				if s.nom == "champs_de_sel" and AUTOMNE[essence] then
					palette = "automne"
				end
				table.insert(
					plants,
					{ x = p.x, z = p.z, y = p.y, modele = essence .. "_" .. age, biome = palette }
				)
			end
			table.insert(out, { nom = s.nom, x = mx, z = mz, plants = plants })
		end
	end
	return out
end

return PlanArbres
