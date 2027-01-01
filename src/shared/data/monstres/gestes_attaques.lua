--!strict
-- Quel geste du corps annonce quelle attaque (drapeau animAttaques). Les gestes sont dans
-- logic/monstres/poses/attaques ; ici, seulement les liens. Données pures.
--
-- Gestes communs : ruee, bond, roulade, plongeon (charges) ; balayage, coup_de_tete, balayage_queue, morsure_tenue,
-- coup_sol, pietinement, souffle, tir, rayon, cri, invocation, tournoiement, estocade, piqure (sur place).

local GestesAttaques = {}

-- Charge : la variante du style (data/monstres/styles) nomme déjà le geste.
GestesAttaques.charge = {
	ruee = "ruee",
	bond = "bond",
	roulade = "roulade",
	plongeon = "plongeon",
} :: { [string]: string }

GestesAttaques.cone = {
	souffle = "souffle",
	jet = "tir",
	rayon = "rayon",
	cri = "cri",
	onde = "coup_sol",
	attrape = "morsure_tenue",
	tourbillon = "tournoiement",
} :: { [string]: string }

-- Cône simple (« balayage » ou sans variante) : on balaie avec ce dont l'espèce se sert déjà pour son M1.
GestesAttaques.balayage = {
	morsure = "coup_de_tete",
	corne = "coup_de_tete",
	bec = "coup_de_tete",
	coup_queue = "balayage_queue",
	piqure = "balayage_queue",
	ecrasement = "coup_sol",
	crachat = "souffle",
} :: { [string]: string }

-- M1 des familles que poses/Vivant ne refait pas (crabes, insectes, araignées).
GestesAttaques.m1 = {
	piqure = "piqure",
	coup_queue = "piqure",
	corne = "coup_de_tete",
	ecrasement = "coup_sol",
	crachat = "tir",
} :: { [string]: string }
GestesAttaques.m1Defaut = "pince"

-- Espèces sans variante dans leur style, ou dont le geste commun irait mal.
GestesAttaques.especes = {
	-- Val d'Aube
	corbeau_des_moulins = { charge = "plongeon", cone = "balayage" }, -- rafale d'ailes
	epouvantail_cendre = { charge = "bond", cone = "balayage" }, -- il bondit de son piquet
	mulot_meunier = { charge = "bond", cone = "coup_de_tete" },
} :: { [string]: { charge: string?, cone: string? } }

-- Les 36 attaques de docs/monstres/attaques_personnalisees.md. Le serveur ne les lance pas encore : le jour venu,
-- AttackKind = "perso" et AttackVariant = l'identifiant ci-dessous suffisent.
GestesAttaques.perso = {
	eboulis = "coup_sol", -- gobelin_mineur
	pietinement_fendu = "pietinement", -- golem_de_schiste
	poing_de_schiste = "coup_sol",
	pique_en_rafale = "estocade", -- chauve_souris_de_fosse
	fouet_de_segments = "balayage", -- scolopendre_de_veine
	fauchage_de_cornes = "coup_de_tete", -- bouquetin_ferreux
	roulade_de_minerai = "tournoiement", -- cloporte_de_minerai
	dard_de_verre = "piqure", -- scorpion_de_verre
	vague_de_sable = "coup_sol",
	nuee_de_sel = "souffle", -- momie_de_sel
	emergence = "coup_sol", -- ver_des_dunes
	frappe_en_ligne = "estocade",
	cri_vitreux = "cri", -- chacal_vitreux
	ombre_de_charognard = "coup_sol", -- vautour_des_ruines
	anneaux_miroirs = "tir", -- mirage
	morsure_de_givre = "morsure_tenue", -- loup_blanc
	frappe_de_givre = "coup_sol", -- yeti_de_crete
	cri_de_crete = "cri",
	taille_oblique = "balayage", -- revenant_gele
	projection_de_givre = "tir", -- gelee_de_givre
	rafale_d_ailes = "balayage", -- harfang_tranchant
	pique_epineuse = "estocade", -- tique_des_neiges
	souffle_de_braise = "souffle", -- salamandre
	eruption = "coup_sol", -- elementaire_de_lave
	fissure_ardente = "pietinement",
	coup_de_marteau = "coup_sol", -- forgeron_calcine
	trois_braises = "invocation", -- scarabee_braise
	nuage_de_cendre = "invocation", -- phalene_de_cendre
	eclaboussure = "tir", -- scorie_bouillante
	estocade_de_lance = "estocade", -- sentinelle_de_pierre
	dalle_runique = "coup_sol",
	pages_du_vide = "invocation", -- ombre_des_archives
	pique_de_pierre = "estocade", -- gargouille_ebrechee
	eclat_de_marbre = "coup_de_tete", -- limier_de_marbre
	crochet_de_rouage = "estocade", -- scribe_mecanique
	etreinte_d_encre = "morsure_tenue", -- encre_vivante
} :: { [string]: string }

