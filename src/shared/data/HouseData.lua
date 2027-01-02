--!strict
-- Maison personnelle (données pures) : niveaux de la maison, catalogue des meubles, catégories et
-- limites. La logique de pose est dans shared/logic/HousePlan.lua, le coffre dans shared/logic/Storage.lua.
-- Coûts : écus (`ecus`) et matériaux RÉELS de shared/data/MaterialData.lua (`materials`, `id` et `count`).
-- L'IDENTIFIANT d'un meuble fait partie du format de sauvegarde : on ne le renomme ni ne le retire jamais.
-- L'ordre de `items` est libre (les anciennes sauvegardes ont leur propre table dans HousePlan).

local HouseData = {}

-- Taille d'une cellule de la grille de pose, en studs.
HouseData.GRID = 2
-- Nombre maximal de meubles dans une maison, tous niveaux confondus.
HouseData.MAX_ITEMS = 60

-- Quatre niveaux : la maison de base fait 40 x 40 studs ; les agrandissements ajoutent de la place
-- et de l'espace de coffre. `storage` est la capacité du coffre personnel, en emplacements.
HouseData.tiers = {
	{
		label = "Cabane",
		width = 20,
		depth = 20,
		storage = 60,
	},
	{
		label = "Maison",
		width = 20,
		depth = 28,
		storage = 120,
		upgrade = {
			ecus = 1500,
			materials = {
				{ id = "planche_cendre", count = 40 },
				{ id = "fer_brut", count = 20 },
			},
		},
	},
	{
		label = "Manoir",
		width = 28,
		depth = 28,
		storage = 200,
		upgrade = {
			ecus = 4000,
			materials = {
				{ id = "planche_cendre", count = 80 },
				{ id = "lingot_fer", count = 30 },
			},
		},
	},
	-- Quatrième niveau, ajouté pour la chambre (drapeau `chambre`) : taille et prix INVENTÉS.
	{
		label = "Grande maison",
		width = 36,
		depth = 36,
		storage = 200,
		upgrade = {
			ecus = 9000,
			materials = {
				{ id = "planche_cendre", count = 150 },
				{ id = "lingot_fer", count = 60 },
			},
		},
	},
}

-- Limite par catégorie : nombre maximal de meubles de cette catégorie dans une maison.
-- Les limites additionnées (60) égalent MAX_ITEMS : chaque catégorie peut donc être pleine sans
-- dépasser la limite globale.
HouseData.categories = {
	atelier = { label = "Atelier", limit = 4 },
	stockage = { label = "Stockage", limit = 6 },
	armure = { label = "Armures et armes", limit = 8 },
	repos = { label = "Repos", limit = 2 },
	mobilier = { label = "Mobilier", limit = 12 },
	decor = { label = "Décor", limit = 20 },
	trophee = { label = "Trophées", limit = 8 },
}

