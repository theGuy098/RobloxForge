# Inventaire des créatures, personnages et objets 3D (hors décor)

28 décembre 2026. Détail modèle par modèle : `inventaire_creatures_objets.json`. Relancer : `python -I tools/inventaire_creatures_objets.py`.

**Sens des états.** RELIÉ : une donnée du jeu le nomme et un numéro d'asset est écrit dans le dépôt. EN LIGNE : envoyé, relié à rien. SUR LE DISQUE : aucun numéro d'asset. REMPLACÉ : une version plus récente existe. La modération des assets et le contenu de la place n'ont pas été vérifiés (ni réseau ni Studio). Aucun modèle non envoyé n'est ÉCARTÉ par les documents lus : les « écartés » de fait sont les REMPLACÉS.

## Chiffres

| Genre | RELIÉ | EN LIGNE | SUR LE DISQUE | REMPLACÉ | Total |
|---|---:|---:|---:|---:|---:|
| monstre | 296 | 0 | 98 | 214 | 608 |
| boss | 12 | 0 | 34 | 3 | 49 |
| animal | 37 | 0 | 0 | 3 | 40 |
| personnage | 177 | 0 | 0 | 29 | 206 |
| arme | 324 | 0 | 0 | 0 | 324 |
| armure | 108 | 0 | 0 | 0 | 108 |
| outil/objet porté | 44 | 0 | 0 | 0 | 44 |
| consommable | 0 | 0 | 265 | 0 | 265 |
| matériau (objet) | 0 | 0 | 2294 | 0 | 2294 |
| effet | 0 | 0 | 14 | 0 | 14 |
| **Total** | 998 | 0 | 2705 | 249 | 3952 |

Armes : 324 modèles dans 12 assets. Armures : 108 pièces. Personnages : pièces modulaires des PNJ (et 29 premiers PNJ entiers, remplacés). « Outil/objet porté » : les 44 accessoires de PNJ. Aucun modèle n'a de peau (skinning) : « squelette » veut dire pièces articulées avec pivots connus ; les mouvements viennent du moteur de poses.

## « Relié » ne veut pas dire « visible »

