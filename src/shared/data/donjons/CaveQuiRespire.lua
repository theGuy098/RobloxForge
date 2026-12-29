--!strict
-- La Cave qui respire, sous le moulin de Brèchemoulin : plan des salles, énigme, ennemis, gestes du Dormeur.
-- Dimensions intérieures en studs : w (largeur, est-ouest), d (profondeur, sens de la marche), h (hauteur).
-- `texts` : repère et phrases de l'énigme.
-- `piece` : nom de la pièce attendue d'Atelier (art/export/donjons/<piece>.glb), origine au sol, au centre de la porte
-- d'entrée ; la porte de sortie est au milieu du mur opposé. En attendant, DungeonLocalHost bâtit un gabarit.

local function room(id: string, kind: string, w: number, d: number, h: number, more: any?): any
	local result: any = {
		id = id,
		piece = `cave_{id}`,
		nameKey = `donjon_cave_{id}`,
		kind = kind,
		w = w,
		d = d,
		h = h,
	}
	for key, value in more or {} do
		result[key] = value
	end
	return result
end

-- Une vague : espèce et effectif pour un joueur seul en version Histoire.
local function vague(species: string, count: number): { any }
	return { species, count }
end

local function cercle(rayon: number, ancre: string, dz: number, delai: number): any
	return { kind = "circle", x = 0, z = dz, radius = rayon, ancre = ancre, delay = delai }
end

