"""Les petits lieux (préfixe lieu_) : de quoi chacun est fait, région par région.

Un élément = (modèle, dx, dz, tour) : dx le long de la route, dz en s'en éloignant (studs), tour ajouté au lacet qui
regarde la route. Le premier élément est la pièce principale : sans elle le lieu n'est pas posé.
"""

DOMAINES = {}
for domaine, noms in {
    "rochers": "rocher_petit_a rocher_moyen_a rocher_gros_a menhir_grave menhir_incline trilithe_dolmen",
    "rochers_regions": "rocher_calcaire_amas rocher_gres_amas rocher_gres_bloc rocher_basalte_bloc rocher_granit_dalle "
                       "rocher_givre_amas rocher_calcaire_dalle",
    "ruines_champs": "epave_proue tas_planches epee_plantee_a etendard_dechire bouclier_plante chariot_renverse "
                     "tumulus_pierre tombe_soldat_a tombe_soldat_b arche_brisee colonne_tombee mur_eboule mat_brise",
    "ruines_bataille": "pont_effondre statue_sans_tete",
    "aride": "tente_toile_a tente_toile_b yourte_nomade_a enclos_steppe abreuvoir_steppe puits_oasis ruine_mur_sable "
             "ruine_arche_sable ruine_escalier_sable obelisque_balise obelisque_brise tertre_cairn pierres_dressees "
             "squelette_bete carcasse_chariot_a cactus_colonne",
    "cotes": "epave_barque_14 cabane_marais_pilotis pilotis_groupe canoe_8 ancre_12 tonneaux_port caisses_port",
    "glace_cristaux": "cairn_petit cairn_grand cabane_trappeur_a cabane_trappeur_b serac_petit bloc_glace_petit "
                      "sel_cubes sel_croute",
    "terres_corrompues": "arbre_tordu_a monolithe_runique autel_corrompu brasier_corrompu",
    "tropical": "colonnes_ruinees sanctuaire_bambou terrasse_bambou_a tronc_couche_a idole_geante epave_mangrove "
                "ponton_mangrove arche_temple",
    "volcan": "tronc_petrifie_a tronc_calcine_a souche_fendue ossements_brules obsidienne_dalle fumerolle_double",
    "fantastique": "champi_petit_amas cercle_fees_champignons cercle_fees_pierres",
    "mobilier": "puits_pierre tombe_stele lanterne_pierre brasero charrette_foin",
    "mobilier_ville": "autel_route banc_bois banc_pierre lanterne_bois tas_de_bois muret_travee muret_angle charrette "
                      "barriere_champ abri_voyageur statue_gardien",
    "meubles_villes": "foyer_marmite coffre_ferre coffre_peint jarres_provisions hamac_liane couchage_feutre",
    "val_daube_champs": "bottes_foin meule_conique cloture_bois_16 epouvantail_a ruches parcelle_choux gerbes_ble",
    "val_daube_maisons_c": "maison_berger maison_chaume_haute",
    "val_daube_nature": "ferme_brulee lueurs_pierre_levee lueurs_pierres_trio",
    "buissons_a": "Buisson_rosier_sauvage_01 Buisson_aubepine_01",
}.items():
    DOMAINES.update({n: domaine for n in noms.split()})


def _feu(*autour):
    return [("foyer_marmite", 0, 0, 0), ("couchage_feutre", -10, 4, 70), ("couchage_feutre", 10, 3, -80), *autour]


def _vue(piece, *autour):
    return [(piece, 10, 8, 20), ("banc_pierre", -4, -2, 180), ("lanterne_pierre", -12, -2, 0), *autour]


def _autel(piece, *autour):
    return [(piece, 0, 6, 0), ("lanterne_bois", -8, -2, 0), ("lanterne_bois", 8, -2, 0), *autour]


def _pierre(piece, *autour):
    return [(piece, 0, 4, 0), ("banc_bois", -10, -2, 40), *autour]


