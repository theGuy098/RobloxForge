--!strict
-- Archives Ensablées (chapitre 5), sous la Mer de Sable : salles, cinq registres à replacer dans l'ordre, ennemis,
-- gestes de l'Archiviste Desséché. Côté serveur seulement. Même format que GaleriesDuPhare. Plan jouable réduit : le
-- bâtiment géant (art/export/batiments/archives_ensablees) n'est pas encore relié à ce plan.
-- Mécanique du lieu : le sable qui coule. Longtemps il entraîne doucement vers le fond, puis le sablier se retourne et
-- il repousse fort vers l'entrée ; au pied des piliers (abris), rien ne bouge.

local function room(id: string, kind: string, w: number, d: number, h: number, more: any?): any
	local result: any = {
		id = id,
		piece = `archives_{id}`,
		nameKey = `donjon_archives_{id}`,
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

local function sable(shelters: { { number } }): any
	return { wind = true, shelters = shelters }
end

local function cercle(rayon: number, ancre: string, dx: number, dz: number, delai: number): any
	return { kind = "circle", x = dx, z = dz, radius = rayon, ancre = ancre, delay = delai }
end

return {
	id = "archives_ensablees",
	nameKey = "donjon_archives_nom",
	region = "mer_de_sable",
	place = "cantelame",
	chapter = 5,
	levelMin = 75,
	levelMax = 100,
	theme = "ruine",
	texts = {
		action = "donjon_archives_replacer",
		object = "donjon_archives_registre",
		enigme = "donjon_archives_enigme",
		indice = "donjon_archives_indice",
		chant = "donjon_archives_chant",
	},
	look = { wall = { 150, 124, 84 }, ceiling = { 88, 70, 48 } },
	-- Le sablier : « inspire » le sable entraîne vers le fond (au quart de la force), « expire » il repousse.
	breath = { inspire = 6, retient = 2, expire = 3.5, repos = 2.5, push = 16 },

	story = {
		"porte_de_midi",
		"salle_des_copistes",
		"rayonnages",
		"coulee",
		"registres",
		"scriptorium",
		"grand_puits",
		"reserve_scellee",
		"citerne_fraiche",
		"salle_du_sablier",
	},
	replay = {
		head = { "porte_de_midi" },
		pool = {
			"salle_des_copistes",
			"rayonnages",
			"coulee",
			"scriptorium",
			"grand_puits",
			"reserve_scellee",
			"galerie_des_jarres",
			"escalier_englouti",
		},
		draw = 6,
		puzzleAfter = 3,
		puzzle = "registres",
		tail = { "citerne_fraiche", "salle_du_sablier" },
	},
	branches = {
		{ room = "cabinet_du_copiste", on = 3 },
		{ room = "porte_de_bronze", on = 6 },
	},

	rooms = {
		porte_de_midi = room("porte_de_midi", "entree", 24, 30, 18),
		salle_des_copistes = combat(
			"salle_des_copistes",
			48,
			46,
			18,
			"singe_runique",
			"corbeau_des_sables"
		),
		rayonnages = combat("rayonnages", 50, 48, 22, "ombre_des_archives", "gargouille_ebrechee"),
		coulee = combat(
			"coulee",
			30,
			82,
			18,
			"antilope_de_l_ergs",
			"scorpion_des_falaises",
			sable({ { -11, 18 }, { 11, 40 }, { -11, 62 } })
		),
		-- Cinq registres : la lumière court sur les murs dans l'ordre des règnes.
		registres = room("registres", "enigme", 52, 50, 22, {
			puzzle = {
				kind = "ordre",
				keys = { "registre_1", "registre_2", "registre_3", "registre_4", "registre_5" },
				chant = { first = 3, every = 16, step = 1.2 },
			},
			spots = {
				registre_1 = { -20, 14 },
				registre_2 = { -13, 36 },
				registre_3 = { 0, 43 },
				registre_4 = { 13, 36 },
				registre_5 = { 20, 14 },
			},
		}),
		scriptorium = combat("scriptorium", 46, 44, 18, "sorciere_des_dunes", "singe_runique"),
		grand_puits = combat(
			"grand_puits",
			56,
			58,
			40,
			"corbeau_des_sables",
			"spectre_lanterne_des_oasis",
			sable({ { -20, 20 }, { 20, 40 } })
		),
		reserve_scellee = room("reserve_scellee", "elite", 52, 46, 20, {
			waves = {
				vague("barde_des_tombes", 3),
				vague("gargouille_ebrechee", 3),
				vague("ombre_des_archives", 3),
			},
		}),
		galerie_des_jarres = combat(
			"galerie_des_jarres",
			34,
			66,
			18,
			"scorpion_des_falaises",
			"sorciere_des_dunes",
			sable({ { -12, 20 }, { 12, 46 } })
		),
		escalier_englouti = combat(
			"escalier_englouti",
			40,
			56,
			26,
			"spectre_lanterne_des_oasis",
			"antilope_de_l_ergs"
		),
		cabinet_du_copiste = room("cabinet_du_copiste", "tresor", 24, 24, 14),
		-- La salle à voie : une porte de bronze voilée, à redresser à chaud.
		porte_de_bronze = room("porte_de_bronze", "voie", 30, 28, 14, { way = "Forge" }),
		citerne_fraiche = room("citerne_fraiche", "repos", 34, 30, 18),
		salle_du_sablier = room("salle_du_sablier", "boss", 128, 116, 52, { gate = { 34, 96 } }),
	},

	boss = {
		id = "archiviste_desseche",
		-- Modèle prêt porté en attendant le sien.
		species = "mage_horloge",
		nameKey = "donjon_archives_boss",
		calmText = "donjon_archives_calme",
		scale = 5,
		size = { 12, 18, 12 },
		healthSeconds = 145,
		peacefulSeconds = 20,
		-- Il n'est jamais tué : il se rassoit.
		calmAt = 0.04,
		speed = 9,
		rest = { 2.6, 2.1, 1.7 },
		-- Trois temps : la plume et les pages, puis les rayons qui tombent, puis le sablier.
		phases = {
			{
				from = 1,
				attacks = { "plume", "pages" },
				attackSpeed = 1,
				transition = 0,
				announce = "donjon_archives_phase1",
			},
			{
				from = 0.66,
				attacks = { "rayons", "plume", "pages" },
				attackSpeed = 1.12,
				transition = 3,
				announce = "donjon_archives_phase2",
			},
			{
				from = 0.33,
				attacks = { "sablier", "rayons", "plume", "pages" },
				attackSpeed = 1.25,
				transition = 3,
				enrageAfter = 120,
				enrageDamage = 1.15,
				announce = "donjon_archives_phase3",
			},
		},
		skills = {
			plume = {
				id = "plume",
				name = "donjon_archives_plume",
				windup = 1.1,
				gesture = "leve_plume",
				sound = "donjon_pinces",
				damage = 0.2,
				parry = true,
				shapes = {
					{
						kind = "line",
						x = 0,
						z = 0,
						dirX = 0,
						dirZ = 1,
						width = 12,
						length = 60,
						ancre = "boss",
						delay = 0,
					},
				},
			},
			pages = {
				id = "pages",
				name = "donjon_archives_pages",
				windup = 1.3,
				gesture = "ouvre_livre",
				sound = "donjon_ecume",
				damage = 0.17,
				parry = false,
				shapes = {
					cercle(10, "joueur", 0, 0, 0),
					cercle(10, "joueur", 14, 14, 1.2),
					cercle(10, "joueur", -14, -14, 2.4),
				},
			},
			-- Les rayonnages tombent en croix autour de lui : se placer dans les angles.
			rayons = {
				id = "rayons",
				name = "donjon_archives_rayons",
				windup = 1.6,
				gesture = "frappe_sol",
				sound = "donjon_carapace",
				damage = 0.22,
				parry = false,
				shapes = {
					cercle(10, "boss", 0, 18, 0),
					cercle(10, "boss", 0, 38, 0),
					cercle(10, "boss", 18, 0, 0),
					cercle(10, "boss", 38, 0, 0),
					cercle(10, "boss", -18, 0, 0),
					cercle(10, "boss", -38, 0, 0),
					cercle(10, "boss", 0, -18, 0),
					cercle(10, "boss", 0, -38, 0),
				},
			},
			-- Le sablier : trois anneaux qui se referment, du plus large au plus proche.
			sablier = {
				id = "sablier",
				name = "donjon_archives_sablier",
				windup = 1.8,
				gesture = "retourne_sablier",
				sound = "donjon_cloches",
				damage = 0.24,
				parry = false,
				push = 12,
				danger = "rouge",
				shapes = {
					{
						kind = "ring",
						x = 0,
						z = 0,
						inner = 30,
						outer = 48,
						ancre = "boss",
						delay = 0,
					},
					{
						kind = "ring",
						x = 0,
						z = 0,
						inner = 16,
						outer = 30,
						ancre = "boss",
						delay = 1.2,
					},
					cercle(16, "boss", 0, 0, 2.4),
				},
			},
		},
	},

	-- Mêmes plafonds que la Sylve et le Phare.
	rewards = {
		kills = 30,
		bossDelaySeconds = 3600,
		boss = {
			histoire = { { id = "tissu_lin", chance = 1, min = 2, max = 3 } },
			normale = {
				{ id = "tissu_lin", chance = 1, min = 3, max = 5 },
				{ id = "lingot_fer", chance = 0.6, min = 1, max = 2 },
			},
			heroique = {
				{ id = "tissu_lin", chance = 1, min = 4, max = 6 },
				{ id = "lingot_fer", chance = 1, min = 2, max = 4 },
				{ id = "braise_pure", chance = 0.35, min = 1, max = 1 },
			},
		},
		chest = {
			{ id = "fil_lin", chance = 1, min = 2, max = 4 },
			{ id = "herbe_pale", chance = 0.6, min = 1, max = 2 },
		},
		way = {
			{ id = "lingot_fer", chance = 1, min = 2, max = 3 },
			{ id = "braise_pure", chance = 0.25, min = 1, max = 1 },
		},
	},

	-- Choix du lieu (inventé, à valider par le créateur) : format de DungeonChoix. Aucune scène ne le relit.
	choix = {
		flag = "registre_archives",
		quest = "c5_06",
		after = "c5_05",
		values = { "range", "reliures" },
		spots = { range = "gate", reliures = "boss" },
		gives = { range = {}, reliures = { { id = "tissu_lin", count = 4 } } },
		labels = {
			range = {
				action = "donjon_archives_choix_range",
				object = "donjon_archives_dernier",
				after = "donjon_archives_apres_range",
			},
			reliures = {
				action = "donjon_archives_choix_reliures",
				object = "donjon_archives_toiles",
				after = "donjon_archives_apres_reliures",
			},
		},
	},
	-- Format de DungeonEntrees. `lieu` : carte_orrevane.json ; `attente` : provisoire, sol à vérifier dans Studio.
	entree = { lieu = { x = 3000, z = 22500 }, attente = { x = -600, z = 7255 } },
}
