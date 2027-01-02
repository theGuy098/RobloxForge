--!strict
-- Outils et petites choses tenues pendant les gestes de la vie, même format que GestureData.objects.
-- « mid » : le manche suit la ligne des deux mains (de la gauche vers la droite = axe x, le fer est du côté x).
-- « R » / « L » : l'outil sort du poing du côté du pouce (axe -z). « body » : posé, hauteur depuis le sol.
-- `decor` : meubles de la planche d'images seulement. En jeu, le vrai meuble est déjà dans le monde.

local Objets = {}

local FERME = { 90, 90.1 } -- rien ne s'ouvre
local TOUR = { 0, 0, 90 } -- cylindre debout
local AVANT = { 0, 90, 0 } -- cylindre couché le long de z

-- Creuset droit, puis penché pour verser (repère « mid »).
local BAS, VERSE = { 40, 0, 0 }, { -45, 0, 0 }

-- Des pièces de formes différentes dans une même liste.
local function pieces(...: any): { any }
	return { ... }
end

local function debout(
	x: number,
	y: number,
	z: number,
	large: number,
	haut: number,
	color: string
): any
	return {
		size = { haut, large, large },
		rot = TOUR,
		pivot = { x, y, z },
		shape = "cylinder",
		color = color,
	}
end

-- Canne à pêche le long de x ; la ligne pend au bout.
local function canne(): { any }
	return {
		{ size = { 1.3, 0.17, 0.17 }, color = "leatherDark", pivot = { -0.1, 0, 0 } },
		{ size = { 2.0, 0.12, 0.12 }, color = "wood", pivot = { 1.5, 0, 0 } },
		{ size = { 2.2, 0.07, 0.07 }, color = "woodDark", pivot = { 3.5, 0, 0 } },
		{ size = { 0.1, 0.2, 0.2 }, color = "brass", pivot = { 0.62, 0, 0 } },
		{ size = { 0.1, 0.16, 0.16 }, color = "brass", pivot = { 2.45, 0, 0 } },
	}
end

-- Fiole ventrue, liquide rouge ; à l'ouverture le bouchon saute et disparaît.
local function fiole(): { any }
	return pieces(
		{ size = { 0.56, 0.56, 0.56 }, shape = "ball", color = "foam", clear = 0.5 },
		{ size = { 0.46, 0.46, 0.46 }, shape = "ball", color = "wax", pivot = { 0, -0.03, 0 } },
		debout(0, 0.38, 0, 0.2, 0.32, "foam"),
		debout(0, 0.3, 0, 0.27, 0.07, "brass"),
		debout(0, 0.54, 0, 0.27, 0.06, "foam"),
		{
			size = { 0.2, 0.17, 0.17 },
			rot = TOUR,
			pivot = { 0, 0.64, 0 },
			shape = "cylinder",
			color = "leather",
			openSize = { 0.02, 0.02, 0.02 },
			openClear = 1,
		}
	)
end