-- Catalogue des meubles. Champs :
--   w, d       : dimensions en cellules à la rotation 0 (w = largeur sur X, d = profondeur sur Z).
--   placement  : "sol" (posé au sol, libre) ou "mur" (doit toucher un mur de la pièce).
--   anchor     : true pour les meubles que le joueur doit pouvoir atteindre (établi, coffre).
--   category   : clé de HouseData.categories.
--   cost       : écus et matériaux à payer à la pose.
HouseData.items = {
	-- Atelier : l'établi est l'ancre de la forge personnelle.
	{
		id = "forge_etabli",
		label = "Établi de forge",
		category = "atelier",
		w = 4,
		d = 2,
		placement = "sol",
		anchor = true,
		cost = {
			ecus = 180,
			materials = { { id = "fer_brut", count = 6 }, { id = "planche_cendre", count = 4 } },
		},
	},
	{
		id = "forge_enclume",
		label = "Enclume",
		category = "atelier",
		w = 2,
		d = 2,
		placement = "sol",
		anchor = false,
		cost = { ecus = 150, materials = { { id = "lingot_fer", count = 4 } } },
	},
	{
		id = "forge_fourneau",
		label = "Fourneau",
		category = "atelier",
		w = 2,
		d = 2,
		placement = "mur",
		anchor = false,
		cost = {
			ecus = 220,
			materials = { { id = "fer_brut", count = 8 }, { id = "bois_cendre", count = 6 } },
		},
	},
	{
		id = "atelier_tannerie",
		label = "Bac de tannerie",
		category = "atelier",
		w = 2,
		d = 3,
		placement = "sol",
		anchor = false,
		cost = { ecus = 160, materials = { { id = "cuir_gris", count = 4 } } },
	},
	{
		id = "atelier_alchimie",
		label = "Table d'alchimie",
		category = "atelier",
		w = 3,
		d = 2,
		placement = "sol",
		anchor = false,
		cost = {
			ecus = 200,
			materials = { { id = "herbe_pale", count = 6 }, { id = "cristal_givre", count = 1 } },
		},
	},
	{
		id = "atelier_couture",
		label = "Table de couture",
		category = "atelier",
		w = 3,
		d = 2,
		placement = "sol",
		anchor = false,
		cost = {
			ecus = 140,
			materials = { { id = "fil_lin", count = 6 }, { id = "tissu_lin", count = 2 } },
		},
	},
	-- Stockage : le coffre est l'ancre du coffre personnel.
	{
		id = "coffre",
		label = "Coffre personnel",
		category = "stockage",
		w = 2,
		d = 2,
		placement = "sol",
		anchor = true,
		cost = { ecus = 90, materials = { { id = "bois_cendre", count = 6 } } },
	},
	{
		id = "coffre_grand",
		label = "Grand coffre",
		category = "stockage",
		w = 3,
		d = 2,
		placement = "sol",
		anchor = true,
		cost = { ecus = 260, materials = { { id = "planche_cendre", count = 10 } } },
	},
	{
		id = "armoire",
		label = "Armoire",
		category = "stockage",
		w = 2,
		d = 1,
		placement = "mur",
		anchor = false,
		cost = { ecus = 110, materials = { { id = "planche_cendre", count = 6 } } },
	},
	{
		id = "tonneau",
		label = "Tonneau",
		category = "stockage",
		w = 1,
		d = 1,
		placement = "sol",
		anchor = false,
		cost = { ecus = 30, materials = { { id = "bois_cendre", count = 2 } } },
	},
	{
		id = "caisse",
		label = "Caisse",
		category = "stockage",
		w = 1,
		d = 1,
		placement = "sol",
		anchor = false,
		cost = { ecus = 25, materials = { { id = "bois_cendre", count = 1 } } },
	},
	{
		id = "rayonnage",
		label = "Rayonnage",
		category = "stockage",
		w = 3,
		d = 1,
		placement = "mur",
		anchor = false,
		cost = { ecus = 70, materials = { { id = "bois_cendre", count = 4 } } },
	},
	-- Armures et armes.
	{
		id = "mannequin_armure",
		label = "Mannequin d'armure",
		category = "armure",
		w = 1,
		d = 1,
		placement = "sol",
		anchor = false,
		cost = {
			ecus = 120,
			materials = { { id = "cuir_gris", count = 3 }, { id = "fer_brut", count = 2 } },
		},
	},
	{
		id = "etagere_armes",
		label = "Étagère d'armes",
		category = "armure",
		w = 4,
		d = 1,
		placement = "mur",
		anchor = false,
		cost = { ecus = 150, materials = { { id = "lingot_fer", count = 3 } } },
	},
	{
		id = "ratelier",
		label = "Râtelier",
		category = "armure",
		w = 3,
		d = 1,
		placement = "mur",
		anchor = false,
		cost = { ecus = 110, materials = { { id = "planche_cendre", count = 4 } } },
	},
	{
		id = "porte_bouclier",
		label = "Porte-bouclier",
		category = "armure",
		w = 1,
		d = 1,
		placement = "mur",
		anchor = false,
		cost = { ecus = 60, materials = { { id = "planche_cendre", count = 2 } } },
	},
	-- Repos.
	{
		id = "lit",
		label = "Lit",
		category = "repos",
		w = 2,
		d = 3,
		placement = "sol",
		anchor = false,
		cost = {
			ecus = 200,
			materials = { { id = "tissu_lin", count = 6 }, { id = "fil_lin", count = 4 } },
		},
	},
	{
		id = "lit_baldaquin",
		label = "Lit à baldaquin",
		category = "repos",
		w = 3,
		d = 3,
		placement = "sol",
		anchor = false,
		cost = {
			ecus = 420,
			materials = { { id = "tissu_lin", count = 10 }, { id = "bois_cendre", count = 10 } },
		},
	},
	-- Mobilier.
	{
		id = "table",
		label = "Table",
		category = "mobilier",
		w = 3,
		d = 2,
		placement = "sol",
		anchor = false,
		cost = { ecus = 80, materials = { { id = "planche_cendre", count = 4 } } },
	},
	{
		id = "chaise",
		label = "Chaise",
		category = "mobilier",
		w = 1,
		d = 1,
		placement = "sol",
		anchor = false,
		cost = { ecus = 30, materials = { { id = "planche_cendre", count = 1 } } },
	},
	{
		id = "banc",
		label = "Banc",
		category = "mobilier",
		w = 3,
		d = 1,
		placement = "sol",
		anchor = false,
		cost = { ecus = 45, materials = { { id = "bois_cendre", count = 3 } } },
	},
	{
		id = "bibliotheque",
		label = "Bibliothèque",
		category = "mobilier",
		w = 3,
		d = 1,
		placement = "mur",
		anchor = false,
		cost = { ecus = 130, materials = { { id = "planche_cendre", count = 6 } } },
	},
	-- Décor.
	{
		id = "tapis",
		label = "Tapis tissé",
		category = "decor",
		w = 3,
		d = 4,
		placement = "sol",
		anchor = false,
		cost = { ecus = 60, materials = { { id = "tissu_lin", count = 3 } } },
	},
	{
		id = "tapis_fourrure",
		label = "Tapis de fourrure",
		category = "decor",
		w = 2,
		d = 2,
		placement = "sol",
		anchor = false,
		cost = { ecus = 95, materials = { { id = "cuir_tanne", count = 4 } } },
	},
	{
		id = "lampe",
		label = "Applique",
		category = "decor",
		w = 1,
		d = 1,
		placement = "mur",
		anchor = false,
		cost = { ecus = 40, materials = { { id = "braise_pure", count = 1 } } },
	},
	{
		id = "chandelier",
		label = "Chandelier",
		category = "decor",
		w = 1,
		d = 1,
		placement = "sol",
		anchor = false,
		cost = { ecus = 35, materials = { { id = "braise_pure", count = 1 } } },
	},
	{
		id = "plante",
		label = "Plante en pot",
		category = "decor",
		w = 1,
		d = 1,
		placement = "sol",
		anchor = false,
		cost = { ecus = 25, materials = { { id = "herbe_pale", count = 3 } } },
	},
	{
		id = "jardiniere",
		label = "Jardinière",
		category = "decor",
		w = 2,
		d = 1,
		placement = "sol",
		anchor = false,
		cost = { ecus = 45, materials = { { id = "herbe_pale", count = 5 } } },
	},
	{
		id = "vitrail",
		label = "Vitrail",
		category = "decor",
		w = 2,
		d = 1,
		placement = "mur",
		anchor = false,
		cost = { ecus = 180, materials = { { id = "cristal_givre", count = 2 } } },
	},
	{
		id = "horloge",
		label = "Horloge",
		category = "decor",
		w = 1,
		d = 1,
		placement = "mur",
		anchor = false,
		cost = { ecus = 140, materials = { { id = "planche_cendre", count = 3 } } },
	},
	-- Trophées : à accrocher aux murs. Le trophée de boss se gagne en combat (condition de jeu hors de ce module).
	{
		id = "trophee_boss",
		label = "Trophée de boss",
		category = "trophee",
		w = 2,
		d = 1,
		placement = "mur",
		anchor = false,
		cost = {
			ecus = 300,
			materials = { { id = "braise_pure", count = 2 }, { id = "cristal_givre", count = 1 } },
		},
	},
	{
		id = "trophee_monstre",
		label = "Tête de monstre",
		category = "trophee",
		w = 1,
		d = 1,
		placement = "mur",
		anchor = false,
		cost = { ecus = 90, materials = { { id = "cuir_gris", count = 3 } } },
	},
	{
		id = "blason",
		label = "Blason",
		category = "trophee",
		w = 1,
		d = 1,
		placement = "mur",
		anchor = false,
		cost = { ecus = 50, materials = { { id = "fer_brut", count = 2 } } },
	},
}

return HouseData
