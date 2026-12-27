# Inventaire des modèles (27 décembre 2026)

Source : `docs/refonte/INVENTAIRE_MODELES.json`, produit par `python tools/carte/inventaire.py` (rejouable, lecture seule) ; ce texte par `tools/carte/inventaire_doc.py`. 6838 lignes lues sur le dépôt local et sur `origin/main`, `origin/phase-0/setup`, `origin/studio` et `origin/claude/gifted-faraday-yd9n2b` (les trois dernières ont la même liste de modèles que le dossier local ; `main` et `gifted-faraday` n'en ont que moins, aucun modèle n'existe seulement sur une branche).

**Notes** : A = 8 et plus (à poser tout de suite), B = 6 à 7,5 (de loin ou retouché), C = 5,5 et moins (ne pas utiliser, rien n'est supprimé). Les notes viennent des planches `art/preview/**` et des captures `docs/captures/**` ouvertes le 27/12, modèle par modèle quand la planche le montre, sinon par série ; la colonne `remarque` du JSON dit sur quoi chaque note repose. Un modèle « À CORRIGER » dans `SUIVI_3D.md` est plafonné à 7,5. « Déjà posé » = le nom est cité dans le code de pose, les plans ou les données (`tools/studio`, `src`, `tools/carte`, `docs/refonte/donnees`) : indice, pas lecture de Studio.

## Chiffres

| Famille | A | B | C | non noté |
|---|---|---|---|---|
| PNJ | 0 | 153 | 0 | 0 |
| arbre | 27 | 179 | 147 | 0 |
| arme | 0 | 325 | 0 | 0 |
| armure | 0 | 1778 | 0 | 0 |
| batiment | 339 | 232 | 157 | 0 |
| buisson | 7 | 72 | 64 | 0 |
| faune | 37 | 0 | 0 | 3 |
| grand_repere | 12 | 40 | 2 | 5 |
| interieur | 23 | 7 | 7 | 0 |
| mobilier | 43 | 117 | 0 | 0 |
| monstre | 60 | 0 | 0 | 508 |
| objet | 0 | 55 | 78 | 70 |
| plante | 14 | 53 | 5 | 1 |
| pont | 14 | 14 | 2 | 0 |
| port | 11 | 20 | 0 | 0 |
| porte | 44 | 9 | 0 | 0 |
| rocher | 3 | 128 | 24 | 0 |
| ruine | 0 | 60 | 1 | 0 |
| son | | | | 1532 |
| texture | | | | 356 |

## 1. Arbres et buissons, région par région

**Les seuls arbres A sont les 12 essences de la série v3 « petites feuilles »** (`art/export/vegetation/arbres_lot1-3.glb`, moyen + loin, sans version proche ni os) : érable, chêne, châtaignier, orme, hêtre, frêne, bouleau, saule, cerisier, pommier, noyer, peuplier. Ils sont déjà posés au Val d'Aube. Tout le reste est B ou C : aucun arbre A pour les autres régions. Les arbres B se posent de loin ou se retouchent ; les C sont à écarter.

| Région | Meilleur arbre disponible | Classe | Buissons | Remarque |
|---|---|---|---|---|
| Val d'Aube | `bouleau_a_moyen`, `bouleau_b_moyen`, `bouleau_j_moyen`, `cerisier_a_moyen`, `chataignier_a_moyen`, `chataignier_b_moyen`, `chataignier_j_moyen`, `chene_a_moyen` … (+16) | A (8.5) | 54 B (`carte/val_daube_champs`) | série v3 « petites feuilles » : feuilles 0,16 à 0,40 stud, rameaux visibles, tronc écorcé  |
| Marches Sylvestres | `bouleau_a_moyen`, `bouleau_b_moyen`, `bouleau_j_moyen`, `cerisier_a_moyen`, `chataignier_a_moyen`, `chataignier_b_moyen`, `chataignier_j_moyen`, `chene_a_moyen` … (+16) | A (8.5) | 35 B (`carte/buissons_a`) | série v3 « petites feuilles » : feuilles 0,16 à 0,40 stud, rameaux visibles, tronc écorcé  |
| Côte des Brisants | `palmier_bouquet`, `palmier_droit`, `palmier_jeune`, `palmier_mort`, `palmier_penche` | B (7.5) | 23 B (`carte/buissons_b`) | palmiers, acacias, ceiba et arbre aux rubans lisibles (planche steppe_desert_lot1a, steppe |
| Steppes d'Ocre | `acacia_parasol_a`, `arbre_aux_rubans_couronne`, `arbre_aux_rubans_offrandes` | A (8) | 10 B (`carte/buissons_b`) | palmiers, acacias, ceiba et arbre aux rubans lisibles (planche steppe_desert_lot1a, steppe |
| Mer de Sable | `dattier_fleurs_a`, `dattier_fleurs_b`, `palmier_bouquet`, `palmier_droit`, `palmier_jeune`, `palmier_mort`, `palmier_penche` | B (7.5) | 12 B (`carte/buissons_b`) | palmiers, acacias, ceiba et arbre aux rubans lisibles (planche steppe_desert_lot1a, steppe |
| Basses-Fanges | `Arbre_banian_01`, `Arbre_banian_02`, `Arbre_banian_03`, `Arbre_saule_tetard_01`, `Arbre_saule_tetard_02`, `Arbre_saule_tetard_03`, `paletuvier_echasses_a`, `ponton_mangrove` | B (7) | 10 B (`carte/buissons_a`) | feuilles découpées en vraies pièces, troncs à racines, 2 versions de loin (planche arbres_ |
| Terres de Braise | aucun | - () | 4 B (`carte/buissons_b`) |  |
| Couronne Blanche | `Arbre_givre_cristal_01`, `Arbre_givre_cristal_02`, `Arbre_givre_cristal_03` | B (7) | 16 B (`carte/buissons_b`) | arbre de givre en cristaux, cohérent avec la Couronne Blanche (planche arbres_b) |
| Verte Démesure | `ceiba_mere`, `ceiba_mere_couronne`, `ceiba_mere_vie` | B (7.5) | 7 B (`carte/buissons_b`) | palmiers, acacias, ceiba et arbre aux rubans lisibles (planche steppe_desert_lot1a, steppe |
| Confins Brisés | `Arbre_lumiere_01`, `Arbre_lumiere_02`, `Arbre_lumiere_03`, `Arbre_petrifie_01`, `Arbre_petrifie_02`, `Arbre_petrifie_03` | B (7) | 4 B (`carte/buissons_b`) | baobabs, bananiers et palétuviers à feuilles découpées lisibles (planche arbres_c) ; tronc |

**À ne pas utiliser (C)** : `art/export/premium/nature_premium` (113); `art/export/arbres` (79); `art/export/premium/arbres_premium` (9); `art/export/Arbre_arbre_mort.glb` (1); `art/export/Arbre_bouleau.glb` (1); `art/export/Arbre_chene.glb` (1); `art/export/Arbre_epicea.glb` (1); `art/export/Arbre_erable.glb` (1); `art/export/Arbre_peuplier.glb` (1); `art/export/Arbre_pin_parasol.glb` (1); `art/export/Arbre_pommier.glb` (1); `art/export/Arbre_sapin.glb` (1); `art/export/Arbre_saule.glb` (1). Ce sont les arbres d'origine en boules de feuillage, les essais `nature_premium` et les pilotes `essai_*`.

## 2. Modèles A prêts à poser, par région et par ville

« Où le mettre » est la colonne `ou_mettre` du JSON (ville, route ou repère de `docs/refonte/donnees/carte_orrevane.json`). *(non posé)* = aucune citation dans le code de pose ; *(en ligne)* = id Roblox trouvé.

### Val d'Aube

- **Auréval (rues du centre)** (`premium/villes`) : bâtiments 150 (0 non posés) : `ville_001`, `ville_002`, `ville_003`, `ville_004`, `ville_005`, `ville_006` … (+144)
- **Bibliothèque (700, -2600)** (`batiments/bibliotheque`) : bâtiments 3 (3 non posés) : `kit_exterieur`, `kit_structure`, `plan_bibliotheque` ; mobilier 3 (3 non posés) : `kit_decor`, `kit_livres`, `kit_mobilier`
- **Brèchemoulin** (`carte/brechemoulin`) : bâtiments 28 (28 non posés) : `cave_entree`, `girouette_chat`, `girouette_coq`, `girouette_epi`, `girouette_moulinet`, `grand_moulin` … (+22) ; intérieurs 4 (4 non posés) : `halle_au_grain_interieur`, `maison_charretier_interieur`, `maison_des_veilleurs_interieur`, `maison_meuniere_interieur` ; portes 13 (13 non posés) : `maison_ancien_moulin_porte`, `maison_au_pigeonnier_porte`, `maison_charretier_porte`, `maison_des_girouettes_porte`, `maison_des_toiles_porte`, `maison_des_toiles_porte_haute` … (+7) ; mobilier 2 (1 non posés) : `bascule_a_grain`, `pile_de_sacs`
- **Champ des Lueurs** (`carte/val_daube_nature`) : portes 1 (1 non posés) : `lueurs_porte_pierres` ; mobilier 1 (1 non posés) : `lueurs_lanternes_tombees` ; ponts 2 (2 non posés) : `lueurs_passerelle_coude`, `lueurs_passerelle_droite` ; grands repères 1 (1 non posés) : `lueurs_autel` ; rochers 2 (2 non posés) : `lueurs_pierre_levee`, `lueurs_pierres_trio` ; plantes 1 (1 non posés) : `lueurs_fleurs`
- **Colosse tombé** (`carte/val_daube_nature`) : grands repères 5 (1 non posés) : `colosse_bas`, `colosse_haut`, `colosse_main_fermee`, `colosse_main_ouverte`, `colosse_tete`
- **Tour de Haute-Garde** (`carte/val_daube_nature`) : grands repères 1 (0 non posés) : `tour_haute_garde`
- **Tour de la Guilde (-3800, -5400)** (`batiments/tour_guilde`) : bâtiments 4 (4 non posés) : `kit_enveloppe`, `kit_exterieur`, `kit_structure`, `plan_tour_guilde` ; mobilier 2 (2 non posés) : `kit_decor`, `kit_mobilier`
- **Val d'Aube** (`carte/val_daube_champs`, `carte/val_daube_maisons_b`, `carte/val_daube_maisons_c`) : bâtiments 63 (30 non posés) : `auberge_lueur`, `auberge_lueur_etage`, `auberge_lueur_salle`, `cloche_felee`, `cloche_refondue`, `estrade_musiciens` … (+57) ; intérieurs 2 (0 non posés) : `maison_colombage_interieur`, `maison_longere_interieur` ; portes 21 (21 non posés) : `auberge_lueur_etage_porte`, `auberge_lueur_porte`, `cloture_portail_porte`, `epouvantail_a`, `epouvantail_b`, `forge_haldren_chambre_porte` … (+15) ; mobilier 32 (19 non posés) : `banc_fete`, `bottes_foin`, `brouette_outils`, `charrette_nell`, `charrette_nell_roue`, `cloture_bois_16` … (+26) ; grands repères 2 (0 non posés) : `tour_cloche`, `voiture_blanche` ; rochers 1 (0 non posés) : `halle_marche` ; plantes 9 (7 non posés) : `abreuvoir_pre`, `gerbes_ble`, `parcelle_ble_coupe`, `parcelle_ble_mur`, `parcelle_lin`, `parcelle_sillons` … (+3)
- **Val d'Aube (pont des Noces)** (`carte/val_daube_nature`) : ponts 3 (3 non posés) : `pont_casse`, `pont_casse_chantier`, `pont_casse_repare`
- **route_du_festival** (`carte/val_daube_route`) : ponts 1 (0 non posés) : `pont_festival`
- **route_du_midi** (`carte/val_daube_route`) : ponts 1 (1 non posés) : `pont_midi`

### Marches Sylvestres

- **Hautépine** (`carte/archi_a`, `carte/hautepine`) : bâtiments 24 (4 non posés) : `pavillon_chasse`, `scierie_maelis`, `scierie_maelis_roue`, `scierie_maelis_scie`, `sylvestres_balcon`, `sylvestres_boutique` … (+18) ; intérieurs 5 (2 non posés) : `pavillon_chasse_interieur`, `scierie_maelis_interieur`, `sylvestres_mur_angle_etage`, `sylvestres_mur_droit_etage`, `sylvestres_mur_fenetre_etage` ; portes 4 (2 non posés) : `pavillon_chasse_porte`, `scierie_maelis_porte`, `sylvestres_mur_porte`, `sylvestres_porte` ; mobilier 1 (0 non posés) : `sylvestres_cloture` ; ponts 1 (0 non posés) : `sylvestres_passerelle`

### Côte des Brisants

- **Anse-aux-Mouettes** (`carte/cote_port`) : bâtiments 2 (0 non posés) : `anse_maison_3`, `anse_maison_4`
- **Port-de-Mareval** (`carte/cote_port`) : bâtiments 9 (0 non posés) : `mareval_entrepot`, `mareval_maison_1_redents`, `mareval_maison_2_ardoise`, `mareval_maison_3_accastilleur`, `mareval_maison_4_poupe`, `mareval_maison_5_tilda` … (+3) ; intérieurs 2 (0 non posés) : `mareval_maison_3_interieur`, `mareval_maison_5_interieur` ; grands repères 1 (0 non posés) : `mareval_grande_grue`
- **Port-de-Mareval / Anse-aux-Mouettes** (`carte/cote_port`) : bâtiments 1 (0 non posés) : `auberge_ancre` ; intérieurs 2 (0 non posés) : `auberge_ancre_interieur`, `capitainerie_interieur` ; ports 11 (0 non posés) : `capitainerie`, `chaine_travee`, `chantier_naval_coque`, `chantier_naval_halle`, `quai_cale`, `quai_coin` … (+5) ; grands repères 2 (0 non posés) : `chaine_tour_cloche`, `chaine_tour_treuil`

### Steppes d'Ocre

- **Mer de Sable, Steppes d'Ocre** (`carte/steppe_desert`) : plantes 1 (1 non posés) : `epineux_a`
- **Steppes d'Ocre** (`carte/steppe_desert`) : plantes 2 (2 non posés) : `herbes_steppe_a`, `herbes_steppe_b`

### Mer de Sable

- **Mer de Sable** (`carte/steppe_desert`) : plantes 1 (1 non posés) : `tapis_oasis_b`
- **Mer de Sable, Steppes d'Ocre** (`carte/steppe_desert`) : plantes 1 (1 non posés) : `epineux_a`

### Terres de Braise

- **Brasillon** (`carte/braise_cruxmont`) : bâtiments 14 (14 non posés) : `brasillon_bains`, `brasillon_forge_kolven`, `brasillon_halle_enclumes`, `brasillon_maison_canal`, `brasillon_maison_forgeron`, `brasillon_maison_haute` … (+8) ; intérieurs 4 (4 non posés) : `brasillon_bains_interieur`, `brasillon_forge_kolven_interieur`, `brasillon_maison_forgeron_interieur`, `brasillon_maison_tablee_interieur`
- **Porte de Braise** (`carte/braise_cruxmont`) : portes 5 (4 non posés) : `porte_braise_cadre`, `porte_braise_fermee`, `porte_braise_ouverte`, `porte_braise_vantail_droit`, `porte_braise_vantail_gauche`
- **Porte de Braise (Muraille de Cendre)** (`carte/braise_cruxmont`) : bâtiments 3 (3 non posés) : `muraille_cendre_a`, `muraille_cendre_b`, `muraille_cendre_c`
- **route_du_fer** (`carte/braise_cruxmont`) : ponts 2 (2 non posés) : `pont_basalte`, `pont_grille`

### Couronne Blanche

- **Cathédrale (9500, -16500)** (`batiments/cathedrale`) : bâtiments 2 (2 non posés) : `kit_structure`, `plan_cathedrale` ; intérieurs 1 (1 non posés) : `kit_prison` ; mobilier 2 (2 non posés) : `kit_decor`, `kit_mobilier`
- **Montée des Pèlerins (route montee_des_pelerins)** (`carte/couronne_confins`) : bâtiments 11 (10 non posés) : `montee_chapelle_col`, `montee_chaussures_adultes`, `montee_chaussures_enfants`, `montee_chaussures_jeunes`, `montee_escalier_palier`, `montee_escalier_virage` … (+5)
- **Vigile-sur-Neige** (`carte/couronne_confins`) : bâtiments 13 (12 non posés) : `vigile_bains_vapeur`, `vigile_galerie_angle`, `vigile_galerie_droite`, `vigile_galerie_escalier`, `vigile_maison_1_foyer`, `vigile_maison_2_tisserande` … (+7)

### Verte Démesure

- **Cruxmont** (`carte/braise_cruxmont`) : bâtiments 12 (12 non posés) : `cruxmont_ascenseur_cabine`, `cruxmont_ascenseur_contrepoids`, `cruxmont_ascenseur_tour`, `cruxmont_bouche_mine`, `cruxmont_maison_chevalement`, `cruxmont_maison_encastree` … (+6) ; intérieurs 3 (3 non posés) : `cruxmont_fonderie_oda_interieur`, `cruxmont_maison_chevalement_interieur`, `cruxmont_maison_encastree_interieur` ; ponts 4 (4 non posés) : `passerelle_droite`, `passerelle_escalier`, `passerelle_palier`, `passerelle_pont`

## 3. Ce qui manque vraiment (liste pour Atelier)

- **Arbres A** : aucun pour Côte des Brisants, Mer de Sable, Basses-Fanges, Terres de Braise, Couronne Blanche, Verte Démesure, Confins Brisés (Val d'Aube et Marches Sylvestres ont les 12 feuillus v3).
- **Buissons A** : seulement les haies du Val d'Aube (`haie_*`, `val_daube_champs`) ; aucun arbuste ni fleur sauvage A (meilleur : `buissons_a/b/c`, 7 à 7,5).

Autres manques, vus sur les planches :
- **Villes sans maisons A** : Croquevase (Basses-Fanges), Selvent (Steppes), Cantelame (Mer de Sable), Feuillancre (Verte Démesure), Dernier-Feu : seulement `archi_b` en B (blocs colorés) ; Auréval hors immeubles `premium/villes/ville_*` ; Hautépine au-delà de la scierie et du pavillon.
- **Ponts** : peu de A (`pont_basalte`, `pont_grille`, `pont_casse*`, `pont_festival`, `pont_midi`) pour 18 routes ; aucun pont de pierre ou à péage A, pas de pont de lianes, de radeau ni de gué.
- **Rochers A** : aucun (tous B, sans texture) ; falaises et blocs de relief pour couvrir 10 régions.
- **Herbes, fleurs, roseaux, nénuphars A** : seule `herbe.glb` (herbe v3, non posée) ; pas de plantes aquatiques ni de fleurs de prairie au niveau des arbres v3.
- **Conifères, palmiers, arbres de givre, arbres de jungle, mangrove** au niveau de la v3 ; arbres de braise brûlés.
- **Ruines, tombes, épaves** : bonnes silhouettes en B, rien d'A ; pas de bornes de route ni de relais sur les 18 routes au niveau des villes.
- **Intérieurs** : A seulement pour Val d'Aube, Brèchemoulin, Mareval, Vigile, Brasillon/Cruxmont ; rien pour les autres villes.

## 4. Doublons

16 noms apparaissent dans plusieurs fichiers (liste dans le JSON, champ `nom`). Les plus utiles à trancher :

- `village_cote_maison_00` : `premium/villes` (C), `premium/villes` (B), `premium/villes` (B)
- `village_port_maison_03` : `premium/villes` (C), `premium/villes` (B), `premium/villes` (B)
- `kit_decor` : `batiments/bibliotheque` (A), `batiments/cathedrale` (A), `batiments/tour_guilde` (A)
- `kit_mobilier` : `batiments/bibliotheque` (A), `batiments/cathedrale` (A), `batiments/tour_guilde` (A)
- `kit_structure` : `batiments/bibliotheque` (A), `batiments/cathedrale` (A), `batiments/tour_guilde` (A)
- `arbre_mort_01` : `export/arbres` (C), `premium/arbres_premium` (B)
- `arbre_mort_02` : `export/arbres` (C), `premium/arbres_premium` (B)
- `arbre_mort_03` : `export/arbres` (C), `premium/arbres_premium` (B)
- `buisson_genet_01` : `export/arbres` (C), `carte/buissons_a` (B)
- `buisson_genet_02` : `export/arbres` (C), `carte/buissons_a` (B)
- `cotes_geantes` : `carte/aride` (B), `carte/terres_corrompues` (B)
- `village_cote_maison_03` : `premium/villes` (B), `premium/villes` (B)
- **Arbres** : trois générations pour les mêmes essences (chêne, érable, frêne, bouleau, orme, noyer, pommier, saule, peuplier, cerisier) : v3 (A, à garder), `arbres_premium` v1 (B, à retirer là où la v3 existe), `art/export/Arbre_*.glb` et `art/export/arbres/` (C), plus `carte/arbres_a..d` (B, essences en plus : marronnier, aulne, charme, baobab…).
- **Bâtiments** : `art/export/carte/val_daube_village` et `archi_*` ne se recoupent pas ; `Immeuble_*`, `Maison_bourgeoise`, `Cathedrale` etc. à la racine de `art/export` sont les anciens modèles, remplacés par `carte/*` et `premium/villes`.

## 5. Modèles A oubliés (non posés, non cités) et où ils serviraient

224 modèles A sans citation dans le code de pose. Regroupés par dossier :

| Où ils serviraient | Dossier | Nombre | Exemples |
|---|---|---|---|
| Brèchemoulin | `carte/brechemoulin` | 46 | `bascule_a_grain`, `cave_entree`, `girouette_chat`, `girouette_coq`, `girouette_epi` … (+41) |
| Val d'Aube | `carte/val_daube_champs` | 31 | `abreuvoir_pre`, `bottes_foin`, `brouette_outils`, `cloture_bois_16`, `cloture_bois_32` … (+26) |
| Val d'Aube | `carte/val_daube_village` | 21 | `auberge_lueur_etage_porte`, `auberge_lueur_porte`, `cloche_refondue`, `forge_haldren_chambre_porte`, `forge_haldren_porte` … (+16) |
| Cruxmont | `carte/braise_cruxmont` | 19 | `cruxmont_ascenseur_cabine`, `cruxmont_ascenseur_contrepoids`, `cruxmont_ascenseur_tour`, `cruxmont_bouche_mine`, `cruxmont_fonderie_oda_interieur` … (+14) |
| Brasillon | `carte/braise_cruxmont` | 18 | `brasillon_bains`, `brasillon_bains_interieur`, `brasillon_forge_kolven`, `brasillon_forge_kolven_interieur`, `brasillon_halle_enclumes` … (+13) |
| Val d'Aube | `carte/val_daube_maisons_b` | 16 | `maison_apiculteur_porte`, `maison_doyenne_interieur`, `maison_doyenne_porte`, `maison_potier_interieur`, `maison_potier_porte` … (+11) |
| Val d'Aube | `carte/val_daube_maisons_c` | 13 | `maison_berger_porte`, `maison_boulanger_interieur`, `maison_boulanger_porte`, `maison_charron_interieur`, `maison_charron_porte_d` … (+8) |
| Vigile-sur-Neige | `carte/couronne_confins` | 12 | `vigile_bains_vapeur`, `vigile_galerie_angle`, `vigile_galerie_droite`, `vigile_galerie_escalier`, `vigile_maison_2_tisserande` … (+7) |
| Montée des Pèlerins (route montee_des_pelerins) | `carte/couronne_confins` | 10 | `montee_chapelle_col`, `montee_chaussures_adultes`, `montee_chaussures_enfants`, `montee_chaussures_jeunes`, `montee_escalier_palier` … (+5) |
| Hautépine | `carte/hautepine` | 8 | `pavillon_chasse`, `pavillon_chasse_interieur`, `pavillon_chasse_porte`, `scierie_maelis`, `scierie_maelis_interieur` … (+3) |
| Champ des Lueurs | `carte/val_daube_nature` | 8 | `lueurs_autel`, `lueurs_fleurs`, `lueurs_lanternes_tombees`, `lueurs_passerelle_coude`, `lueurs_passerelle_droite` … (+3) |
| Porte de Braise | `carte/braise_cruxmont` | 4 | `porte_braise_cadre`, `porte_braise_ouverte`, `porte_braise_vantail_droit`, `porte_braise_vantail_gauche` |
| Porte de Braise (Muraille de Cendre) | `carte/braise_cruxmont` | 3 | `muraille_cendre_a`, `muraille_cendre_b`, `muraille_cendre_c` |
| Steppes d'Ocre | `carte/steppe_desert` | 3 | `acacia_parasol_a`, `herbes_steppe_a`, `herbes_steppe_b` |
| Val d'Aube (pont des Noces) | `carte/val_daube_nature` | 3 | `pont_casse`, `pont_casse_chantier`, `pont_casse_repare` |
| route_du_fer | `carte/braise_cruxmont` | 2 | `pont_basalte`, `pont_grille` |
| Val d'Aube | `carte/val_daube_route` | 2 | `charrette_nell`, `charrette_nell_roue` |
| Mer de Sable, Steppes d'Ocre | `carte/steppe_desert` | 1 | `epineux_a` |
| Mer de Sable | `carte/steppe_desert` | 1 | `tapis_oasis_b` |
| Colosse tombé | `carte/val_daube_nature` | 1 | `colosse_main_ouverte` |
| Val d'Aube | `carte/val_daube_nature` | 1 | `voiture_blanche_porte` |
| route_du_midi | `carte/val_daube_route` | 1 | `pont_midi` |

Trois grands bâtiments du créateur (`nouveautés à intégrer/batiments/`) : Bibliothèque (700, -2600), Tour de la Guilde (-3800, -5400), Cathédrale (9500, -16500) ; kits de 184 à 238 pièces chacun, déjà comptés en A, à poser par l'agent des villes concernées.