Objets.objets = {
	pioche = {
		modele = "pioche",
		appear = 0.1,
		open = FERME,
		stations = { { t = 0, on = "mid" } },
		parts = pieces(
			{ size = { 2.7, 0.15, 0.17 }, color = "wood", pivot = { 0.35, 0, 0 } },
			{ size = { 0.4, 0.2, 0.22 }, color = "leatherDark", pivot = { -0.78, 0, 0 } },
			{ size = { 0.26, 0.26, 0.5 }, color = "iron", pivot = { 1.6, 0, 0 } },
			-- Les deux pointes se courbent vers le manche.
			{
				size = { 0.18, 0.18, 0.85 },
				color = "iron",
				pivot = { 1.53, 0, 0.6 },
				rot = { 0, -14, 0 },
			},
			{
				size = { 0.18, 0.18, 0.85 },
				color = "iron",
				pivot = { 1.53, 0, -0.6 },
				rot = { 0, 14, 0 },
			}
		),
	},
	cognee = {
		modele = "hache",
		appear = 0.1,
		open = FERME,
		stations = { { t = 0, on = "mid" } },
		parts = pieces(
			{ size = { 2.5, 0.15, 0.18 }, color = "wood", pivot = { 0.3, 0, 0 } },
			{ size = { 0.4, 0.2, 0.23 }, color = "leatherDark", pivot = { -0.75, 0, 0 } },
			{ size = { 0.36, 0.42, 0.2 }, color = "iron", pivot = { 1.42, 0.05, 0 } },
			{ size = { 0.62, 0.34, 0.1 }, color = "iron", pivot = { 1.42, 0.4, 0 } },
			{ size = { 0.74, 0.08, 0.05 }, color = "parchmentEdge", pivot = { 1.42, 0.6, 0 } }
		),
	},
	faucille = {
		modele = "faucille",
		appear = 0.1,
		open = FERME,
		stations = { { t = 0, on = "R", at = { 0, -0.12, 0 } } },
		parts = pieces({ size = { 0.15, 0.15, 0.6 }, color = "wood" }, {
			size = { 0.06, 0.12, 0.5 },
			color = "iron",
			pivot = { 0.02, 0, -0.52 },
			rot = { 0, -18, 0 },
		}, {
			size = { 0.06, 0.13, 0.5 },
			color = "iron",
			pivot = { -0.02, 0, -0.92 },
			rot = { 0, 24, 0 },
		}, {
			size = { 0.06, 0.12, 0.5 },
			color = "iron",
			pivot = { -0.32, 0, -1.2 },
			rot = { 0, 68, 0 },
		}, {
			size = { 0.06, 0.09, 0.36 },
			color = "iron",
			pivot = { -0.68, 0, -1.2 },
			rot = { 0, 112, 0 },
		}),
	},
	-- Brassée de tiges dans la main gauche.
	gerbe = {
		modele = "gerbe",
		appear = 0.55,
		open = FERME,
		stations = { { t = 0, on = "L", at = { 0.14, -0.2, 0 } } },
		parts = pieces(
			{ size = { 0.1, 0.1, 1.5 }, color = "rope", rot = { 5, 6, 0 } },
			{ size = { 0.1, 0.1, 1.4 }, color = "parchmentEdge", rot = { -6, -5, 0 } },
			{ size = { 0.1, 0.1, 1.55 }, color = "rope", rot = { 0, -9, 0 } },
			{ size = { 0.34, 0.34, 0.3 }, color = "brass", pivot = { 0, 0, -0.76 } }
		),
	},
	panier_sol = {
		modele = "panier_garni",
		appear = 0.3,
		open = FERME,
		stations = { { t = 0, on = "body", at = { -0.55, 0, -1.5 } } },
		parts = pieces(
			debout(0, 0.32, 0, 1.0, 0.6, "rope"),
			debout(0, 0.6, 0, 1.12, 0.12, "leather"),
			debout(0, 0.66, 0, 0.9, 0.04, "woodDark"),
			{ size = { 0.08, 0.08, 1.05 }, color = "leather", pivot = { 0, 1.2, 0 } },
			{ size = { 0.08, 0.6, 0.08 }, color = "leather", pivot = { 0, 0.92, 0.5 } },
			{ size = { 0.08, 0.6, 0.08 }, color = "leather", pivot = { 0, 0.92, -0.5 } }
		),
	},
	-- Le panier pend au bras gauche.
	panier_bras = {
		modele = "panier_au_bras",
		appear = 0.1,
		open = FERME,
		stations = { { t = 0, on = "L", at = { 0.62, 0.05, 0 }, rot = { 0, 0, -90 } } },
		parts = pieces(
			debout(0, 0, 0, 1.0, 0.55, "rope"),
			debout(0, 0.28, 0, 1.1, 0.12, "leather"),
			debout(0, 0.33, 0, 0.9, 0.04, "woodDark"),
			{
				size = { 0.26, 0.26, 0.26 },
				shape = "ball",
				color = "heart",
				pivot = { 0.12, 0.38, 0.15 },
			},
			{
				size = { 0.26, 0.26, 0.26 },
				shape = "ball",
				color = "wax",
				pivot = { -0.14, 0.38, -0.12 },
			}
		),
	},
	champignon = {
		modele = "champignon",
		appear = 0.92,
		gone = 1.66,
		open = FERME,
		stations = { { t = 0, on = "R", at = { -0.14, -0.34, 0 } } },
		parts = pieces(
			{ size = { 0.14, 0.32, 0.14 }, color = "page" },
			{ size = { 0.42, 0.14, 0.42 }, color = "wax", pivot = { 0, 0.18, 0 } },
			{ size = { 0.3, 0.1, 0.3 }, color = "wax", pivot = { 0, 0.28, 0 } },
			{ size = { 0.1, 0.05, 0.1 }, color = "page", pivot = { 0.08, 0.34, 0 } }
		),
	},
	fruit = {
		modele = "pomme",
		appear = 0.9,
		gone = 1.78,
		open = FERME,
		stations = { { t = 0, on = "R", at = { -0.22, -0.2, 0 } } },
		parts = pieces(
			{ size = { 0.4, 0.4, 0.4 }, shape = "ball", color = "wax" },
			{
				size = { 0.12, 0.32, 0.32 },
				shape = "ball",
				color = "heart",
				pivot = { -0.15, 0.05, 0 },
			},
			{ size = { 0.05, 0.2, 0.05 }, color = "woodDark", pivot = { 0, 0.24, 0 } },
			{ size = { 0.05, 0.05, 0.2 }, color = "leather", pivot = { 0, 0.3, 0.1 } }
		),
	},
	canne = {
		modele = "canne_a_peche",
		appear = 0,
		open = FERME,
		stations = { { t = 0, on = "mid" } },
		parts = canne(),
	},
	-- La prise : la canne passe des deux mains à la main droite.
	canne_finie = {
		modele = "canne_a_peche",
		appear = 0,
		gone = 2.55,
		open = FERME,
		stations = {
			{ t = 0, on = "mid" },
			{ t = 0.38, on = "mid" },
			{ t = 0.75, on = "R", at = { 0, -0.12, 0 }, rot = AVANT },
		},
		parts = canne(),
	},
	poisson = {
		modele = "poisson",
		appear = 0.5,
		gone = 2.35,
		open = FERME,
		stations = { { t = 0, on = "L", at = { 0.05, -0.3, 0 } } },
		parts = pieces(
			-- Tenu par la ligne : il pend sous le poing (axe z de la main).
			{ size = { 0.03, 0.03, 0.4 }, color = "page", pivot = { 0, 0, 0.3 } },
			{ size = { 0.24, 0.42, 1.0 }, color = "leatherBlue", pivot = { 0, 0, 1.0 } },
			{ size = { 0.2, 0.3, 0.9 }, color = "page", pivot = { 0, -0.1, 1.0 } },
			{ size = { 0.18, 0.3, 0.3 }, color = "leatherBlue", pivot = { 0, 0, 0.42 } },
			{ size = { 0.06, 0.56, 0.3 }, color = "iron", pivot = { 0, 0, 1.62 } }
		),
	},

	couteau = {
		modele = "couteau_cuisine",
		appear = 0.12,
		open = FERME,
		stations = { { t = 0, on = "R", at = { 0, -0.12, 0 } } },
		parts = pieces(
			{ size = { 0.13, 0.15, 0.45 }, color = "woodDark" },
			{ size = { 0.15, 0.17, 0.06 }, color = "brass", pivot = { 0, 0, -0.24 } },
			{ size = { 0.05, 0.3, 0.72 }, color = "iron", pivot = { 0, -0.08, -0.62 } },
			{ size = { 0.05, 0.18, 0.2 }, color = "iron", pivot = { 0, -0.02, -1.06 } }
		),
	},
	-- Longue cuillère : elle descend du côté du petit doigt, comme on tient une louche.
	cuillere = {
		modele = "louche",
		appear = 0.12,
		open = FERME,
		stations = { { t = 0, on = "R", at = { 0, -0.12, 0 } } },
		parts = pieces(
			{ size = { 0.11, 0.11, 1.7 }, color = "wood", pivot = { 0, 0, 0.55 } },
			{ size = { 0.15, 0.15, 0.2 }, color = "leatherDark", pivot = { 0, 0, -0.32 } },
			{ size = { 0.34, 0.12, 0.42 }, color = "wood", pivot = { 0, 0, 1.5 } },
			{ size = { 0.24, 0.05, 0.3 }, color = "woodDark", pivot = { 0, -0.07, 1.5 } }
		),
	},
	broche = {
		modele = "broche",
		appear = 0.12,
		open = FERME,
		stations = { { t = 0, on = "R", at = { 0, -0.12, 0 } } },
		parts = pieces(
			{ size = { 0.07, 0.07, 2.2 }, color = "iron", pivot = { 0, 0, -0.8 } },
			{ size = { 0.15, 0.15, 0.5 }, color = "wood", pivot = { 0, 0, 0.1 } },
			{ size = { 0.42, 0.46, 0.4 }, color = "leather", pivot = { 0, 0, -0.95 } },
			{ size = { 0.36, 0.38, 0.32 }, color = "cloth", pivot = { 0, 0, -1.34 } },
			{ size = { 0.38, 0.42, 0.34 }, color = "leather", pivot = { 0, 0, -1.7 } }
		),
	},
	sel = {
		appear = 0.55,
		gone = 1.15,
		open = { 0.6, 1.1 },
		stations = { { t = 0, on = "R", at = { 0, -0.36, 0 }, rot = { 0, 0, 0 } } },
		parts = pieces(
			{ size = { 0.1, 0.1, 0.1 }, color = "page" },
			{ size = { 0.05, 0.05, 0.05 }, color = "page", openAt = { 0.05, -0.55, 0.06 } },
			{
				size = { 0.05, 0.05, 0.05 },
				color = "page",
				openAt = { -0.08, -0.7, 0 },
				delay = 0.06,
			},
			{
				size = { 0.05, 0.05, 0.05 },
				color = "page",
				openAt = { 0.02, -0.6, -0.08 },
				delay = 0.12,
			}
		),
	},
	plat = {
		modele = "plat_garni",
		appear = 0.12,
		gone = 0.88,
		open = FERME,
		stations = { { t = 0, on = "mid", at = { 0, 0.08, 0 }, rot = { 50, 0, 0 } } },
		parts = pieces(
			debout(0, 0, 0, 1.15, 0.1, "woodDark"),
			debout(0, 0.1, 0, 0.85, 0.2, "brass"),
			debout(0, 0.2, 0, 0.72, 0.08, "leather"),
			{
				size = { 0.26, 0.2, 0.26 },
				shape = "ball",
				color = "wax",
				pivot = { 0.12, 0.26, 0.08 },
			},
			{
				size = { 0.24, 0.2, 0.24 },
				shape = "ball",
				color = "beer",
				pivot = { -0.15, 0.26, -0.08 },
			}
		),
	},
	couvert = {
		modele = "cuillere",
		appear = 0.3,
		open = FERME,
		stations = { { t = 0, on = "R", at = { 0, -0.14, 0 } } },
		parts = pieces(
			{ size = { 0.07, 0.07, 0.6 }, color = "wood", pivot = { 0, 0, -0.15 } },
			{ size = { 0.18, 0.08, 0.22 }, color = "wood", pivot = { 0, 0, -0.52 } },
			{ size = { 0.13, 0.06, 0.15 }, color = "beer", pivot = { 0, 0.04, -0.52 } },
			{ size = { 0.09, 0.09, 0.12 }, color = "woodDark", pivot = { 0, 0, 0.18 } }
		),
	},
	-- Gobelet tenu par le flanc, droit quand le pouce est en haut.
	gobelet = {
		modele = "gobelet",
		appear = 0.2,
		gone = 2.3,
		open = FERME,
		stations = { { t = 0, on = "R", at = { -0.24, -0.16, 0 }, rot = { -90, 0, 0 } } },
		parts = pieces(
			debout(0, 0, 0, 0.42, 0.55, "wood"),
			debout(0, 0.2, 0, 0.46, 0.07, "brass"),
			debout(0, -0.2, 0, 0.46, 0.07, "brass"),
			debout(0, 0.26, 0, 0.36, 0.06, "beer")
		),
	},

	-- Gestes de Metiers : fiole au goulot du côté du pouce, son bouchon part quand l'autre main le touche.
	fiole = {
		appear = 0.12,
		gone = 1.3,
		open = { 0.28, 0.34 },
		stations = { { t = 0, on = "R", at = { -0.3, -0.18, 0 }, rot = { -90, 0, 0 } } },
		parts = fiole(),
	},
	fiole_melange = {
		appear = 0.12,
		gone = 1.85,
		open = FERME,
		stations = { { t = 0, on = "R", at = { -0.3, -0.18, 0 }, rot = { -90, 0, 0 } } },
		parts = fiole(),
	},
	pain = {
		appear = 0.12,
		gone = 1.75,
		open = FERME,
		stations = { { t = 0, on = "R", at = { -0.22, -0.16, 0 }, rot = { -90, 0, 0 } } },
		parts = pieces(
			{ size = { 0.36, 0.62, 0.34 }, color = "cloth", pivot = { 0, 0.1, 0 } },
			{ size = { 0.3, 0.72, 0.28 }, color = "leather", pivot = { 0, 0.1, 0 } },
			{ size = { 0.38, 0.06, 0.2 }, color = "parchment", pivot = { 0, 0.24, 0 } },
			{ size = { 0.38, 0.06, 0.2 }, color = "parchment", pivot = { 0, 0.02, 0 } }
		),
	},
	-- Sur la paume gauche.
	bol_main = {
		modele = "bol",
		appear = 0.12,
		gone = 2.15,
		open = FERME,
		stations = { { t = 0, on = "L", at = { 0.3, 0, 0 }, rot = { 0, 0, -90 } } },
		parts = pieces(
			debout(0, 0, 0, 0.68, 0.3, "woodDark"),
			debout(0, 0.15, 0, 0.56, 0.04, "beer"),
			debout(0, -0.14, 0, 0.4, 0.08, "wood"),
			debout(0.1, 0.17, 0.08, 0.14, 0.05, "cloth")
		),
	},
	couvert_debout = {
		modele = "cuillere",
		appear = 0.12,
		gone = 2.15,
		open = FERME,
		stations = { { t = 0, on = "R", at = { 0, -0.14, 0 } } },
		parts = pieces(
			{ size = { 0.07, 0.07, 0.6 }, color = "wood", pivot = { 0, 0, -0.15 } },
			{ size = { 0.18, 0.08, 0.22 }, color = "wood", pivot = { 0, 0, -0.52 } },
			{ size = { 0.13, 0.06, 0.15 }, color = "beer", pivot = { 0, 0.04, -0.52 } },
			{ size = { 0.09, 0.09, 0.12 }, color = "woodDark", pivot = { 0, 0, 0.18 } }
		),
	},
	-- Matières. « mid » : x va de la main gauche à la droite.
	rabot = {
		appear = 0.14,
		gone = 1.7,
		open = FERME,
		stations = { { t = 0, on = "R", at = { -0.4, -0.15, 0 } } },
		parts = pieces(
			{ size = { 0.34, 1.25, 0.42 }, color = "leather" },
			{ size = { 0.06, 1.15, 0.36 }, color = "iron", pivot = { -0.2, 0, 0 } },
			{ size = { 0.3, 0.16, 0.16 }, color = "woodDark", pivot = { 0.26, -0.48, 0 } },
			{ size = { 0.3, 0.06, 0.26 }, color = "brass", pivot = { 0.12, -0.14, 0 } }
		),
	},
	creuset = {
		appear = 0.2,
		gone = 1.75,
		open = { 0.68, 0.95 },
		stations = { { t = 0, on = "mid", at = { 0, -0.1, -0.1 } } },
		parts = pieces(
			{ size = { 0.9, 0.09, 0.09 }, color = "iron", along = 0, stretch = 1.05 },
			{ size = { 0.58, 0.64, 0.58 }, color = "iron", rot = BAS, openRot = VERSE },
			{
				size = { 0.64, 0.08, 0.64 },
				color = "woodDark",
				at = { 0, 0.3, 0 },
				rot = BAS,
				openRot = VERSE,
			},
			{
				size = { 0.46, 0.06, 0.46 },
				color = "ironHot",
				at = { 0, 0.34, 0 },
				rot = BAS,
				openRot = VERSE,
				glow = true,
			},
			-- Le filet de métal, qui s'allonge quand le creuset penche.
			{
				size = { 0.02, 0.02, 0.02 },
				openSize = { 0.1, 0.9, 0.1 },
				color = "ironHot",
				at = { 0, 0, 0 },
				openAt = { 0, -0.62, -0.52 },
				rot = BAS,
				openRot = BAS,
				glow = true,
			}
		),
	},
	navette = {
		appear = 0.16,
		gone = 1.0,
		open = FERME,
		-- Dans la main droite, lancée à la gauche, puis rendue.
		stations = {
			{ t = 0, on = "R", at = { 0, -0.3, 0 } },
			{ t = 0.46, on = "R", at = { 0, -0.3, 0 } },
			{ t = 0.5, on = "L", at = { 0, -0.3, 0 } },
			{ t = 0.82, on = "L", at = { 0, -0.3, 0 } },
			{ t = 0.86, on = "R", at = { 0, -0.3, 0 } },
		},
		parts = pieces(
			{ size = { 0.16, 0.7, 0.24 }, color = "wood" },
			{ size = { 0.2, 0.34, 0.16 }, color = "cloth" },
			{ size = { 0.1, 0.14, 0.12 }, color = "brass", pivot = { 0, 0.4, 0 } },
			{ size = { 0.1, 0.14, 0.12 }, color = "brass", pivot = { 0, -0.4, 0 } }
		),
	},
	racloir = {
		appear = 0.14,
		gone = 1.6,
		open = FERME,
		stations = { { t = 0, on = "mid" } },
		parts = pieces(
			{ size = { 0.86, 0.1, 0.44 }, color = "iron", along = 0 },
			{ size = { 0.86, 0.14, 0.08 }, color = "brass", pivot = { 0, 0.02, 0.22 } },
			{ size = { 0.62, 0.17, 0.17 }, color = "wood", along = 0.5 },
			{ size = { 0.62, 0.17, 0.17 }, color = "wood", along = -0.5 }
		),
	},
	canne_lachee = {
		modele = "canne_a_peche",
		appear = 0,
		gone = 1.65,
		open = FERME,
		stations = { { t = 0, on = "mid" } },
		parts = canne(),
	},

	marteau_fin = {
		modele = "marteau_fin",
		appear = 0.1,
		open = FERME,
		stations = { { t = 0, on = "R", at = { 0, -0.12, 0 } } },
		parts = pieces(
			{ size = { 0.1, 0.1, 0.95 }, color = "wood", pivot = { 0, 0, -0.25 } },
			{ size = { 0.14, 0.14, 0.24 }, color = "leatherDark", pivot = { 0, 0, 0.12 } },
			{ size = { 0.2, 0.46, 0.2 }, color = "iron", pivot = { 0, 0, -0.74 } },
			{ size = { 0.23, 0.08, 0.23 }, color = "brass", pivot = { 0, -0.22, -0.74 } }
		),
	},
	-- L'objet à réparer : une garde d'épée et son bout de lame.
	piece = {
		modele = "epee_brisee",
		appear = 0.1,
		open = FERME,
		stations = { { t = 0, on = "L", at = { 0.12, -0.3, 0 } } },
		parts = pieces(
			{ size = { 0.1, 0.32, 1.1 }, color = "iron", pivot = { 0, 0, -0.5 } },
			{ size = { 0.14, 0.72, 0.14 }, color = "brass", pivot = { 0, 0, 0.1 } },
			{ size = { 0.14, 0.14, 0.42 }, color = "leatherDark", pivot = { 0, 0, 0.36 } },
			{ size = { 0.2, 0.2, 0.14 }, color = "brass", pivot = { 0, 0, 0.62 } }
		),
	},

	-- La marque s'allume dans la paume, une fois, puis s'éteint.
	lueur = {
		appear = 0.05,
		gone = 1.1,
		open = { 0.1, 0.4 },
		light = 7,
		stations = { { t = 0, on = "L", at = { 0.24, -0.02, 0 } } },
		parts = pieces({
			size = { 0.04, 0.16, 0.16 },
			color = "markCore",
			openSize = { 0.05, 0.3, 0.3 },
			glow = true,
		}, {
			size = { 0.03, 0.04, 0.04 },
			color = "mark",
			openSize = { 0.03, 0.06, 0.62 },
			rot = { 35, 0, 0 },
			glow = true,
		}, {
			size = { 0.03, 0.04, 0.04 },
			color = "mark",
			openSize = { 0.03, 0.05, 0.52 },
			rot = { -50, 0, 0 },
			glow = true,
		}, {
			size = { 0.03, 0.04, 0.04 },
			color = "mark",
			openSize = { 0.03, 0.05, 0.46 },
			rot = { 95, 0, 0 },
			glow = true,
		}),
	},
	lueur_mort = {
		appear = 2.4,
		gone = 3.4,
		open = { 2.45, 2.7 },
		light = 9,
		stations = { { t = 0, on = "L", at = { 0.24, -0.02, 0 } } },
		parts = pieces(
			{
				size = { 0.05, 0.16, 0.16 },
				color = "markCore",
				openSize = { 0.05, 0.34, 0.34 },
				glow = true,
			},
			{
				size = { 0.03, 0.04, 0.04 },
				color = "mark",
				openSize = { 0.03, 0.06, 0.7 },
				rot = { 35, 0, 0 },
				glow = true,
			},
			{
				size = { 0.03, 0.04, 0.04 },
				color = "mark",
				openSize = { 0.03, 0.05, 0.6 },
				rot = { -50, 0, 0 },
				glow = true,
			},
			-- Le fil tendu : ce qui tire est au-dessus.
			{
				size = { 0.03, 0.03, 0.03 },
				color = "markCore",
				at = { 0, -0.2, 0 },
				openSize = { 0.03, 1.8, 0.03 },
				openAt = { 0, -1.1, 0 },
				openClear = 0.45,
				glow = true,
			}
		),
	},
	-- L'éclat flotte au-dessus de la paume, puis la main le prend : il n'en reste que la marque.
	eclat = {
		appear = 0,
		gone = 2.9,
		open = { 1.3, 1.46 },
		light = 10,
		stations = { { t = 0, on = "L", at = { 0.42, -0.05, 0 } } },
		parts = pieces({
			size = { 0.62, 0.2, 0.24 },
			color = "mark",
			rot = { 0, 20, 14 },
			openSize = { 0.04, 0.3, 0.3 },
			openAt = { -0.2, 0, 0 },
			openRot = { 0, 0, 0 },
			glow = true,
		}, {
			size = { 0.4, 0.13, 0.15 },
			color = "markCore",
			rot = { 0, 20, 14 },
			openSize = { 0.05, 0.2, 0.2 },
			openAt = { -0.2, 0, 0 },
			openRot = { 0, 0, 0 },
			glow = true,
		}, {
			size = { 0.04, 0.04, 0.04 },
			color = "mark",
			openSize = { 0.03, 0.06, 0.66 },
			at = { -0.18, 0, 0 },
			rot = { 35, 0, 0 },
			glow = true,
		}, {
			size = { 0.04, 0.04, 0.04 },
			color = "mark",
			openSize = { 0.03, 0.05, 0.56 },
			at = { -0.18, 0, 0 },
			rot = { -50, 0, 0 },
			glow = true,
		}),
	},

	balai = {
		appear = 0.1,
		open = FERME,
		stations = { { t = 0, on = "mid" } },
		parts = pieces(
			{ size = { 3.7, 0.12, 0.12 }, color = "wood", pivot = { 0.7, 0, 0 } },
			{ size = { 0.22, 0.4, 0.26 }, color = "rope", pivot = { 2.45, 0, 0 } },
			{ size = { 0.85, 0.7, 0.3 }, color = "parchmentEdge", pivot = { 2.95, 0, 0 } },
			{ size = { 0.4, 0.9, 0.26 }, color = "brass", pivot = { 3.2, 0, 0 } }
		),
	},
	beche = {
		appear = 0.1,
		open = FERME,
		stations = { { t = 0, on = "mid" } },
		parts = pieces(
			{ size = { 3.1, 0.13, 0.13 }, color = "wood", pivot = { 0.6, 0, 0 } },
			{ size = { 0.13, 0.55, 0.13 }, color = "wood", pivot = { -1.0, 0, 0 } },
			{ size = { 0.3, 0.2, 0.2 }, color = "iron", pivot = { 2.15, 0, 0 } },
			{ size = { 0.85, 0.66, 0.08 }, color = "iron", pivot = { 2.65, 0, 0 } }
		),
	},
	besace = {
		appear = 0.08,
		open = FERME,
		stations = { { t = 0, on = "L", at = { 0.35, -0.05, 0 }, rot = { 0, 0, -90 } } },
		parts = pieces(
			{ size = { 0.9, 0.5, 0.8 }, color = "clothFold" },
			{ size = { 1.0, 0.12, 0.9 }, color = "cloth", pivot = { 0, 0.26, 0 } },
			{ size = { 0.78, 0.06, 0.68 }, color = "brass", pivot = { 0, 0.31, 0 } },
			{ size = { 0.5, 0.1, 0.42 }, color = "rope", pivot = { 0, 0.34, 0 } }
		),
	},
	-- Drap tendu entre les deux poings.
	linge = {
		appear = 0.2,
		open = FERME,
		stations = { { t = 0, on = "mid", at = { 0, -0.1, 0 } } },
		parts = pieces({ size = { 0.5, 0.2, 0.22 }, color = "page", stretch = 1.1 }, {
			size = { 0.4, 0.42, 0.12 },
			color = "pageEdge",
			stretch = 0.8,
			pivot = { 0, -0.22, 0.05 },
		}, { size = { 0.3, 0.4, 0.1 }, color = "page", stretch = 0.55, pivot = { 0, -0.5, 0 } }, {
			size = { 0.22, 0.26, 0.2 },
			color = "pageEdge",
			along = 0.5,
			pivot = { 0, -0.14, 0 },
		}),
	},
	scie = {
		appear = 0.1,
		open = FERME,
		stations = { { t = 0, on = "R", at = { 0, -0.12, 0 } } },
		parts = pieces(
			{ size = { 0.14, 0.18, 0.62 }, color = "wood" },
			{ size = { 0.05, 1.0, 0.44 }, color = "iron", pivot = { 0, -0.55, 0.02 } },
			{ size = { 0.05, 1.0, 0.3 }, color = "iron", pivot = { 0, -1.45, 0.08 } },
			{ size = { 0.07, 1.9, 0.05 }, color = "parchmentEdge", pivot = { 0, -1.0, 0.24 } }
		),
	},
	etoffe = {
		appear = 0.5,
		open = FERME,
		stations = { { t = 0, on = "L", at = { 0.16, -0.1, 0 } } },
		parts = pieces(
			{ size = { 0.1, 0.9, 0.8 }, color = "leatherBlue" },
			{
				size = { 0.12, 0.5, 0.95 },
				color = "leatherBlue",
				pivot = { -0.1, 0.4, 0.1 },
				rot = { 0, 0, 20 },
			},
			{ size = { 0.12, 0.92, 0.08 }, color = "brass", pivot = { 0.01, 0, -0.38 } },
			{ size = { 0.12, 0.3, 0.06 }, color = "page", pivot = { 0.02, -0.1, 0 } }
		),
	},
	seau_bas = {
		modele = "petit_seau",
		appear = 0.1,
		open = FERME,
		stations = { { t = 0, on = "body", at = { 0, 0, -1.5 } } },
		parts = pieces(
			debout(0, 0.5, 0, 1.0, 0.95, "wood"),
			debout(0, 0.25, 0, 1.06, 0.1, "iron"),
			debout(0, 0.8, 0, 1.06, 0.1, "iron"),
			debout(0, 0.95, 0, 0.86, 0.05, "page")
		),
	},
	plateau = {
		appear = 0.12,
		open = FERME,
		stations = { { t = 0, on = "L", at = { 0.3, 0, 0 }, rot = { 0, 0, -90 } } },
		parts = pieces(
			debout(0, 0, 0, 1.6, 0.08, "woodDark"),
			debout(0, 0.04, 0, 1.66, 0.05, "brass"),
			debout(0.35, 0.3, 0.2, 0.36, 0.5, "wood"),
			debout(-0.3, 0.3, 0.3, 0.36, 0.5, "wood"),
			debout(0, 0.3, -0.35, 0.36, 0.5, "wood"),
			debout(0.35, 0.57, 0.2, 0.34, 0.08, "foam"),
			debout(-0.3, 0.57, 0.3, 0.34, 0.08, "foam"),
			debout(0, 0.57, -0.35, 0.34, 0.08, "foam")
		),
	},
	hampe = {
		appear = 0.2,
		open = FERME,
		stations = { { t = 0, on = "R", at = { 0, -0.12, 0 } } },
		parts = pieces(
			{ size = { 0.14, 0.14, 6.6 }, color = "wood", pivot = { 0, 0, -0.35 } },
			{ size = { 0.2, 0.2, 0.24 }, color = "brass", pivot = { 0, 0, -3.65 } },
			{ size = { 0.07, 0.34, 0.7 }, color = "iron", pivot = { 0, 0, -4.1 } },
			{ size = { 0.06, 0.18, 0.36 }, color = "iron", pivot = { 0, 0, -4.6 } },
			{ size = { 0.18, 0.18, 0.5 }, color = "leatherDark", pivot = { 0, 0, 0 } }
		),
	},
} :: { [string]: any }

