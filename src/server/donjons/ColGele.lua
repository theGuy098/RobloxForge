--!strict
-- Col Gelé (chapitre 6), Couronne Blanche : salles, quatre braseros à rallumer entre deux rafales, ennemis, gestes
-- du gardien du col. Côté serveur seulement. Même format que GaleriesDuPhare.
-- Mécanique du lieu : la rafale. Dans les salles ouvertes elle repousse longuement ; près d'un feu (abri), rien.

local function room(id: string, kind: string, w: number, d: number, h: number, more: any?): any
	local result: any = {
		id = id,
		piece = `col_{id}`,
		nameKey = `donjon_col_{id}`,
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

local function combat(
	id: string,
	w: number,
	d: number,
	h: number,
	a: string,
	b: string,
	more: any?
): any
	local result = room(id, "combat", w, d, h, more)
	result.waves = { vague(a, 3), vague(b, 3), vague(a, 3) }
	return result
end

-- Salle ouverte au vent : les feux allumés (abris) protègent.
local function rafale(shelters: { { number } }): any
	return { wind = true, shelters = shelters }
end

return {
	id = "col_gele",
	nameKey = "donjon_col_nom",
	region = "couronne_blanche",
	place = "vigile_sur_neige",
	chapter = 6,
	levelMin = 100,
	levelMax = 125,
	theme = "glace",
	texts = {
		action = "donjon_col_agir",
		object = "donjon_col_objet",
		enigme = "donjon_col_enigme",
		indice = "donjon_col_indice",
	},
	look = { wall = { 150, 170, 190 }, ceiling = { 70, 86, 110 } },
	-- La rafale : une accalmie assez longue (« retient », les braseros prennent), puis un long coup de vent.
	breath = { inspire = 1.5, retient = 5, expire = 6, repos = 0.5, push = 9 },

	story = {
		"sentier",
		"lacets",
		"corniche",
		"bergerie",
		"braseros",
		"pont_de_glace",
		"congeres",
		"cairns",
		"refuge",
		"cirque_blanc",
	},
	replay = {
		head = { "sentier" },
		pool = {
			"lacets",
			"corniche",
			"bergerie",
			"pont_de_glace",
			"congeres",
			"cairns",
			"seracs",
			"crevasse",
		},
		draw = 6,
		puzzleAfter = 3,
		puzzle = "braseros",
		tail = { "refuge", "cirque_blanc" },
	},
	branches = { { room = "cache_des_guides", on = 3 }, { room = "cordee_prise", on = 6 } },

	rooms = {
		sentier = room("sentier", "entree", 24, 30, 18),
		lacets = combat(
			"lacets",
			34,
			76,
			18,
			"yack_blanc",
			"loup_des_cimes",
			rafale({ { -12, 18 }, { 12, 38 }, { -12, 60 } })
		),
		corniche = combat(
			"corniche",
			28,
			70,
			20,
			"loup_des_cimes",
			"eboulis_du_col",
			rafale({ { -10, 20 }, { 10, 50 } })
		),
		bergerie = combat("bergerie", 48, 46, 18, "marmotte_blanche", "fantome_blanc"),
		-- Quatre braseros : à rallumer pendant l'accalmie.
		braseros = room("braseros", "enigme", 52, 48, 22, {
			puzzle = {
				kind = "rythme",
				keys = { "brasero_1", "brasero_2", "brasero_3", "brasero_4" },
			},
			spots = {
				brasero_1 = { -18, 14 },
				brasero_2 = { -7, 36 },
				brasero_3 = { 9, 36 },
				brasero_4 = { 18, 14 },
			},
		}),
		pont_de_glace = combat(
			"pont_de_glace",
			30,
			72,
			22,
			"lion_de_cristal",
			"loup_des_cimes",
			rafale({ { -11, 18 }, { 11, 54 } })
		),
		congeres = combat(
			"congeres",
			52,
			50,
			18,
			"eboulis_du_col",
			"yack_blanc",
			rafale({ { -16, 26 }, { 16, 26 } })
		),
		cairns = room("cairns", "elite", 52, 46, 22, {
			waves = {
				vague("barde_des_igloos", 3),
				vague("fantome_blanc", 3),
				vague("paon_des_aurores", 3),
			},
		}),
		seracs = combat("seracs", 46, 44, 24, "lion_de_cristal", "marmotte_blanche"),
		crevasse = combat(
			"crevasse",
			42,
			56,
			16,
			"paon_des_aurores",
			"eboulis_du_col",
			rafale({ { -14, 20 }, { 14, 40 } })
		),
		cache_des_guides = room("cache_des_guides", "tresor", 24, 24, 14),
		-- La salle à voie : des voyageurs pris par le gel, qu'il faut réchauffer sans les blesser.
		cordee_prise = room("cordee_prise", "voie", 30, 28, 14, { way = "Vie" }),
		refuge = room("refuge", "repos", 34, 30, 18),
		cirque_blanc = room("cirque_blanc", "boss", 128, 116, 52, { gate = { 34, 96 } }),
	},

	boss = {
		id = "gardien_du_col_glace",
		-- Porte le modèle de l'Ours de lune.
		species = "ours_polaire_lune",
		nameKey = "donjon_col_boss",
		calmText = "donjon_col_calme",
		scale = 5,
		size = { 16, 13, 20 },
		healthSeconds = 140,
		peacefulSeconds = 20,
		-- Il n'est jamais tué : il se couche.
		calmAt = 0.04,
		speed = 9,
		rest = { 2.6, 2.1, 1.7 },
		-- Trois temps : les griffes et la charge, puis le givre, puis la nuit blanche.
		phases = {
			{
				from = 1,
				attacks = { "griffes", "charge" },
				attackSpeed = 1,
				transition = 0,
				announce = "donjon_col_phase1",
			},
			{
				from = 0.66,
				attacks = { "charge", "givre", "griffes" },
				attackSpeed = 1.12,
				transition = 3,
				announce = "donjon_col_phase2",
			},
			{
				from = 0.33,
				attacks = { "blizzard", "givre", "charge", "griffes" },
				attackSpeed = 1.25,
				transition = 3,
				enrageAfter = 120,
				enrageDamage = 1.15,
				announce = "donjon_col_phase3",
			},
		},
		skills = {
			griffes = {
				id = "griffes",
				name = "donjon_col_griffes",
				windup = 1.1,
				gesture = "leve_pinces",
				sound = "donjon_pinces",
				damage = 0.2,
				parry = true,
				shapes = {
					{
						kind = "cone",
						x = 0,
						z = 0,
						dirX = 0,
						dirZ = 1,
						radius = 24,
						angle = 110,
						ancre = "boss",
						delay = 0,
					},
				} :: { any },
			},
			charge = {
				id = "charge",
				name = "donjon_col_charge",
				windup = 1.4,
				gesture = "tourne_carapace",
				sound = "donjon_carapace",
				damage = 0.22,
				parry = false,
				shapes = {
					{
						kind = "line",
						x = 0,
						z = 0,
						dirX = 0,
						dirZ = 1,
						width = 16,
						length = 76,
						ancre = "boss",
						delay = 0,
					},
				} :: { any },
			},
			givre = {
				id = "givre",
				name = "donjon_col_givre",
				windup = 1.3,
				gesture = "crache_ecume",
				sound = "donjon_ecume",
				damage = 0.17,
				parry = false,
				shapes = {
					{ kind = "circle", x = 0, z = 0, radius = 11, ancre = "joueur", delay = 0 },
					{ kind = "circle", x = 12, z = 0, radius = 11, ancre = "joueur", delay = 1.2 },
					{ kind = "circle", x = -12, z = 0, radius = 11, ancre = "joueur", delay = 2.4 },
				} :: { any },
			},
			-- Autour de lui d'abord, l'anneau ensuite. Touché, on est repoussé.
			blizzard = {
				id = "blizzard",
				name = "donjon_col_blizzard",
				windup = 1.8,
				gesture = "frappe_eau",
				sound = "donjon_vague",
				damage = 0.26,
				parry = false,
				push = 14,
				danger = "rouge",
				shapes = {
					{ kind = "circle", x = 0, z = 0, radius = 20, ancre = "boss", delay = 0 },
					{
						kind = "ring",
						x = 0,
						z = 0,
						inner = 20,
						outer = 40,
						ancre = "boss",
						delay = 1.3,
					},
				} :: { any },
			},
		},
	},

	-- Mêmes plafonds que la Sylve ; matières de la montagne (givre et cuir).
	rewards = {
		kills = 30,
		bossDelaySeconds = 3600,
		boss = {
			histoire = { { id = "cristal_givre", chance = 1, min = 2, max = 3 } },
			normale = {
				{ id = "cristal_givre", chance = 1, min = 3, max = 5 },
				{ id = "cuir_gris", chance = 0.6, min = 1, max = 2 },
			},
			heroique = {
				{ id = "cristal_givre", chance = 1, min = 4, max = 6 },
				{ id = "cuir_tanne", chance = 1, min = 2, max = 4 },
				{ id = "braise_pure", chance = 0.35, min = 1, max = 1 },
			},
		},
		chest = {
			{ id = "cristal_givre", chance = 1, min = 2, max = 4 },
			{ id = "fil_lin", chance = 0.6, min = 1, max = 2 },
		},
		way = {
			{ id = "cuir_tanne", chance = 1, min = 2, max = 3 },
			{ id = "braise_pure", chance = 0.25, min = 1, max = 1 },
		},
	},

	-- Choix du lieu (inventé, à valider par le créateur) : format de DungeonChoix. Aucune scène ne le relit.
	choix = {
		flag = "feu_du_col",
		quest = "c6_02",
		after = "c6_01",
		values = { "laisse", "emporte" },
		spots = { laisse = "boss", emporte = "gate" },
		gives = { laisse = {}, emporte = { { id = "bois_cendre", count = 4 } } },
		labels = {
			laisse = {
				action = "donjon_col_choix_laisse",
				object = "donjon_col_obj_laisse",
				after = "donjon_col_apres_laisse",
			},
			emporte = {
				action = "donjon_col_choix_emporte",
				object = "donjon_col_obj_emporte",
				after = "donjon_col_apres_emporte",
			},
		},
	},
	-- Format de DungeonEntrees. `lieu` : repère du chapitre ; `attente` : provisoire, sol à vérifier dans Studio.
	entree = { lieu = { x = 600, z = -17200 }, attente = { x = -600, z = 7335 } },
}
