--!strict
-- Contrats de la Tour de la Guilde (plan §8.1, §18.1) : 5 à 15 minutes, toujours utiles à quelqu'un, pour toutes les
-- vies. Ce fichier ne contient que les règles d'écriture ; les cibles viennent des données du jeu (logic/Contrats)
-- et les phrases de textes/Guilde.lua. Un contrat = une situation (`contrat_<vie>_<n>`) + quelqu'un qui en a besoin
-- (`contrat_pour_<vie>_<rôle>`) : jamais une liste de courses.

export type Texte = {
	id: string,
	-- Chasse : fenêtre d'heures { début, fin } (la fin peut passer minuit) où une prise compte. L'espèce doit y vivre.
	heures: { number }?,
	-- Chasse : tomber efface l'avancée du joueur.
	debout: boolean?,
	-- Récolte et artisanat : lots que la phrase sait nommer. Absent : tous.
	lots: { string }?,
	-- Exploration : nombre de lieux.
	lieux: number?,
}

export type Lot = {
	id: string, -- texte `lot_<id>`
	-- Récolte : sorte de gisement et matériaux acceptés.
	sorte: string?,
	materiaux: { string }?,
	-- Artisanat : recettes acceptées (identifiants de CraftRecipeData).
	recettes: { string }?,
	palierMin: number?,
}

local ContratsData = {}

ContratsData.fentes = 2 -- contrats de chaque vie, par palier et par jour
ContratsData.paliers = 3 -- la région est coupée en trois tranches de niveaux
ContratsData.tailleEquipe = 5
ContratsData.minutes = { min = 5, max = 15 }
ContratsData.joursPourFinir = 2 -- le jour de l'affichage et le lendemain
-- Au-dessous de ce nombre de contrats différents, une situation est laissée de côté (elle reviendrait trop vite).
ContratsData.joursSansDoublon = 30

-- Régions ouvertes au tableau, et vies proposées. L'escorte attend son convoi (aucun fait serveur ne la suit).
ContratsData.region = "val_d_aube"
ContratsData.vies = { "chasse", "recolte", "artisanat", "exploration" }
-- Rang de la Tour demandé pour prendre un contrat de chaque palier (1 : Bois). Proposition à valider.
ContratsData.rangParPalier = { 1, 1, 2 }
-- Ce qu'on demande par minute de contrat : bêtes abattues, gestes de récolte, objets fabriqués. À régler en jeu.
ContratsData.quantites = { monstre = 1.5, recolte = 0.5, artisanat = 0.5 }
-- Part du revenu horaire (ProgressionData.economy) versée en écus pour le temps payé.
ContratsData.partEcus = 1

-- Ce que l'activité paie déjà elle-même, en minutes de combat (simulations/params.json, « activites ») : le contrat ne
-- paie que le reste, pour qu'une heure de contrats vaille une heure.
ContratsData.gestes = {
	monstre = 1 / 6,
	recolte = 0.95,
	gestesParHeure = 63,
	unitesParGeste = 1.5,
	artisanat = 0.5,
}
-- Temps payé, au plus, par minute écoulée depuis la prise (ou depuis le dernier paiement) : trois contrats menés de
-- front ou un voyage par passeur ne multiplient pas le revenu. Même valeur que `multiplicateur_quete_combat`.
ContratsData.rythmeMax = 1.5
-- Une équipe de k doit faire 1 + partEquipe x (k - 1) fois le travail d'une personne ; chacun touche sa prime entière.
ContratsData.partEquipe = 0.95
-- Part minimale d'une part égale pour être payé : regarder les autres ne suffit pas.
ContratsData.partMinimale = 0.3
-- Un équipier déconnecté garde sa place ce temps-là (secondes).
ContratsData.absence = 600

ContratsData.convoi = {
	vitesse = 12, -- studs par seconde : un peu moins qu'un marcheur
	portee = 45, -- distance à tenir pour que le convoi avance
	haltes = { 0.25, 0.5, 0.75 },
	-- Ce qui arrête le convoi : un geste de n'importe qui, aucun combat obligé. Textes `convoi_<id>`.
	incidents = { "roue", "bete", "bache", "pierre" },
	halteSecondes = 24, -- temps estimé d'une halte
	patience = 240, -- sans personne auprès de lui, le convoi rentre
	presence = 0.5, -- part du trajet à faire à ses côtés pour être payé
	etape = 5500, -- studs : au-delà, la route se coupe et une relève attend
	depart = 60, -- distance au départ pour lancer le convoi
}

