--!strict
-- Donjons instanciés (données pures) : cinq donjons de 3 à 5 joueurs, chacun rattaché à une zone
-- réelle du Bestiaire, avec son boss final (un boss réel de cette zone, jamais un placeholder).
-- La génération des plans est dans shared/logic/DungeonGen.lua ; ce fichier ne contient que des tables.
--
-- Tailles de salles : côté en studs de chaque salle (largeur et profondeur tirées dans [min ; max]).
-- Une salle ne dépasse jamais 36 studs de côté : la grille de génération (pas de 60 studs) garantit
-- ainsi qu'aucune salle ne chevauche sa voisine, même au pire tirage.
--
-- Difficultés : « normal » (référence) et « heroique » (plus de monstres, niveaux relevés, butin
-- enrichi, récompenses ×1,6). Le multiplicateur s'applique à l'XP et au butin côté serveur.
--
-- Énigmes : une mécanique par donjon, choisie dans DungeonData.puzzles. Les salles « enigme » du plan
-- portent cette mécanique ; la logique de résolution appartient au service serveur (non écrit ici).

local DungeonData: any = {}

-- Salles réparties dans le plan : nombre de monstres (min ; max) par type de salle. Les salles
-- « boss » ont exactement leur boss ; les salles « repos » et « entree » n'ont aucun monstre.
DungeonData.roomRules = {
	entree = { min = 0, max = 0 },
	combat = { min = 2, max = 3 },
	elite = { min = 3, max = 4 },
	enigme = { min = 1, max = 2 },
	tresor = { min = 0, max = 1 },
	repos = { min = 0, max = 0 },
	boss = { min = 1, max = 1 },
}

-- Difficultés. `monsterBonus` s'ajoute au nombre de monstres des salles de combat, d'élite et
-- d'énigme ; `levelBonus` relève le niveau de chaque monstre (boss compris) ; `rewardMul` multiplie
-- l'XP et le butin du donjon.
DungeonData.difficulties = {
	normal = { label = "Normal", rewardMul = 1, monsterBonus = 0, levelBonus = 0 },
	heroique = { label = "Héroïque", rewardMul = 1.6, monsterBonus = 1, levelBonus = 2 },
}

-- Mécanique d'énigme. `steps` = nombre d'actions à réussir dans le bon ordre (ou le bon nombre).
DungeonData.puzzles = {
	leviers = {
		label = "Trois leviers à tirer dans l'ordre indiqué sur le mur",
		steps = 3,
	},
	plaques = {
		label = "Plaques de pression à garder enfoncées en même temps",
		steps = 4,
	},
	torches = {
		label = "Torches à allumer ; un courant d'air éteint les mauvaises",
		steps = 3,
	},
	runes = {
		label = "Runes à mémoriser puis à reproduire dans l'ordre",
		steps = 4,
	},
}

-- Types de salles que le générateur sait produire. Un donjon en liste un sous-ensemble ; sans
-- « elite », les salles d'élite deviennent des salles de combat ordinaires.
DungeonData.roomTypes = { "combat", "elite", "enigme", "tresor", "repos", "boss" }

