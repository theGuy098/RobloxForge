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
	-- PORTES : la ville en gradins. On entre par la crête, on voit tout, on descend en lacet jusqu'aux auberges.
	{
		id = "portes", genre = "ville", graine = "aureval-portes-1",
		centre = { x = -870, z = 1590 }, rayon = 480, aplati = 0.72, contour = { 0.04, 0.05 },
		place = { nom = "Place des Arrivants", x = -760, z = 1480, r = 46 },
		familles = { ville = 1 }, exclus = {}, largeurs = { 20, 14, 10 },
		publics = { "relais", "hospice", "caserne", "bains" },
		axes = { "Montée de la Porte", "Grande Descente" },
		voies = {
			{ nom = "Montée de la Porte", rang = 1, points = pts(-850, 1899, -905, 1862, -985, 1838, -1075, 1836, -1160, 1812, -1212, 1762, -1198, 1706, -1130, 1676, -1040, 1664, -950, 1640, -870, 1590, -810, 1530, -760, 1480) },
			{ nom = "Grande Descente", rang = 1, points = pts(-760, 1480, -735, 1410, -745, 1330, -760, 1240, -750, 1160) },
			{ nom = "Rue des Écuries", rang = 1, points = pts(-760, 1480, -840, 1450, -930, 1455, -1020, 1430, -1120, 1420, -1230, 1390) },
			{ nom = "Rue des Lanterniers", rang = 2, points = pts(-760, 1480, -690, 1510, -620, 1505, -550, 1530, -480, 1520) },
			{ nom = "Rue du Rempart", rang = 2, points = pts(-1130, 1676, -1165, 1600, -1160, 1520, -1120, 1420) },
		},
		parvis = {},
		parcs = {
			{ nom = "Pré des Attelages", x = -1010, z = 1530, r = 36 },
			{ nom = "Place du Puits", x = -590, z = 1420, r = 24, pave = true },
		},
		quartiers = {
			{ id = "arrivants", x = -760, z = 1480, styles = { "colombage", "forge", "marchand" }, ecart = 0.8, isole = 4, maille = { 91, 140 }, retrait = 2.5 },
			{ id = "montee", x = -1050, z = 1780, styles = { "colombage" }, ecart = 0.6, isole = 3, maille = { 200, 200 }, retrait = 2.5 },
			{ id = "ecuries", x = -1150, z = 1430, styles = { "colombage", "forge" }, ecart = 2.5, isole = 0, maille = { 110, 150 }, retrait = 3 },
			{ id = "lanterniers", x = -540, z = 1480, styles = { "colombage" }, ecart = 1.5, isole = 4, maille = { 95, 140 }, retrait = 2.5 },
		},
		fixes = {}, points = pts(-760, 1480, -790, 1500), frontDense = 0.35, camps = {},
		champs = 0, moulins = 0, granges = 0, batiments = { 120, 300 }, doublon = 75,
	},
	-- GRAND MARCHÉ : la ville riche et ronde. Une très grande place, des rues en étoile, des pignons crème et bleus.
	{
		id = "grand_marche", genre = "ville", graine = "aureval-marche-1",
		centre = { x = -700, z = -490 }, rayon = 520, aplati = 0.95, contour = { 0.03, 0.04 },
		place = { nom = "Grand Marché", x = -700, z = -500, r = 92 },
		familles = { ville = 1 }, exclus = {}, largeurs = { 22, 15, 10 },
		publics = { "mairie", "bourse", "theatre", "bibliotheque", "ecole", "temple", "observatoire" },
		axes = { "Grande Descente", "Cours des Savoirs", "Rue du Pont", "Chaussée de la Farine" },
		voies = {
			{ nom = "Grande Descente", rang = 1, points = pts(-700, -500, -690, -400, -715, -300, -700, -190, -725, -90, -715, 20) },
			{ nom = "Cours des Savoirs", rang = 1, points = pts(-700, -500, -600, -560, -500, -640, -380, -700, -270, -790, -190, -880) },
			{ nom = "Rue du Pont", rang = 1, points = pts(-700, -500, -800, -520, -900, -510, -1010, -545, -1120, -560, -1230, -600) },
			{ nom = "Chaussée de la Farine", rang = 1, points = pts(-700, -500, -780, -420, -870, -350, -940, -260, -1040, -190, -1130, -110) },
			{ nom = "Rue des Orfèvres", rang = 1, points = pts(-700, -500, -720, -610, -760, -710, -750, -820, -800, -930, -790, -1000) },
			{ nom = "Rue du Levant", rang = 1, points = pts(-700, -500, -590, -470, -480, -480, -370, -440, -240, -450) },
			{ nom = "Cours Neuf", rang = 2, boucle = true, points = pts(-440, -480, -470, -620, -580, -730, -755, -765, -900, -690, -975, -535, -925, -330, -800, -215, -705, -195, -560, -250, -470, -350) },
		},
		parvis = {},
		parcs = {
			{ nom = "Jardin des Poids", x = -575, z = -350, r = 34 },
			{ nom = "Place des Changeurs", x = -885, z = -600, r = 26, pave = true },
			{ nom = "Clos des Orfèvres", x = -620, z = -860, r = 32 },
		},
		quartiers = {
			{ id = "marche", x = -700, z = -500, styles = { "marchand" }, ecart = 0.6, isole = 6, maille = { 95, 150 }, retrait = 2.5 },
			{ id = "changeurs", x = -950, z = -560, styles = { "marchand", "colombage" }, ecart = 0.6, isole = 6, maille = { 95, 160 }, retrait = 2.5 },
			{ id = "savoirs", x = -430, z = -760, styles = { "noble" }, ecart = 2.5, isole = 2, maille = { 103, 170 }, retrait = 4 },
			{ id = "orfevres", x = -780, z = -860, styles = { "noble", "marchand" }, ecart = 1.5, isole = 3, maille = { 100, 170 }, retrait = 3 },
			{ id = "farine", x = -880, z = -180, styles = { "colombage", "marchand" }, ecart = 1, isole = 5, maille = { 95, 160 }, retrait = 2.5 },
			{ id = "levant", x = -380, z = -380, styles = { "marchand", "noble" }, ecart = 1, isole = 4, maille = { 95, 165 }, retrait = 2.5 },
		},
		-- Place gardée libre pour la Halle des Échos (Atelier), au nord de la place, face à la Grande Descente.
		fixes = { { nom = "HalleDesEchos_reserve", x = -700, z = -548, w = 84, d = 48, yaw = 180 } },
		points = pts(-700, -470, -730, -450), frontDense = 0.35, camps = {},
		champs = 0, moulins = 0, granges = 0, batiments = { 200, 420 }, doublon = 80,
	},
	-- ENCLUMES : la ville rouge et noire. Cours de travail larges, beffroi, fonderie, fumées ; rues droites et courtes.
	{
		id = "enclumes", genre = "ville", graine = "aureval-enclumes-1",
		centre = { x = -2960, z = -880 }, rayon = 440, aplati = 0.9, contour = { 0.05, 0.03 },
		place = { nom = "Place du Marteau", x = -2920, z = -860, r = 52 },
		familles = { ville = 1 }, exclus = {}, largeurs = { 22, 16, 11 },
		publics = { "beffroi", "fonderie", "entrepot" },
		axes = { "Rue du Fer", "Chaussée des Fonderies" },
		voies = {
			{ nom = "Rue du Fer", rang = 1, points = pts(-2920, -860, -2820, -840, -2720, -800, -2620, -790, -2520, -740) },
			{ nom = "Chaussée des Fonderies", rang = 1, points = pts(-2920, -860, -3010, -900, -3110, -900, -3210, -950, -3330, -960) },
			{ nom = "Rue des Soufflets", rang = 1, points = pts(-2920, -860, -2940, -970, -2920, -1070, -2950, -1170, -2930, -1240) },
			{ nom = "Rue de la Trempe", rang = 1, points = pts(-2920, -860, -2930, -760, -2970, -660, -2960, -560, -2980, -510) },
			{ nom = "Tour des Forges", rang = 2, boucle = true, points = pts(-2715, -805, -2760, -970, -2925, -1065, -3110, -1010, -3190, -940, -3150, -760, -2970, -665, -2800, -690) },
		},
		parvis = {},
		parcs = {
			{ nom = "Cour des Fondeurs", x = -3090, z = -840, r = 28, pave = true },
			{ nom = "Cour des Compagnons", x = -2830, z = -935, r = 26, pave = true },
			{ nom = "Bassin de Trempe", x = -2860, z = -745, r = 32 },
		},
		quartiers = {
			{ id = "forges", x = -2940, z = -870, styles = { "forge" }, ecart = 0.8, isole = 3, maille = { 95, 150 }, retrait = 3 },
			{ id = "compagnons", x = -2650, z = -800, styles = { "forge", "colombage" }, ecart = 1.2, isole = 4, maille = { 95, 155 }, retrait = 2.5 },
			{ id = "fonderies", x = -3240, z = -920, styles = { "forge" }, ecart = 3, isole = 0, maille = { 115, 170 }, retrait = 4 },
		},
		-- Place gardée libre pour le siège de la Guilde des Enclumes.
		fixes = { { nom = "GuildeDesEnclumes_reserve", x = -2945, z = -878, w = 34, d = 26, yaw = 65 } },
		points = pts(-2900, -840), frontDense = 0.35, camps = {},
		champs = 0, moulins = 0, granges = 0, batiments = { 130, 320 }, doublon = 75,
	},
	-- FAUBOURGS : l'avenue plantée qui relie les Portes au Grand Marché, maisons à jardin et vergers.
	{
		id = "faubourg_sud", genre = "ville", graine = "aureval-faubourg-s2",
		centre = { x = -745, z = 890 }, rayon = 285, aplati = 0.95, contour = { 0.03, 0.05 },
		place = { nom = "Place de la Halte", x = -765, z = 850, r = 34 },
		familles = { ville = 1 }, exclus = {}, largeurs = { 20, 14, 10 },
		publics = { "halle" },
		axes = { "Grande Descente", "Avenue des Tilleuls" },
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
		champs = 0, moulins = 0, granges = 0, batiments = { 40, 140 }, doublon = 75,
	},
	{
		id = "faubourg_nord", genre = "ville", graine = "aureval-faubourg-n2",
		centre = { x = -725, z = 310 }, rayon = 290, aplati = 0.95, contour = { 0.04, 0.03 },
		place = { nom = "Place des Tilleuls", x = -735, z = 340, r = 30 },
		familles = { ville = 1 }, exclus = {}, largeurs = { 20, 14, 10 },
		publics = {},
		axes = { "Avenue des Tilleuls", "Grande Descente" },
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
		champs = 0, moulins = 0, granges = 0, batiments = { 40, 140 }, doublon = 75,
	},
}
-- stylua: ignore end

return { lieux = lieux }
