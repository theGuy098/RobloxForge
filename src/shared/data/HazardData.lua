--!strict
-- La règle de chaque région (PD §19, REFONTE_CARTE §6) : une jauge par joueur, ce qui la remplit, ce qui la
-- vide, un abri, et des objets fabriqués par des joueurs qui la ralentissent. Aucune logique ici.
-- La règle ne fait jamais de dégât : une jauge pleine ralentit et essouffle, rien d'autre.

export type Item = { id: string, reduction: number, craft: string }
export type Rule = {
	kind: string,
	-- Effet à jauge pleine (multiplicateurs, 1 = aucun effet).
	fullMoveSpeed: number,
	fullStaminaRegen: number,
	items: { Item },
}

local HazardData = {}

HazardData.GAUGE_MAX = 100
-- À partir de ce seuil le joueur est prévenu (et commence à être gêné).
HazardData.WARN_AT = 50
-- La jauge met au moins 100 / MAX_FILL = 200 s à se remplir, au pire des cas.
HazardData.BASE_FILL = 100 / 300
HazardData.MAX_FILL = 0.5
-- Vidange par seconde : à l'abri, ou simplement hors de la condition qui la remplit.
HazardData.SHELTER_DRAIN = 2
HazardData.IDLE_DRAIN = 0.6
-- Un feu partagé (au moins un autre joueur à côté) réchauffe plus vite.
HazardData.SHARED_FIRE_DRAIN = 3
-- Plafond de la réduction cumulée par les objets.
HazardData.MAX_REDUCTION = 0.7
-- Plus long pas de temps accepté en une fois (évite un saut après un blocage du serveur).
HazardData.MAX_STEP_SECONDS = 5

-- Ralentissement immédiat dans la vase hors des pontons (marche ralentie de 40 %).
HazardData.MUD_SPEED = 0.6
-- Part de ce ralentissement que les raquettes rendent.
HazardData.MUD_ITEM_RELIEF = { raquettes_de_vase = 0.25, bottes_de_vase = 0.15 }

local function item(id: string, reduction: number, craft: string): Item
	return { id = id, reduction = reduction, craft = craft }
end

HazardData.rules = {
	marches_sylvestres = {
		kind = "brume",
		fullMoveSpeed = 0.8,
		fullStaminaRegen = 0.6,
		items = {
			item("lanterne_de_brume", 0.45, "forge"),
			item("cloche_de_marche", 0.25, "forge"),
			item("poudre_de_luciole", 0.3, "alchimie"),
		},
	},
	cote_des_brisants = {
		kind = "marees",
		fullMoveSpeed = 0.7,
		fullStaminaRegen = 0.5,
		items = {
			item("harnais_de_maree", 0.45, "couture"),
			item("bottes_de_vase", 0.3, "couture"),
			item("barque", 0.5, "menuiserie"),
		},
	},
	basses_fanges = {
		kind = "vase",
		fullMoveSpeed = 0.85,
		fullStaminaRegen = 0.5,
		items = {
			item("masque_de_tourbe", 0.45, "couture"),
			item("encens_des_fanges", 0.35, "alchimie"),
			item("raquettes_de_vase", 0.2, "menuiserie"),
		},
	},
	steppes_d_ocre = {
		kind = "vent",
		fullMoveSpeed = 0.85,
		fullStaminaRegen = 0.6,
		items = {
			item("cape_coupe_vent", 0.45, "couture"),
			item("ruban_de_selvent", 0.3, "couture"),
			item("empennage_ocre", 0.15, "menuiserie"),
		},
	},
	mer_de_sable = {
		kind = "chaleur",
		fullMoveSpeed = 0.75,
		fullStaminaRegen = 0.4,
		items = {
			item("gourde", 0.4, "couture"),
			item("cape_doublee", 0.35, "couture"),
			item("tente_de_caravane", 0.3, "menuiserie"),
			item("voile_de_sable", 0.25, "couture"),
		},
	},
	couronne_blanche = {
		kind = "froid",
		fullMoveSpeed = 0.75,
		fullStaminaRegen = 0.4,
		items = {
			item("manteau_de_fourrure", 0.5, "couture"),
			item("soupe_brulante", 0.3, "cuisine"),
			item("cape_doublee", 0.25, "couture"),
		},
	},
	verte_demesure = {
		kind = "hauteur",
		fullMoveSpeed = 0.8,
		fullStaminaRegen = 0.5,
		items = {
			item("corde_de_liane", 0.35, "menuiserie"),
			item("crochet_de_grimpe", 0.35, "forge"),
			item("planeur_de_toile", 0.3, "couture"),
		},
	},
	terres_de_braise = {
		kind = "air_brulant",
		fullMoveSpeed = 0.75,
		fullStaminaRegen = 0.4,
		items = {
			item("bottes_d_obsidienne", 0.45, "forge"),
			item("onguent_de_cendre", 0.35, "alchimie"),
		},
	},
	confins_brises = {
		kind = "fractures",
		fullMoveSpeed = 0.75,
		fullStaminaRegen = 0.5,
		items = {
			item("lest_de_plomb", 0.4, "forge"),
			item("pierre_sans_poids", 0.4, "alchimie"),
		},
	},
} :: { [string]: Rule }

-- Haltes qui abritent, en plus des villes : rayon en studs autour du lieu (voir RegionMap.places).
HazardData.shelterPlaces = {
	refuge_des_trois_feux = 250,
	cloches_a_brume = 300,
	semaphore_haut_vent = 200,
	sept_cloches = 250,
} :: { [string]: number }

-- Ce que le serveur regarde autour du joueur pour savoir si la parade est en place (Hazard.zoneFlags).
HazardData.probe = {
	-- Au-dessus de la tête : un toit, une voûte ou un feuillage à moins de tant de studs abrite et donne l'ombre.
	coverHeight = 24,
	-- Un feu à moins de tant de studs réchauffe.
	fireRadius = 18,
	-- Côte : les pieds sous cette hauteur (mer = 0) sont dans l'estran, que la marée recouvre.
	tidalHeight = 7,
	-- Matières du sol.
	pathMaterials = { Cobblestone = true, Pavement = true, Brick = true } :: { [string]: boolean },
	pontoonMaterials = { WoodPlanks = true, Wood = true } :: { [string]: boolean },
	lavaMaterials = { CrackedLava = true } :: { [string]: boolean },
	-- Lave à moins de tant de studs autour des pieds.
	lavaRadius = 24,
}

-- Poches de fracture des Confins : au plus une par case, à une place tirée de la case (pareil partout).
HazardData.fracture = { cell = 400, chance = 0.45, radius = 70 }

return HazardData
