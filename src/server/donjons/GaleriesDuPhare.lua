--!strict
-- Galeries du Phare (chapitre 2), sous le phare de la Côte des Brisants : salles, énigme des vannes à marée basse,
-- ennemis, gestes du Vieux Crabe-Roi. Côté serveur seulement : le client n'en reçoit que ce qu'il a sous les yeux.
-- Même format que shared/data/donjons/CaveQuiRespire (dimensions en studs, pièces d'Atelier à venir).

local function room(id: string, kind: string, w: number, d: number, h: number, more: any?): any
	local result: any = {
		id = id,
		piece = `phare_{id}`,
		nameKey = `donjon_phare_{id}`,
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
	id = "galeries_du_phare",
	nameKey = "donjon_phare_nom",
	region = "cote_des_brisants",
	place = "port_de_mareval",
	chapter = 2,
	levelMin = 30,
	levelMax = 42,
	theme = "cave",
	-- Phrases et repères propres au lieu.
	texts = {
		action = "donjon_phare_fermer",
		object = "donjon_phare_vanne",
		enigme = "donjon_phare_enigme",
		indice = "donjon_phare_indice",
	},
	look = { wall = { 82, 88, 90 }, ceiling = { 40, 48, 54 } },
	-- La marée, sur le cycle du souffle (DungeonBreath) : « inspire » la mer se retire, « retient » elle est au plus
	-- bas (les lanternes s'éclairent : c'est le moment des vannes), « expire » elle revient et repousse.
	breath = { inspire = 4, retient = 4, expire = 4, repos = 1.5, push = 12 },

	-- Première visite : toujours ce chemin, dans cet ordre.
	story = {
		"escalier",
		"quai_noye",
		"goulet",
		"cale",
		"vannes",
		"citerne",
		"recifs",
		"repaire",
		"niche_seche",
		"bassin",
	},
	replay = {
		head = { "escalier" },
		pool = {
			"quai_noye",
			"goulet",
			"cale",
			"citerne",
			"recifs",
			"repaire",
			"filets",
			"puits_de_sel",
		},
		draw = 6,
		puzzleAfter = 3,
		puzzle = "vannes",
		tail = { "niche_seche", "bassin" },
	},
	branches = {
		{ room = "coffre_du_gardien", on = 3 },
		{ room = "cache_du_sel", on = 6 },
	},

	rooms = {
		escalier = room("escalier", "entree", 24, 30, 18),
		quai_noye = room("quai_noye", "combat", 46, 44, 16, {
			waves = {
				vague("crabe_de_roche", 3),
				vague("mouette_charognarde", 3),
				vague("crabe_de_roche", 3),
			},
		}),
		-- Long boyau où la marée qui revient repousse ; trois corniches abritent.
		goulet = room("goulet", "combat", 24, 82, 14, {
			wind = true,
			shelters = { { -9, 20 }, { 9, 42 }, { -9, 62 } },
			waves = {
				vague("lamproie_des_marees", 3),
				vague("crabe_de_roche", 3),
				vague("lamproie_des_marees", 3),
			},
		}),
		cale = room("cale", "combat", 50, 46, 18, {
			waves = {
				vague("naufrage_errant", 3),
				vague("brigand_du_phare", 3),
				vague("naufrage_errant", 3),
			},
		}),
		-- Trois vannes à fermer pendant que la mer est au plus bas.
		vannes = room("vannes", "enigme", 48, 48, 22, {
			puzzle = { kind = "rythme", keys = { "vanne_1", "vanne_2", "vanne_3" } },
			spots = {
				vanne_1 = { -17, 14 },
				vanne_2 = { 17, 24 },
				vanne_3 = { -6, 40 },
			},
		}),
		citerne = room("citerne", "combat", 44, 44, 20, {
			waves = {
				vague("homard_du_phare", 3),
				vague("lamproie_des_marees", 3),
				vague("homard_du_phare", 3),
			},
		}),
		recifs = room("recifs", "combat", 52, 46, 22, {
			waves = {
				vague("menhir_des_recifs", 3),
				vague("harpie_de_sable", 3),
				vague("menhir_des_recifs", 3),
			},
		}),
		repaire = room("repaire", "elite", 52, 46, 20, {
			waves = {
				vague("esprit_des_falaises", 3),
				vague("sorciere_des_dunes", 3),
				vague("homard_du_phare", 3),
			},
		}),
		filets = room("filets", "combat", 42, 40, 14, {
			waves = {
				vague("mouette_charognarde", 4),
				vague("brigand_du_phare", 3),
				vague("mouette_charognarde", 4),
			},
		}),
		puits_de_sel = room("puits_de_sel", "combat", 30, 66, 24, {
			waves = {
				vague("harpie_de_sable", 3),
				vague("crabe_de_roche", 4),
				vague("harpie_de_sable", 3),
			},
		}),
		coffre_du_gardien = room("coffre_du_gardien", "tresor", 24, 24, 14),
		-- La salle à voie : une réserve scellée, qui ne s'ouvre qu'à qui sait donner sa parole.
		cache_du_sel = room("cache_du_sel", "voie", 30, 28, 14, { way = "Pacte" }),
		niche_seche = room("niche_seche", "repos", 34, 30, 18),
		bassin = room("bassin", "boss", 128, 116, 52, { gate = { 34, 96 } }),
	},

	boss = {
		id = "vieux_crabe_roi",
		species = "vieux_crabe_roi",
		nameKey = "donjon_phare_boss",
		calmText = "donjon_phare_calme",
		scale = 5,
		size = { 18, 11, 16 },
		healthSeconds = 135,
		peacefulSeconds = 20,
		-- Il n'est jamais tué : il rentre sous sa carapace.
		calmAt = 0.04,
		speed = 9,
		rest = { 2.6, 2.1, 1.7 },
		-- Trois temps : les pinces, puis le balayage et l'écume, puis la grande marée.
		phases = {
			{
				from = 1,
				attacks = { "pinces", "balayage" },
				attackSpeed = 1,
				transition = 0,
				announce = "donjon_phare_phase1",
			},
			{
				from = 0.66,
				attacks = { "balayage", "ecume", "pinces" },
				attackSpeed = 1.12,
				transition = 3,
				announce = "donjon_phare_phase2",
			},
			{
				from = 0.33,
				attacks = { "ecume", "maree", "balayage", "pinces" },
				attackSpeed = 1.25,
				transition = 3,
				enrageAfter = 120,
				enrageDamage = 1.15,
				announce = "donjon_phare_phase3",
			},
		},
		skills = {
			pinces = {
				id = "pinces",
				name = "donjon_phare_pinces",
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
						angle = 100,
						ancre = "boss",
						delay = 0,
					},
				},
			},
			balayage = {
				id = "balayage",
				name = "donjon_phare_balayage",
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
						width = 18,
						length = 70,
						ancre = "boss",
						delay = 0,
					},
				},
			},
			ecume = {
				id = "ecume",
				name = "donjon_phare_ecume",
				windup = 1.3,
				gesture = "crache_ecume",
				sound = "donjon_ecume",
				damage = 0.17,
				parry = false,
				shapes = {
					cercle(10, "joueur", 0, 0),
					cercle(10, "joueur", 16, 1.2),
					cercle(10, "joueur", -16, 2.4),
				},
			},
			-- La grande marée : d'abord autour de lui, puis l'anneau. Touché, on est repoussé.
			maree = {
				id = "maree",
				name = "donjon_phare_maree",
				windup = 1.8,
				gesture = "frappe_eau",
				sound = "donjon_vague",
				damage = 0.26,
				parry = false,
				push = 14,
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

	-- Mêmes plafonds que la Cave et la Sylve ; matières du Crabe-Roi (fer et cuir).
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
			{ id = "fer_brut", chance = 1, min = 2, max = 4 },
			{ id = "fil_lin", chance = 0.6, min = 1, max = 2 },
		},
		way = {
			{ id = "lingot_fer", chance = 1, min = 2, max = 3 },
			{ id = "braise_pure", chance = 0.25, min = 1, max = 1 },
		},
	},
}