DungeonData.dungeons = {
	{
		id = "galeries_du_phare",
		name = "Galeries du Phare",
		zone = "zone_rives",
		levelMin = 10,
		levelMax = 20,
		theme = "cave",
		roomSize = { min = 14, max = 26 },
		roomTypes = { "combat", "elite", "enigme", "tresor", "repos", "boss" },
		puzzle = "leviers",
		boss = { id = "vieux_crabe_roi" },
		playersMin = 3,
		playersMax = 5,
		targetMinutes = { min = 20, max = 35 },
		loot = {
			normal = {
				{ material = "fer_brut", chance = 1, min = 2, max = 4 },
				{ material = "cuir_gris", chance = 0.6, min = 1, max = 2 },
			},
			heroique = {
				{ material = "lingot_fer", chance = 1, min = 2, max = 4 },
				{ material = "cuir_gris", chance = 0.8, min = 2, max = 3 },
				{ material = "braise_pure", chance = 0.2, min = 1, max = 1 },
			},
		},
	},
	{
		id = "moulins_de_la_digue",
		name = "Moulins de la Digue",
		zone = "zone_champs_de_sel",
		levelMin = 25,
		levelMax = 40,
		theme = "forteresse",
		roomSize = { min = 16, max = 30 },
		roomTypes = { "combat", "elite", "enigme", "tresor", "repos", "boss" },
		puzzle = "plaques",
		boss = { id = "meunier_fendu" },
		playersMin = 3,
		playersMax = 5,
		targetMinutes = { min = 22, max = 34 },
		loot = {
			normal = {
				{ material = "lingot_fer", chance = 1, min = 2, max = 3 },
				{ material = "fil_lin", chance = 0.6, min = 1, max = 2 },
			},
			heroique = {
				{ material = "lingot_fer", chance = 1, min = 3, max = 5 },
				{ material = "fil_lin", chance = 0.8, min = 2, max = 3 },
				{ material = "braise_pure", chance = 0.25, min = 1, max = 1 },
			},
		},
	},
	{
		id = "souterrains_de_la_sylve",
		name = "Souterrains de la Sylve",
		zone = "zone_sylve_grise",
		levelMin = 45,
		levelMax = 60,
		theme = "ruine",
		roomSize = { min = 14, max = 28 },
		-- Pas de salle d'élite ici : les ruines sont peuplées de gardiens isolés, pas de champions.
		roomTypes = { "combat", "enigme", "tresor", "repos", "boss" },
		puzzle = "runes",
		boss = { id = "cerf_blanc_des_brumes" },
		playersMin = 3,
		playersMax = 5,
		targetMinutes = { min = 25, max = 35 },
		loot = {
			normal = {
				{ material = "bois_cendre", chance = 1, min = 2, max = 4 },
				{ material = "fil_lin", chance = 0.6, min = 1, max = 2 },
			},
			heroique = {
				{ material = "bois_cendre", chance = 1, min = 3, max = 5 },
				{ material = "fil_lin", chance = 0.8, min = 2, max = 3 },
				{ material = "braise_pure", chance = 0.3, min = 1, max = 1 },
			},
		},
	},
	{
		id = "marais_des_noyes",
		name = "Marais des Noyés",
		zone = "zone_brume_noire",
		levelMin = 62,
		levelMax = 80,
		theme = "marais",
		roomSize = { min = 16, max = 30 },
		roomTypes = { "combat", "elite", "enigme", "tresor", "repos", "boss" },
		puzzle = "torches",
		boss = { id = "mere_des_noyes" },
		playersMin = 3,
		playersMax = 5,
		targetMinutes = { min = 25, max = 35 },
		loot = {
			normal = {
				{ material = "cuir_gris", chance = 1, min = 2, max = 3 },
				{ material = "fer_brut", chance = 0.6, min = 1, max = 2 },
			},
			heroique = {
				{ material = "cuir_gris", chance = 1, min = 3, max = 4 },
				{ material = "lingot_fer", chance = 0.5, min = 1, max = 2 },
				{ material = "braise_pure", chance = 0.3, min = 1, max = 1 },
			},
		},
	},
	{
		id = "col_gele",
		name = "Col Gelé",
		zone = "zone_couronne_blanche",
		levelMin = 130,
		levelMax = 150,
		theme = "glace",
		roomSize = { min = 14, max = 26 },
		roomTypes = { "combat", "elite", "enigme", "tresor", "repos", "boss" },
		puzzle = "leviers",
		boss = { id = "gardien_du_col_glace" },
		playersMin = 3,
		playersMax = 5,
		targetMinutes = { min = 28, max = 35 },
		loot = {
			normal = {
				{ material = "lingot_fer", chance = 1, min = 3, max = 5 },
				{ material = "braise_pure", chance = 0.5, min = 1, max = 2 },
			},
			heroique = {
				{ material = "lingot_fer", chance = 1, min = 4, max = 6 },
				{ material = "braise_pure", chance = 0.8, min = 2, max = 3 },
			},
		},
	},
}

return DungeonData