def _champ(*autour):
    return [("tombe_soldat_b", 0, 4, 0), ("tombe_soldat_a", -10, 6, 6), ("tombe_soldat_a", 10, 5, -8),
            ("epee_plantee_a", -18, 2, 30), *autour]


# région -> [(genre, raison de s'arrêter, éléments)] ; elles tournent dans cet ordre le long des routes.
REGIONS = {
    "val_d_aube": [
        ("campement", "feu", _feu(("tas_de_bois", -2, 14, 0), ("charrette", 16, 12, 60))),
        ("ferme", "habitant", [("maison_berger", 0, 24, 0), ("meule_conique", 30, 14, 0), ("cloture_bois_16", -16, -2, 0),
                               ("cloture_bois_16", 16, -2, 0), ("ruches", -30, 16, 40)]),
        ("sanctuaire", "feu", _autel("autel_route", ("Buisson_rosier_sauvage_01", -6, 12, 0),
                                     ("Buisson_aubepine_01", 7, 13, 0))),
        ("ruine", "coffre", [("mur_eboule", 0, 14, 0), ("coffre_ferre", 6, 0, 10), ("colonne_tombee", -30, 22, 30)]),
        ("pierre", "vue", _pierre("lueurs_pierre_levee", ("Buisson_aubepine_01", 10, 8, 0))),
        ("champ", "récolte", [("epouvantail_a", 0, 14, 0), ("gerbes_ble", -9, 8, 20), ("gerbes_ble", 8, 10, -30),
                              ("bottes_foin", 18, 18, 0), ("charrette_foin", -22, 14, 70)]),
        ("belvedere", "vue", _vue("rocher_moyen_a")),
    ],
    "marches_sylvestres": [
        ("campement", "feu", _feu(("abri_voyageur", 0, 16, 0), ("tas_de_bois", 18, 10, 90))),
        ("pierre", "vue", _pierre("menhir_grave", ("champi_petit_amas", 14, 10, 0))),
        ("ferme", "habitant", [("cabane_trappeur_a", 0, 18, 0), ("tas_de_bois", -18, 12, 90), ("souche_fendue", 18, 6, 0)]),
        ("sanctuaire", "récolte", [("cercle_fees_pierres", 0, 20, 0), ("lanterne_pierre", -20, 2, 0)]),
        ("ruine", "coffre", [("arche_brisee", 0, 14, 0), ("coffre_ferre", 3, 0, 0), ("champi_petit_amas", -20, 10, 0)]),
        ("champignons", "récolte", [("cercle_fees_champignons", 0, 20, 0), ("banc_bois", -22, 2, 30)]),
    ],
    "cote_des_brisants": [
        ("epave", "coffre", [("epave_barque_14", 0, 12, 60), ("tonneaux_port", -16, 6, 0), ("coffre_ferre", 9, 2, 30)]),
        ("campement", "feu", _feu(("tente_toile_a", 0, 18, 0), ("canoe_8", 16, 10, 40), ("caisses_port", -16, 12, 0))),
        ("belvedere", "vue", _vue("ancre_12")),
        ("sanctuaire", "feu", _autel("autel_route", ("rocher_petit_a", -7, 12, 0), ("rocher_petit_a", 8, 13, 90))),
        ("ruine", "coffre", [("pilotis_groupe", 0, 10, 0), ("tas_planches", 16, 12, 30), ("coffre_ferre", -6, 2, 0)]),
        ("pierre", "vue", _pierre("menhir_incline")),
    ],
    "steppes_d_ocre": [
        ("campement", "habitant", _feu(("yourte_nomade_a", 0, 20, 0), ("abreuvoir_steppe", 24, 10, 90))),
        ("ruine", "coffre", [("ruine_mur_sable", 0, 20, 0), ("coffre_peint", 4, 0, 0), ("squelette_bete", -26, 8, 40)]),
        ("sanctuaire", "feu", _autel("obelisque_balise", ("tertre_cairn", 22, 18, 0))),
        ("ferme", "récolte", [("enclos_steppe", 0, 20, 0), ("puits_oasis", 36, 12, 0), ("charrette", -30, 8, 30)]),
        ("pierre", "vue", _pierre("menhir_grave", ("cactus_colonne", 16, 10, 0))),
        ("belvedere", "vue", _vue("rocher_gres_bloc")),
    ],
    "mer_de_sable": [
        ("campement", "feu", _feu(("tente_toile_b", 0, 18, 0), ("jarres_provisions", 10, 10, 0))),
        ("epave", "coffre", [("carcasse_chariot_a", 0, 14, 40), ("coffre_peint", -14, 4, 0), ("jarres_provisions", 14, 2, 30)]),
        ("ruine", "vue", [("ruine_arche_sable", 0, 16, 0), ("ruine_escalier_sable", 34, 28, -30), ("banc_pierre", -8, -2, 180)]),
        ("pierre", "vue", _pierre("obelisque_brise", ("cactus_colonne", -22, 14, 0))),
        ("sanctuaire", "récolte", _autel("puits_oasis", ("jarres_provisions", 16, 6, 0))),
    ],
    "basses_fanges": [
        ("campement", "habitant", _feu(("cabane_marais_pilotis", 0, 24, 0), ("canoe_8", 18, 6, 70))),
        ("epave", "coffre", [("epave_mangrove", 0, 16, 40), ("coffre_ferre", -14, 2, 0), ("tonneaux_port", 22, 6, 0)]),
        ("sanctuaire", "feu", [("sanctuaire_bambou", 0, 22, 0), ("lanterne_bois", -10, 0, 0), ("lanterne_bois", 10, 0, 0)]),
        ("pierre", "vue", _pierre("menhir_incline", ("champi_petit_amas", 16, 10, 0))),
        ("belvedere", "vue", [("ponton_mangrove", 0, 12, 0), ("lanterne_bois", -18, 2, 0), ("banc_bois", 14, 0, 180)]),
    ],
    "terres_de_braise": [
        ("campement", "feu", _feu(("fumerolle_double", 0, 24, 0), ("jarres_provisions", -14, 12, 0))),
        ("ruine", "coffre", [("mur_eboule", 0, 16, 0), ("coffre_ferre", 5, 0, 0), ("tronc_calcine_a", 26, 12, 0)]),
        ("pierre", "vue", _pierre("obsidienne_dalle", ("tronc_petrifie_a", 26, 14, 0))),
        ("sanctuaire", "feu", [("autel_route", 0, 6, 0), ("brasero", -8, 0, 0), ("brasero", 8, 0, 0),
                               ("rocher_basalte_bloc", 0, 24, 0)]),
        ("ossements", "vue", [("ossements_brules", 0, 22, 0), ("banc_pierre", 0, -2, 180)]),
        ("belvedere", "vue", _vue("rocher_basalte_bloc")),
    ],
    "couronne_blanche": [
        ("campement", "habitant", _feu(("cabane_trappeur_b", 0, 22, 0), ("tas_de_bois", 20, 8, 90))),
        ("sanctuaire", "feu", _autel("cairn_grand", ("cairn_petit", -14, 8, 0), ("cairn_petit", 14, 9, 40))),
        ("epave", "coffre", [("epave_proue", 0, 18, 70), ("coffre_ferre", -20, 4, 0), ("bloc_glace_petit", 20, 8, 0)]),
        ("pierre", "vue", _pierre("cairn_grand", ("serac_petit", 16, 12, 0))),
        ("belvedere", "vue", _vue("serac_petit")),
    ],
    "verte_demesure": [
        ("campement", "feu", [("foyer_marmite", 0, 0, 0), ("hamac_liane", -10, 6, 80), ("hamac_liane", 11, 7, -70),
                              ("tronc_couche_a", 0, 20, 0)]),
        ("ruine", "coffre", [("arche_temple", 0, 20, 0), ("coffre_peint", 4, 0, 0), ("colonnes_ruinees", 36, 26, 20)]),
        ("sanctuaire", "vue", [("idole_geante", 0, 18, 0), ("brasero", -12, 0, 0), ("brasero", 12, 0, 0)]),
        ("ferme", "récolte", [("terrasse_bambou_a", 0, 22, 0), ("jarres_provisions", -12, 0, 0), ("banc_bois", 12, 0, 160)]),
        ("pierre", "vue", _pierre("lanterne_pierre", ("champi_petit_amas", 14, 10, 0))),
    ],
    "confins_brises": [
        ("campement", "feu", _feu(("etendard_dechire", 0, 14, 0), ("tas_de_bois", -16, 12, 60))),
        ("champ", "vue", _champ(("bouclier_plante", 18, 2, -20))),
        ("sanctuaire", "feu", [("autel_corrompu", 0, 16, 0), ("brasier_corrompu", -20, 6, 0), ("arbre_tordu_a", 20, 12, 0)]),
        ("ruine", "coffre", [("chariot_renverse", 0, 12, 30), ("coffre_ferre", -14, 2, 0), ("arbre_tordu_a", 18, 14, 0)]),
        ("pierre", "vue", _pierre("monolithe_runique", ("arbre_tordu_a", 14, 10, 90))),
        ("ruine", "vue", [("statue_sans_tete", 0, 26, 0), ("banc_pierre", -8, -2, 180), ("epee_plantee_a", 12, 2, 0)]),
    ],
}

