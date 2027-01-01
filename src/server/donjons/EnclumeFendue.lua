--!strict
-- L'Enclume Fendue (chapitre 8), Confins Brisés : salles, cinq gestes anciens à refaire dans l'ordre, ennemis,
-- gestes de l'ombre à l'enclume. Côté serveur seulement. Même format que GaleriesDuPhare.
-- Mécanique du lieu : le temps arrêté. Il reste figé longtemps (on marche librement), puis repart d'un seul coup et
-- rejette tout ce qui n'est pas contre un débris figé (abri).

local function room(id: string, kind: string, w: number, d: number, h: number, more: any?): any
	local result: any = {
		id = id,
		piece = `enclume_{id}`,
		nameKey = `donjon_enclume_{id}`,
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

-- Temps brisé : quand il repart, seuls les débris figés (abris) protègent.
local function suspens(shelters: { { number } }): any
	return { wind = true, shelters = shelters }
end

return {
	id = "enclume_fendue",
	nameKey = "donjon_enclume_nom",
	region = "confins_brises",
	place = "confins_brises",
	chapter = 8,
	levelMin = 165,
	levelMax = 185,
	theme = "forteresse",
	texts = {
		action = "donjon_enclume_agir",
		object = "donjon_enclume_objet",
		enigme = "donjon_enclume_enigme",
		indice = "donjon_enclume_indice",
		chant = "donjon_enclume_chant",
	},
	look = { wall = { 78, 74, 96 }, ceiling = { 30, 28, 44 } },
	-- Le temps arrêté (long « retient »), puis une secousse brève et forte.
	breath = { inspire = 1, retient = 8, expire = 2, repos = 0.5, push = 18 },

	story = {
		"rempart",
		"pont_suspendu",
		"cour_figee",
		"escalier_renverse",
		"gestes",
		"chaines",
		"armurerie",
		"salle_des_ombres",
		"foyer_eteint",
		"coeur_de_l_enclume",
	},
	replay = {
		head = { "rempart" },
		pool = {
			"pont_suspendu",
			"cour_figee",
			"escalier_renverse",
			"chaines",
			"armurerie",
			"salle_des_ombres",
			"eboulement",
			"tour_penchee",
		},
		draw = 6,
		puzzleAfter = 3,
		puzzle = "gestes",
		tail = { "foyer_eteint", "coeur_de_l_enclume" },
	},
	branches = { { room = "coffre_scelle", on = 3 }, { room = "etabli_du_maitre", on = 6 } },

	rooms = {
		rempart = room("rempart", "entree", 24, 30, 18),
		pont_suspendu = combat(
			"pont_suspendu",
			30,
			78,
			26,
			"gargouille_ebrechee",
			"limier_de_marbre",
			suspens({ { -11, 18 }, { 11, 40 }, { -11, 62 } })
		),
		cour_figee = combat(
			"cour_figee",
			52,
			48,
			22,
			"gazelle_des_colonnes",
			"gardien_des_bassins"
		),
		escalier_renverse = combat(
			"escalier_renverse",
			34,
			66,
			30,
			"limier_de_marbre",
			"ombre_des_archives",
			suspens({ { -12, 20 }, { 12, 46 } })
		),
		-- Cinq gestes, dans l'ordre montré par le chant des lueurs.
		gestes = room("gestes", "enigme", 52, 48, 22, {
			puzzle = {
				kind = "ordre",
				keys = { "geste_1", "geste_2", "geste_3", "geste_4", "geste_5" },
				chant = { first = 3, every = 14, step = 1.2 },
			},
			spots = {
				geste_1 = { -20, 12 },
				geste_2 = { -12, 34 },
				geste_3 = { 0, 40 },
				geste_4 = { 12, 34 },
				geste_5 = { 20, 12 },
			},
		}),
		chaines = combat(
			"chaines",
			48,
			52,
			24,
			"statue_des_digues",
			"gargouille_ebrechee",
			suspens({ { -16, 20 }, { 16, 34 } })
		),
		armurerie = combat("armurerie", 48, 46, 18, "gobelin_des_temples", "statue_des_digues"),
		salle_des_ombres = room("salle_des_ombres", "elite", 52, 46, 24, {
			waves = {
				vague("ombre_des_archives", 3),
				vague("gardien_des_bassins", 3),
				vague("gargouille_ebrechee", 3),
			},
		}),
		eboulement = combat(
			"eboulement",
			44,
			50,
			28,
			"gardien_des_bassins",
			"gazelle_des_colonnes",
			suspens({ { -14, 18 }, { 14, 36 } })
		),
		tour_penchee = combat(
			"tour_penchee",
			36,
			42,
			34,
			"gargouille_ebrechee",
			"gobelin_des_temples"
		),
		coffre_scelle = room("coffre_scelle", "tresor", 24, 24, 14),
		-- La salle à voie : ses outils ne pèsent rien dans une main de forgeron.
		etabli_du_maitre = room("etabli_du_maitre", "voie", 30, 28, 14, { way = "Forge" }),
		foyer_eteint = room("foyer_eteint", "repos", 34, 30, 18),
		coeur_de_l_enclume = room(
			"coeur_de_l_enclume",
			"boss",
			128,
			116,
			52,
			{ gate = { 34, 96 } }
		),
	},

	boss = {
		id = "souvenir_du_premier_forgeron",
		-- Modèle prêt porté en attendant le sien.
		species = "mage_horloge",
		nameKey = "donjon_enclume_boss",
		calmText = "donjon_enclume_calme",
		scale = 5,
		size = { 12, 20, 12 },
		healthSeconds = 135,
		peacefulSeconds = 20,
		-- Elle n'est jamais tuée : elle se tait.
		calmAt = 0.04,
		speed = 8,
		rest = { 2.6, 2.1, 1.7 },
		-- Trois temps : les gestes, puis les aiguilles, puis l'instant arrêté.
		phases = {
			{
				from = 1,
				attacks = { "frappe", "trempe" },
				attackSpeed = 1,
				transition = 0,
				announce = "donjon_enclume_phase1",
			},
			{
				from = 0.66,
				attacks = { "aiguilles", "frappe", "trempe" },
				attackSpeed = 1.12,
				transition = 3,
				announce = "donjon_enclume_phase2",
			},
			{
				from = 0.33,
				attacks = { "instant", "aiguilles", "frappe", "trempe" },
				attackSpeed = 1.25,
				transition = 3,
				enrageAfter = 120,
				enrageDamage = 1.15,
				announce = "donjon_enclume_phase3",
			},
		},
		skills = {
			frappe = {
				id = "frappe",
				name = "donjon_enclume_frappe",
				windup = 1.1,
				gesture = "leve_bras",
				sound = "donjon_pinces",
				damage = 0.19,
				parry = true,
				shapes = {
					{
						kind = "cone",
						x = 0,
						z = 0,
						dirX = 0,
						dirZ = 1,
						radius = 22,
						angle = 80,
						ancre = "boss",
						delay = 0,
					},
					{
						kind = "cone",
						x = 0,
						z = 0,
						dirX = 0,
						dirZ = 1,
						radius = 30,
						angle = 80,
						ancre = "boss",
						delay = 0.9,
					},
				} :: { any },
			},
			trempe = {
				id = "trempe",
				name = "donjon_enclume_trempe",
				windup = 1.4,
				gesture = "frappe_eau",
				sound = "donjon_ecume",
				damage = 0.15,
				parry = false,
				shapes = {
					{ kind = "circle", x = 0, z = 0, radius = 12, ancre = "joueur", delay = 0 },
					{ kind = "circle", x = 0, z = 0, radius = 12, ancre = "joueur", delay = 1.4 },
				} :: { any },
			},
			-- Trois lignes qui tournent : passer derrière la première.
			aiguilles = {
				id = "aiguilles",
				name = "donjon_enclume_aiguilles",
				windup = 1.5,
				gesture = "tourne_carapace",
				sound = "donjon_cloches",
				damage = 0.16,
				parry = false,
				shapes = {
					{
						kind = "line",
						x = 0,
						z = 0,
						dirX = -1,
						dirZ = 1,
						width = 12,
						length = 60,
						ancre = "boss",
						delay = 0,
					},
					{
						kind = "line",
						x = 0,
						z = 0,
						dirX = 0,
						dirZ = 1,
						width = 12,
						length = 60,
						ancre = "boss",
						delay = 0.9,
					},
					{
						kind = "line",
						x = 0,
						z = 0,
						dirX = 1,
						dirZ = 1,
						width = 12,
						length = 60,
						ancre = "boss",
						delay = 1.8,
					},
				} :: { any },
			},
			-- L'anneau d'abord : se coller à elle ; puis le centre : s'éloigner.
			instant = {
				id = "instant",
				name = "donjon_enclume_instant",
				windup = 2,
				gesture = "ouvre_bras",
				sound = "donjon_vague",
				damage = 0.22,
				parry = false,
				danger = "rouge",
				shapes = {
					{
						kind = "ring",
						x = 0,
						z = 0,
						inner = 16,
						outer = 44,
						ancre = "boss",
						delay = 0,
					},
					{ kind = "circle", x = 0, z = 0, radius = 16, ancre = "boss", delay = 1.5 },
				} :: { any },
			},
		},
	},

	-- Mêmes plafonds que la Sylve ; fer ancien et givre.
	rewards = {
		kills = 30,
		bossDelaySeconds = 3600,
		boss = {
			histoire = { { id = "lingot_fer", chance = 1, min = 2, max = 3 } },
			normale = {
				{ id = "lingot_fer", chance = 1, min = 3, max = 5 },
				{ id = "cristal_givre", chance = 0.6, min = 1, max = 2 },
			},
			heroique = {
				{ id = "lingot_fer", chance = 1, min = 4, max = 6 },
				{ id = "planche_cendre", chance = 1, min = 2, max = 4 },
				{ id = "braise_pure", chance = 0.35, min = 1, max = 1 },
			},
		},
		chest = {
			{ id = "fer_brut", chance = 1, min = 2, max = 4 },
			{ id = "fil_lin", chance = 0.6, min = 1, max = 2 },
		},
		way = {
			{ id = "cristal_givre", chance = 1, min = 2, max = 3 },
			{ id = "braise_pure", chance = 0.25, min = 1, max = 1 },
		},
	},

	-- Choix du lieu (inventé, à valider par le créateur) : format de DungeonChoix. Aucune scène ne le relit.
	choix = {
		flag = "marteau_enclume",
		quest = "c8_04",
		after = "c8_03",
		values = { "repose", "ramasse" },
		spots = { repose = "boss", ramasse = "gate" },
		gives = { repose = {}, ramasse = { { id = "lingot_fer", count = 2 } } },
		labels = {
			repose = {
				action = "donjon_enclume_choix_repose",
				object = "donjon_enclume_obj_repose",
				after = "donjon_enclume_apres_repose",
			},
			ramasse = {
				action = "donjon_enclume_choix_ramasse",
				object = "donjon_enclume_obj_ramasse",
				after = "donjon_enclume_apres_ramasse",
			},
		},
	},
	-- Format de DungeonEntrees. `lieu` : repère du chapitre ; `attente` : provisoire, sol à vérifier dans Studio.
	entree = { lieu = { x = -20500, z = -20000 }, attente = { x = -600, z = 7455 } },
}
