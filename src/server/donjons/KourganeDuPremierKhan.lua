--!strict
-- Kourgane du Premier Khan (chapitre 4), Steppes d'Ocre : salles, trois tambours de serment à tenir ensemble, ennemis,
-- gestes du Porte-Soleil. Côté serveur seulement. Même format que GaleriesDuPhare.
-- Mécanique du lieu : le vent en rafales. Une longue accalmie, puis un coup violent qui repousse vers l'entrée ; on
-- avance de stèle en stèle (abris).

local function room(id: string, kind: string, w: number, d: number, h: number, more: any?): any
	local result: any = {
		id = id,
		piece = `kourgane_{id}`,
		nameKey = `donjon_kourgane_{id}`,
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

local function rafales(shelters: { { number } }): any
	return { wind = true, shelters = shelters }
end

local function cercle(rayon: number, ancre: string, dx: number, dz: number, delai: number): any
	return { kind = "circle", x = dx, z = dz, radius = rayon, ancre = ancre, delay = delai }
end

return {
	id = "kourgane_du_premier_khan",
	nameKey = "donjon_kourgane_nom",
	region = "steppes_d_ocre",
	place = "selvent",
	chapter = 4,
	levelMin = 58,
	levelMax = 75,
	theme = "tombeau",
	texts = {
		action = "donjon_kourgane_tenir",
		object = "donjon_kourgane_tambour",
		enigme = "donjon_kourgane_enigme",
		indice = "donjon_kourgane_indice",
	},
	look = { wall = { 128, 98, 62 }, ceiling = { 72, 54, 36 } },
	-- La rafale : brève et forte, après une accalmie qui laisse courir d'une stèle à l'autre.
	breath = { inspire = 1.5, retient = 4.5, expire = 2, repos = 2.5, push = 20 },

	story = {
		"rampe",
		"allee_des_lances",
		"galerie_des_vents",
		"ecuries",
		"tambours",
		"salle_des_chars",
		"couloir_des_steles",
		"garde_du_khan",
		"feu_de_veille",
		"tertre",
	},
	replay = {
		head = { "rampe" },
		pool = {
			"allee_des_lances",
			"galerie_des_vents",
			"ecuries",
			"salle_des_chars",
			"couloir_des_steles",
			"garde_du_khan",
			"puits_du_ciel",
			"tente_effondree",
		},
		draw = 6,
		puzzleAfter = 3,
		puzzle = "tambours",
		tail = { "feu_de_veille", "tertre" },
	},
	branches = {
		{ room = "tresor_du_clan", on = 3 },
		{ room = "tente_des_serments", on = 6 },
	},

	rooms = {
		rampe = room("rampe", "entree", 24, 30, 18),
		allee_des_lances = combat(
			"allee_des_lances",
			30,
			80,
			18,
			"loup_gris",
			"corbeau_des_sables",
			rafales({ { -11, 18 }, { 11, 40 }, { -11, 62 } })
		),
		galerie_des_vents = combat(
			"galerie_des_vents",
			28,
			72,
			20,
			"corbeau_des_sables",
			"mouflon_des_bassins",
			rafales({ { 10, 16 }, { -10, 36 }, { 10, 56 } })
		),
		ecuries = combat("ecuries", 50, 46, 16, "yack_blanc", "loup_gris"),
		-- Trois tambours à tenir ensemble ; seul, on les tient l'un après l'autre.
		tambours = room("tambours", "enigme", 48, 48, 22, {
			puzzle = { kind = "maintien", keys = { "tambour_1", "tambour_2", "tambour_3" } },
			spots = {
				tambour_1 = { -17, 14 },
				tambour_2 = { 17, 14 },
				tambour_3 = { 0, 40 },
			},
		}),
		salle_des_chars = combat(
			"salle_des_chars",
			54,
			50,
			20,
			"pillard_des_salines",
			"chasseur_des_salines"
		),
		couloir_des_steles = combat(
			"couloir_des_steles",
			34,
			68,
			18,
			"loup_des_cimes",
			"marmotte_blanche",
			rafales({ { -12, 20 }, { 12, 44 } })
		),
		garde_du_khan = room("garde_du_khan", "elite", 52, 46, 22, {
			waves = {
				vague("barde_des_tombes", 3),
				vague("loup_des_cimes", 3),
				vague("yack_blanc", 3),
			},
		}),
		puits_du_ciel = combat(
			"puits_du_ciel",
			42,
			44,
			30,
			"corbeau_des_sables",
			"chasseur_des_salines"
		),
		tente_effondree = combat(
			"tente_effondree",
			44,
			40,
			14,
			"marmotte_blanche",
			"pillard_des_salines"
		),
		tresor_du_clan = room("tresor_du_clan", "tresor", 24, 24, 14),
		-- La salle à voie : les ombres des cavaliers ne laissent passer qu'un allié.
		tente_des_serments = room("tente_des_serments", "voie", 30, 28, 14, { way = "Pacte" }),
		feu_de_veille = room("feu_de_veille", "repos", 34, 30, 18),
		tertre = room("tertre", "boss", 128, 116, 52, { gate = { 34, 96 } }),
	},

	boss = {
		id = "rhinoceros_corne_or",
		species = "rhinoceros_corne_or",
		nameKey = "donjon_kourgane_boss",
		calmText = "donjon_kourgane_calme",
		scale = 5,
		size = { 14, 14, 22 },
		healthSeconds = 140,
		peacefulSeconds = 20,
		-- Il n'est jamais tué : il s'agenouille.
		calmAt = 0.04,
		speed = 11,
		rest = { 2.6, 2.1, 1.7 },
		-- Trois temps : la corne et la charge, puis la poussière, puis la tempête.
		phases = {
			{
				from = 1,
				attacks = { "corne", "charge" },
				attackSpeed = 1,
				transition = 0,
				announce = "donjon_kourgane_phase1",
			},
			{
				from = 0.66,
				attacks = { "charge", "poussiere", "corne" },
				attackSpeed = 1.12,
				transition = 3,
				announce = "donjon_kourgane_phase2",
			},
			{
				from = 0.33,
				attacks = { "tempete", "charge", "poussiere", "corne" },
				attackSpeed = 1.25,
				transition = 3,
				enrageAfter = 120,
				enrageDamage = 1.15,
				announce = "donjon_kourgane_phase3",
			},
		},
		skills = {
			corne = {
				id = "corne",
				name = "donjon_kourgane_corne",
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
						angle = 90,
						ancre = "boss",
						delay = 0,
					},
				},
			},
			charge = {
				id = "charge",
				name = "donjon_kourgane_charge",
				windup = 1.4,
				gesture = "gratte_sol",
				sound = "donjon_sabot",
				damage = 0.23,
				parry = false,
				shapes = {
					{
						kind = "line",
						x = 0,
						z = 0,
						dirX = 0,
						dirZ = 1,
						width = 16,
						length = 90,
						ancre = "boss",
						delay = 0,
					},
				},
			},
			poussiere = {
				id = "poussiere",
				name = "donjon_kourgane_poussiere",
				windup = 1.3,
				gesture = "frappe_sol",
				sound = "donjon_cloches",
				damage = 0.17,
				parry = false,
				shapes = {
					cercle(10, "joueur", 0, 0, 0),
					cercle(10, "joueur", 16, 0, 1.2),
					cercle(10, "joueur", -16, 0, 2.4),
				},
			},
			-- La tempête : l'anneau d'abord (rester près de lui), son pied ensuite (ressortir).
			tempete = {
				id = "tempete",
				name = "donjon_kourgane_tempete",
				windup = 1.8,
				gesture = "leve_tete",
				sound = "donjon_vague",
				damage = 0.26,
				parry = false,
				push = 16,
				danger = "rouge",
				shapes = {
					{
						kind = "ring",
						x = 0,
						z = 0,
						inner = 20,
						outer = 44,
						ancre = "boss",
						delay = 0,
					},
					cercle(20, "boss", 0, 0, 1.4),
				},
			},
		},
	},

	-- Mêmes plafonds que la Sylve et le Phare.
	rewards = {
		kills = 30,
		bossDelaySeconds = 3600,
		boss = {
			histoire = { { id = "cuir_tanne", chance = 1, min = 2, max = 3 } },
			normale = {
				{ id = "cuir_tanne", chance = 1, min = 3, max = 5 },
				{ id = "lingot_fer", chance = 0.6, min = 1, max = 2 },
			},
			heroique = {
				{ id = "cuir_tanne", chance = 1, min = 4, max = 6 },
				{ id = "lingot_fer", chance = 1, min = 2, max = 4 },
				{ id = "braise_pure", chance = 0.35, min = 1, max = 1 },
			},
		},
		chest = {
			{ id = "cuir_gris", chance = 1, min = 2, max = 4 },
			{ id = "tissu_lin", chance = 0.6, min = 1, max = 2 },
		},
		way = {
			{ id = "lingot_fer", chance = 1, min = 2, max = 3 },
			{ id = "braise_pure", chance = 0.25, min = 1, max = 1 },
		},
	},

	-- Choix du lieu (inventé, à valider par le créateur) : format de DungeonChoix. Aucune scène ne le relit.
	choix = {
		flag = "tambour_khan",
		quest = "c4_06",
		after = "c4_05",
		values = { "battu", "lances" },
		spots = { battu = "boss", lances = "gate" },
		gives = { battu = {}, lances = { { id = "fer_brut", count = 4 } } },
		labels = {
			battu = {
				action = "donjon_kourgane_choix_battu",
				object = "donjon_kourgane_grand_tambour",
				after = "donjon_kourgane_apres_battu",
			},
			lances = {
				action = "donjon_kourgane_choix_lances",
				object = "donjon_kourgane_lances",
				after = "donjon_kourgane_apres_lances",
			},
		},
	},
	-- Format de DungeonEntrees. `lieu` : carte_orrevane.json ; `attente` : provisoire, sol à vérifier dans Studio.
	entree = { lieu = { x = -14500, z = 2000 }, attente = { x = -600, z = 7215 } },
}