| Famille | Profil `balade` (actuel) | Ce qui manque pour la voir |
|---|---|---|
| Monstres, boss | invisible | Aucun profil de la refonte ne démarre `MonsterService` (seul l'ancien monde le fait). `val_daube` allume `monsterModels` et le client `MonsterVisuals`, mais rien ne fait apparaître de monstre : `ReperesMonstresService` n'est lancé par aucun init. |
| Faune (37) | invisible | `WorldService` (ancien monde) la fait naître ; `FauneAmbianceController` n'est lancé par aucun init. |
| PNJ | invisible | `NpcService` (profil `val_daube`) et les pièces dans `ServerStorage.Assets.Pnj` (`tools/studio/organiser_pnj.luau`). |
| Armes | invisible | `LoadoutService` (`val_daube`) et `ReplicatedStorage.WeaponVisuals` (`tools/studio/restaurer_visuels.luau`). |
| Armures | invisible | `ArmorModelService` (`val_daube`) ; il charge les assets lui-même. |
| Montures | invisible | drapeau `mounts`, éteint partout ; aucun modèle. |

La place actuelle a été vidée en version 252 (`TRI_ET_ORDRE.md` §6). Les modèles installés dans la place (`MonsterVisuals`, `WeaponVisuals`, `Assets.Pnj`) n'ont pas de source Rojo : **leur présence aujourd'hui est à vérifier dans Studio**.

## À intégrer (images vues)

### 1. Les 127 monstres du bestiaire : le plus gros oubli
`art/export/bestiaire/<id>/<id>.glb`, texture, `rig.json`, effets. Jamais envoyés (pas de `rigs_bestiaire_assets.lua`), `prets` est vide : 214 espèces gardent leur ancienne apparence. Les 127 planches ont été regardées : niveau final, aucune à refuser à cette taille (rien n'a été vu dans Roblox). L'essai demandé par Atelier (`lynx_mousseux`, `sylvain_ronceux`, `hibou_augure`) n'est pas fait.

25 dépassent 10 000 triangles (maximum 14529) : à mesurer sur téléphone ; la question d'Atelier à ce sujet attend une réponse.

Boss (34) : `archidruide_ancien`, `archonte_solaire`, `chronovore`, `comte_nocturne`, `crabe_aux_lames`, `demon_general`, `devoreur_de_mondes`, `djinn_des_tempetes`, `dragon_coeur_racine`, `dragon_forge`, `dragon_roi_des_cimes`, `guerrier_crocodile`, `heraut_du_vide`, `kitsune_sakura`, `leviathan_couronne`, `loup_devoreur_dhiver`, `mammouth_glacier`, `mandragore_imperatrice`, `matriarche_prismatique`, `mere_des_bourbiers`, `montagne_eveillee`, `omega_9`, `pharaon_scarabee`, `reine_mycelienne`, `roi_givre`, `seraphel`, `serpent_a_plumes_solaire`, `serpent_devoreur_daurore`, `souverain_des_etoiles`, `souverain_des_fosses`, `tisseuse_de_reves`, `titan_dos`, `tortue_cite`, `vieux_bayou`.

Autres (93) : `abeille_ouvriere`, `arachne_prisme`, `armure_vide`, `basilic_tourbeux`, `belier_foudre`, `belouga_des_nuees`, `bernard_canon`, `bouquetin_gravelame`, `cendrelin`, `cerf_lunaire`, `chacal_sentinelle`, `chaman_cepe`, `chauve_cristal`, `chauve_glace`, `cherubin_mecanique`, `cobra_oracle`, `coffre_mimique`, `colosse_ensable`, `crabe_au_temple`, `crapaud_forgeron`, `crevette_de_corail`, `docteur_corbin`, `dragon_astral`, `dragon_de_givre`, `drake_amethyste`, `dryade_sauvageonne`, `epouvantail_citrouille`, `forgeronne_infernale`, `gardien_jade`, `gardienne_des_balances`, `gargouille_vitrail`, `gargouillon_dombre`, `golem_menhir`, `gorgonite`, `grenouille_alambic`, `griffon_bourrasque`, `grimoire_vorace`, `guerriere_des_glaciers`, `harfang_spectral`, `herisson_orageux`, `hibou_augure`, `hippocampe_paladin`, `hydre_des_roseaux`, `ifrit_des_caldeiras`, `jeune_wyverne`, `kobold_prospecteur`, `lancier_drakeide`, `lanterne_des_abysses`, `liche_boreale`, `licorne_noire`, `lievre_givrepointe`, `lion_solaire`, `luciole_lanternier`, `lynx_mousseux`, `magmaroc`, `meduse_du_neant`, `momie_archiviste`, `morse_brise_banquise`, `murene_des_epaves`, `ours_glacerune`, `parasite_orbital`, `passeur_sans_rive`, `pegase_foudroye`, `phalene_astrale`, `phenix_cendre`, `poisson_globe`, `raie_des_dunes`, `requin_cuirasse`, `sablier_errant`, `salamandrin`, `sanglier_chenelame`, `sangsue_lanterne`, `scaphandrier_noye`, `scarabee_geode`, `scaramecanique`, `scorpionceau_des_dunes`, `scribe_constelle`, `seigneur_a_ramure`, `sentinelle_astrolabe`, `sirene_abyssale`, `sorciere_des_vases`, `sphinge_des_enigmes`, `sylvain_ronceux`, `taupe_mineuse`, `taureau_dobsidienne`, `tetard_vaseux`, `tete_de_pierre`, `triton_harponneur`, `tronc_grincheux`, `tunnelier_adamantin`, `vautour_couronne`, `ver_fouisseur`, `yack_caravanier`.

### 2. Monstres v2 jamais envoyés (lot `lot_e_01`)
`chat_des_marees`, `ecrevisse_cristalline`, `faucon_des_digues`, `harpie_de_sable`, `tapir_des_digues`. Le GLB est prêt et l'image est bonne ; ils portent encore l'ancien modèle de zone.

### 3. Consommables : 265 modèles et 17 planches d'icônes
`nouveautés à intégrer/consommables/` (249 consommables et 16 plats). Planche de contrôle vue : bonne. Rien d'envoyé, `ConsumableIcons.planches` est vide, et `src/client/ui/ItemIcon.lua` ne lit que `MaterialIcons` : même après l'envoi, rien ne s'afficherait sans ce branchement.

### 4. Matériaux : 2 294 modèles et 144 planches d'icônes
`nouveautés à intégrer/materiaux/`. Données et `ItemIcon` sont prêts, `MaterialIcons.planches` est vide. Deux planches sur 144 regardées : bonnes. Ce qui sert au jeu, ce sont les icônes ; aucun code ne charge les modèles 3D (leur envoi peut attendre).

### 5. Effets : 14 maillages (`art/vfx/meshes`), non vus
Aucun numéro d'asset, aucun code ne les cite. À regarder avant de décider.

## Données sans modèle

| Données | Manque | Piste |
|---|---|---|
| `MountData.lua` : `mule_de_bat`, `jument_des_plaines`, `etalon_de_mareval`, `chameau_des_dunes`, `loup_des_futaies`, `cerf_des_sylves`, `bete_des_neiges`, `lezard_de_brasillon`, `buffle_des_tourbieres` | 9 montures, et aucune selle | Atelier. La faune a `faune_cheval`, `faune_cerf`, `faune_loup` (style plus simple) pour un essai. |
| `GatherBuilder.buildTool` : hache, pioche, faucille, canne | assemblés en pièces simples | Atelier (la règle interdit d'en fabriquer ici). |
| `RelicData.lua` : 24 reliques | ni modèle ni image trouvée | Système éteint (`endgameEnabled = false`) : icônes d'abord, plus tard. |

Rien ne manque pour les espèces (chacune a un modèle en ligne, au besoin celui de sa base), la faune, les armes, les armures, les consommables et les matériaux. Tous les remplacements annoncés ont leur modèle livré.

**Données encore sur un ancien modèle** : 214 espèces en attente du bestiaire ; 155 en sont au tout premier modèle de zone (liste : `donnees_sans_modele` du JSON). `MonsterModelIdsV2.lua` marque encore des lots à `assetId = 0` alors que `monstres_v2/model_ids.json` donne leur numéro : le script suit le JSON.

## À reprendre par Atelier

Aucun modèle vu n'est à refaire. Demandes à écrire (`DEMANDES_3D.md`, hors de mes fichiers) : les 9 montures avec leur selle, puis les 4 outils de récolte. À signaler aussi : `ConsumableCatalog.lua` a 30 identifiants de grillades tronqués (message d'Atelier du 28, 10 h 20), à corriger côté données avant tout envoi définitif d'icônes.

## À laisser (remplacés)

- `art/export/monstres_fiches/` (38, non articulés) : remplacés par `rigs_fiches/`.
- `art/export/pnj/` (29 PNJ entiers) : remplacés par `pnj_modules/`.
- `art/export/monstres/` et `rigs/quadrupedes_split/` : en service seulement pour les espèces sans version plus récente.
- `art/export/rigs/quadrupedes.glb`, `monstres_quadrupedes/`, `faune_preview/` : fichiers intermédiaires ou d'essai.
- `assets_src/lot_assets3d_2026-12-21` et `.claude/recus` : copies. Les seuls fichiers différents sont du décor.
