--!nocheck
-- Auréval : tracés maîtres, dessinés à la main d'après le relief. Même format que src/shared/data/VillePlanData.lua,
-- plus `publics` (bâtiments uniques voulus ici) et `axes` (rues taillées dans la pente, voir aureval_sol.luau).
-- Le reste (rues secondaires, îlots, parcelles) est calculé par VillePlan. Coordonnées monde, en studs.

local function pts(...)
	local v, s = { ... }, {}
	for i = 1, #v, 2 do
		table.insert(s, { x = v[i], z = v[i + 1] })
	end
	return s
end

-- stylua: ignore start
local lieux = {
	-- PORTES : la ville en gradins. On passe la porte sur la crête, on voit tout, on descend en lacet jusqu'aux auberges.
	{
		id = "portes", genre = "ville", graine = "aureval-portes-3",
		centre = { x = -900, z = 1580 }, rayon = 500, aplati = 0.74, contour = { 0.04, 0.05 },
		place = { nom = "Place des Arrivants", x = -760, z = 1450, r = 46 },
		familles = { ville = 1 }, exclus = {}, largeurs = { 20, 14, 10, 34 },
		publics = { "relais", "hospice", "caserne", "bains" },
		axes = { "Montée de la Porte", "Grande Descente", "Rue des Écuries", "Rue des Lanterniers", "Allée de la Tour", "Bretelle de la Porte" },
		-- La porte est au fond d'un col taillé dans la crête (y 193, la roche monte à 224 et plus de chaque côté) : la
		-- bretelle, partie de la Route de la Farine à 53,5, et la montée tiennent ainsi sous 12 %.
		departs = { ["Montée de la Porte"] = 193, ["Bretelle de la Porte"] = 53.5 },
		arrivees = { ["Bretelle de la Porte"] = 193 },
		banquettes = { ["Bretelle de la Porte"] = 5 },
		plateaux = { { x = -850, z = 1899, w = 150, d = 74, yaw = 0, y = 193 }, { x = -800, z = 1806, w = 62, d = 62, yaw = 0, y = 189 } },
		rectangle = { x0 = -1920, x1 = -128, z0 = 896, z1 = 2432 },
		voies = {
			-- Trois branches à 12 % au plus, chacune sur sa terrasse.
			{ nom = "Montée de la Porte", rang = 1, points = pts(-850, 1866, -866, 1826, -950, 1802, -1060, 1798, -1160, 1784, -1212, 1742, -1170, 1702, -1070, 1698, -960, 1706, -860, 1696, -800, 1668, -776, 1626, -812, 1592, -900, 1598, -980, 1588, -1010, 1552, -960, 1512, -860, 1484, -760, 1450) },
			{ nom = "Bretelle de la Porte", rang = 1, points = pts(-1883, 2392, -1774, 2371, -1628, 2287, -1490, 2276, -1397, 2294, -1331, 2273, -1252, 2248, -1142, 2140, -1040, 2042, -942, 1966, -908, 1974, -872, 1964, -852, 1936) },
			{ nom = "Grande Descente", rang = 1, points = pts(-760, 1450, -738, 1380, -745, 1300, -760, 1230, -750, 1160) },
			-- Couloir de vue vers la Tour de la Guilde (cap 336°), 34 studs, sans arbre.
			{ nom = "Allée de la Tour", rang = 4, points = pts(-760, 1450, -811, 1336, -862, 1222) },
			{ nom = "Rue des Écuries", rang = 1, points = pts(-760, 1450, -850, 1420, -940, 1432, -1040, 1410, -1130, 1395, -1240, 1365, -1335, 1335) },
			{ nom = "Rue des Lanterniers", rang = 2, points = pts(-760, 1450, -690, 1480, -610, 1482, -540, 1510, -470, 1500) },
		},
		parvis = {},
		parcs = {
			{ nom = "Pré des Attelages", x = -1075, z = 1476, r = 29 },
			{ nom = "Place du Puits", x = -600, z = 1400, r = 24, pave = true },
			{ nom = "Belvédère", x = -800, z = 1806, r = 22, pave = true },
		},
		quartiers = {
			{ id = "arrivants", x = -760, z = 1450, styles = { "colombage", "forge", "marchand" }, ecart = 0.8, isole = 4, maille = { 91, 140 }, retrait = 2.5 },
			{ id = "montee", x = -1000, z = 1740, styles = { "colombage", "marchand" }, ecart = 0.6, isole = 3, maille = { 240, 200 }, retrait = 2.5 },
			{ id = "ecuries", x = -1150, z = 1430, styles = { "colombage", "forge" }, ecart = 2.5, isole = 0, maille = { 110, 150 }, retrait = 3 },
			{ id = "lanterniers", x = -540, z = 1460, styles = { "colombage", "marchand" }, ecart = 1.5, isole = 4, maille = { 95, 140 }, retrait = 2.5 },
		},
		-- Porte monumentale (Atelier, porte_sud_bas 128 x 63) à cheval sur l'arrivée, et les deux pans de mur.
		fixes = {
			{ nom = "PorteSud_reserve", x = -850, z = 1899, w = 128, d = 63, yaw = 0 },
			{ nom = "MurOuest_reserve", x = -944, z = 1905, w = 60, d = 14, yaw = -8 },
			{ nom = "MurEst_reserve", x = -757, z = 1905, w = 58, d = 14, yaw = 8 },
		},
		points = pts(-760, 1450, -790, 1470, -850, 1860), frontDense = 0.35, camps = {},
		champs = 0, moulins = 0, granges = 0, batiments = { 110, 300 }, doublon = 120,
	},
	-- GRAND MARCHÉ : la ville riche et ronde. Une très grande place, des rues en étoile, des pignons crème et bleus.
	{
		id = "grand_marche", genre = "ville", graine = "aureval-marche-3",
		centre = { x = -700, z = -490 }, rayon = 520, aplati = 0.95, contour = { 0.05, 0.05 },
		place = { nom = "Grand Marché", x = -700, z = -500, r = 92 },
		familles = { ville = 1 }, exclus = {}, largeurs = { 22, 15, 10, 36 },
		publics = { "mairie", "theatre", "bibliotheque", "ecole", "temple", "observatoire" },
		axes = { "Grande Descente", "Cours des Savoirs", "Rue des Libraires", "Rue du Pont", "Chaussée de la Farine", "Rue des Orfèvres", "Rue du Levant" },
		voies = {
			{ nom = "Grande Descente", rang = 1, points = pts(-700, -500, -690, -400, -715, -300, -700, -190, -725, -90, -715, 20) },
			-- Avenue droite, cap 34° : au bout, le dôme de la Bibliothèque.
			{ nom = "Cours des Savoirs", rang = 4, points = pts(-700, -500, -588, -666, -476, -832, -336, -1040) },
			{ nom = "Rue des Libraires", rang = 1, points = pts(-700, -500, -590, -560, -480, -610, -370, -640, -260, -700) },
			{ nom = "Rue du Pont", rang = 1, points = pts(-700, -500, -800, -520, -900, -510, -1010, -545, -1120, -555, -1230, -580, -1330, -581) },
			{ nom = "Chaussée de la Farine", rang = 1, points = pts(-700, -500, -780, -420, -870, -350, -940, -260, -1040, -190, -1130, -110) },
			{ nom = "Rue des Orfèvres", rang = 1, points = pts(-700, -500, -720, -610, -760, -710, -750, -820, -800, -910, -836, -984) },
			{ nom = "Rue du Levant", rang = 1, points = pts(-700, -500, -590, -470, -480, -480, -370, -440, -240, -450) },
			{ nom = "Cours Neuf", rang = 2, boucle = true, points = pts(-440, -480, -470, -620, -580, -730, -755, -765, -900, -690, -975, -535, -925, -330, -800, -215, -705, -195, -560, -250, -470, -350) },
		},
		parvis = {},
		parcs = {
			{ nom = "Jardin des Poids", x = -575, z = -350, r = 34 },
			{ nom = "Place des Changeurs", x = -885, z = -600, r = 26, pave = true },
			{ nom = "Clos des Orfèvres", x = -655, z = -860, r = 32 },
		},
		quartiers = {
			{ id = "marche", x = -700, z = -500, styles = { "marchand" }, ecart = 0.6, isole = 6, maille = { 95, 150 }, retrait = 2.5 },
			{ id = "changeurs", x = -950, z = -560, styles = { "marchand", "colombage" }, ecart = 0.6, isole = 6, maille = { 95, 160 }, retrait = 2.5 },
			{ id = "savoirs", x = -430, z = -760, styles = { "noble" }, ecart = 2.5, isole = 2, maille = { 103, 170 }, retrait = 4 },
			{ id = "orfevres", x = -780, z = -860, styles = { "noble", "marchand" }, ecart = 1.5, isole = 3, maille = { 100, 170 }, retrait = 3 },
			{ id = "farine", x = -880, z = -180, styles = { "colombage", "marchand" }, ecart = 1, isole = 5, maille = { 95, 160 }, retrait = 2.5 },
			{ id = "levant", x = -380, z = -380, styles = { "marchand", "noble" }, ecart = 1, isole = 4, maille = { 95, 165 }, retrait = 2.5 },
		},
		-- Halle des Échos (Atelier) : au sud-est de la place, tournée vers la Bibliothèque et la Tour, sans les cacher.
		fixes = { { nom = "HalleDesEchos_reserve", x = -660, z = -460, w = 84, d = 48, yaw = 45 } },
		points = pts(-720, -520, -745, -480), frontDense = 0.35, camps = {},
		champs = 0, moulins = 0, granges = 0, batiments = { 200, 420 }, doublon = 115,
	},
	-- ENCLUMES : ni place ronde ni anneau. Une longue cour de forges, deux rues qui suivent la pente, des passages courts.
	{
		id = "enclumes", genre = "ville", graine = "aureval-enclumes-4",
		centre = { x = -2960, z = -880 }, rayon = 500, aplati = 0.66, contour = { 0.13, 0.07 },
		place = { nom = "Place du Marteau", x = -2770, z = -842, r = 26 },
		familles = { ville = 1 }, exclus = {}, largeurs = { 20, 15, 11, 46 },
		publics = { "beffroi", "fonderie", "entrepot", "bourse" },
		axes = { "Cour du Marteau", "Rue du Fer", "Chaussée des Fonderies", "Rue Haute des Soufflets", "Rue Basse de la Trempe", "Percée de la Tour" },
		voies = {
			{ nom = "Rue du Fer", rang = 1, points = pts(-2770, -842, -2680, -812, -2600, -790, -2520, -740) },
			{ nom = "Cour du Marteau", rang = 4, points = pts(-2770, -842, -2860, -858, -2960, -884, -3070, -900) },
			{ nom = "Chaussée des Fonderies", rang = 1, points = pts(-3070, -900, -3160, -912, -3250, -950, -3350, -955, -3440, -990) },
			{ nom = "Rue Haute des Soufflets", rang = 2, points = pts(-2600, -790, -2680, -905, -2790, -985, -2920, -1010, -3060, -1040, -3180, -1050, -3290, -1100) },
			{ nom = "Rue Basse de la Trempe", rang = 2, points = pts(-2680, -812, -2770, -725, -2890, -712, -3010, -752, -3130, -770, -3230, -740, -3330, -770) },
			-- Couloir de vue vers la Tour de la Guilde (cap 349°).
			{ nom = "Percée de la Tour", rang = 4, points = pts(-2960, -884, -2985, -1010, -3010, -1140) },
		},
		parvis = {},
		parcs = {
			{ nom = "Cour des Compagnons", x = -2560, z = -860, r = 24, pave = true },
			{ nom = "Bassin de Trempe", x = -3070, z = -690, r = 30 },
		},
		quartiers = {
			{ id = "forges", x = -2950, z = -880, styles = { "forge" }, ecart = 0.8, isole = 3, maille = { 120, 130 }, retrait = 3 },
			{ id = "compagnons", x = -2620, z = -820, styles = { "forge", "marchand", "colombage" }, ecart = 1.2, isole = 4, maille = { 100, 140 }, retrait = 2.5 },
			{ id = "trempe", x = -2900, z = -680, styles = { "forge", "marchand" }, ecart = 1, isole = 3, maille = { 105, 140 }, retrait = 2.5 },
			{ id = "fonderies", x = -3280, z = -950, styles = { "forge", "colombage" }, ecart = 3, isole = 0, maille = { 115, 150 }, retrait = 4 },
		},
		-- Siège de la Guilde des Enclumes, au bout de la cour, face à elle.
		fixes = { { nom = "GuildeDesEnclumes_reserve", x = -3118, z = -872, w = 40, d = 34, yaw = -100 } },
		points = pts(-2770, -842, -2900, -868), frontDense = 0.35, camps = {},
		champs = 0, moulins = 0, granges = 0, batiments = { 130, 320 }, doublon = 125,
	},
	-- FAUBOURGS : l'avenue plantée qui relie les Portes au Grand Marché, maisons à jardin et vergers.
	{
		id = "faubourg_sud", genre = "ville", graine = "aureval-faubourg-s2",
		centre = { x = -745, z = 890 }, rayon = 285, aplati = 0.95, contour = { 0.03, 0.05 },
		place = { nom = "Place de la Halte", x = -765, z = 850, r = 34 },
		familles = { ville = 1 }, exclus = {}, largeurs = { 20, 14, 10 },
		publics = { "halle" },
		axes = { "Grande Descente", "Avenue des Tilleuls", "Rue des Vergers", "Rue des Potiers" },
		voies = {
			{ nom = "Grande Descente", rang = 1, points = pts(-750, 1160, -725, 1070, -740, 960, -765, 850) },
			{ nom = "Avenue des Tilleuls", rang = 1, points = pts(-765, 850, -750, 740, -720, 660, -735, 600) },
			{ nom = "Rue des Vergers", rang = 2, points = pts(-765, 850, -850, 830, -940, 850) },
			{ nom = "Rue des Potiers", rang = 2, points = pts(-765, 850, -670, 870, -580, 840) },
		},
		parvis = {}, parcs = { { nom = "Verger de la Halte", x = -865, z = 930, r = 32 } },
		quartiers = {
			{ id = "faubourg", x = -745, z = 890, styles = { "colombage", "marchand" }, ecart = 3.5, isole = 0, maille = { 130, 140 }, retrait = 4 },
		},
		fixes = {}, points = pts(-765, 850), frontDense = 0.6, camps = {},
		champs = 0, moulins = 0, granges = 0, batiments = { 40, 140 }, doublon = 115,
	},
	{
		id = "faubourg_nord", genre = "ville", graine = "aureval-faubourg-n2",
		centre = { x = -725, z = 310 }, rayon = 290, aplati = 0.95, contour = { 0.04, 0.03 },
		place = { nom = "Place des Tilleuls", x = -735, z = 340, r = 30 },
		familles = { ville = 1 }, exclus = {}, largeurs = { 20, 14, 10 },
		publics = {},
		axes = { "Avenue des Tilleuls", "Grande Descente", "Rue du Moulin Bas", "Rue des Brodeuses" },
		voies = {
			{ nom = "Avenue des Tilleuls", rang = 1, points = pts(-735, 600, -750, 520, -715, 430, -735, 340) },
			{ nom = "Grande Descente", rang = 1, points = pts(-735, 340, -755, 240, -730, 130, -715, 20) },
			{ nom = "Rue du Moulin Bas", rang = 2, points = pts(-735, 340, -830, 325, -920, 345) },
			{ nom = "Rue des Brodeuses", rang = 2, points = pts(-735, 340, -640, 360, -550, 325) },
		},
		parvis = {}, parcs = { { nom = "Clos des Tilleuls", x = -640, z = 260, r = 30 } },
		quartiers = {
			{ id = "faubourg", x = -725, z = 310, styles = { "marchand", "colombage" }, ecart = 3, isole = 0, maille = { 125, 140 }, retrait = 4 },
		},
		fixes = {}, points = pts(-735, 340), frontDense = 0.6, camps = {},
		champs = 0, moulins = 0, granges = 0, batiments = { 40, 140 }, doublon = 115,
	},
}
-- stylua: ignore end

return { lieux = lieux }
