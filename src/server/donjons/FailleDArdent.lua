--!strict
-- Faille d'Ardent (chapitre 7), Terres de Braise : salles, quatre écluses de lave à basculer entre deux coulées,
-- ennemis, gestes du forgeron de cendre. Côté serveur seulement. Même format que GaleriesDuPhare.
-- Mécanique du lieu : l'air brûlant. Des bouffées rapprochées et fortes repoussent ; les poches fraîches (abris)
-- protègent : on avance de poche en poche, et il y en a dans presque chaque salle.

local function room(id: string, kind: string, w: number, d: number, h: number, more: any?): any
	local result: any = {
		id = id,
		piece = `faille_{id}`,
		nameKey = `donjon_faille_{id}`,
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

-- Air brûlant : les poches fraîches (abris) protègent.
local function fournaise(shelters: { { number } }): any
	return { wind = true, shelters = shelters }
end

return {
	id = "faille_d_ardent",
	nameKey = "donjon_faille_nom",
	region = "terres_de_braise",
	place = "brasillon",
	chapter = 7,
	levelMin = 145,
	levelMax = 165,
	theme = "lave",
	texts = {
		action = "donjon_faille_agir",
		object = "donjon_faille_objet",
		enigme = "donjon_faille_enigme",
		indice = "donjon_faille_indice",
	},
	look = { wall = { 96, 52, 40 }, ceiling = { 44, 22, 20 } },
	-- Les coulées : des bouffées rapprochées ; « retient », la lave s'arrête et les écluses bougent.
	breath = { inspire = 2, retient = 3.5, expire = 3, repos = 1, push = 14 },

	story = {
		"levre",
		"coulee",
		"forges_froides",
		"couloir_des_fumees",
		"ecluses",
		"passerelles",
		"fonderie",
		"creuset",
		"poche_fraiche",
		"gueule",
	},
	replay = {
		head = { "levre" },
		pool = {
			"coulee",
			"forges_froides",
			"couloir_des_fumees",
			"passerelles",
			"fonderie",
			"creuset",
			"scories",
			"cheminee",
		},
		draw = 6,
		puzzleAfter = 3,
		puzzle = "ecluses",
		tail = { "poche_fraiche", "gueule" },
	},
	branches = { { room = "reserve_des_maitres", on = 3 }, { room = "haut_fourneau", on = 6 } },

	rooms = {
		levre = room("levre", "entree", 24, 30, 18),
		coulee = combat(
			"coulee",
			32,
			74,
			22,
			"phalene_de_cendre",
			"scorpion_des_falaises",
			fournaise({ { -11, 16 }, { 11, 36 }, { -11, 58 } })
		),
		forges_froides = combat(
			"forges_froides",
			50,
			46,
			20,
			"epouvantail_cendre",
			"fantome_des_crateres",
			fournaise({ { -18, 22 }, { 18, 22 } })
		),
		couloir_des_fumees = combat(
			"couloir_des_fumees",
			26,
			78,
			18,
			"croute_vive",
			"phalene_de_cendre",
			fournaise({ { -9, 20 }, { 9, 42 }, { -9, 64 } })
		),
		-- Quatre écluses : à basculer quand la coulée s'arrête.
		ecluses = room("ecluses", "enigme", 52, 48, 22, {
			puzzle = {
				kind = "rythme",
				keys = { "ecluse_1", "ecluse_2", "ecluse_3", "ecluse_4" },
			},
			spots = {
				ecluse_1 = { -18, 12 },
				ecluse_2 = { -18, 34 },
				ecluse_3 = { 18, 34 },
				ecluse_4 = { 18, 12 },
			},
		}),
		passerelles = combat(
			"passerelles",
			34,
			70,
			30,
			"loutre_incandescente",
			"corbeau_des_sables",
			fournaise({ { -12, 22 }, { 12, 48 } })
		),
		fonderie = combat(
			"fonderie",
			52,
			50,
			24,
			"fantome_des_crateres",
			"croute_vive",
			fournaise({ { -18, 18 }, { 18, 34 } })
		),
		creuset = room("creuset", "elite", 52, 46, 26, {
			waves = {
				vague("loutre_incandescente", 3),
				vague("epouvantail_cendre", 3),
				vague("fantome_des_crateres", 3),
			},
		}),
		scories = combat("scories", 44, 44, 18, "scorpion_des_falaises", "croute_vive"),
		cheminee = combat(
			"cheminee",
			36,
			40,
			36,
			"corbeau_des_sables",
			"phalene_de_cendre",
			fournaise({ { -12, 14 }, { 12, 28 } })
		),
		reserve_des_maitres = room("reserve_des_maitres", "tresor", 24, 24, 14),
		-- La salle à voie : le rallumer ouvre le chemin des maîtres.
		haut_fourneau = room("haut_fourneau", "voie", 30, 28, 14, { way = "Forge" }),
		poche_fraiche = room("poche_fraiche", "repos", 34, 30, 18),
		gueule = room("gueule", "boss", 128, 116, 52, { gate = { 34, 96 } }),
	},

	boss = {
		id = "cendrier_premier",
		-- Modèle prêt porté en attendant le sien.
		species = "oni_tambours",
		nameKey = "donjon_faille_boss",
		calmText = "donjon_faille_calme",
		scale = 5,
		size = { 14, 18, 12 },
		healthSeconds = 145,
		peacefulSeconds = 20,
		-- Elle s'arrête enfin : rien n'est tué.
		calmAt = 0.04,
		speed = 8,
		rest = { 2.6, 2.1, 1.7 },
		-- Trois temps : le marteau, puis les braises, puis la coulée entière.
		phases = {
			{
				from = 1,
				attacks = { "marteau", "souffle" },
				attackSpeed = 1,
				transition = 0,
				announce = "donjon_faille_phase1",
			},
			{
				from = 0.66,
				attacks = { "braises", "marteau", "souffle" },
				attackSpeed = 1.12,
				transition = 3,
				announce = "donjon_faille_phase2",
			},
			{
				from = 0.33,
				attacks = { "coulee", "braises", "souffle", "marteau" },
				attackSpeed = 1.25,
				transition = 3,
				enrageAfter = 120,
				enrageDamage = 1.15,
				announce = "donjon_faille_phase3",
			},
		},
		skills = {
			marteau = {
				id = "marteau",
				name = "donjon_faille_marteau",
				windup = 1.2,
				gesture = "leve_bras",
				sound = "donjon_pinces",
				damage = 0.22,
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
					{ kind = "circle", x = 0, z = 18, radius = 9, ancre = "boss", delay = 1.0 },
				} :: { any },
			},
			souffle = {
				id = "souffle",
				name = "donjon_faille_souffle",
				windup = 1.5,
				gesture = "crache_ecume",
				sound = "donjon_ecume",
				damage = 0.19,
				parry = false,
				shapes = {
					{
						kind = "line",
						x = 0,
						z = 0,
						dirX = -0.5,
						dirZ = 1,
						width = 14,
						length = 70,
						ancre = "boss",
						delay = 0,
					},
					{
						kind = "line",
						x = 0,
						z = 0,
						dirX = 0.5,
						dirZ = 1,
						width = 14,
						length = 70,
						ancre = "boss",
						delay = 1.2,
					},
				} :: { any },
			},
			braises = {
				id = "braises",
				name = "donjon_faille_braises",
				windup = 1.3,
				gesture = "ouvre_bras",
				sound = "donjon_carapace",
				damage = 0.17,
				parry = false,
				shapes = {
					{ kind = "circle", x = 0, z = 0, radius = 10, ancre = "joueur", delay = 0 },
					{ kind = "circle", x = 0, z = 14, radius = 10, ancre = "joueur", delay = 1.1 },
					{ kind = "circle", x = 0, z = -14, radius = 10, ancre = "joueur", delay = 2.2 },
				} :: { any },
			},
			-- Trois bandes de lave qui s'élargissent, puis l'anneau.
			coulee = {
				id = "coulee",
				name = "donjon_faille_coulee",
				windup = 1.9,
				gesture = "monte_eau",
				sound = "donjon_vague",
				damage = 0.27,
				parry = false,
				push = 12,
				danger = "rouge",
				shapes = {
					{ kind = "circle", x = 0, z = 0, radius = 18, ancre = "boss", delay = 0 },
					{
						kind = "ring",
						x = 0,
						z = 0,
						inner = 18,
						outer = 40,
						ancre = "boss",
						delay = 1.3,
					},
				} :: { any },
			},
		},
	},

	-- Mêmes plafonds que la Sylve ; matières de forge.
	rewards = {
		kills = 30,
		bossDelaySeconds = 3600,
		boss = {
			histoire = { { id = "lingot_fer", chance = 1, min = 2, max = 3 } },
			normale = {
				{ id = "lingot_fer", chance = 1, min = 3, max = 5 },
				{ id = "braise_pure", chance = 0.6, min = 1, max = 2 },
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
			{ id = "lingot_fer", chance = 1, min = 2, max = 3 },
			{ id = "braise_pure", chance = 0.25, min = 1, max = 1 },
		},
	},

	-- Choix du lieu (inventé, à valider par le créateur) : format de DungeonChoix. Aucune scène ne le relit.
	choix = {
		flag = "four_faille",
		quest = "c7_06",
		after = "c7_05",
		values = { "eteint", "fouille" },
		spots = { eteint = "boss", fouille = "gate" },
		gives = { eteint = {}, fouille = { { id = "fer_brut", count = 4 } } },
		labels = {
			eteint = {
				action = "donjon_faille_choix_eteint",
				object = "donjon_faille_obj_eteint",
				after = "donjon_faille_apres_eteint",
			},
			fouille = {
				action = "donjon_faille_choix_fouille",
				object = "donjon_faille_obj_fouille",
				after = "donjon_faille_apres_fouille",
			},
		},
	},
	-- Format de DungeonEntrees. `lieu` : repère du chapitre ; `attente` : provisoire, sol à vérifier dans Studio.
	entree = { lieu = { x = 11000, z = 5250 }, attente = { x = -600, z = 7415 } },
}