return {
	id = "cave_qui_respire",
	nameKey = "donjon_cave_nom",
	region = "val_daube",
	place = "brechemoulin",
	chapter = 0,
	levelMin = 8,
	levelMax = 20,
	theme = "cave",
	texts = {
		action = "donjon_allumer",
		object = "donjon_lampe",
		enigme = "donjon_enigme",
		indice = "donjon_indice",
	},
	-- Le souffle : la bête inspire, retient, expire, se repose. Tout le lieu suit ce rythme.
	breath = { inspire = 4, retient = 3, expire = 4, repos = 1.5, push = 13 },

	-- Première visite : toujours ce chemin, dans cet ordre.
	story = {
		"escalier",
		"cellier",
		"galerie",
		"lampes",
		"racines",
		"reserve_noyee",
		"meule",
		"nid",
		"ecuelles",
		"chambre",
	},
	-- Visites suivantes : début, énigme, repos et boss restent ; `draw` salles sont tirées dans `pool`.
	replay = {
		head = { "escalier" },
		pool = {
			"cellier",
			"galerie",
			"racines",
			"meule",
			"nid",
			"reserve_noyee",
			"sacs_eventres",
			"couloir_poils",
		},
		draw = 6,
		puzzleAfter = 3,
		puzzle = "lampes",
		tail = { "ecuelles", "chambre" },
	},
	-- Salles facultatives, accrochées sur le côté d'une salle du chemin.
	branches = {
		{ room = "grenier", on = 3 },
		{ room = "four_mure", on = 5 },
	},

	rooms = {
		escalier = room("escalier", "entree", 24, 30, 16),
		cellier = room("cellier", "combat", 44, 36, 14, {
			waves = {
				vague("mulot_meunier", 4),
				vague("mulot_meunier", 4),
				vague("corbeau_des_moulins", 3),
			},
		}),
		-- Long couloir où l'expiration repousse ; trois renfoncements de chaque côté abritent.
		galerie = room("galerie", "combat", 24, 84, 14, {
			wind = true,
			shelters = { { -9, 20 }, { 9, 42 }, { -9, 64 } },
			waves = {
				vague("gelatin", 4),
				vague("gelatin", 4),
				vague("herisson_des_digues", 4),
			},
		}),
		lampes = room("lampes", "enigme", 48, 48, 22, {
			puzzle = { kind = "rythme", keys = { "lampe_1", "lampe_2", "lampe_3" } },
			spots = {
				lampe_1 = { -17, 14 },
				lampe_2 = { 17, 24 },
				lampe_3 = { -6, 40 },
			},
		}),
		racines = room("racines", "combat", 52, 44, 20, {
			waves = {
				vague("herisson_des_digues", 4),
				vague("rainette_perlee", 4),
				vague("loup_gris", 3),
			},
		}),
		meule = room("meule", "combat", 46, 46, 18, {
			waves = {
				vague("epouvantail_cendre", 3),
				vague("corbeau_des_moulins", 4),
				vague("epouvantail_cendre", 3),
			},
		}),
		nid = room("nid", "elite", 50, 42, 18, {
			waves = {
				vague("mulot_meunier", 4),
				vague("mulot_meunier", 4),
				vague("loup_gris", 3),
			},
		}),
		reserve_noyee = room("reserve_noyee", "combat", 48, 40, 14, {
			waves = {
				vague("rainette_perlee", 4),
				vague("gelatin", 4),
				vague("rainette_perlee", 4),
			},
		}),
		sacs_eventres = room("sacs_eventres", "combat", 40, 40, 14, {
			waves = {
				vague("corbeau_des_moulins", 4),
				vague("mulot_meunier", 4),
				vague("mulot_meunier", 4),
			},
		}),
		couloir_poils = room("couloir_poils", "combat", 26, 70, 16, {
			wind = true,
			shelters = { { 9, 18 }, { -9, 40 }, { 9, 56 } },
			waves = {
				vague("herisson_des_digues", 4),
				vague("loup_gris", 3),
				vague("herisson_des_digues", 4),
			},
		}),
		grenier = room("grenier", "tresor", 24, 24, 12),
		-- La salle à voie : un four muré dont la fissure est réparée à l'étain. Seule la Forge sait la rouvrir.
		four_mure = room("four_mure", "voie", 28, 26, 14, { way = "Forge" }),
		-- Dernier repos : l'eau, un banc, une rangée de grandes écuelles vides.
		ecuelles = room("ecuelles", "repos", 34, 30, 16, { bowls = true }),
		-- La chambre : plus grande que le moulin. Une vieille grille au fond, de la terre derrière.
		chambre = room("chambre", "boss", 124, 112, 48, { gate = { 0, 104 } }),
	},

	boss = {
		id = "dormeur",
		species = "rongeur_gris_creme",
		nameKey = "donjon_cave_boss",
		calmText = "donjon_cave_calme",
		-- Longueur voulue en studs, et taille du volume touché par les armes.
		scale = 9,
		size = { 18, 14, 26 },
		-- Secondes de coups sans arrêt d'un joueur seul. En vrai, avec les esquives : un combat d'environ deux minutes
		-- seul, une minute et demie à trois (tests/DungeonDormeur.spec.lua).
		healthSeconds = 60,
		-- Elle dort. Elle se réveille quand on la touche, ou au bout de ce temps (l'éclat bat trop vite).
		peacefulSeconds = 20,
		-- Fraction de PV où elle se rendort : elle n'est jamais tuée par le combat.
		calmAt = 0.04,
		speed = 7,
		rest = { 2.6, 2.1, 1.7 },
		phases = {
			{
				from = 1,
				attacks = { "patte", "souffle" },
				attackSpeed = 1,
				transition = 0,
				announce = "donjon_cave_phase1",
			},
			{
				from = 0.66,
				attacks = { "patte", "eboulis", "souffle" },
				attackSpeed = 1.12,
				transition = 3,
				announce = "donjon_cave_phase2",
			},
			{
				from = 0.33,
				attacks = { "eboulis", "sursaut", "patte", "souffle" },
				attackSpeed = 1.25,
				transition = 3,
				enrageAfter = 120,
				enrageDamage = 1.15,
				announce = "donjon_cave_phase3",
			},
		},
		-- `gesture` et `sound` : ce que le client joue pendant le préavis. `damage` : part des PV maximum.
		skills = {
			patte = {
				id = "patte",
				name = "donjon_cave_patte",
				windup = 1.1,
				gesture = "leve_patte",
				sound = "donjon_grattement",
				damage = 0.2,
				parry = true,
				shapes = {
					{
						kind = "cone",
						x = 0,
						z = 0,
						dirX = 0,
						dirZ = 1,
						radius = 26,
						angle = 95,
						ancre = "boss",
						delay = 0,
					},
				},
			},
			souffle = {
				id = "souffle",
				name = "donjon_cave_souffle",
				windup = 1.5,
				gesture = "gonfle_flancs",
				sound = "donjon_inspiration",
				damage = 0.16,
				parry = false,
				push = 26,
				shapes = {
					{
						kind = "line",
						x = 0,
						z = 0,
						dirX = 0,
						dirZ = 1,
						width = 18,
						length = 70,
						ancre = "boss",
						delay = 0,
					},
				},
			},
			eboulis = {
				id = "eboulis",
				name = "donjon_cave_eboulis",
				windup = 1.3,
				gesture = "tremble",
				sound = "donjon_pierres",
				damage = 0.18,
				parry = false,
				shapes = {
					cercle(9, "joueur", 0, 0),
					cercle(9, "joueur", 14, 1.3),
					cercle(9, "joueur", -14, 2.6),
				},
			},
			sursaut = {
				id = "sursaut",
				name = "donjon_cave_sursaut",
				windup = 1.8,
				gesture = "se_cabre",
				sound = "donjon_sursaut",
				damage = 0.26,
				parry = true,
				danger = "rouge",
				shapes = {
					cercle(20, "boss", 0, 0),
					{
						kind = "ring",
						x = 0,
						z = 0,
						inner = 20,
						outer = 38,
						ancre = "boss",
						delay = 1.3,
					},
				},
			},
		},
	},

	-- `kills` : la victoire rapporte (XP et écus) autant que ce nombre de monstres du niveau de la partie.
	-- `bossDelaySeconds` : le butin propre au boss ne se reprend qu'après ce délai.
	rewards = {
		kills = 30,
		bossDelaySeconds = 3600,
		boss = {
			histoire = { { id = "cuir_gris", chance = 1, min = 2, max = 3 } },
			normale = {
				{ id = "cuir_gris", chance = 1, min = 3, max = 5 },
				{ id = "lingot_fer", chance = 0.6, min = 1, max = 2 },
			},
			heroique = {
				{ id = "cuir_gris", chance = 1, min = 4, max = 6 },
				{ id = "lingot_fer", chance = 1, min = 2, max = 4 },
				{ id = "braise_pure", chance = 0.35, min = 1, max = 1 },
			},
		},
		chest = {
			{ id = "fer_brut", chance = 1, min = 2, max = 4 },
			{ id = "fil_lin", chance = 0.6, min = 1, max = 2 },
		},
		way = {
			{ id = "lingot_fer", chance = 1, min = 2, max = 3 },
			{ id = "braise_pure", chance = 0.25, min = 1, max = 1 },
		},
	},
}
