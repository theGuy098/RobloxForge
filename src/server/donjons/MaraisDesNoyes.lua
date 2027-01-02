--!strict
-- Marais des Noyés (chapitre 3), Basses-Fanges : salles, quatre tombes à honorer dans l'ordre, ennemis, gestes de la
-- Mère des Noyés. Côté serveur seulement. Même format que GaleriesDuPhare.
-- Mécanique du lieu : la vase. Dans les salles envasées elle tire presque sans arrêt vers l'entrée (on avance au
-- ralenti) ; debout sur un ponton (abri), rien ne tire.

local function room(id: string, kind: string, w: number, d: number, h: number, more: any?): any
	local result: any = {
		id = id,
		piece = `marais_{id}`,
		nameKey = `donjon_marais_{id}`,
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

local function vase(shelters: { { number } }): any
	return { wind = true, shelters = shelters }
end

local function cercle(rayon: number, ancre: string, dx: number, dz: number, delai: number): any
	return { kind = "circle", x = dx, z = dz, radius = rayon, ancre = ancre, delay = delai }
end

return {
	id = "marais_des_noyes",
	nameKey = "donjon_marais_nom",
	region = "basses_fanges",
	place = "croquevase",
	chapter = 3,
	levelMin = 42,
	levelMax = 58,
	theme = "marais",
	texts = {
		action = "donjon_marais_deposer",
		object = "donjon_marais_tombe",
		enigme = "donjon_marais_enigme",
		indice = "donjon_marais_indice",
		chant = "donjon_marais_chant",
	},
	look = { wall = { 66, 74, 54 }, ceiling = { 34, 44, 38 } },
	-- La vase : un long tirage, une courte trêve.
	breath = { inspire = 0.5, retient = 2.5, expire = 7, repos = 0.5, push = 5 },

	story = {
		"descente",
		"pontons",
		"roseliere",
		"lavoir",
		"tombes",
		"barques",
		"tourbiere",
		"saulaie",
		"ilot_sec",
		"grande_eau",
	},
	replay = {
		head = { "descente" },
		pool = {
			"pontons",
			"roseliere",
			"lavoir",
			"barques",
			"tourbiere",
			"saulaie",
			"digue_rompue",
			"nasses",
		},
		draw = 6,
		puzzleAfter = 3,
		puzzle = "tombes",
		tail = { "ilot_sec", "grande_eau" },
	},
	branches = {
		{ room = "coffre_du_passeur", on = 3 },
		{ room = "chapelle_trouble", on = 6 },
	},

	rooms = {
		descente = room("descente", "entree", 24, 30, 18),
		pontons = combat(
			"pontons",
			34,
			74,
			16,
			"crapaud_cristallin",
			"heron_pale",
			vase({ { -12, 16 }, { 12, 36 }, { -12, 58 } })
		),
		roseliere = combat("roseliere", 48, 46, 18, "antilope_des_tourbieres", "limon_des_salines"),
		lavoir = combat("lavoir", 46, 44, 16, "serpent_des_bassins", "crapaud_cristallin"),
		-- Quatre tombes sans nom : les lueurs disent dans quel ordre les honorer.
		tombes = room("tombes", "enigme", 48, 48, 20, {
			puzzle = {
				kind = "ordre",
				keys = { "tombe_1", "tombe_2", "tombe_3", "tombe_4" },
				chant = { first = 3, every = 14, step = 1.2 },
			},
			spots = {
				tombe_1 = { -17, 16 },
				tombe_2 = { -6, 36 },
				tombe_3 = { 8, 36 },
				tombe_4 = { 17, 16 },
			},
		}),
		barques = combat(
			"barques",
			52,
			56,
			18,
			"murene_des_bassins",
			"heron_pale",
			vase({ { -18, 18 }, { 18, 40 } })
		),
		tourbiere = combat(
			"tourbiere",
			50,
			52,
			16,
			"limon_des_salines",
			"antilope_des_tourbieres",
			vase({ { -16, 26 }, { 16, 26 } })
		),
		saulaie = room("saulaie", "elite", 52, 46, 22, {
			waves = {
				vague("feu_follet_de_sel", 3),
				vague("esprit_pale", 3),
				vague("serpent_des_bassins", 3),
			},
		}),
		digue_rompue = combat(
			"digue_rompue",
			28,
			68,
			20,
			"murene_des_bassins",
			"crapaud_cristallin",
			vase({ { -10, 18 }, { 10, 48 } })
		),
		nasses = combat("nasses", 42, 40, 14, "serpent_des_bassins", "feu_follet_de_sel"),
		coffre_du_passeur = room("coffre_du_passeur", "tresor", 24, 24, 14),
		-- La salle à voie : une eau malade qui ne s'éclaircit que pour qui sait soigner.
		chapelle_trouble = room("chapelle_trouble", "voie", 30, 28, 14, { way = "Vie" }),
		ilot_sec = room("ilot_sec", "repos", 34, 30, 18),
		grande_eau = room("grande_eau", "boss", 128, 116, 52, { gate = { 34, 96 } }),
	},

	boss = {
		id = "mere_des_noyes",
		-- Modèle prêt porté en attendant le sien.
		species = "fleur_carnivore",
		nameKey = "donjon_marais_boss",
		calmText = "donjon_marais_calme",
		scale = 5,
		size = { 14, 16, 14 },
		healthSeconds = 140,
		peacefulSeconds = 20,
		-- Elle n'est jamais tuée : elle se rendort.
		calmAt = 0.04,
		speed = 8,
		rest = { 2.6, 2.1, 1.7 },
		-- Trois temps : les bras et la vase, puis les lueurs qui éclatent, puis l'eau entière.
		phases = {
			{
				from = 1,
				attacks = { "bras", "vase" },
				attackSpeed = 1,
				transition = 0,
				announce = "donjon_marais_phase1",
			},
			{
				from = 0.66,
				attacks = { "lueurs", "bras", "vase" },
				attackSpeed = 1.12,
				transition = 3,
				announce = "donjon_marais_phase2",
			},
			{
				from = 0.33,
				attacks = { "crue", "lueurs", "bras", "vase" },
				attackSpeed = 1.25,
				transition = 3,
				enrageAfter = 120,
				enrageDamage = 1.15,
				announce = "donjon_marais_phase3",
			},
		},
		skills = {
			bras = {
				id = "bras",
				name = "donjon_marais_bras",
				windup = 1.1,
				gesture = "leve_bras",
				sound = "donjon_vague",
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
			vase = {
				id = "vase",
				name = "donjon_marais_vase",
				windup = 1.4,
				gesture = "frappe_eau",
				sound = "donjon_ecume",
				damage = 0.18,
				parry = false,
				shapes = { cercle(11, "joueur", 0, 0, 0), cercle(11, "joueur", 0, 0, 1.3) },
			},
			-- Les lueurs éclatent en ligne, d'un côté puis de l'autre : traverser après le premier éclat.
			lueurs = {
				id = "lueurs",
				name = "donjon_marais_lueurs",
				windup = 1.5,
				gesture = "ouvre_bras",
				sound = "donjon_cloches",
				damage = 0.17,
				parry = false,
				shapes = {
					cercle(9, "boss", -18, 16, 0),
					cercle(9, "boss", 0, 22, 0),
					cercle(9, "boss", 18, 16, 0),
					cercle(9, "boss", -30, 4, 1.3),
					cercle(9, "boss", 30, 4, 1.3),
				},
			},
			-- La crue : autour d'elle d'abord, l'anneau ensuite. Touché, on est repoussé.
			crue = {
				id = "crue",
				name = "donjon_marais_crue",
				windup = 1.8,
				gesture = "monte_eau",
				sound = "donjon_vague",
				damage = 0.26,
				parry = false,
				push = 12,
				danger = "rouge",
				shapes = {
					cercle(20, "boss", 0, 0, 0),
					{
						kind = "ring",
						x = 0,
						z = 0,
						inner = 20,
						outer = 40,
						ancre = "boss",
						delay = 1.3,
					},
				},
			},
		},
	},

	-- Mêmes plafonds que la Sylve et le Phare.
	rewards = {
		kills = 30,
		bossDelaySeconds = 3600,
		boss = {
			histoire = { { id = "herbe_pale", chance = 1, min = 2, max = 3 } },
			normale = {
				{ id = "herbe_pale", chance = 1, min = 3, max = 5 },
				{ id = "cuir_gris", chance = 0.6, min = 1, max = 2 },
			},
			heroique = {
				{ id = "herbe_pale", chance = 1, min = 4, max = 6 },
				{ id = "cuir_tanne", chance = 1, min = 2, max = 4 },
				{ id = "braise_pure", chance = 0.35, min = 1, max = 1 },
			},
		},
		chest = {
			{ id = "herbe_pale", chance = 1, min = 2, max = 4 },
			{ id = "fil_lin", chance = 0.6, min = 1, max = 2 },
		},
		way = {
			{ id = "cuir_tanne", chance = 1, min = 2, max = 3 },
			{ id = "braise_pure", chance = 0.25, min = 1, max = 1 },
		},
	},

	-- Choix du lieu (inventé, à valider par le créateur) : format de DungeonChoix. Aucune scène ne le relit.
	choix = {
		flag = "veilleuse_marais",
		quest = "c3_06",
		after = "c3_05",
		values = { "allumee", "cueillie" },
		spots = { allumee = "boss", cueillie = "gate" },
		gives = { allumee = {}, cueillie = { { id = "herbe_pale", count = 4 } } },
		labels = {
			allumee = {
				action = "donjon_marais_choix_allumee",
				object = "donjon_marais_veilleuse",
				after = "donjon_marais_apres_allumee",
			},
			cueillie = {
				action = "donjon_marais_choix_cueillie",
				object = "donjon_marais_herbes",
				after = "donjon_marais_apres_cueillie",
			},
		},
	},
	-- Format de DungeonEntrees. `lieu` : carte_orrevane.json ; `attente` : provisoire, sol à vérifier dans Studio.
	entree = { lieu = { x = 20400, z = 19400 }, attente = { x = -600, z = 7175 } },
}