ContratsData.visite = { rayon = 70, secondes = 3 }

-- Régions dont le monde n'est posé qu'en partie : rien au-delà de ce cercle. nil : toute la région.
ContratsData.limites = {} :: { [string]: { x: number, z: number, r: number } }

-- Lieux publics que les contrats ne citent jamais : l'histoire s'en charge, ou ils parlent trop tôt.
ContratsData.lieuxReserves = {
	ferme_des_sorel = true,
	village_arrete = true,
	jardin_des_idoles = true,
	champ_des_geants = true,
	fosse_d_etoiles = true,
	mine_du_fer_chantant = true,
}
-- Genres de lieux (RegionMap) jamais cités : un secret se trouve, un donjon s'annonce autrement.
ContratsData.genresReserves = { secret = true, donjon_facultatif = true }

-- Ceux qui demandent. Le nom affiché vient de `role_<région>_<rôle>`, sinon de `role_<rôle>`.
ContratsData.roles = { "auberge", "garde", "charretier", "meunier", "doyen", "soigneur", "forge" }

ContratsData.textes = {
	chasse = {
		{ id = "1" },
		{ id = "2", heures = { 20, 6 } },
		{ id = "3", debout = true },
		{ id = "4" },
		{ id = "5", heures = { 8, 19 } },
		{ id = "6" },
		{ id = "7", heures = { 18, 24 } },
		{ id = "8", debout = true },
		{ id = "9" },
		{ id = "10" },
	},
	escorte = {
		{ id = "1" },
		{ id = "2" },
		{ id = "3" },
		{ id = "4" },
		{ id = "5" },
		{ id = "6" },
		{ id = "7" },
		{ id = "8" },
	},
	recolte = {
		{ id = "1", lots = { "bois_dur", "bois_clair", "bois" } },
		{ id = "2", lots = { "simples", "tisane", "cueillette", "soins" } },
		{ id = "3", lots = { "legumes", "grains", "fruits", "pommes", "champs" } },
		{ id = "4", lots = { "pierre", "metaux" } },
		{ id = "5", lots = { "lin", "fibres" } },
		{ id = "6", lots = { "champignons", "lycoperdons" } },
		{ id = "7" },
		{ id = "8", lots = { "bois_dur", "bois_clair", "bois", "pierre" } },
		{ id = "9", lots = { "legumes", "grains", "fruits", "noix", "champs", "cueillette" } },
		{ id = "10" },
	},
	artisanat = {
		{ id = "1", lots = { "planches", "planches_dures" } },
		{ id = "2", lots = { "potions", "potions_calmes" } },
		{ id = "3", lots = { "soupes", "tartes", "poelees" } },
		{ id = "4", lots = { "lingots", "poudres" } },
		{ id = "5", lots = { "fil", "tissu", "farines" } },
		{ id = "6" },
		{ id = "7" },
		{ id = "8", lots = { "potions", "potions_calmes", "soupes", "tartes" } },
		{ id = "9" },
	},
	exploration = {
		{ id = "1", lieux = 1 },
		{ id = "2", lieux = 2 },
		{ id = "3", lieux = 1 },
		{ id = "4", lieux = 1, heures = { 20, 6 } },
		{ id = "5", lieux = 2 },
		{ id = "6", lieux = 1, heures = { 5, 9 } },
		{ id = "7", lieux = 1 },
		{ id = "8", lieux = 2 },
	},
} :: { [string]: { Texte } }

local function planches(liste: { string }): { string }
	local recettes = {}
	for _, bois in liste do
		table.insert(recettes, `g_planche_planche_de_{bois}_des_rives`)
	end
	return recettes
end

