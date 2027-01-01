--!strict
-- Crypte des Trois Couronnes (chapitre 8), sous Aureval : salles, trois couronnes à rendre dans l'ordre, ennemis,
-- gestes du gardien de la crypte. Côté serveur seulement. Même format que GaleriesDuPhare.
-- Mécanique du lieu : le glas. Le silence dure longtemps ; quand la cloche sonne, le son repousse tout ce qui n'est pas
-- derrière un tombeau (abri).

local function room(id: string, kind: string, w: number, d: number, h: number, more: any?): any
	local result: any = {
		id = id,
		piece = `crypte_{id}`,
		nameKey = `donjon_crypte_{id}`,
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

-- Nef qui résonne : les tombeaux (abris) coupent le son du glas.
local function glas(shelters: { { number } }): any
	return { wind = true, shelters = shelters }
end

return {
	id = "crypte_des_trois_couronnes",
	nameKey = "donjon_crypte_nom",
	region = "aureval",
	place = "aureval",
	chapter = 8,
	levelMin = 185,
	levelMax = 200,
	theme = "crypte",
	texts = {
		action = "donjon_crypte_agir",
		object = "donjon_crypte_objet",
		enigme = "donjon_crypte_enigme",
		indice = "donjon_crypte_indice",
		chant = "donjon_crypte_chant",
	},
	look = { wall = { 104, 100, 90 }, ceiling = { 46, 40, 52 } },
	-- Le silence (long repos), puis le coup de cloche qui repousse.
	breath = { inspire = 1, retient = 1.5, expire = 3, repos = 6, push = 15 },

	story = {
		"grand_escalier",
		"ossuaire",
		"allee_des_tombeaux",
		"chapelle_basse",
		"couronnes",
		"cloitre_noye",
		"salle_des_serments",
		"tresor_des_rois",
		"veillee",
		"salle_des_trois_trones",
	},
	replay = {
		head = { "grand_escalier" },
		pool = {
			"ossuaire",
			"allee_des_tombeaux",
			"chapelle_basse",
			"cloitre_noye",
			"salle_des_serments",
			"tresor_des_rois",
			"catacombes",
			"beffroi",
		},
		draw = 6,
		puzzleAfter = 3,
		puzzle = "couronnes",
		tail = { "veillee", "salle_des_trois_trones" },
	},
	branches = { { room = "niche_aux_offrandes", on = 3 }, { room = "porte_du_serment", on = 6 } },

	rooms = {
		grand_escalier = room("grand_escalier", "entree", 24, 30, 18),
		ossuaire = combat("ossuaire", 46, 46, 18, "esprit_pale", "fantome_blanc"),
		allee_des_tombeaux = combat(
			"allee_des_tombeaux",
			32,
			80,
			20,
			"limier_de_marbre",
			"ombre_des_archives",
			glas({ { -11, 18 }, { 11, 42 }, { -11, 64 } })
		),
		chapelle_basse = combat("chapelle_basse", 48, 44, 18, "pretre_des_salines", "esprit_pale"),
		-- Trois couronnes, dans l'ordre montré par les lueurs.
		couronnes = room("couronnes", "enigme", 52, 48, 22, {
			puzzle = {
				kind = "ordre",
				keys = { "couronne_1", "couronne_2", "couronne_3" },
				chant = { first = 3, every = 14, step = 1.2 },
			},
			spots = {
				couronne_1 = { -16, 26 },
				couronne_2 = { 0, 40 },
				couronne_3 = { 16, 26 },
			},
		}),
		cloitre_noye = combat(
			"cloitre_noye",
			52,
			52,
			22,
			"fantome_blanc",
			"gargouille_ebrechee",
			glas({ { -18, 20 }, { 18, 36 } })
		),
		salle_des_serments = combat(
			"salle_des_serments",
			48,
			54,
			26,
			"barde_des_tombes",
			"limier_de_marbre",
			glas({ { -16, 22 }, { 16, 34 } })
		),
		tresor_des_rois = room("tresor_des_rois", "elite", 52, 46, 24, {
			waves = {
				vague("ombre_des_archives", 3),
				vague("barde_des_tombes", 3),
				vague("gargouille_ebrechee", 3),
			},
		}),
		catacombes = combat(
			"catacombes",
			28,
			68,
			16,
			"spectre_lanterne_des_oasis",
			"esprit_pale",
			glas({ { -10, 20 }, { 10, 46 } })
		),
		beffroi = combat(
			"beffroi",
			40,
			40,
			36,
			"gargouille_ebrechee",
			"pretre_des_salines",
			glas({ { -13, 14 }, { 13, 28 } })
		),
		niche_aux_offrandes = room("niche_aux_offrandes", "tresor", 24, 24, 14),
		-- La salle à voie : il faut reprendre le serment à son compte.
		porte_du_serment = room("porte_du_serment", "voie", 30, 28, 14, { way = "Pacte" }),
		veillee = room("veillee", "repos", 34, 30, 18),
		salle_des_trois_trones = room(
			"salle_des_trois_trones",
			"boss",
			128,
			116,
			52,
			{ gate = { 34, 96 } }
		),
	},

	boss = {
		id = "cerbere_couronne",
		species = "cerbere_couronne",
		nameKey = "donjon_crypte_boss",
		calmText = "donjon_crypte_calme",
		scale = 5,
		size = { 18, 14, 20 },
		healthSeconds = 150,
		peacefulSeconds = 20,
		-- Il n'est jamais tué : il se couche.
		calmAt = 0.04,
		speed = 10,
		rest = { 2.6, 2.1, 1.7 },
		-- Trois temps, un par tête : les morsures, puis les hurlements, puis le glas.
		phases = {
			{
				from = 1,
				attacks = { "morsures", "bond" },
				attackSpeed = 1,
				transition = 0,
				announce = "donjon_crypte_phase1",
			},
			{
				from = 0.66,
				attacks = { "hurlement", "morsures", "bond" },
				attackSpeed = 1.12,
				transition = 3,
				announce = "donjon_crypte_phase2",
			},
			{
				from = 0.33,
				attacks = { "sonnerie", "hurlement", "bond", "morsures" },
				attackSpeed = 1.25,
				transition = 3,
				enrageAfter = 120,
				enrageDamage = 1.15,
				announce = "donjon_crypte_phase3",
			},
		},
		skills = {
			-- Une tête après l'autre : gauche, droite, milieu.
			morsures = {
				id = "morsures",
				name = "donjon_crypte_morsures",
				windup = 1.1,
				gesture = "leve_pinces",
				sound = "donjon_pinces",
				damage = 0.18,
				parry = true,
				shapes = {
					{
						kind = "cone",
						x = 0,
						z = 0,
						dirX = -0.8,
						dirZ = 1,
						radius = 24,
						angle = 60,
						ancre = "boss",
						delay = 0,
					},
					{
						kind = "cone",
						x = 0,
						z = 0,
						dirX = 0.8,
						dirZ = 1,
						radius = 24,
						angle = 60,
						ancre = "boss",
						delay = 0.7,
					},
					{
						kind = "cone",
						x = 0,
						z = 0,
						dirX = 0,
						dirZ = 1,
						radius = 26,
						angle = 60,
						ancre = "boss",
						delay = 1.4,
					},
				} :: { any },
			},
			bond = {
				id = "bond",
				name = "donjon_crypte_bond",
				windup = 1.4,
				gesture = "tourne_carapace",
				sound = "donjon_carapace",
				damage = 0.22,
				parry = false,
				shapes = {
					{ kind = "circle", x = 0, z = 0, radius = 14, ancre = "joueur", delay = 0 },
				} :: { any },
			},
			hurlement = {
				id = "hurlement",
				name = "donjon_crypte_hurlement",
				windup = 1.5,
				gesture = "ouvre_bras",
				sound = "donjon_cloches",
				damage = 0.2,
				parry = false,
				shapes = {
					{
						kind = "cone",
						x = 0,
						z = 0,
						dirX = 0,
						dirZ = 1,
						radius = 46,
						angle = 70,
						ancre = "boss",
						delay = 0,
					},
					{ kind = "circle", x = 0, z = -18, radius = 12, ancre = "boss", delay = 0.8 },
				} :: { any },
			},
			-- Trois ondes : on recule, puis on revient.
			sonnerie = {
				id = "sonnerie",
				name = "donjon_crypte_sonnerie",
				windup = 2,
				gesture = "monte_eau",
				sound = "donjon_vague",
				damage = 0.27,
				parry = false,
				push = 14,
				danger = "rouge",
				shapes = {
					{ kind = "circle", x = 0, z = 0, radius = 18, ancre = "boss", delay = 0 },
					{
						kind = "ring",
						x = 0,
						z = 0,
						inner = 18,
						outer = 34,
						ancre = "boss",
						delay = 1.2,
					},
					{
						kind = "ring",
						x = 0,
						z = 0,
						inner = 34,
						outer = 50,
						ancre = "boss",
						delay = 2.4,
					},
				} :: { any },
			},
		},
	},

	-- Mêmes plafonds que la Sylve.
	rewards = {
		kills = 30,
		bossDelaySeconds = 3600,
		boss = {
			histoire = { { id = "cuir_tanne", chance = 1, min = 2, max = 3 } },
			normale = {
				{ id = "cuir_tanne", chance = 1, min = 3, max = 5 },
				{ id = "tissu_lin", chance = 0.6, min = 1, max = 2 },
			},
			heroique = {
				{ id = "cuir_tanne", chance = 1, min = 4, max = 6 },
				{ id = "lingot_fer", chance = 1, min = 2, max = 4 },
				{ id = "braise_pure", chance = 0.35, min = 1, max = 1 },
			},
		},
		chest = {
			{ id = "farine_cendre", chance = 1, min = 2, max = 4 },
			{ id = "fil_lin", chance = 0.6, min = 1, max = 2 },
		},
		way = {
			{ id = "lingot_fer", chance = 1, min = 2, max = 3 },
			{ id = "braise_pure", chance = 0.25, min = 1, max = 1 },
		},
	},

	-- Choix du lieu (inventé, à valider par le créateur) : format de DungeonChoix. Aucune scène ne le relit.
	choix = {
		flag = "flamme_crypte",
		quest = "c8_07",
		after = "c8_06",
		values = { "veillee", "cire" },
		spots = { veillee = "boss", cire = "gate" },
		gives = { veillee = {}, cire = { { id = "fil_lin", count = 4 } } },
		labels = {
			veillee = {
				action = "donjon_crypte_choix_veillee",
				object = "donjon_crypte_obj_veillee",
				after = "donjon_crypte_apres_veillee",
			},
			cire = {
				action = "donjon_crypte_choix_cire",
				object = "donjon_crypte_obj_cire",
				after = "donjon_crypte_apres_cire",
			},
		},
	},
	-- Format de DungeonEntrees. `lieu` : repère du chapitre ; `attente` : provisoire, sol à vérifier dans Studio.
	entree = { lieu = { x = 9500, z = -16505 }, attente = { x = -600, z = 7495 } },
}
