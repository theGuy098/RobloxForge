# Inventaire du décor 3D et de son intégration (28 décembre 2026)

Relançable : `python tools/carte/inventaire_general.py` (environ 30 s) produit `docs/chantiers/inventaire_decor.json` (une fiche par modèle : triangles, matières, collisions, version lointaine, doublon, qui le cite, état et preuve).

Hors périmètre : monstres, personnages, armes, armures, objets, effets. Preuve de pose : relevé de la place `.claude/place_modeles_2026-12-28.txt`.

## 1. Comment lire

- **Modèle** : une entrée de manifeste ; portes, intérieurs, vantaux et LOD sont comptés avec leur modèle (leur pose n'est donc pas prouvée à part). Un bâtiment géant = ses kits réunis + sa version lointaine.
- **POSÉ** : nom trouvé sous `Workspace.Carte` de la bonne région. **EN BIBLIOTHÈQUE** : `ServerStorage.Modeles*` seulement. **PRÊT** : cité par un lot, un plan calculé ou un envoi d'une ville qui a son poseur. **PLANIFIÉ** : cité par un plan, un script ou une donnée. **OUBLIÉ** : cité nulle part. **REMPLACÉ** : une série plus récente le remplace. **ÉCARTÉ** : classe C (refusé).
- La citation se fait par le nom : un modèle PLANIFIÉ peut n'être cité que par un vieux script ou une donnée. PRÊT ne veut pas dire essayé dans Studio.
- Les notes (A, B, C) viennent de `docs/refonte/INVENTAIRE_MODELES.json` (27/12) quand elles existent.

## 2. Chiffres

| État | Modèles |
|---|---:|
| POSÉ | 116 |
| EN BIBLIOTHÈQUE | 91 |
| PRÊT | 176 |
| PLANIFIÉ | 183 |
| OUBLIÉ | 461 |
| REMPLACÉ | 419 |
| ÉCARTÉ | 147 |
| **Total** | **1593** |

Sur les OUBLIÉS : 255 à intégrer, 206 à reprendre par Atelier.
Non comptés : `assets_src/lot_assets3d_2026-12-21` (817 fichiers de décor, 739 identiques à `art/export`), `art/export/carte_lods`, `carte_lots` et `envoi` (dérivés). `nouveautés à intégrer/materiaux` et `consommables` sont des objets.
Noms posés sans fichier de décor : Fond, ruisseau_du_val (eau et fond de terrain, normal).

### Par domaine

| Domaine | POSÉ | EN BIBLIOTHÈQUE | PRÊT | PLANIFIÉ | OUBLIÉ | REMPLACÉ | ÉCARTÉ |
|---|---:|---:|---:|---:|---:|---:|---:|
| arbres |  |  |  |  |  |  | 79 |
| arbres_a |  |  |  | 5 |  | 13 |  |
| arbres_b |  |  |  |  |  | 18 |  |
| arbres_c |  |  |  |  |  | 18 |  |
| arbres_cote_givre |  |  |  |  | 9 |  |  |
| arbres_d |  |  |  | 3 |  | 20 |  |
| arbres_regions |  |  |  |  | 16 |  |  |
| arbres_villes |  |  | 4 | 1 | 2 |  |  |
| archi_a |  |  |  |  |  | 79 |  |
| archi_b |  |  |  | 1 |  | 73 |  |
| archives_ensablees |  |  |  | 1 | 1 |  |  |
| aride |  |  |  | 5 | 40 |  |  |
| aureval_portes |  |  |  |  | 26 |  |  |
| bibliotheque |  |  |  | 1 | 1 |  |  |
| braise_cruxmont |  |  | 40 |  | 5 |  |  |
| brechemoulin |  |  | 26 |  | 4 |  |  |
| buissons_a | 10 | 14 |  |  |  |  |  |
| buissons_b | 5 | 19 |  |  |  |  |  |
| buissons_c | 7 | 17 |  |  |  |  |  |
| buissons_pre |  |  |  |  | 16 |  |  |
| cantelame |  |  |  | 27 | 3 |  |  |
| cathedrale |  |  |  | 1 | 1 |  |  |
| ciel |  |  |  |  |  |  | 11 |
| coniferes |  |  |  | 4 | 9 |  |  |
| cote_derives | 5 | 1 |  |  |  |  |  |
| cote_port | 26 | 11 |  |  |  |  |  |
| cotes |  |  |  | 5 |  | 15 |  |
| couronne_confins |  |  | 24 |  |  |  |  |
| croquevase |  |  |  | 14 |  |  |  |
| decors |  |  |  |  |  | 41 |  |
| dernier_feu |  |  |  | 17 | 3 |  |  |
| fantastique |  |  |  | 1 | 12 |  |  |
| feuillancre |  |  |  | 19 | 6 |  |  |
| glace_cristaux |  |  |  |  | 39 |  |  |
| hautepine |  |  | 17 |  |  |  |  |
| mareval_ville |  |  | 20 |  |  |  |  |
| mobilier |  |  |  | 27 |  | 30 |  |
| mobilier_ville | 1 |  | 10 |  | 15 |  |  |
| navires |  |  | 6 |  | 1 |  |  |
| ouvrages |  |  | 4 |  | 9 |  |  |
| plantes_pre |  |  |  |  | 12 |  |  |
| ponts_route |  |  |  |  | 20 |  |  |
| premium/arbres_premium |  |  |  |  |  |  | 7 |
| premium/maisons_moulin |  |  |  |  |  | 2 |  |
| premium/mobilier_premium |  |  |  |  |  | 8 |  |
| premium/nature_premium |  |  |  |  |  |  | 23 |
| premium/villes |  | 5 |  |  |  | 9 | 3 |
| racine_export |  |  |  |  |  | 19 | 10 |
| reperes_a |  |  |  |  | 5 |  |  |
| reperes_b |  |  |  | 4 | 1 |  |  |
| reperes_villes |  |  |  | 1 | 7 |  |  |
| rochers | 4 | 4 |  |  |  | 35 |  |
| rochers_regions |  |  |  |  | 27 |  |  |
| ruines_bataille |  |  |  | 8 |  | 36 |  |
| ruines_champs |  |  |  |  | 24 |  |  |
| selvent |  |  |  | 25 |  |  |  |
| souterrain |  |  |  |  |  |  | 14 |
| steppe_desert |  |  | 4 | 7 | 16 |  |  |
| temple_colosse |  |  |  | 1 | 1 |  |  |
| terres_corrompues |  |  |  | 3 | 10 |  |  |
| tour_guilde |  |  |  | 1 | 1 |  |  |
| tropical |  |  |  |  | 47 |  |  |
| val_daube_champs |  |  | 8 |  | 25 |  |  |
| val_daube_maisons_b | 7 | 1 |  |  | 3 |  |  |
| val_daube_maisons_c | 8 |  |  |  | 2 |  |  |
| val_daube_nature | 4 |  | 12 |  | 3 |  |  |
| val_daube_route | 3 | 1 |  |  |  |  |  |
| val_daube_village | 12 | 18 | 1 | 1 | 3 | 2 |  |
| vegetation | 24 |  |  |  |  | 1 |  |
| volcan |  |  |  |  | 36 |  |  |

## 3. Ce qui ressort

1. **La place ne contient que le Val d'Aube, Port-de-Mareval (ancienne version, v1) et l'eau.** Rien sous `Carte` pour Anse, Brèchemoulin, Auréval, Hautépine, Vigile, Brasillon, Cruxmont, Croquevase, Selvent, Cantelame, Feuillancre, Dernier-Feu, les routes et les géants.
2. **Prêts mais jamais posés** : Mareval v2, Vigile (`couronne_confins`), Brasillon et Cruxmont, Brèchemoulin, Auréval, Hautépine (lots écrits dans la journée). C'est de la pose Studio, pas de la modélisation.
3. **Livraisons d'Atelier qu'aucun plan ni script ne cite** : rochers des régions, ponts de route, plantes de pré, buissons, mobilier de ville, ruines, conifères et arbres de région, portes et muraille d'Auréval, quatre services de Brèchemoulin, repères de Selvent et d'Auréval.
4. **Fête du Val d'Aube** : étals, guirlandes, mât, estrade, banc, table, lanternes et cloche fêlée sont en bibliothèque mais pas posés.
5. **Plans bâtis sur des séries anciennes alors que la neuve est là** : Dernier-Feu cite `ruines_bataille` (remplaçant : `ruines_champs`), Auréval cite `mobilier` (remplaçant : `mobilier_ville`).

## 4. À intégrer, par ville ou région

### Val d'Aube (-250, 7150)
Endroit : village, champs, Colosse, rivière.
- **val_daube_village** : en attente de pose, 18 en bibliothèque, 1 prêt, 1 planifié
  - en bibliothèque, non posés : `forge_haldren_atelier`, `forge_haldren_chambre`, `auberge_lueur_salle`, `auberge_lueur_etage`, `cloche_felee`, `lanterne_portee_allumee`, `lanterne_posee_allumee`, `guirlande_24`, `guirlande_40`, `mat_lanternes`, `etal_lanternes`, `etal_soupe`, `etal_fruits_village`, `etal_jouets`, `etal_renverse`, `estrade_musiciens`, `banc_fete`, `table_fete`
  - oubliés à intégrer (3, image non vue) : `cloche_refondue`, `lanterne_portee_eteinte`, `lanterne_posee_eteinte`
- **val_daube_maisons_b** : en attente de pose, 1 en bibliothèque
  - en bibliothèque, non posés : `maison_toit_a_interieur`
  - oubliés à intégrer (3, image non vue) : `maison_toit_a_reparee`, `maison_toit_b_reparee`, `maison_toit_c_reparee`
- **val_daube_maisons_c**
  - oubliés à intégrer (2, image non vue) : `ecurie_passeur`, `poste_de_garde`
- **val_daube_champs** : en attente de pose, 8 prêt
  - oubliés à intégrer (25, image non vue) : `bottes_foin`, `cloture_bois_32`, `cloture_bois_angle`, `cloture_portail`, `epouvantail_a`, `epouvantail_b`, `gerbes_ble`, `haie_angle`, `haie_bout`, `haie_droite_32`, `haie_droite_a`, `haie_droite_b`, `haie_trouee`, `meule_coiffee`, `meule_conique`, `meule_entamee`, `muret_angle`, `muret_bout`, `muret_droit_32`, `muret_echalier`, `parcelle_ble_coupe`, `parcelle_ble_mur`, `parcelle_lin`, `parcelle_vignes`, `ruches`
- **val_daube_nature** : en attente de pose, 12 prêt
  - oubliés à intégrer (3, image non vue) : `colosse_main_ouverte`, `pont_casse_chantier`, `pont_casse_repare`
- **val_daube_route** : en attente de pose, 1 en bibliothèque
  - en bibliothèque, non posés : `charrette_nell_roue`

### Brèchemoulin (-2950, 5050)
Endroit : services le long des routes du village.
- **brechemoulin** : en attente de pose, 26 prêt
  - oubliés à intégrer (4, image vue : `art/preview/carte/brechemoulin_services.png`) : `auberge_de_la_meule`, `forge_du_rhabilleur`, `ecurie_de_nell`, `poste_d_ulric`

### Port-de-Mareval (-27450, 1000) et Anse-aux-Mouettes (-25300, 11950)
Endroit : bassin, quais, maisons, Côte des Brisants.
- **mareval_ville** : en attente de pose, 20 prêt
- **cote_port** : en attente de pose, 11 en bibliothèque
  - en bibliothèque, non posés : `mareval_maison_3_interieur`, `mareval_maison_5_interieur`, `anse_maison_1`, `anse_maison_2`, `anse_maison_3`, `anse_maison_4`, `anse_maison_5`, `anse_fumoir`, `anse_chapelle`, `anse_dune_a`, `anse_dune_b`
- **cote_derives** : en attente de pose, 1 en bibliothèque
  - en bibliothèque, non posés : `ponton`
- **navires** : en attente de pose, 6 prêt
  - oubliés à intégrer (1, image non vue) : `barque_plate_croquevase`
- **cotes** : en attente de pose, 5 planifié
- **arbres_cote_givre**
  - oubliés à intégrer (9, image vue : `art/preview/carte/arbres_cote_givre.png`) : `pin_maritime_parasol`, `pin_maritime_penche`, `tamaris_fleur`, `tamaris_vert`, `olivier_vieux`, `olivier_jeune`, `givre_grand`, `givre_tordu`, `givre_buisson`

### Auréval (-1000, -1000)
Endroit : porte sud (-850, 1899), portes nord et ouest, enceinte, places, halle ; géants à côté.
- **aureval_portes**
  - oubliés à intégrer (26, image vue : `art/preview/carte/aureval_portes_sud.png`) : `porte_sud_bas`, `porte_sud_haut`, `porte_sud_interieur`, `porte_sud_vantail_gauche`, `porte_sud_vantail_droit`, `porte_sud_herse_basse`, `porte_sud_herse_haute`, `muraille_travee`, `muraille_angle`, `muraille_tour`, `porte_nord_bas`, `porte_nord_haut`, `porte_ouest_bas`, `porte_ouest_haut`, `porte_nord_vantail_gauche`, `porte_ouest_vantail_gauche_gauche`, `porte_ouest_vantail_droit_gauche`, `porte_nord_vantail_droit`, `porte_ouest_vantail_gauche_droit`, `porte_ouest_vantail_droit_droit`, `porte_nord_herse_basse`, `porte_nord_herse_haute`, `porte_ouest_herse_gauche`, `porte_ouest_herse_droit`, `corps_de_garde_aureval`, `bureau_inscription`
- **reperes_villes** : en attente de pose, 1 planifié
  - oubliés à intégrer (7, image vue : `art/preview/carte/reperes_villes.png`) : `mat_des_rubans_rubans_bas`, `mat_des_rubans_rubans_haut`, `mat_des_rubans_pied`, `halle_des_echos`, `halle_des_echos_toit`, `halle_des_echos_etals`, `halle_des_echos_decor`
- **mobilier** : en attente de pose, 27 planifié
- **mobilier_ville** : en attente de pose, 10 prêt
  - oubliés à intégrer (15, image vue : `art/preview/carte/mobilier_ville.png`) : `fontaine_vasques`, `fontaine_murale`, `puits_couvert`, `statue_gardien`, `statue_musicienne`, `lanterne_murale`, `lanterne_bois`, `banc_bois`, `panneau_affichage`, `abri_voyageur`, `barriere_champ`, `muret_travee`, `muret_angle`, `muret_bout`, `autel_route`
- **premium/villes** : en attente de pose, 5 en bibliothèque
- **bibliotheque** : en attente de pose, 1 planifié
  - oubliés à intégrer (1, image non vue) : `bibliotheque_loin`
- **tour_guilde** : en attente de pose, 1 planifié
  - oubliés à intégrer (1, image non vue) : `tour_guilde_loin`

### Hautépine (-1000, -10750)
Endroit : ville dans la forêt.
- **hautepine** : en attente de pose, 17 prêt
- **arbres_villes** : en attente de pose, 4 prêt, 1 planifié
  - oubliés à intégrer (2, image non vue) : `croquevase_aulne_noye_b`, `croquevase_aulne_noye_c`
- **coniferes** : en attente de pose, 4 planifié
  - oubliés à intégrer (9, image vue : `art/preview/carte/coniferes.png`) : `epicea_elance`, `sapin_neige_grand`, `sapin_neige_petit`, `melese_dore`, `sapin_jeune`, `pin_sylvestre_tordu`, `cedre_grand`, `cedre_jeune`, `conifere_mort`
- **arbres_a** : en attente de pose, 5 planifié
- **arbres_d** : en attente de pose, 3 planifié

### Vigile-sur-Neige (5850, -21900), Montée, cathédrale
- **couronne_confins** : en attente de pose, 24 prêt
- **cathedrale** : en attente de pose, 1 planifié
  - oubliés à intégrer (1, image non vue) : `cathedrale_loin`

### Brasillon (13700, 8350) et Cruxmont (16700, -4850)
- **braise_cruxmont** : en attente de pose, 40 prêt

### Croquevase (17250, 16600)
Endroit : palafittes, ponts en dos d'âne, barques.
- **croquevase** : en attente de pose, 14 planifié
- **ouvrages** : en attente de pose, 4 prêt
  - oubliés à intégrer (9, image vue : `art/preview/carte/ouvrages.png`) : `pont_dos_d_ane_29`, `pont_dos_d_ane_34`, `pont_dos_d_ane_41`, `brise_vent_gauche`, `brise_vent_milieu`, `brise_vent_droit`, `cale_de_yourte`, `escalier_depart`, `mur_angle`
- **fantastique** : en attente de pose, 1 planifié

### Selvent (-15000, 11750)
Endroit : yourtes, mât des Rubans place du Serment.
- **selvent** : en attente de pose, 25 planifié
- **steppe_desert** : en attente de pose, 7 planifié, 4 prêt
  - oubliés à intégrer (4, image non vue) : `epineux_a`, `herbes_steppe_a`, `herbes_steppe_b`, `tapis_oasis_b`

### Cantelame (-1500, 20300)
Endroit : Mer de Sable.
- **cantelame** : en attente de pose, 27 planifié
  - oubliés à intégrer (3, image non vue) : `caravanserail_cantelame_galeries`, `souk_des_lentilles_etals`, `tour_de_midi_sommet`
- **aride** : en attente de pose, 5 planifié

### Feuillancre (24700, -8250) et Verte Démesure
- **feuillancre** : en attente de pose, 19 planifié
  - oubliés à intégrer (6, image non vue) : `feuillancre_passerelle_18`, `feuillancre_passerelle_6`, `feuillancre_plancher`, `fleur_mere_entrouverte`, `fleur_mere_ouverte`, `fleur_mere_epanouie`
- **temple_colosse** : en attente de pose, 1 planifié
  - oubliés à intégrer (1, image non vue) : `temple_colosse_loin`

### Dernier-Feu (-9650, -9150) et Confins
- **dernier_feu** : en attente de pose, 17 planifié
  - oubliés à intégrer (3, image non vue) : `dernier_feu_palissade_travee`, `dernier_feu_palissade_angle`, `dernier_feu_palissade_porte`
- **ruines_bataille** : en attente de pose, 8 planifié
- **terres_corrompues** : en attente de pose, 3 planifié

### Les 18 routes
Endroit : franchissements, bornes, haltes.
- **ponts_route**
  - oubliés à intégrer (20, image vue : `art/preview/carte/ponts_route.png`) : `pont_arc_travee`, `pont_arc_culee`, `pont_couvert_travee`, `pont_couvert_culee`, `pont_suspendu_travee`, `pont_suspendu_pylone`, `pont_suspendu_cables_40`, `pont_suspendu_cables_80`, `pont_suspendu_cables_120`, `pont_suspendu_cables_160`, `gue_travee`, `gue_rampe`, `pont_lianes_40`, `pont_lianes_80`, `pont_lianes_120`, `pont_lianes_160`, `radeau_bac`, `bac_embarcadere_depart`, `bac_embarcadere_arrivee`, `bac_cable`

### Reliefs, forêts et prés de toutes les régions
Endroit : bords de route, falaises, lisières, rives.
- **rochers_regions**
  - oubliés à intégrer (27, image vue : `art/preview/carte/rochers_regions.png`) : `rocher_calcaire_bloc`, `rocher_gres_bloc`, `rocher_granit_bloc`, `rocher_givre_bloc`, `rocher_calcaire_amas`, `rocher_gres_amas`, `rocher_granit_amas`, `rocher_givre_amas`, `rocher_calcaire_dalle`, `rocher_granit_dalle`, `rocher_gres_aiguille`, `rocher_givre_aiguille`, `arche_gres`, `mesa_gres`, `rocher_basalte_bloc`, `rocher_basalte_amas`, `rocher_basalte_aiguille`, `falaise_basalte`, `falaise_basalte_b`, `falaise_calcaire`, `falaise_calcaire_b`, `falaise_gres`, `falaise_gres_b`, `falaise_granit`, `falaise_granit_b`, `falaise_givre`, `falaise_givre_b`
- **rochers** : en attente de pose, 4 en bibliothèque
- **plantes_pre**
  - oubliés à intégrer (12, image vue : `art/preview/carte/plantes_pre.png`) : `herbe_courte`, `herbe_haute`, `herbe_seche`, `graminees_epis`, `trefles_pissenlits`, `marguerites`, `coquelicots_bleuets`, `lavande_sauge`, `fougere`, `orties`, `roseaux`, `fleurs_aube`
- **buissons_pre**
  - oubliés à intégrer (16, image vue : `art/preview/carte/buissons_pre.png`) : `buisson_rond_a`, `buisson_rond_b`, `buisson_haut`, `noisetier`, `ronces_mures`, `genet`, `hortensia`, `rosier_eglantine`, `fougere_massif_a`, `fougere_massif_b`, `houx_givre`, `buisson_sec_steppe`, `epineux_desert`, `massif_jungle`, `buisson_corrompu`, `haie_taillee`
- **arbres_regions**
  - oubliés à intégrer (16, image vue : `art/preview/carte/arbres_regions.png`) : `palmier_dattier`, `palmier_penche`, `cypres_fin`, `acacia_parasol`, `acacia_bas`, `arbre_contreforts`, `fromager_lianes`, `bambous_geants`, `bambous_petits`, `paletuvier`, `arbre_marais_mousses`, `nenuphars`, `joncs_iris`, `arbre_brule`, `souche_brulee`, `arbre_corrompu`
- **buissons_a** : en attente de pose, 14 en bibliothèque
- **buissons_b** : en attente de pose, 19 en bibliothèque
- **buissons_c** : en attente de pose, 17 en bibliothèque

### Grands repères, ruines des champs de bataille, donjons
Endroit : Cimetière des Nefs (Côte), Dix Mille Lances (Steppes), Champ des Géants (Confins), Archives Ensablées.
- **ruines_champs**
  - oubliés à intégrer (24, image vue : `art/preview/carte/ruines_champs.png`) : `epave_couchee`, `epave_proue`, `epave_membrures`, `mat_brise`, `ancre_geante`, `tas_planches`, `lances_bouquet_a`, `lances_bouquet_b`, `lances_bouquet_c`, `epee_plantee_a`, `epee_plantee_b`, `etendard_dechire`, `bouclier_plante`, `chariot_renverse`, `tumulus_pierre`, `tombe_soldat_a`, `tombe_soldat_b`, `casque_geant`, `gantelet_geant`, `bouclier_geant`, `arche_brisee`, `colonne_tombee`, `mur_eboule`, `escalier_perdu`
- **reperes_b** : en attente de pose, 4 planifié
  - oubliés à intégrer (1, image non vue) : `epee_du_titan`
- **archives_ensablees** : en attente de pose, 1 planifié
  - oubliés à intégrer (1, image non vue) : `archives_ensablees_loin`

## 5. À reprendre par Atelier

Aucune demande n'est envoyée par ce document : à reporter dans `DEMANDES_3D.md` si le pilote le décide. Images vues : `tropical`, `volcan`, `glace_cristaux`, `aride` (facettes en aplats, sans texture, nettement sous les livraisons récentes). Les autres : non vu, note seule.

- **tropical** (47) : Verte Démesure : temples, lianes, terrasses, nénuphars, coraux. `racine_geante_a`, `racine_geante_b`, `contrefort_module`, `portail_racines`, `rideau_lianes_20`, `rideau_lianes_40`, `rideau_lianes_60`, `pont_lianes_a`, `pont_lianes_b`, `tronc_couche_a`, `tronc_couche_b`, `tronc_couche_c`, `souche_creuse_a`, `souche_creuse_b`, `pyramide_degres_a`, `pyramide_degres_b`, `facade_temple`, `escalier_temple`, `idole_geante`, `arche_temple`, `colonnes_ruinees`, `pont_bambou`, `sanctuaire_bambou`, `terrasse_bambou_a`, `terrasse_bambou_b`, `cascade_levre_a`, `cascade_levre_b`, `bassin_cascade`, `fougere_arbre_a`, `fougere_arbre_b`, `fougere_arbre_c`, `nenuphar_geant`, `groupe_nenuphars`, `grande_feuille`, `fleur_geante_a`, `fleur_geante_b`, `ponton_mangrove`, `epave_mangrove`, `paletuvier_echasses_a`, `paletuviers_grappe_b`, `corail_branchu_a`, `corail_branchu_b`, `corail_table_a`, `corail_table_b`, `corail_cerveau_a`, `coquillage_conque`, `coquillage_peigne`
- **aride** (40) : Mer de Sable et Steppes : cactus, dunes, ruines, oasis (tentes et chariots passables de loin). `cactus_colonne`, `cactus_boule`, `cactus_fleuri`, `cactus_amas_fleuri`, `squelette_bete`, `squelette_gazelle`, `squelette_geant`, `cotes_geantes`, `crane_geant`, `ruine_mur_sable`, `ruine_colonnes_sable`, `ruine_arche_sable`, `ruine_escalier_sable`, `ruine_pylone_sable`, `dune_crete_longue`, `dune_barkhane`, `dune_etoile`, `dune_ondulee`, `arche_gres`, `falaise_troglodyte_a`, `falaise_troglodyte_b`, `pilier_troglodyte`, `termitiere_cathedrale`, `termitiere_amas`, `kourgane_tertre`, `tertre_cairn`, `pierres_dressees`, `tente_toile_a`, `enclos_steppe`, `abreuvoir_steppe`, `puits_oasis`, `jardin_oasis_muret`, `jardin_oasis_canal`, `jardin_oasis_parterre`, `carcasse_chariot_a`, `carcasse_chariot_b`, `obelisque_balise`, `obelisque_brise`, `croute_sel_a`, `croute_sel_b`
- **glace_cristaux** (39) : Couronne Blanche : glaciers, cristaux, cabanes de trappeur. `serac_petit`, `serac_moyen`, `serac_grand`, `bloc_glace_petit`, `bloc_glace_moyen`, `bloc_glace_grand`, `arche_glace_a`, `arche_glace_b`, `tunnel_glace`, `stalagmites_glace_a`, `stalagmites_glace_b`, `stalagmites_glace_c`, `langue_glace_60`, `langue_glace_90`, `langue_glace_120`, `iceberg_a`, `iceberg_b`, `iceberg_c`, `givre_amas_a`, `givre_amas_b`, `cristal_grotte_prisme`, `cristal_grotte_aiguille`, `cristal_grotte_gerbe`, `cristal_grotte_trapu`, `sel_cubes`, `sel_tours`, `sel_croute`, `cairn_petit`, `cairn_grand`, `cabane_trappeur_a`, `cabane_trappeur_b`, `pont_suspendu_module`, `pont_suspendu_poteau`, `pont_suspendu_ancrage`, `os_cotes`, `os_crane`, `os_vertebres`, `congere_a`, `congere_b`
- **volcan** (36) : Terres de Braise : lave, fumerolles, geysers, basalte. `volcan_cone_150`, `volcan_cone_400`, `volcan_cone_900`, `lave_riviere_droite`, `lave_riviere_courbe`, `lave_cascade_simple`, `lave_cascade_double`, `fumerolle_cheminee`, `fumerolle_double`, `fumerolle_fissure`, `geyser_eruption`, `geyser_cratere`, `bassin_terrasses`, `bassin_prismatique`, `bassin_chapelet`, `basalte_colonnes_a`, `basalte_colonnes_b`, `basalte_bloc`, `obsidienne_eclats`, `obsidienne_dalle`, `fulgurite_arbre`, `fulgurite_touffe`, `fulgurite_reseau`, `piton_foudroye_a`, `piton_foudroye_b`, `roche_aimantee_a`, `roche_aimantee_b`, `tronc_petrifie_a`, `tronc_petrifie_b`, `tronc_petrifie_c`, `tronc_petrifie_d`, `tronc_calcine_a`, `tronc_calcine_b`, `souche_fendue`, `ossements_brules`, `forge_naturelle`
- **fantastique** (12) : Basses-Fanges et Confins : champignons géants. `champi_lamelles_geant`, `champi_pois_geant`, `champi_parasol_geant`, `champi_grappe_geante`, `champi_petit_amas`, `champi_petit_ombrelle`, `mycelium_reseau`, `champi_etagere`, `cercle_fees_champignons`, `cercle_fees_pierres`, `luciole_balise_a`, `luciole_balise_b`
- **steppe_desert** (12) : Steppes et Ceiba-Mère : noté « À CORRIGER » dans SUIVI_3D (faces, triangles). `acacia_parasol_b`, `acacia_parasol_c`, `ceiba_mere_couronne`, `ceiba_mere_vie`, `dattier_fleurs_a`, `dattier_fleurs_b`, `epineux_b`, `epineux_c`, `herbes_steppe_c`, `palmier_penche`, `tapis_oasis_a`, `tapis_oasis_c`
- **terres_corrompues** (10) : Confins Brisés. `pic_corrompu_a`, `pic_corrompu_b`, `cristal_corrompu_amas`, `faille_corrompue`, `autel_corrompu`, `epines_geantes`, `cotes_geantes`, `racines_noires`, `monolithe_runique`, `brasier_corrompu`
- **braise_cruxmont** (5) : cinq bâtiments de Cruxmont, « À CORRIGER » dans SUIVI_3D. `cruxmont_maison_encorbellement`, `cruxmont_maison_echelles`, `cruxmont_maison_wagons`, `cruxmont_maison_double`, `cruxmont_fonderie_oda`
- **reperes_a** (5) : cinq grands repères visibles de loin (B, sans texture). `Repere_ArbreMonde`, `Repere_CimeHerons`, `Repere_PharBrisants`, `Repere_KourganeKhan`, `Repere_SphingeSable`

Manquent aussi (déjà dans `DEMANDES_3D.md`) : cathédrale de loin finalisée (ligne 8, le fichier `cathedrale_loin` existe mais n'est pas cité), module `quai_nu` (38), galets et racines (13), meubles d'intérieur (25).

## 6. À laisser

`art/export/arbres`, les `Arbre_*.glb` de la racine, `premium/nature_premium`, `premium/arbres_premium` (arbres refusés) ; `ciel` et `souterrain` (note 5,5) ; `art/export/decors`, la ville de l'ancien monde à la racine de `art/export`, `premium/maisons_moulin` et `mobilier_premium`, `archi_a` et `archi_b` (remplacés par les villes neuves). Rien n'est à supprimer.

## 7. Non vérifié

- Aucune ouverture de Studio : la pose vient du seul relevé, qui ne liste pas les pièces à l'intérieur des modèles.
- Buissons et rochers « en bibliothèque » : contenu de `ArbresPetitesFeuilles.buissons` déduit de `planter_zone.luau`.
- Images non vues : géants, temple, archives, champs, maisons et nature du Val d'Aube, villes déjà prêtes ou planifiées, fantastique, corrompues, repères, steppe.
- Triangles absents pour quelques fichiers non GLB ou kits ; collisions « non » signifie seulement qu'aucune boîte n'est décrite dans un manifeste.
- Matières « oui » = matériaux, couleurs ou variante déclarés, pas forcément une image de texture.
