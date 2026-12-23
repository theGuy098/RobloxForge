--!strict
-- Espèce du bestiaire -> modèle des fiches (rigs_fiches) qui la remplace à l'écran.
-- Règle : même morphotype (BipedeBestial compte comme Bipede), taille la plus proche (hauteur du rig x 1,7),
-- réparti sur les 9 zones, boss exclus tant qu'un autre candidat existe. Une fiche, une espèce.
-- Pour changer un choix, modifier une ligne puis relancer Installateur.attribuer().
-- heron_de_sel n'y figure plus (la fiche baleine_harpe en faisait une baleine) : il retombe sur son modèle propre,
-- puis sur celui de « bestiaire » (gabarit ModeleV2), que attribuer() ne remplace jamais.

local Attribution: { [string]: string } = {
	brigand_du_phare = "dino_champignon",
	flamant_des_falaises = "fee_etoile_violette",
	gardien_des_falaises = "golem_pierre_bleu",
	mucilage_de_l_ecume = "fleur_carnivore",
	rainette_perlee = "crocodile_violet_herbe",
	tamanoir_des_marees = "cerbere_couronne",
	pretre_des_salines = "mante_geode_bouche",
	statue_des_digues = "golem_duo_noir_blanc",
	chauve_souris_des_racines = "pegase_mecanique",
	ermite_de_la_sylve = "trex_rouge_flamme",
	heron_de_la_sylve = "ptero_jaune_blanc",
	sanglier_cuirasse = "rhinoceros_corne_or",
	spectre_lanterne_des_clairieres = "djinn_soleil_noir",
	antilope_des_tourbieres = "loup_etoile_bleu",
	esprit_pale = "mage_horloge",
	heron_pale = "dragon_lune_orange",
	chauve_souris_de_fosse = "dragonnet_rouge_ailes_beige",
	eboulis_du_col = "golem_livre_rose",
	loup_des_cimes = "smilodon_rose",
	yack_blanc = "elephant_cirque",
	antilope_de_l_ergs = "rongeur_gris_creme",
	barde_des_tombes = "dino_noir_croissants",
	corbeau_des_sables = "phenix_eventails",
	singe_runique = "orque_dino_magma",
	spectre_lanterne_des_oasis = "baleine_navire_squelette",
	barde_des_igloos = "dragon_sakura_blanc",
	lion_de_cristal = "kitsune_trois_queues",
	paon_des_aurores = "chauve_souris_geode",
	fantome_des_crateres = "bouffon_boite",
	loutre_incandescente = "taupe_geode_violette",
	phalene_de_cendre = "requin_violet_planete",
	gargouille_ebrechee = "baleine_navire_etoile",
	gazelle_des_colonnes = "ours_polaire_lune",
	gobelin_des_temples = "corbeau_turquoise",
	limier_de_marbre = "cerf_celeste",
	ombre_des_archives = "oni_tambours",
}

return Attribution
