--!strict
-- Temple-Colosse (chapitre 7), Verte Démesure : salles, quatre mains de pierre à tenir ouvertes, ennemis, gestes
-- du dernier colosse. Côté serveur seulement. Même format que GaleriesDuPhare.
-- Mécanique du lieu : l'averse. Sur les dalles mouillées on glisse d'un coup vers le bas ; contre une liane (abri), on tient.

local function room(id: string, kind: string, w: number, d: number, h: number, more: any?): any
	local result: any = {
		id = id,
		piece = `temple_{id}`,
		nameKey = `donjon_temple_{id}`,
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

-- Dalles mouillées : on glisse à chaque averse ; les lianes (abris) retiennent.
local function pente(shelters: { { number } }): any
	return { wind = true, shelters = shelters }
end

return {
	id = "temple_colosse",
	nameKey = "donjon_temple_nom",
	region = "verte_demesure",
	place = "feuillancre",
	chapter = 7,
	levelMin = 125,
	levelMax = 145,
	theme = "temple",
	texts = {
		action = "donjon_temple_agir",
		object = "donjon_temple_objet",
		enigme = "donjon_temple_enigme",
		indice = "donjon_temple_indice",
	},
	look = { wall = { 92, 110, 76 }, ceiling = { 40, 58, 42 } },
	-- L'averse : de longs répits, puis une courte glissade forte.
	breath = { inspire = 2, retient = 4, expire = 2, repos = 4, push = 16 },

	story = {
		"racines",
		"escaliers",
		"bassins_de_pluie",
		"galerie_des_idoles",
		"mains",
		"rampes",
		"canopee",
		"autel_moussu",
		"clairiere_seche",
		"grande_nef",
	},
	replay = {
		head = { "racines" },
		pool = {
			"escaliers",
			"bassins_de_pluie",
			"galerie_des_idoles",
			"rampes",
			"canopee",
			"autel_moussu",
			"puits_aux_lianes",
			"terrasses",
		},
		draw = 6,
		puzzleAfter = 3,
		puzzle = "mains",
		tail = { "clairiere_seche", "grande_nef" },
	},
	branches = { { room = "offrandes", on = 3 }, { room = "nid_des_gardiens", on = 6 } },

	rooms = {
		racines = room("racines", "entree", 24, 30, 18),
		escaliers = combat(
			"escaliers",
			32,
			76,
			30,
			"singe_runique",
			"chauve_souris_des_racines",
			pente({ { -11, 18 }, { 11, 40 }, { -11, 62 } })
		),
		bassins_de_pluie = combat(
			"bassins_de_pluie",
			48,
			48,
			18,
			"rainette_perlee",
			"heron_de_la_sylve"
		),
		galerie_des_idoles = combat(
			"galerie_des_idoles",
			46,
			52,
			24,
			"gobelin_des_temples",
			"statue_des_digues"
		),
		-- Quatre mains à tenir ensemble ; le jeu n'en demande jamais plus qu'il n'y a de joueurs.
		mains = room("mains", "enigme", 52, 48, 22, {
			puzzle = { kind = "maintien", keys = { "main_1", "main_2", "main_3", "main_4" } },
			spots = {
				main_1 = { -19, 12 },
				main_2 = { -19, 36 },
				main_3 = { 19, 36 },
				main_4 = { 19, 12 },
			},
		}),
		rampes = combat(
			"rampes",
			30,
			70,
			26,
			"tamanoir_des_marees",
			"singe_runique",
			pente({ { -11, 20 }, { 11, 48 } })
		),
		canopee = combat(
			"canopee",
			52,
			50,
			30,
			"chauve_souris_des_racines",
			"rainette_perlee",
			pente({ { -18, 20 }, { 18, 34 } })
		),
		autel_moussu = room("autel_moussu", "elite", 52, 46, 24, {
			waves = {
				vague("ermite_de_la_sylve", 3),
				vague("spectre_lanterne_des_clairieres", 3),
				vague("gobelin_des_temples", 3),
			},
		}),
		puits_aux_lianes = combat(
			"puits_aux_lianes",
			40,
			46,
			34,
			"heron_de_la_sylve",
			"spectre_lanterne_des_clairieres",
			pente({ { -14, 18 }, { 14, 30 } })
		),
		terrasses = combat("terrasses", 50, 42, 18, "statue_des_digues", "tamanoir_des_marees"),
		offrandes = room("offrandes", "tresor", 24, 24, 14),
		-- La salle à voie : ils ne s'écartent que devant une main ouverte.
		nid_des_gardiens = room("nid_des_gardiens", "voie", 30, 28, 14, { way = "Pacte" }),
		clairiere_seche = room("clairiere_seche", "repos", 34, 30, 18),
		grande_nef = room("grande_nef", "boss", 128, 116, 52, { gate = { 34, 96 } }),
	},

	boss = {
		id = "golem_pierre_bleu",
		species = "golem_pierre_bleu",
		nameKey = "donjon_temple_boss",
		calmText = "donjon_temple_calme",
		scale = 5,
		size = { 16, 22, 12 },
		healthSeconds = 145,
		peacefulSeconds = 20,
		-- Il n'est jamais tué : à un cinquième de sa force, il s'arrête et s'agenouille.
		calmAt = 0.2,
		speed = 7,
		rest = { 2.6, 2.1, 1.7 },
		-- Trois temps : les poings, puis les dalles, puis le temple entier.
		phases = {
			{
				from = 1,
				attacks = { "poing", "balayage" },
				attackSpeed = 1,
				transition = 0,
				announce = "donjon_temple_phase1",
			},
			{
				from = 0.66,
				attacks = { "dalles", "poing", "balayage" },
				attackSpeed = 1.12,
				transition = 3,
				announce = "donjon_temple_phase2",
			},
			{
				from = 0.33,
				attacks = { "secousse", "dalles", "balayage", "poing" },
				attackSpeed = 1.25,
				transition = 3,
				enrageAfter = 120,
				enrageDamage = 1.15,
				announce = "donjon_temple_phase3",
			},
		},
		skills = {
			poing = {
				id = "poing",
				name = "donjon_temple_poing",
				windup = 1.3,
				gesture = "leve_bras",
				sound = "donjon_pinces",
				damage = 0.22,
				parry = true,
				shapes = {
					{
						kind = "line",
						x = 0,
						z = 0,
						dirX = 0,
						dirZ = 1,
						width = 12,
						length = 34,
						ancre = "boss",
						delay = 0,
					},
				} :: { any },
			},
			balayage = {
				id = "balayage",
				name = "donjon_temple_balayage",
				windup = 1.5,
				gesture = "tourne_carapace",
				sound = "donjon_carapace",
				damage = 0.2,
				parry = false,
				shapes = {
					{
						kind = "cone",
						x = 0,
						z = 0,
						dirX = 0,
						dirZ = 1,
						radius = 30,
						angle = 160,
						ancre = "boss",
						delay = 0,
					},
				} :: { any },
			},
			dalles = {
				id = "dalles",
				name = "donjon_temple_dalles",
				windup = 1.4,
				gesture = "ouvre_bras",
				sound = "donjon_ecume",
				damage = 0.18,
				parry = false,
				shapes = {
					{ kind = "circle", x = 0, z = 0, radius = 10, ancre = "joueur", delay = 0 },
					{ kind = "circle", x = -22, z = 20, radius = 9, ancre = "boss", delay = 0.8 },
					{ kind = "circle", x = 22, z = 20, radius = 9, ancre = "boss", delay = 0.8 },
					{ kind = "circle", x = 0, z = 0, radius = 10, ancre = "joueur", delay = 1.8 },
				} :: { any },
			},
			-- Deux anneaux l'un après l'autre : avancer après le premier.
			secousse = {
				id = "secousse",
				name = "donjon_temple_secousse",
				windup = 1.9,
				gesture = "frappe_eau",
				sound = "donjon_vague",
				damage = 0.26,
				parry = false,
				push = 12,
				danger = "rouge",
				shapes = {
					{
						kind = "ring",
						x = 0,
						z = 0,
						inner = 16,
						outer = 30,
						ancre = "boss",
						delay = 0,
					},
					{
						kind = "ring",
						x = 0,
						z = 0,
						inner = 30,
						outer = 46,
						ancre = "boss",
						delay = 1.3,
					},
					{ kind = "circle", x = 0, z = 0, radius = 16, ancre = "boss", delay = 2.4 },
				} :: { any },
			},
		},
	},

	-- Mêmes plafonds que la Sylve ; matières de la jungle (bois et métal du colosse).
	rewards = {
		kills = 30,
		bossDelaySeconds = 3600,
		boss = {
			histoire = { { id = "planche_cendre", chance = 1, min = 2, max = 3 } },
			normale = {
				{ id = "planche_cendre", chance = 1, min = 3, max = 5 },
				{ id = "lingot_fer", chance = 0.6, min = 1, max = 2 },
			},
			heroique = {
				{ id = "planche_cendre", chance = 1, min = 4, max = 6 },
				{ id = "cuir_tanne", chance = 1, min = 2, max = 4 },
				{ id = "braise_pure", chance = 0.35, min = 1, max = 1 },
			},
		},
		chest = {
			{ id = "bois_cendre", chance = 1, min = 2, max = 4 },
			{ id = "fil_lin", chance = 0.6, min = 1, max = 2 },
		},
		way = {
			{ id = "lingot_fer", chance = 1, min = 2, max = 3 },
			{ id = "braise_pure", chance = 0.25, min = 1, max = 1 },
		},
	},

	-- Choix du lieu (inventé, à valider par le créateur) : format de DungeonChoix. Aucune scène ne le relit.
	choix = {
		flag = "mousse_temple",
		quest = "c7_04",
		after = "c7_03",
		values = { "replante", "emporte" },
		spots = { replante = "boss", emporte = "gate" },
		gives = { replante = {}, emporte = { { id = "bois_cendre", count = 4 } } },
		labels = {
			replante = {
				action = "donjon_temple_choix_replante",
				object = "donjon_temple_obj_replante",
				after = "donjon_temple_apres_replante",
			},
			emporte = {
				action = "donjon_temple_choix_emporte",
				object = "donjon_temple_obj_emporte",
				after = "donjon_temple_apres_emporte",
			},
		},
	},
	-- Format de DungeonEntrees. `lieu` : repère du chapitre ; `attente` : provisoire, sol à vérifier dans Studio.
	entree = { lieu = { x = 22500, z = -6000 }, attente = { x = -600, z = 7375 } },
}