-- Meubles de la planche : jamais créés en jeu.
local function pose(parts: { any }): any
	return {
		appear = 0,
		open = FERME,
		stations = { { t = 0, on = "body", at = { 0, 0, 0 } } },
		parts = parts,
	}
end
local function bloc(
	x: number,
	y: number,
	z: number,
	sx: number,
	sy: number,
	sz: number,
	color: string
): any
	return { size = { sx, sy, sz }, pivot = { x, y, z }, color = color }
end

Objets.decor = {
	rocher = pose({
		bloc(0, 0.8, -3.0, 2.0, 1.6, 1.3, "iron"),
		bloc(0.1, 1.7, -2.9, 1.2, 0.6, 0.9, "iron"),
	}),
	tronc = pose({ debout(-0.35, 2.4, -2.95, 1.1, 4.8, "woodDark") }),
	touffe = pose({
		bloc(-0.4, 0.75, -1.9, 0.1, 1.5, 0.1, "rope"),
		bloc(-0.1, 0.7, -2.1, 0.1, 1.4, 0.1, "rope"),
		bloc(0.2, 0.75, -1.9, 0.1, 1.5, 0.1, "rope"),
	}),
	branche = pose({
		bloc(0.6, 6.7, -1.2, 2.6, 0.16, 0.16, "woodDark"),
		bloc(0.6, 6.4, -1.15, 0.4, 0.4, 0.4, "wax"),
	}),
	plan = pose({
		bloc(0, 2.62, -1.7, 3.4, 0.26, 1.4, "wood"),
		bloc(1.4, 1.25, -1.7, 0.3, 2.5, 0.9, "woodDark"),
		bloc(-1.4, 1.25, -1.7, 0.3, 2.5, 0.9, "woodDark"),
	}),
	table = pose({
		bloc(0, 2.6, -2.3, 3.2, 0.24, 1.4, "wood"),
		bloc(1.3, 1.25, -2.3, 0.3, 2.5, 0.9, "woodDark"),
		bloc(-1.3, 1.25, -2.3, 0.3, 2.5, 0.9, "woodDark"),
	}),
	table_haute = pose({ bloc(0, 2.3, -1.35, 3.0, 0.2, 1.3, "wood") }),
	bol = pose({
		debout(0, 2.52, -1.05, 0.6, 0.26, "woodDark"),
		debout(0, 2.64, -1.05, 0.48, 0.04, "beer"),
	}),
	legume = pose({
		bloc(-0.3, 2.86, -1.75, 0.8, 0.22, 0.24, "cloth"),
		bloc(0.35, 2.8, -1.85, 0.16, 0.1, 0.2, "cloth"),
	}),
	chaudron = pose({
		debout(0.3, 1.75, -1.45, 1.6, 1.1, "iron"),
		debout(0.3, 2.3, -1.45, 1.36, 0.06, "beer"),
	}),
	braises = pose({
		bloc(0, 0.15, -2.3, 1.3, 0.3, 0.9, "woodDark"),
		bloc(0, 0.36, -2.3, 0.8, 0.2, 0.5, "ironHot"),
	}),
	banc = pose({ bloc(0, 1.42, 0.75, 2.4, 0.2, 1.0, "wood") }),
	tabouret = pose({ bloc(0, 1.1, 0.62, 1.0, 0.2, 0.9, "wood") }),
	coffre = pose({
		bloc(0, 0.8, -2.2, 2.3, 1.6, 1.3, "leather"),
		bloc(0, 1.7, -2.2, 2.4, 0.2, 1.4, "brass"),
	}),
	butin = pose({ bloc(0.3, 0.16, -1.6, 0.4, 0.3, 0.3, "brass") }),
	lavoir = pose({
		bloc(0, 0.55, -2.3, 2.6, 1.1, 1.3, "iron"),
		bloc(0, 1.12, -2.3, 2.3, 0.05, 1.1, "leatherBlue"),
	}),
	treteau = pose({
		bloc(0, 2.1, -1.9, 2.8, 0.18, 0.6, "wood"),
		bloc(-1.0, 1.0, -1.9, 0.2, 2.0, 0.7, "woodDark"),
		bloc(1.0, 1.0, -1.9, 0.2, 2.0, 0.7, "woodDark"),
	}),
	puits = pose({
		debout(0, 1.1, -2.5, 1.9, 2.2, "iron"),
		bloc(0, 4.2, -1.5, 0.08, 4.4, 0.08, "rope"),
	}),
} :: { [string]: any }

return Objets
