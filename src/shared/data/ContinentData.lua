--!strict
-- Valdrenne : continent de 60 km de rayon (1 stud = 1 m). Centre en (0, 0), nord = -Z.
-- Régions, villes, routes et fleuve. Le terrain est calculé à partir de ces données.

local START = { x = 0, z = 57800 } -- origine de la zone de départ dessinée à la main

local ContinentData = {
	id = "valdrenne",
	radius = 60000,
	-- Le terrain lisse de Roblox s'affiche 2 studs au-dessus de la hauteur calculée.
	groundOffset = 2,
	coastNoise = 2600,
	southCoastZ = 58530,
	start = START,
	startHalfSize = 1536,
	regionBlend = 3500,
	chunkSize = 128,
	loadRadius = 960,
	unloadRadius = 1700,
	budgetSeconds = 0.006,

	-- Zone de départ dessinée à la main (coordonnées locales, relatives à `start`).
	startZone = {
		towns = { { 0, 250, 110, 12 }, { -620, 640, 120, 5 }, { 430, -720, 150, 34 } },
		camps = { { 230, 200, 60, 13 }, { 330, 640, 60, 3 }, { -420, -330, 70, 20 } },
		road = {
			{ -620, 640 },
			{ -420, 520 },
			{ -180, 380 },
			{ 0, 250 },
			{ 60, 20 },
			{ 40, -220 },
			{ 180, -460 },
			{ 430, -720 },
		},
		river = {
			{ 820, -1536 },
			{ 760, -900 },
			{ 860, -300 },
			{ 700, 200 },
			{ 760, 560 },
			{ 720, 900 },
		},
	},

	-- Ambiance du continent : couleurs du terrain, eau, ciel (appliquées par SceneryStyle).
	style = {
		materials = {
			Grass = { 134, 190, 96 },
			LeafyGrass = { 112, 172, 90 },
			Ground = { 182, 148, 108 },
			Mud = { 128, 114, 92 },
			Rock = { 152, 150, 164 },
			Slate = { 142, 150, 162 },
			Snow = { 238, 246, 255 },
			Sand = { 236, 218, 170 },
			Cobblestone = { 188, 174, 154 },
			Sandstone = { 214, 172, 124 },
		},
		water = { 70, 196, 202 },
		clockTime = 15.2,
		-- Finitions brillantes (appliquées par CityService sur les bâtiments) :
		-- vitre et fer restent opaques, seuls le matériau et le reflet changent.
		finishes = {
			vitre = { material = "Glass", reflectance = 0.22 },
			fer = { material = "Metal", reflectance = 0.3 },
			eau = { reflectance = 0.3 },
		},
	},

	-- base : altitude moyenne ; hills : collines ; peaks : montagnes
	regions = {
		{
			id = "rives",
			x = 0,
			z = 56000,
			base = 20,
			hills = 26,
			peaks = 0,
			ground = "Grass",
			patch = "LeafyGrass",
		},
		{
			id = "champs_de_sel",
			x = 0,
			z = 47000,
			base = 18,
			hills = 14,
			peaks = 0,
			ground = "Grass",
			patch = "Sand",
		},
		{
			id = "sylve_grise",
			x = 0,
			z = 36000,
			base = 28,
			hills = 34,
			peaks = 0,
			ground = "LeafyGrass",
			patch = "Grass",
		},
		{
			id = "brume_noire",
			x = 15000,
			z = 23000,
			base = 6,
			hills = 10,
			peaks = 0,
			ground = "Mud",
			patch = "LeafyGrass",
		},
		{
			id = "col_noir",
			x = -15000,
			z = 23000,
			base = 60,
			hills = 50,
			peaks = 330,
			ground = "Rock",
			patch = "Grass",
		},
		{
			id = "sablerune",
			x = -36000,
			z = -6000,
			base = 22,
			hills = 30,
			peaks = 0,
			ground = "Sand",
			patch = "Sandstone",
		},
		{
			id = "cendres_vives",
			x = 36000,
			z = -6000,
			base = 45,
			hills = 42,
			peaks = 240,
			ground = "Basalt",
			patch = "CrackedLava",
		},
		{
			id = "couronne_blanche",
			x = 0,
			z = -35000,
			base = 80,
			hills = 55,
			peaks = 280,
			ground = "Snow",
			patch = "Glacier",
		},
		{
			id = "antique_couronne",
			x = 0,
			z = 0,
			base = 24,
			hills = 22,
			peaks = 0,
			ground = "Grass",
			patch = "Slate",
		},
	},

	-- radius : rayon du terrain aplani
	cities = {
		{ id = "brechemoulin", x = 0, z = 48000, y = 24, radius = 520, kind = "ville" },
		{ id = "hautepine", x = 300, z = 36500, y = 34, radius = 460, kind = "ville" },
		{ id = "croquevase", x = 14000, z = 23500, y = 10, radius = 420, kind = "ville" },
		{ id = "cruxmont", x = -13500, z = 23500, y = 70, radius = 420, kind = "ville" },
		{ id = "aureval", x = -420, z = 0, y = 144, radius = 900, kind = "capitale" }, -- sur le plateau (PlateauData.topY)
		{ id = "cantelame", x = -35000, z = -5500, y = 26, radius = 460, kind = "ville" },
		{ id = "brasillon", x = 35000, z = -5500, y = 52, radius = 420, kind = "ville" },
		{ id = "vigile_sur_neige", x = -200, z = -34000, y = 90, radius = 420, kind = "ville" },
		-- villages-relais : voyage rapide et quêtes secondaires
		{ id = "relais_des_salines", x = 120, z = 53000, y = 20, radius = 150, kind = "relais" },
		{ id = "relais_du_gue", x = -150, z = 42500, y = 24, radius = 150, kind = "relais" },
		{ id = "relais_de_la_sylve", x = 100, z = 29000, y = 30, radius = 150, kind = "relais" },
		{ id = "relais_du_lac", x = -300, z = 14000, y = 28, radius = 150, kind = "relais" },
	},

	roads = {
		{
			{ 430, 57080 },
			{ 150, 55400 },
			{ 120, 53000 },
			{ -200, 50600 },
			{ 0, 48000 },
			{ -150, 42500 },
			{ 300, 36500 },
			{ 100, 29000 },
			{ -300, 14000 },
			{ 230, 7340 }, -- pied de la rampe sud (PlateauData)
		},
		{
			{ -230, -7340 }, -- pied de la rampe nord (PlateauData)
			{ -200, -16000 },
			{ -200, -34000 },
		},
		{ { 100, 29000 }, { 6000, 25500 }, { 14000, 23500 }, { 26000, 8000 }, { 35000, -5500 } },
		{
			{ 100, 29000 },
			{ -6000, 25500 },
			{ -13500, 23500 },
			{ -25000, 8000 },
			{ -35000, -5500 },
		},
	},

	river = {
		{ 600, -37000 },
		{ 1800, -18000 },
		-- contourne le plateau central (PlateauData) par l'est, à plus de 9 000 studs du centre
		{ 6500, -12000 },
		{ 9000, -3000 },
		{ 9200, 4000 },
		{ 7000, 14000 },
		{ 2600, 21000 },
		{ 1500, 34000 },
		{ 2100, 45000 },
		{ 900, 54500 },
		{ 820, 56264 },
	},
}

return ContinentData
