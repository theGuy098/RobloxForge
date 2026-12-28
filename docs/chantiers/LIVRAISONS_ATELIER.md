# Livraisons d'Atelier : ce qui est arrivé, ce qui en a été fait

État au lundi 28 décembre 2026. Branche locale comparée : `studio` (`029c86e8`). Branche d'Atelier : `claude/gifted-faraday-yd9n2b` (`9ab18761`).

## Comment lire

| État | Sens | Preuve utilisée |
|---|---|---|
| **POSÉ** | visible dans `Workspace.Carte` | relevé de la place du 28/12, 10 h 10 (`.claude/place_modeles_2026-12-28.txt`) |
| **EN BIBLIOTHÈQUE** | dans `ServerStorage.Modeles*`, pas posé | même relevé |
| **PRÊT** | lot écrit (`art/export/envoi/pose/`) ou envoi noté (`tools/carte/envois_modeles.json`), absent de la place | fichiers du dépôt |
| **PAS COMMENCÉ** | ni lot, ni envoi, ni trace dans la place | absence des trois preuves |

Les portes, intérieurs, salles et étages d'un bâtiment posé au Val d'Aube sont comptés POSÉS : le relevé ne montre que le premier niveau des modèles, leur présence à l'intérieur est supposée d'après le journal de pose.

## Chiffres (fichiers `.glb` de `art/export/carte/`, sans les versions lointaines)

| POSÉ | EN BIBLIOTHÈQUE | PRÊT | PAS COMMENCÉ | Total |
|---|---|---|---|---|
| 105 | 28 | 197 | 542 | 872 |

En plus, hors de ce total : 13 fichiers de Feuillancre et 1 cathédrale vue de loin non fusionnés, 127 monstres (0 installé, `prets = {}`), 265 potions et plats (0 envoyé), 2 donjons géants (0 posé), 2 géants vus de loin déjà fusionnés (0 posé). Les `.glb` de `val_daube_route` (pont du Festival, pont du Midi, charrette : posés) et de `cote_derives` sont des fichiers faits côté Studio, non comptés.

## Les 15 oublis les plus importants, dans l'ordre d'utilité pour la carte