-- Compétences annoncées des boss (BossPhaseData et boss de donjon) : identifiant du boss, puis de la compétence.
GestesAttaques.boss = {
	dormeur = {
		patte = "dormeur_patte",
		souffle = "dormeur_souffle",
		eboulis = "dormeur_eboulis",
		sursaut = "dormeur_sursaut",
	},
	vieux_crabe_roi = {
		claquement_de_pinces = "crabe_claquement",
		balayage_de_carapace = "crabe_carapace",
		croix_de_couronne = "crabe_croix",
		fauchage_au_crochet = "crabe_crochet",
	},
	meunier_fendu = {
		pales_du_moulin = "meunier_pales",
		tremie = "meunier_tremie",
		meule = "meunier_meule",
		bond_de_farine = "meunier_bond",
	},
	cerf_blanc_des_brumes = {
		pluie_de_lueur = "invocation",
		ramure = "coup_sol",
		course_blanche = "estocade",
		balayage_des_defenses = "coup_de_tete",
	},
	mere_des_noyes = {
		chant_des_noyes = "invocation",
		chaines_croisees = "tournoiement",
		vague_tentaculaire = "balayage",
		trainee_de_fange = "souffle",
	},
	contremaitre_de_fer = {
		marteau_pilon = "coup_sol",
		fissures = "pietinement",
		coulee_de_vapeur = "souffle",
		pietinement_fendu = "pietinement",
	},
	matriarche_des_galeries = {
		rafale_de_crocs = "morsure_tenue",
		toile_de_cornes = "invocation",
		vol_rasant = "estocade",
		pique_de_schiste = "coup_sol",
	},
	archiviste_desseche = {
		cercle_de_sable = "invocation",
		souffle_de_parchemin = "souffle",
		rangee_de_livres = "tir",
		sillon_du_ver = "estocade",
	},
	cendrier_premier = {
		ligne_de_fissure = "estocade",
		gerbe_de_braise = "souffle",
		cercle_de_braise = "coup_sol",
		onde_de_magma = "pietinement",
	},
	wyrm_de_la_faille = {
		trois_morsures = "morsure_tenue",
		passe_de_la_gueule = "estocade",
		vague_de_flammes = "coup_sol",
		sillage_de_braise = "souffle",
	},
	gardien_du_col_glace = {
		trois_cercles_de_givre = "coup_sol",
		croix_de_glace = "pietinement",
		vague_de_givre = "cri",
		balayage_glace = "balayage",
	},
	statue_veilleuse = {
		couronne_de_runes = "coup_sol",
		regard_de_pierre = "rayon",
		eclat_de_pierre = "tir",
		estocade_runique = "estocade",
	},
	souvenir_du_premier_forgeron = {
		trois_coups_de_memoire = "coup_sol",
		enclume = "estocade",
		echo_du_marteau = "balayage",
		marteau_de_memoire = "coup_sol",
	},
	-- Boss de data/boss (BossMondeCombat) : mêmes gestes que `geste` dans leur fiche.
	baleine_navire_etoile = {
		queue = "balayage",
		constellation = "invocation",
		traits = "rayon",
		voile = "souffle",
		plongeon = "plongeon",
	},
	baleine_navire_squelette = {
		gueule = "morsure_tenue",
		ancre = "coup_sol",
		bordee = "tir",
		maree = "cri",
		cotes = "tournoiement",
	},
	chauve_souris_geode = {
		morsure = "morsure_tenue",
		coques = "balayage",
		eclats = "invocation",
		cri = "cri",
	},
	djinn_soleil_noir = {
		cornes = "coup_de_tete",
		disque_noir = "invocation",
		couronne = "cri",
		etoile = "rayon",
		eclipse = "tournoiement",
	},
	dragon_lune_orange = {
		cornes = "coup_de_tete",
		queue = "balayage_queue",
		croissant = "tir",
		souffle = "souffle",
		pleine_lune = "cri",
	},
	dragon_sakura_blanc = {
		cou = "morsure_tenue",
		six_petales = "invocation",
		chute = "tir",
		floraison = "tournoiement",
		souffle = "souffle",
	},
	gardien_de_la_forge = {
		marteau = "coup_sol",
		soufflet = "souffle",
		etincelles = "tir",
		trempe = "invocation",
		enclume = "coup_sol",
	},
	golem_duo_noir_blanc = {
		poing_noir = "balayage",
		poing_blanc = "balayage",
		poings_joints = "coup_sol",
		anneau_d_or = "rayon",
		deux_moities = "tournoiement",
	},
	golem_livre_rose = {
		reliure = "coup_sol",
		marque_page = "estocade",
		pages = "tir",
		fermeture = "invocation",
	},
	mage_horloge = {
		lames = "balayage",
		aiguilles = "rayon",
		a_rebours = "tournoiement",
		tic_tac = "invocation",
		douze_coups = "cri",
	},
	oni_tambours = {
		poing = "coup_sol",
		roulement = "invocation",
		rappel = "cri",
		trois_disques = "tir",
		final = "tournoiement",
	},
	trex_rouge_flamme = {
		machoire = "morsure_tenue",
		ruee = "ruee",
		halo = "invocation",
		pietinement = "pietinement",
	},
} :: { [string]: { [string]: string } }

-- Boss annoncé sous un autre nom que l'espèce de son modèle.
GestesAttaques.modeles = {
	dormeur = "rongeur_gris_creme",
	gardien_de_la_forge = "golem_duo_noir_blanc", -- modèle choisi par WorldService
} :: { [string]: string }

-- Geste d'une attaque du serveur ; nil : ce moteur ne la connaît pas, l'ancienne pose reste.
function GestesAttaques.pour(
	genre: string,
	variante: string?,
	style: string?,
	espece: string?
): string?
	if genre == "m1" then
		return GestesAttaques.m1[style or ""] or GestesAttaques.m1Defaut
	elseif genre == "perso" then
		return GestesAttaques.perso[variante or ""]
	end
	local propre = GestesAttaques.especes[espece or ""]
	if genre == "charge" then
		return (if propre then propre.charge else nil)
			or GestesAttaques.charge[variante or ""]
			or "ruee"
	elseif genre == "cone" then
		return (if propre then propre.cone else nil)
			or GestesAttaques.cone[variante or ""]
			or GestesAttaques.balayage[style or ""]
			or "balayage"
	end
	return nil
end

return GestesAttaques