-- Lots nommés, région par région. Une région sans lots écrits reçoit des lots tirés de MaterialCatalog
-- (ContratsSources), moins bavards.
ContratsData.recolte = {
	val_d_aube = {
		{
			id = "bois_dur",
			sorte = "arbre",
			materiaux = {
				"bois_bois_de_chene_des_rives",
				"bois_bois_de_orme_des_rives",
				"bois_bois_de_hetre_des_rives",
			},
		},
		{
			id = "bois_clair",
			sorte = "arbre",
			materiaux = {
				"bois_bois_de_frene_des_rives",
				"bois_bois_de_tilleul_des_rives",
				"bois_bois_de_erable_des_rives",
				"bois_bois_de_bouleau_des_rives",
			},
		},
		{
			id = "simples",
			sorte = "herbe",
			materiaux = {
				"herbe_sauge_des_rives",
				"herbe_achillee_des_rives",
				"herbe_pissenlit_des_rives",
			},
		},
		{
			id = "tisane",
			sorte = "berge",
			materiaux = { "herbe_millepertuis_des_rives", "herbe_melisse_des_rives" },
		},
		{ id = "lin", sorte = "berge", materiaux = { "fibre_lin_brut" } },
		{
			id = "fibres",
			sorte = "berge",
			materiaux = { "fibre_lin_brut", "fibre_chanvre_brut", "fibre_jute_brut" },
			palierMin = 2,
		},
		{
			id = "legumes",
			sorte = "champ",
			materiaux = {
				"legume_carotte",
				"legume_navet",
				"legume_poireau",
				"legume_oignon",
			},
		},
		{
			id = "grains",
			sorte = "champ",
			materiaux = { "cereale_ble", "cereale_orge", "cereale_avoine" },
		},
		{ id = "pommes", sorte = "verger", materiaux = { "fruit_pomme_des_rives" } },
		{ id = "noix", sorte = "verger", materiaux = { "fruit_noix_des_rives" } },
		{
			id = "champignons",
			sorte = "champignon",
			materiaux = { "champi_lycoperdon", "champi_amanite_tue_mouches" },
		},
		{ id = "lycoperdons", sorte = "champignon", materiaux = { "champi_lycoperdon" } },
		{
			id = "metaux",
			sorte = "minerai",
			materiaux = {
				"minerai_minerai_de_fer",
				"minerai_minerai_de_cuivre",
				"minerai_minerai_de_etain",
			},
		},
		{
			id = "pierre",
			sorte = "minerai",
			materiaux = { "pierre_bloc_de_granit", "pierre_bloc_de_ardoise" },
		},
	},
} :: { [string]: { Lot } }

ContratsData.artisanat = {
	val_d_aube = {
		{
			id = "planches",
			recettes = planches({ "chene", "frene", "tilleul", "bouleau", "hetre", "erable" }),
		},
		{ id = "planches_dures", recettes = planches({ "chene", "orme", "hetre" }) },
		{
			id = "lingots",
			recettes = {
				"g_lingot_lingot_de_fer",
				"g_lingot_lingot_de_cuivre",
				"g_lingot_lingot_de_etain",
			},
		},
		{
			id = "poudres",
			recettes = { "g_poudre_poudre_de_cuivre", "g_poudre_poudre_de_etain" },
		},
		{ id = "fil", recettes = { "g_fil_fil_de_lin" } },
		{ id = "tissu", recettes = { "g_tissu_tissu_de_lin" }, palierMin = 3 },
		{
			id = "farines",
			recettes = { "g_farine_farine_de_ble", "g_farine_farine_de_orge" },
		},
		{
			id = "potions",
			recettes = {
				"g_potion_sauge_des_rives",
				"g_potion_achillee_des_rives",
				"g_potion_pissenlit_des_rives",
			},
		},
		{
			id = "potions_calmes",
			recettes = { "g_potion_melisse_des_rives", "g_potion_millepertuis_des_rives" },
		},
		{
			id = "soupes",
			recettes = {
				"g_plat_soupe_carotte",
				"g_plat_soupe_navet",
				"g_plat_soupe_poireau",
				"g_plat_soupe_oignon",
			},
		},
		{
			id = "tartes",
			recettes = { "g_plat_tarte_pomme_des_rives", "g_plat_tarte_noix_des_rives" },
		},
		{ id = "poelees", recettes = { "g_plat_poele_lycoperdon" } },
	},
} :: { [string]: { Lot } }

return ContratsData