| # | Quoi | État | Prochaine action |
|---|---|---|---|
| 1 | **Port-de-Mareval v2** : 12 maisons, criée, forge, écurie, hospice, garde, maison d'Oreline, navires, escaliers, mobilier | PRÊT (400 poses, 190 maisons ; lots `cote_9` à `12`) | suivre `.claude/branchement/ville_cote.md`. Un essai `cote_12_maillages` traîne dans `Workspace` : à ranger avant toute publication |
| 2 | **Vigile-sur-Neige et Montée des Pèlerins** (24 modèles) | PRÊT (maillages envoyés, plan accepté) | fabrique `nord_1`, `nord_2`, envoi de la fiche `nord_3`, terrain, pose |
| 3 | **Brèchemoulin** : grand moulin, cave, halle, maisons (46 fichiers) | PRÊT (`brm_1` envoyé, `brm_2` à confirmer, `brm_3`, `brm_4` non envoyés) | envois puis pose ; Cave en (-2864, 4992) |
| 4 | **Services de Brèchemoulin** : auberge, forge, écurie de Nell, poste d'Ulric | **PAS COMMENCÉ** : absents des quatre lots `brm` | ajouter un lot `brm_5` avant la pose du bourg |
| 5 | **Porte sud et muraille d'Auréval** (entrée de la capitale) | **PAS COMMENCÉ** (aucun lot écrit) | porte en (-850, 193, 1899), travées à x = ±88 |
| 6 | **Tour de la Guilde et Bibliothèque vues de loin** (2 modèles de 4 pièces) | **PAS COMMENCÉ** | peu de travail, repères visibles de toute la région ; cathédrale après fusion |
| 7 | **Val d'Aube, zone de départ** : écurie du passeur, poste de garde | **PAS COMMENCÉ** | (-545, 7045) et (-500, 6775) |
| 8 | **Longère au pignon refermé** (`maison_longere`) | l'ancienne version est posée | réimporter : le trou se voit depuis le village |
| 9 | **Brasillon** (8 maisons, forge, bains, halle, canaux, ponts) | PRÊT (`braise_1`, `braise_2`, rien d'envoyé) | envois, terrain, pose |
| 10 | **Champ des Lueurs, Tour de Haute-Garde, ferme brûlée, pont cassé, voiture blanche** | PRÊT (`routes_1`, `routes_2`, non envoyés) | envois sous `Carte.Routes` |
| 11 | **Hautépine** : 17 bâtiments, grands arbres, conifères | **PAS COMMENCÉ** pour les lots (plan accepté) | écrire `sylve_lots.py`, `sylve_envoi.py` et le poseur |
| 12 | **Ponts de route** (20 pièces) : les routes s'arrêtent à l'eau | **PAS COMMENCÉ** | arc au Val d'Aube et à Auréval, portées 40 à 160 |
| 13 | **Champs, haies, murets, clôtures du Val d'Aube** (32 modèles) | **PAS COMMENCÉ** (lots `routes_3`, `4` prévus, non écrits) | texture `textures/cultures.png` à envoyer |
| 14 | **Porte et muraille de Braise** | PRÊT (`braise_3` ; seule `porte_braise_fermee` envoyée) | repère majeur des Terres de Braise |
| 15 | **Fête des Lueurs** (étals, guirlandes, estrade, bancs, lanternes) et **Anse-aux-Mouettes** (9 modèles) | EN BIBLIOTHÈQUE | seulement à poser ; regarder d'abord la fête (jamais vue) et l'Anse (« à corriger » chez Atelier) |

## Tableau par état

Qualité annoncée : une ligne `PRÊT` de `SUIVI_3D.md` veut dire regardé en image et contrôle sans erreur. Sauf mention, **rien n'avait été vu dans Roblox à la livraison**.

### POSÉ

| Domaine (nombre) | Modèles | Endroit | Consigne de pose | Réserves |
|---|---|---|---|---|
| `val_daube_village` (35) | auberge, forge, halle, clocher, 8 maisons, avec portes et intérieurs | `Carte.ValDAube.Village` | vantail au `pivot`, `rot_z`, ouverture `sens` × angle | longère : ancienne version (voir oubli 8) ; cloche fêlée non listée seule (sans doute dans le clocher) |
| `val_daube_maisons_b` (16) | doyenne, apiculteur, potier, sabotier, trois toits abîmés | idem | pont et toit réparés : changer modèle et collisions | potier : un pot derrière la porte |
| `val_daube_maisons_c` (21) | boulanger, charron, herboriste, jumelle, chaume haute, berger, lavandière, veuve au jardin | idem | l'arbre de la veuve se pose au point `arbre` | arbre pas posé ; grange de la ferme encombrée |
| `val_daube_nature` (4) | `colosse_haut`, `_bas`, `_tete`, `_main_fermee` | `Carte.ValDAube.Colosse` | sol plat 416 × 356 | montée pas essayée avec un personnage |
| `cote_port` (26) | 8 maisons de port, quais, entrepôt, grue, chaîne, capitainerie, auberge, chantier naval, sémaphore | `Carte.Cote.Mareval` (version 1) | boîtes du manifeste, façade vers -Y | sera refait par la version 2 |
| `val_daube_champs` (2) | `muret_droit_16`, `tas_de_bois` | décor de Mareval | | |
| `brechemoulin` (1) | `pile_de_sacs` | décor de Mareval | | |

### EN BIBLIOTHÈQUE

| Domaine (nombre) | Modèles | Endroit prévu | Consigne de pose | Réserves |
|---|---|---|---|---|
| `val_daube_village` (14) | `banc_fete`, `table_fete`, `estrade_musiciens`, `mat_lanternes`, 5 `etal_*`, 2 guirlandes, 2 lanternes allumées, `cloche_felee` | place du village, fête | `etal_renverse` : laisser le feuillage en double face | fête envoyée, jamais regardée |
| `val_daube_maisons_b` (1) | `maison_toit_a_interieur` | école | même origine que la maison | |
| `cote_port` (9) | `anse_chapelle`, `anse_dune_a`, `_b`, `anse_fumoir`, `anse_maison_1` à `5` | Anse-aux-Mouettes (-25300, 11950) | manifeste `cote_port` | 7 « à corriger » et 2 « à regarder » chez Atelier ; réparations en cours |
| `cote_port` (4) | intérieurs capitainerie, auberge, maisons 3 et 5 | Mareval | même origine, chargés de près | peut-être déjà dans les bâtiments : non vérifiable |

### PRÊT

| Domaine (nombre) | Modèles | Endroit prévu | Consigne d'Atelier | Qualité et réserves |
|---|---|---|---|---|
| `mareval_ville` (43) | maisons `09` à `20`, `mareval_criee`, `_forge`, `_ecurie`, `_hospice`, `_poste_de_garde`, `_maison_oreline` | Mareval (-27450, 1000) | écart entre centres = demi-somme des largeurs ; criée quai vers l'eau ; intérieurs à moins de 120 studs | marche simulée ; intérieurs sombres, fenêtres sans vitre |
| `navires` (6) | `trois_mats_passeurs`, `cogue_marchande`, `sloop_peche`, 3 barques | bassin de Mareval | origine à la ligne d'eau, quai 5 studs au-dessus | passerelles et escaliers pas essayés à pied |
| `ouvrages` (4) | `escalier_volee`, `_palier`, `mur_soutenement`, `parapet` | terrasses de Mareval | rampe invisible pour la marche | mur de 24 studs demandé, en cours |
| `mobilier_ville` (11) | tonneaux, 3 étals, abreuvoir, borne, charrette, poteau, banc, lampadaire, tas de bois | Mareval | change d'habillage d'une ville à l'autre | version lointaine pas regardée |
| `couronne_confins` (24) | 7 `vigile_maison_*`, soins, poste, bains, galeries, 11 `montee_*` | Vigile (5850, -21900) et Montée | manifeste ; intérieurs de près | contrôle propre |
| `brechemoulin` (46) | grand moulin, `cave_entree`, halle au grain, maisons, girouettes | Brèchemoulin (-2950, 5050) | ailes, rouet, arbre à part ; boîtes du manifeste | collisions lourdes au moulin ; positions calculées à plat |
| `braise_cruxmont` (46) | `brasillon_*`, canaux, ponts, Porte et muraille de Braise, `cruxmont_*`, rails, wagonnets | Brasillon (13700, 8350), Cruxmont (16700, -4850) | `rot_z` puis `pente` ; `Glow` en Neon | 24 « à regarder » avant pose ; `cruxmont_fonderie_oda` et 4 maisons hors lots, « à corriger » |
| `val_daube_nature` (13) | 8 `lueurs_*`, `tour_haute_garde`, `ferme_brulee`, `pont_casse`, voiture et portière | Val d'Aube et environs | Roblox = (x, z, -y) ; `lueurs_fleurs` sans collision | tour : 274 boîtes |
| `steppe_desert` (4) | `arbre_aux_rubans` (4 parties) | Steppes | 4 fichiers au même point | « à corriger » ; refonte en cours chez Atelier : **ne pas poser l'ancien** |

### PAS COMMENCÉ

| Domaine (nombre) | Modèles | Endroit prévu | Consigne d'Atelier | Qualité et réserves |
|---|---|---|---|---|
| `brechemoulin` (13) | 4 services avec portes et intérieurs | Brèchemoulin | aplanir chaque emprise | oubli 4 |
| `aureval_portes` (33) | portes sud, nord, ouest, herses, vantaux, muraille, corps de garde, bureau d'inscription | Auréval | seuil sud à y 193, façade à l'ouest, chaussée plate sur 62 studs | chemin de ronde accessible par la porte sud seulement ; emprises des autres non écrites |
| `val_daube_maisons_c` (7) | `ecurie_passeur*`, `poste_de_garde*` | Val d'Aube | escalier du guet à essayer | oubli 7 |
| `val_daube_champs` (32) | haies, murets, clôtures, meules, parcelles, épouvantails, ruches | autour du village | `raccords` au manifeste, poser `atlas` | blé et lin dépassent de 0,6 stud |
| `val_daube_village` (7) | `puits_village`, `four_a_pain`, `cloche_refondue`, 2 lanternes éteintes, ancien moulin | village | | puits et four oubliés ; cloche et lanternes sont des états ; ancien moulin remplacé par celui de Brèchemoulin |
| `val_daube_maisons_b` (6) | 3 maisons à toit réparé | mêmes places que les abîmées | à échanger après réparation | voulu |
| `val_daube_nature` (3) | `colosse_main_ouverte`, `pont_casse_chantier`, `_repare` | | états | voulu |
| `hautepine` (41) | 17 bâtiments, portes, intérieurs | Hautépine | roue et scie mobiles ; fermer la rambarde du pavillon | passerelles pas encore faites |
| `coniferes` (13) | épicéas, sapins, pins, mélèze, cèdres | forêts, Montée | textures `rameaux_c*` ; essayer une dizaine ; collision tronc seul | vert peut-être trop sombre |
| `arbres_villes` (7) | 4 grands arbres de Hautépine, 3 aulnes | Hautépine, Croquevase | 3 aulnes répartis au hasard | 107 arbres proches = 470 000 triangles |
| `arbres_cote_givre` (9) | pins, tamaris, oliviers, givre | Côte, Couronne | texture `rameaux_d.png` | |
| `arbres_regions` (16) | palmiers, acacias, jungle, marais, brûlés, corrompu | régions | texture `rameaux_e.png` | découpe alpha et os de vent à vérifier |
| `buissons_pre` (16) | buissons, haie, fougères | partout | `DoubleSided` décoché | texture grise, couleurs de sommet à vérifier |
| `plantes_pre` (12) | carreaux d'herbe et de fleurs | prés | essayer un seul carreau d'abord | coût sur téléphone inconnu |
| `ponts_route` (20) | six familles | 18 routes | `assemblages[type][portée]` | berges de même hauteur |
| `rochers_regions` (27) | blocs, falaises, arche, mesa | reliefs | garder les couleurs de sommet | collisions non testées |
| `ruines_champs` (24) | épaves, lances, vestiges géants | Côte, Steppes, Confins | pied enterré jusqu'à 4 studs | casque et escalier pas testés |
| `mobilier_ville` (15) | fontaines, puits, statues, bancs, murets, panneaux | villes et routes | remplace l'ancien `mobilier` | |
| `reperes_villes` (8) | Mât des Rubans, Halle des Échos | Selvent, Auréval | 4 fichiers au même point | cotes de la Halle à confirmer |
| `ouvrages` (9) | ponts en dos d'âne, brise-vent, cales, angles | Croquevase, Selvent | `ponts_croquevase` au manifeste | berges à relever à y 19 |
| `navires` (1) | `barque_plate_croquevase` | Croquevase | | |
| `croquevase` (32) | 6 maisons, 8 lieux | Basses-Fanges | creusement accepté ; clé `transparence` | officine : 16 % sans collision |
| `selvent` (44) | yourtes, tentes, lieux | Steppes d'Ocre | `Bande` recolorée par clan ; `TrussPart` | yourte du Serment sombre |
| `cantelame` (59) | maisons et lieux | Mer de Sable | aplanir place du Cadran (y 42) et atelier (y 46,6) | fentes à refermer ensuite |
| `feuillancre` (35) | maisons, arbres-piliers, passerelles | Verte Démesure | arbres-piliers d'abord ; bouchons sur les bords libres | réimporter après fusion |
| `dernier_feu` (24) | camp et palissade | Confins Brisés | feux aux points du manifeste | vantaux sans collision |
| `braise_cruxmont` (6) | fonderie Oda, 4 maisons | Cruxmont | | « à corriger » |
| `steppe_desert` (23) | palmiers, acacias, épineux, Ceiba-Mère | Steppes, Sable | `rz` en radians | beaucoup « à corriger » ; Ceiba refaite en cours |
| Monstres (127) | `art/export/bestiaire/` | par région | `docs/monstres/INSTALLER_LES_MONSTRES.md`, essai de 3 à 5 d'abord | après la carte |
| Consommables (265) | 9 GLB, 17 planches d'icônes | sac, marché | `ItemIcon.lua` doit lire `ConsumableIcons` (pas encore le cas) | noms des 30 grillades à corriger |
| Géants de loin (2) | Tour, Bibliothèque | leurs terrasses | sans collision, jamais avec le modèle complet | à partir de 1 500 studs |
| Donjons (2) | Archives Ensablées, Temple-Colosse | silhouette seule sur la carte | copie de la place, un secteur d'abord | creusement sans retour : accord du créateur |

Les bâtiments géants complets (`nouveautés à intégrer/batiments/`) ne sont pas posés non plus. Les dossiers plus anciens de `art/export/carte/` (`archi_*`, `rochers`, `mobilier`, `ruines_bataille`, etc.) sont classés sous le niveau final dans `docs/refonte/INVENTAIRE_MODELES.md` et ne sont pas comptés ici.

## Nouveautés d'Atelier non fusionnées (4 commits, 83 fichiers)

- `da06f165` : cathédrale vue de loin (54 980 triangles, 4 textures).
- `b9ecad40` : Feuillancre, 6 lieux : `fleur_mere` (4 états), `atelier_ombeline` (avec intérieur et porte), `ecurie_des_racines`, `forge_du_sol`, `guet_de_la_tige`, `maison_etreinte`. Feuilles des maisons, de l'auberge et de la halle refaites : réimporter.
- `e0fc04f0` : `DEMANDES_3D.md`, lignes 25 et 38 passées à `EN COURS`.
- `9ab18761` : messages `11h15` et `11h40`. Atelier annonce une pause après les lots en cours : maisons P2 et P3 de Hautépine, Croquevase et Feuillancre, Ceiba-Mère et Arbre aux Rubans refaits, réparations (Cruxmont, Anse, immeubles `ville_*`), quai nu, mur de 24, meubles. Un lot resté `EN COURS` sans message aura été coupé.

## Questions d'Atelier sans réponse

1. Premiers retours en jeu sur un carreau de `plantes_pre`, un buisson, un arbre et une maison (message 11h40, non fusionné).
2. Conifères : le vert est-il trop sombre ?
3. Plantes de pré et buissons : les couleurs de sommet passent-elles ?
4. Halle des Échos : le plan demande-t-il d'autres cotes que 99 × 69 ?
5. Feuillancre : quels planchers irréguliers sont indispensables ?
6. Monstres : retour sur l'essai des trois premiers ; branchement du remplacement (`ChoixGabarit`).
7. Donjons Archives et Temple : place à part et creusement (décision du créateur).
8. De notre côté, promesse non tenue : altitudes haut et bas de la porte sud à recopier dans `RELIEF_VILLES.md`.

## Demandes 3D : états à corriger (fichier non modifié ici)

- Ligne 8 : la cathédrale de loin est livrée, encore `EN COURS` localement (réglé par la fusion).
- Ligne 22 : les six lieux de Feuillancre sont livrés, encore `EN COURS` localement (réglé par la fusion).
- Aucune ligne n'est passée à `POSÉ`. Lignes 4, 5, 6, 16, 17, 18, 3 et 1 restent à `PRÊT` à juste titre.
- Toujours réellement ouvertes : 9 (immeubles), 13 (petites pierres, côté Studio), 25 (intérieurs), 38 (quai nu).
- `RETOURS_STUDIO.md` s'arrête au 27 décembre : rien sur Mareval v1 ni les arbres.

## Non vérifié

- Studio n'a pas été ouvert pour cet inventaire : tout vient du relevé de 10 h 10 et du dépôt. Ce qui a été posé ou importé après n'y est pas.
- Le relevé ne montre ni les sous-modèles, ni les versions : une ancienne version posée ne se distingue pas d'une nouvelle (longère : déduit des journaux).
- Un « envoi » noté n'a pas été contrôlé sur Roblox (modération, numéro valide).
- Le code livré par Atelier (notes `profil_objets`, `monde_vivant`, `interfaces`, `histoire`, `crime_pvp`) n'est pas couvert : inventaire limité aux modèles.