# Quand rien d'autre ne tient (versant raide) : une seule petite chose au bord du chemin.
PETITS = [("cairn", "vue", [("cairn_petit", 0, 0, 0)]), ("pierre", "vue", [("rocher_petit_a", 0, 2, 0)])]

# Les lieux de data/DecouvertesData : une mise en scène par texte (textes/Decouvertes). Autour du point (x, z), qui
# reste libre ; dz vers le fond (à l'opposé de la route la plus proche).
DECOUVERTES = {
    "val_d_aube_1": [("rocher_moyen_a", 0, 11, 0), ("banc_pierre", -11, 0, 90)],
    "val_d_aube_2": [("banc_bois", 0, 9, 180), ("Buisson_aubepine_01", -12, 2, 0), ("Buisson_aubepine_01", 12, 3, 0)],
    "val_d_aube_3": [("rocher_petit_a", -11, 11, 0), ("rocher_petit_a", 11, 11, 70), ("rocher_petit_a", -11, -11, 140),
                     ("rocher_petit_a", 11, -11, 210), ("Buisson_rosier_sauvage_01", 0, -10, 0)],
    "val_d_aube_4": [("tombe_stele", 0, 9, 0), ("rocher_petit_a", -9, 10, 0), ("rocher_petit_a", 9, 11, 80)],
    "val_d_aube_5": [("foyer_marmite", 0, 8, 0), ("tas_de_bois", -14, 2, 60), ("banc_bois", 12, 2, -70)],
    "val_d_aube_6": [("mur_eboule", 0, 20, 0), ("brasero", 0, 8, 0)],
    "marches_sylvestres_1": [("rocher_moyen_a", 10, 11, 0), ("banc_bois", -8, 6, 160)],
    "marches_sylvestres_2": [("rocher_petit_a", -10, 9, 0), ("banc_bois", 9, 6, 200), ("pilotis_groupe", 0, 18, 0)],
    "marches_sylvestres_3": [("souche_fendue", 0, 12, 0), ("coffre_ferre", 2, 4, 20)],
    "marches_sylvestres_4": [("tronc_couche_a", 0, 20, 0), ("tas_de_bois", -14, 0, 60)],
    "marches_sylvestres_5": [("menhir_incline", 0, 12, 0), ("champi_petit_amas", 16, 6, 0)],
    "marches_sylvestres_6": [("abri_voyageur", 0, 14, 0), ("foyer_marmite", 0, 2, 0)],
    "marches_sylvestres_7": [("foyer_marmite", 0, 7, 0), ("jarres_provisions", -10, 6, 40), ("couchage_feutre", 10, 4, -60)],
    "cote_des_brisants_1": [("banc_pierre", 0, 8, 180), ("lanterne_pierre", -10, 6, 0)],
    "cote_des_brisants_2": [("rocher_calcaire_dalle", 0, 20, 0), ("banc_bois", 0, 6, 180)],
    "cote_des_brisants_3": [("muret_travee", 0, 12, 0), ("muret_travee", -12, 1, 90), ("muret_travee", 12, 1, 90),
                            ("banc_pierre", 0, 7, 180)],
    "cote_des_brisants_4": [("tombe_stele", 0, 9, 0), ("ancre_12", -15, 6, 30)],
    "cote_des_brisants_5": [("tente_toile_a", 0, 18, 0), ("canoe_8", -15, 2, 60), ("caisses_port", 13, 2, 0)],
    "cote_des_brisants_6": [("foyer_marmite", 0, 7, 0), ("squelette_bete", 0, 19, 0), ("tonneaux_port", -15, 2, 0)],
    "steppes_d_ocre_1": [("rocher_gres_bloc", 0, 22, 0), ("banc_pierre", 0, 7, 180)],
    "steppes_d_ocre_2": [("arbre_tordu_a", 0, 11, 0), ("rocher_granit_dalle", -15, 6, 0)],
    "steppes_d_ocre_3": [("sel_cubes", 0, 13, 0), ("sel_croute", 17, 2, 0)],
    "steppes_d_ocre_4": [("puits_pierre", 0, 11, 0), ("sel_croute", -18, 4, 0)],
    "steppes_d_ocre_5": [("cairn_grand", 0, 13, 0)],
    "steppes_d_ocre_6": [("jarres_provisions", 0, 9, 0), ("foyer_marmite", 0, -8, 0), ("couchage_feutre", -10, 4, 60),
                         ("couchage_feutre", 10, 5, -70)],
    "steppes_d_ocre_7": [("rocher_petit_a", 0, 14, 0), ("rocher_petit_a", 10, 9, 60), ("rocher_petit_a", 14, 0, 120),
                         ("rocher_petit_a", 10, -9, 180), ("rocher_petit_a", -10, -9, 240), ("rocher_petit_a", -14, 0, 300),
                         ("rocher_petit_a", -10, 9, 30)],
    "mer_de_sable_1": [("banc_pierre", 0, 8, 180), ("obelisque_balise", 0, 20, 0)],
    "mer_de_sable_2": [("lanterne_pierre", -8, 8, 0), ("cactus_colonne", 13, 10, 0)],
    "mer_de_sable_3": [("jarres_provisions", 0, 7, 0), ("rocher_petit_a", -9, 9, 0)],
    "mer_de_sable_4": [("ruine_escalier_sable", 0, 26, 0)],
    "mer_de_sable_5": [("menhir_grave", 0, 10, 0)],
    "mer_de_sable_6": [("tente_toile_a", 0, 17, 0), ("foyer_marmite", 0, 2, 0), ("caisses_port", -14, 0, 0)],
    "mer_de_sable_7": [("foyer_marmite", 0, 6, 0), ("sel_cubes", -14, 6, 0), ("sel_cubes", 14, 7, 90)],
    "basses_fanges_1": [("banc_bois", 0, 8, 180), ("lanterne_bois", -9, 6, 0), ("lanterne_bois", 9, 6, 0)],
    "basses_fanges_2": [("banc_bois", 0, 8, 180), ("pilotis_groupe", 0, 20, 0)],
    "basses_fanges_3": [("cercle_fees_champignons", 0, 24, 0)],
    "basses_fanges_4": [("cabane_marais_pilotis", 0, 19, 0), ("tas_planches", -20, 2, 40)],
    "basses_fanges_5": [("epave_barque_14", 0, 12, 90)],
    "basses_fanges_6": [("foyer_marmite", 0, 7, 0), ("couchage_feutre", -10, 4, 70), ("caisses_port", 12, 6, 0)],
    "basses_fanges_7": [("foyer_marmite", 0, 7, 0), ("lanterne_bois", 9, 5, 0), ("canoe_8", -12, 6, 30)],
    "terres_de_braise_1": [("tronc_petrifie_a", 0, 17, 0), ("banc_pierre", -8, 2, 150)],
    "terres_de_braise_2": [("banc_pierre", 0, 8, 180), ("rocher_basalte_bloc", -20, 12, 0)],
    "terres_de_braise_3": [("mur_eboule", 0, 20, 0), ("brasero", 0, 7, 0)],
    "terres_de_braise_4": [("obsidienne_dalle", 0, 23, 0), ("epee_plantee_a", 0, 5, 0)],
    "terres_de_braise_5": [("fumerolle_double", 0, 17, 0), ("couchage_feutre", -10, 2, 60)],
    "terres_de_braise_6": [("couchage_feutre", -9, 6, 30), ("couchage_feutre", 0, 10, 0), ("couchage_feutre", 9, 6, -30)],
    "couronne_blanche_1": [("banc_bois", 0, 8, 180), ("cairn_petit", -10, 5, 0)],
    "couronne_blanche_2": [("banc_bois", 0, 8, 180), ("serac_petit", 12, 9, 0)],
    "couronne_blanche_3": [("bloc_glace_petit", 0, 8, 0)],
    "couronne_blanche_4": [("barriere_champ", 0, 9, 0), ("barriere_champ", 0, 16, 0), ("canoe_8", -14, 4, 60)],
    "couronne_blanche_5": [("epee_plantee_a", 0, 8, 0), ("cairn_petit", -9, 8, 0)],
    "couronne_blanche_6": [("bloc_glace_petit", -6, 9, 0), ("bloc_glace_petit", 2, 12, 40), ("bloc_glace_petit", 9, 7, 80)],
    "couronne_blanche_7": [("cabane_trappeur_a", 0, 19, 0), ("tas_de_bois", -17, 2, 70), ("foyer_marmite", 0, 2, 0)],
    "verte_demesure_1": [("banc_bois", 0, 8, 180), ("lanterne_pierre", -10, 7, 0)],
    "verte_demesure_2": [("banc_bois", 0, 8, 180), ("colonnes_ruinees", 0, 23, 0)],
    "verte_demesure_3": [("mur_eboule", 0, 20, 0)],
    "verte_demesure_4": [("lanterne_pierre", 0, 9, 0), ("rocher_petit_a", -9, 10, 0)],
    "verte_demesure_5": [("hamac_liane", 0, 9, 0), ("jarres_provisions", -11, 5, 0)],
    "verte_demesure_6": [("puits_oasis", 0, 19, 0)],
    "confins_brises_1": [("banc_pierre", 0, 8, 180), ("rocher_granit_dalle", -17, 6, 0)],
    "confins_brises_2": [("monolithe_runique", 0, 9, 0), ("arbre_tordu_a", 13, 7, 0)],
    "confins_brises_3": [("charrette", 0, 9, 40), ("rocher_petit_a", -11, 6, 0)],
    "confins_brises_4": [("tronc_petrifie_a", 0, 17, 0), ("bouclier_plante", -8, 2, 20)],
    "confins_brises_5": [("foyer_marmite", 0, 8, 0), ("rocher_petit_a", -9, 9, 0), ("rocher_petit_a", 9, 9, 90),
                         ("etendard_dechire", 0, 20, 0)],
    "confins_brises_6": [("tente_toile_a", 0, 17, 0), ("caisses_port", 13, 2, 0)],
}
