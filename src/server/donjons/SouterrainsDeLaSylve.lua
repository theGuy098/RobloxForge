--!strict
-- Souterrains de la Sylve (chapitre 1), sous Hautépine : salles, énigme des pierres qui chantent, ennemis, gestes du
-- boss. Côté serveur seulement : ce plan raconte la suite, le client n'en reçoit que ce qu'il a sous les yeux.
-- Même format que shared/data/donjons/CaveQuiRespire (dimensions en studs, pièces d'Atelier à venir).

local function room(id: string, kind: string, w: number, d: number, h: number, more: any?): any
	local result: any = {
		id = id,
		piece = `sylve_{id}`,
		nameKey = `donjon_sylve_{id}`,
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
	id = "souterrains_de_la_sylve",
	nameKey = "donjon_sylve_nom",
	region = "marches_sylvestres",
	place = "hautepine",
	chapter = 1,
	levelMin = 20,
	levelMax = 30,
	theme = "ruine",
	-- Phrases et repères propres au lieu.
	texts = {
		action = "donjon_sylve_toucher",
		object = "donjon_sylve_pierre",
		enigme = "donjon_sylve_enigme",
		indice = "donjon_sylve_indice",
		chant = "donjon_sylve_chant",
	},
	look = { wall = { 74, 78, 66 }, ceiling = { 44, 48, 40 } },

	-- Première visite : toujours ce chemin, dans cet ordre.
	story = {
		"escalier",
		"allee_cloches",
		"toiles",
		"chenaie",
		"pierres",
		"tronc_creux",
		"souches",
		"taniere",
		"source",
		"clairiere",
	},
	replay = {
		head = { "escalier" },
		pool = {
			"allee_cloches",
			"toiles",
			"chenaie",
			"tronc_creux",
			"souches",
			"taniere",
			"mousses",
			"racines_hautes",
		},
		draw = 6,
		puzzleAfter = 3,
		puzzle = "pierres",
		tail = { "source", "clairiere" },
	},
	branches = {
		{ room = "nid_chouettes", on = 3 },
		{ room = "jardin_malade", on = 6 },
	},

	rooms = {
		escalier = room("escalier", "entree", 24, 30, 18),
		allee_cloches = room("allee_cloches", "combat", 40, 56, 16, {
			waves = {
				vague("araignee_de_bruine", 3),
				vague("chouette_grise", 3),
				vague("araignee_de_bruine", 3),
			},
		}),
		toiles = room("toiles", "combat", 46, 40, 14, {
			waves = {
				vague("araignee_de_bruine", 3),
				vague("spore_errante", 3),
				vague("araignee_de_bruine", 3),
			},
		}),
		chenaie = room("chenaie", "combat", 52, 46, 22, {
			waves = {
				vague("sanglier_cuirasse", 3),
				vague("chouette_grise", 4),
				vague("sanglier_cuirasse", 3),
			},
		}),
		-- Quatre pierres chantent dans la brume, et s'éclairent l'une après l'autre : les toucher dans cet ordre.
		pierres = room("pierres", "enigme", 48, 48, 20, {
			puzzle = {
				kind = "ordre",
				keys = { "pierre_1", "pierre_2", "pierre_3", "pierre_4" },
				chant = { first = 3, every = 14, step = 1.2 },
			},
			spots = {
				pierre_1 = { -16, 12 },
				pierre_2 = { 16, 16 },
				pierre_3 = { -12, 36 },
				pierre_4 = { 14, 40 },
			},
		}),
		tronc_creux = room("tronc_creux", "combat", 26, 76, 16, {
			waves = {
				vague("spore_errante", 4),
				vague("mage_des_brumes", 3),
				vague("spore_errante", 4),
			},
		}),
		souches = room("souches", "combat", 48, 44, 18, {
			waves = {
				vague("souche_marcheuse", 3),
				vague("bucheron_moussu", 3),
				vague("souche_marcheuse", 3),
			},
		}),
		taniere = room("taniere", "elite", 52, 46, 20, {
			waves = {
				vague("panthere_des_chenes", 3),
				vague("cerf_spectre", 3),
				vague("ours_des_fougeres", 3),
			},
		}),
		mousses = room("mousses", "combat", 42, 40, 14, {
			waves = {
				vague("spore_errante", 4),
				vague("souche_marcheuse", 3),
				vague("spore_errante", 4),
			},
		}),
		racines_hautes = room("racines_hautes", "combat", 30, 68, 24, {
			waves = {
				vague("chouette_grise", 4),
				vague("panthere_des_chenes", 3),
				vague("chouette_grise", 4),
			},
		}),
		nid_chouettes = room("nid_chouettes", "tresor", 24, 24, 14),
		-- La salle à voie : un jardin de racines malades, qui ne s'écarte que devant qui sait soigner.
		jardin_malade = room("jardin_malade", "voie", 30, 28, 14, { way = "Vie" }),
		source = room("source", "repos", 34, 30, 18),
		clairiere = room("clairiere", "boss", 128, 116, 52, { gate = { 34, 96 } }),
	},

	boss = {
		id = "cerf_blanc_des_brumes",
		-- Modèle porté (plan directeur §13.3).
		species = "cerf_celeste",
		nameKey = "donjon_sylve_boss",
		calmText = "donjon_sylve_calme",
		scale = 6,
		size = { 10, 18, 20 },
		healthSeconds = 130,
		peacefulSeconds = 20,
		-- Il n'est jamais tué : il se couche.
		calmAt = 0.04,
		speed = 10,
		rest = { 2.6, 2.1, 1.7 },
		phases = {
			{
				from = 1,
				attacks = { "bois", "charge" },
				attackSpeed = 1,
				transition = 0,
				announce = "donjon_sylve_phase1",
			},
			{
				from = 0.66,
				attacks = { "charge", "brume", "bois" },
				attackSpeed = 1.12,
				transition = 3,
				announce = "donjon_sylve_phase2",
			},
			{
				from = 0.33,
				attacks = { "brume", "brame", "charge", "bois" },
				attackSpeed = 1.25,
				transition = 3,
				enrageAfter = 120,
				enrageDamage = 1.15,
				announce = "donjon_sylve_phase3",
			},
		},
		skills = {
			bois = {
				id = "bois",
				name = "donjon_sylve_bois",
				windup = 1.1,
				gesture = "baisse_tete",
				sound = "donjon_souffle_naseaux",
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
				},
			},
			charge = {
				id = "charge",
				name = "donjon_sylve_charge",
				windup = 1.4,
				gesture = "gratte_sol",
				sound = "donjon_sabot",
				damage = 0.22,
				parry = false,
				shapes = {
					{
						kind = "line",
						x = 0,
						z = 0,
						dirX = 0,
						dirZ = 1,
						width = 14,
						length = 80,
						ancre = "boss",
						delay = 0,
					},
				},
			},
			brume = {
				id = "brume",
				name = "donjon_sylve_brume",
				windup = 1.3,
				gesture = "secoue_bois",
				sound = "donjon_cloches",
				damage = 0.17,
				parry = false,
				shapes = {
					cercle(10, "joueur", 0, 0),
					cercle(10, "joueur", 16, 1.2),
					cercle(10, "joueur", -16, 2.4),
				},
			},
			brame = {
				id = "brame",
				name = "donjon_sylve_brame",
				windup = 1.8,
				gesture = "leve_tete",
				sound = "donjon_brame",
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

	-- Mêmes plafonds que la Cave ; matières du Cerf Blanc et de ses bois.
	rewards = {
		kills = 30,
		bossDelaySeconds = 3600,
		boss = {
			histoire = { { id = "cuir_tanne", chance = 1, min = 2, max = 3 } },
			normale = {
				{ id = "cuir_tanne", chance = 1, min = 3, max = 5 },
				{ id = "planche_cendre", chance = 0.6, min = 1, max = 2 },
			},
			heroique = {
				{ id = "cuir_tanne", chance = 1, min = 4, max = 6 },
				{ id = "planche_cendre", chance = 1, min = 2, max = 4 },
				{ id = "braise_pure", chance = 0.35, min = 1, max = 1 },
			},
		},
		chest = {
			{ id = "bois_cendre", chance = 1, min = 2, max = 4 },
			{ id = "fil_lin", chance = 0.6, min = 1, max = 2 },
		},
		way = {
			{ id = "planche_cendre", chance = 1, min = 2, max = 3 },
			{ id = "braise_pure", chance = 0.25, min = 1, max = 1 },
		},
	},
}
