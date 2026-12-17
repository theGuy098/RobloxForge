# Catalogue des monstres

> Fichier généré par `lune run tools/lune/generer_catalogue` : ne pas modifier à la main.

66 entrées : 54 espèces et 12 boss. Source : `src/shared/data/monstres/catalogue.lua`.

## Règles de lecture

- Dimensions : largeur × hauteur × longueur, en studs (`size_studs` de `monstres.json`).
- Maillages : un maillage par groupe de couleur (rôle). Ils sont soudés entre eux, sans articulation : Humanoid/Motor6D : non pour toutes les espèces, donc non articulables en l'état.
- Membres visibles : déduits des features nommées dans `Bestiary.lua`, non vérifiés sur le maillage. Les membres implicites du morphotype ne sont pas listés.
- Luminance : 0.2126R + 0.7152G + 0.0722B sur les couleurs de chaque rôle (0 à 1), moyenne pondérée par les triangles.
- Niveaux : ceux de la zone. Les boss sont placés 20 niveaux au-dessus du maximum de la zone (`bossLevelOffset`).
- Confiance : haute (règle directe), moyenne (Hexapode par défaut ou cas ambigu), basse (cas à valider).

## Grèves de Mareval (région rives, niveaux 1 à 30)

| Nom | Id | Chemin | Niveaux | l × h × L (studs) | Maillages (rôles) | Nb | Humanoid/Motor6D | Membres visibles | Arme tenue | Luminance | Morphotype | Confiance |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Gélatin | `gelatin` | `ReplicatedStorage/MonsterVisuals/gelatin` | 1 à 30 | 3.13 × 2.8 × 2.78 | corps, ivoire, second, sombre | 4 | non | aucun | — | 0.665 | Amorphe | haute |
| Crabe de roche | `crabe_de_roche` | `ReplicatedStorage/MonsterVisuals/crabe_de_roche` | 1 à 30 | 4.11 × 2.2 × 3.64 | second, corps, ivoire, sombre, detail | 5 | non | pinces, antennes | — | 0.56 | Crustace | haute |
| Mouette charognarde | `mouette_charognarde` | `ReplicatedStorage/MonsterVisuals/mouette_charognarde` | 1 à 30 | 8.35 × 3 × 4.42 | corps, ivoire, detail, second, sombre | 5 | non | aucun | — | 0.706 | Volant | haute |
| Rat des cales | `rat_des_cales` | `ReplicatedStorage/MonsterVisuals/rat_des_cales` | 1 à 30 | 1.09 × 1.9 × 3.81 | corps, second, ivoire, sombre | 4 | non | queue | — | 0.49 | Quadrupede | haute |
| Lamproie des marées | `lamproie_des_marees` | `ReplicatedStorage/MonsterVisuals/lamproie_des_marees` | 1 à 30 | 2.95 × 3.2 × 5.3 | corps, detail, ivoire, second, sombre | 5 | non | nageoires | — | 0.424 | Serpentiforme | haute |
| Naufragé errant | `naufrage_errant` | `ReplicatedStorage/MonsterVisuals/naufrage_errant` | 1 à 30 | 3.8 × 5.2 × 2.01 | corps, second, detail, metal, sombre, bois | 6 | non | aucun | crochet | 0.476 | Bipede | haute |
| Vieux Crabe-Roi (boss) | `vieux_crabe_roi` | `ReplicatedStorage/MonsterVisuals/vieux_crabe_roi` | 1 à 30 | 18.66 × 8.5 × 20.66 | second, corps, or, sombre, ivoire, detail | 6 | non | pinces, antennes | — | 0.561 | Crustace | haute |

## Sillons de sel (région champs_de_sel, niveaux 21 à 50)

| Nom | Id | Chemin | Niveaux | l × h × L (studs) | Maillages (rôles) | Nb | Humanoid/Motor6D | Membres visibles | Arme tenue | Luminance | Morphotype | Confiance |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Épouvantail cendré | `epouvantail_cendre` | `ReplicatedStorage/MonsterVisuals/epouvantail_cendre` | 21 à 50 | 3.72 × 5.8 × 2.4 | corps, detail, second, bois, sombre, metal | 6 | non | aucun | faux | 0.466 | Bipede | haute |
| Loup des sillons | `loup_gris` | `ReplicatedStorage/MonsterVisuals/loup_gris` | 21 à 50 | 2.11 × 3.4 × 6.94 | second, corps, ivoire, sombre | 4 | non | queue | — | 0.552 | Quadrupede | haute |
| Héron de sel | `heron_de_sel` | `ReplicatedStorage/MonsterVisuals/heron_de_sel` | 21 à 50 | 8.66 × 5.6 × 4.02 | corps, detail, ivoire, second, sombre | 5 | non | échasses | — | 0.74 | Volant | basse |
| Saunier creux | `saunier_creux` | `ReplicatedStorage/MonsterVisuals/saunier_creux` | 21 à 50 | 4.09 × 5.4 × 2.79 | corps, detail, second, sombre, bois | 5 | non | aucun | rateau | 0.565 | Bipede | haute |
| Croûte vive | `croute_vive` | `ReplicatedStorage/MonsterVisuals/croute_vive` | 21 à 50 | 3.47 × 3.2 × 2.91 | corps, second, ivoire, sombre | 4 | non | aucun | — | 0.828 | Amorphe | haute |
| Mulot meunier | `mulot_meunier` | `ReplicatedStorage/MonsterVisuals/mulot_meunier` | 21 à 50 | 1.26 × 2.2 × 4.42 | corps, second, ivoire, sombre | 4 | non | queue | — | 0.645 | Quadrupede | haute |
| Meunier Fendu (boss) | `meunier_fendu` | `ReplicatedStorage/MonsterVisuals/meunier_fendu` | 21 à 50 | 11.59 × 11 × 8.12 | detail, second, or, corps, sombre, ivoire | 6 | non | ailes | — | 0.533 | Massif | haute |

## Futaies grises (région sylve_grise, niveaux 40 à 69)

| Nom | Id | Chemin | Niveaux | l × h × L (studs) | Maillages (rôles) | Nb | Humanoid/Motor6D | Membres visibles | Arme tenue | Luminance | Morphotype | Confiance |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Sanglier cuirassé | `sanglier_cuirasse` | `ReplicatedStorage/MonsterVisuals/sanglier_cuirasse` | 40 à 69 | 2.31 × 3.6 × 5.73 | second, corps, ivoire, sombre | 4 | non | aucun | — | 0.457 | Quadrupede | haute |
| Araignée de bruine | `araignee_de_bruine` | `ReplicatedStorage/MonsterVisuals/araignee_de_bruine` | 40 à 69 | 6.22 × 2.8 × 4.88 | corps, detail, second | 3 | non | mandibules, huit pattes | — | 0.575 | Octopode | haute |
| Cerf-spectre | `cerf_spectre` | `ReplicatedStorage/MonsterVisuals/cerf_spectre` | 40 à 69 | 3.55 × 5.6 × 4.59 | corps, second, detail, sombre | 4 | non | aucun | — | 0.729 | Quadrupede | haute |
| Souche marcheuse | `souche_marcheuse` | `ReplicatedStorage/MonsterVisuals/souche_marcheuse` | 40 à 69 | 5.16 × 5.4 × 2.69 | second, corps, detail | 3 | non | aucun | — | 0.43 | Massif | haute |
| Chouette grise | `chouette_grise` | `ReplicatedStorage/MonsterVisuals/chouette_grise` | 40 à 69 | 8.36 × 3.4 × 4.43 | corps, ivoire, detail, second, sombre | 5 | non | aucun | — | 0.633 | Volant | haute |
| Spore errante | `spore_errante` | `ReplicatedStorage/MonsterVisuals/spore_errante` | 40 à 69 | 3.17 × 3.8 × 2.6 | detail, corps, second, ivoire | 4 | non | aucun | — | 0.728 | Flottant | haute |
| Cerf Blanc des Brumes (boss) | `cerf_blanc_des_brumes` | `ReplicatedStorage/MonsterVisuals/cerf_blanc_des_brumes` | 40 à 69 | 10.16 × 12 × 10.05 | detail, or, corps, second, sombre | 5 | non | aucun | — | 0.739 | Quadrupede | haute |

## Tourbières noires (région brume_noire, niveaux 60 à 89)

| Nom | Id | Chemin | Niveaux | l × h × L (studs) | Maillages (rôles) | Nb | Humanoid/Motor6D | Membres visibles | Arme tenue | Luminance | Morphotype | Confiance |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Crapaud de tourbe | `crapaud_de_tourbe` | `ReplicatedStorage/MonsterVisuals/crapaud_de_tourbe` | 60 à 89 | 5.58 × 3.2 × 4.12 | corps, second, ivoire, sombre | 4 | non | pattes | — | 0.506 | Amorphe | basse |
| Noyé | `noye` | `ReplicatedStorage/MonsterVisuals/noye` | 60 à 89 | 3.94 × 5.4 × 2.09 | corps, sombre, second, detail | 4 | non | aucun | — | 0.412 | Bipede | haute |
| Feu-follet | `feu_follet` | `ReplicatedStorage/MonsterVisuals/feu_follet` | 60 à 89 | 3.54 × 3.4 × 2.51 | detail, corps, second, sombre | 4 | non | aucun | — | 0.843 | Flottant | haute |
| Sangsue géante | `sangsue_geante` | `ReplicatedStorage/MonsterVisuals/sangsue_geante` | 60 à 89 | 2.78 × 3 × 5.18 | corps, second, detail, ivoire, sombre | 5 | non | aucun | — | 0.321 | Serpentiforme | haute |
| Libellule des vases | `libellule_des_vases` | `ReplicatedStorage/MonsterVisuals/libellule_des_vases` | 60 à 89 | 5.5 × 3 × 4.43 | corps, second, detail, sombre | 4 | non | ailes, dard | — | 0.552 | Volant | haute |
| Tortue de fange | `tortue_de_fange` | `ReplicatedStorage/MonsterVisuals/tortue_de_fange` | 60 à 89 | 5 × 3.4 × 4.97 | second, ivoire, corps, sombre, detail | 5 | non | aucun | — | 0.487 | Hexapode | basse |
| Mère des Noyés (boss) | `mere_des_noyes` | `ReplicatedStorage/MonsterVisuals/mere_des_noyes` | 60 à 89 | 15.35 × 12 × 12.79 | detail, second, or, corps, metal, sombre | 6 | non | tentacules | — | 0.556 | Flottant | haute |

## Fosses du Col (région col_noir, niveaux 80 à 109)

| Nom | Id | Chemin | Niveaux | l × h × L (studs) | Maillages (rôles) | Nb | Humanoid/Motor6D | Membres visibles | Arme tenue | Luminance | Morphotype | Confiance |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Gobelin mineur | `gobelin_mineur` | `ReplicatedStorage/MonsterVisuals/gobelin_mineur` | 80 à 109 | 3.36 × 3.8 × 1.76 | corps, ivoire, second, metal, sombre, bois, detail | 7 | non | aucun | pioche | 0.526 | Bipede | haute |
| Golem de schiste | `golem_de_schiste` | `ReplicatedStorage/MonsterVisuals/golem_de_schiste` | 80 à 109 | 6.16 × 6.4 × 3.83 | detail, corps, second | 3 | non | aucun | — | 0.509 | Massif | haute |
| Chauve-souris de fosse | `chauve_souris_de_fosse` | `ReplicatedStorage/MonsterVisuals/chauve_souris_de_fosse` | 80 à 109 | 5.35 × 3 × 2.44 | sombre, corps, detail, second, ivoire | 5 | non | ailes | — | 0.289 | Volant | haute |
| Scolopendre de veine | `scolopendre_de_veine` | `ReplicatedStorage/MonsterVisuals/scolopendre_de_veine` | 80 à 109 | 2.67 × 2.6 × 3.88 | corps, sombre, second, ivoire, detail | 5 | non | pattes, mandibules | — | 0.366 | Serpentiforme | basse |
| Bouquetin ferreux | `bouquetin_ferreux` | `ReplicatedStorage/MonsterVisuals/bouquetin_ferreux` | 80 à 109 | 2.37 × 4.2 × 5.88 | corps, ivoire, second, sombre | 4 | non | aucun | — | 0.487 | Quadrupede | haute |
| Cloporte de minerai | `cloporte_de_minerai` | `ReplicatedStorage/MonsterVisuals/cloporte_de_minerai` | 80 à 109 | 3.79 × 2.6 × 2.98 | second, detail, corps, ivoire, sombre | 5 | non | antennes | — | 0.495 | Hexapode | moyenne |
| Contremaître de Fer (boss) | `contremaitre_de_fer` | `ReplicatedStorage/MonsterVisuals/contremaitre_de_fer` | 80 à 109 | 14.48 × 12.5 × 9.79 | detail, or, second, corps, sombre, metal, bois | 7 | non | aucun | marteau | 0.546 | Massif | haute |
| Matriarche des galeries (boss) | `matriarche_des_galeries` | `ReplicatedStorage/MonsterVisuals/matriarche_des_galeries` | 80 à 109 | 14.77 × 9.5 × 11.27 | detail, or, sombre, corps, second, ivoire | 6 | non | ailes | — | 0.424 | Volant | haute |

## Dunes de verre (région sablerune, niveaux 105 à 134)

| Nom | Id | Chemin | Niveaux | l × h × L (studs) | Maillages (rôles) | Nb | Humanoid/Motor6D | Membres visibles | Arme tenue | Luminance | Morphotype | Confiance |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Scorpion de verre | `scorpion_de_verre` | `ReplicatedStorage/MonsterVisuals/scorpion_de_verre` | 105 à 134 | 4.8 × 3.2 × 5.25 | second, corps, detail, ivoire, sombre | 5 | non | pinces, dard | — | 0.739 | Octopode | moyenne |
| Momie de sel | `momie_de_sel` | `ReplicatedStorage/MonsterVisuals/momie_de_sel` | 105 à 134 | 4.09 × 5.6 × 2.17 | ivoire, corps, second, detail, sombre | 5 | non | aucun | — | 0.777 | Bipede | haute |
| Ver des dunes | `ver_des_dunes` | `ReplicatedStorage/MonsterVisuals/ver_des_dunes` | 105 à 134 | 4.59 × 5.2 × 8.97 | corps, detail, second, ivoire, sombre | 5 | non | aucun | — | 0.571 | Serpentiforme | haute |
| Chacal vitreux | `chacal_vitreux` | `ReplicatedStorage/MonsterVisuals/chacal_vitreux` | 105 à 134 | 1.82 × 3.4 × 5.98 | corps, detail, second, sombre | 4 | non | queue | — | 0.563 | Quadrupede | haute |
| Vautour des ruines | `vautour_des_ruines` | `ReplicatedStorage/MonsterVisuals/vautour_des_ruines` | 105 à 134 | 11.51 × 4.2 × 5.83 | ivoire, second, corps, detail, sombre | 5 | non | aucun | — | 0.674 | Volant | haute |
| Mirage | `mirage` | `ReplicatedStorage/MonsterVisuals/mirage` | 105 à 134 | 5.49 × 5 × 4.55 | second, detail, corps, sombre | 4 | non | aucun | — | 0.778 | Flottant | haute |
| Archiviste Desséché (boss) | `archiviste_desseche` | `ReplicatedStorage/MonsterVisuals/archiviste_desseche` | 105 à 134 | 15.51 × 11 × 10.01 | detail, ivoire, corps, or, second, sombre, bois | 7 | non | aucun | sceptre | 0.676 | Bipede | haute |

## Crêtes gelées (région couronne_blanche, niveaux 130 à 159)

| Nom | Id | Chemin | Niveaux | l × h × L (studs) | Maillages (rôles) | Nb | Humanoid/Motor6D | Membres visibles | Arme tenue | Luminance | Morphotype | Confiance |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Loup blanc | `loup_blanc` | `ReplicatedStorage/MonsterVisuals/loup_blanc` | 130 à 159 | 2.36 × 3.8 × 7.76 | second, corps, ivoire, sombre | 4 | non | queue | — | 0.76 | Quadrupede | haute |
| Yéti de crête | `yeti_de_crete` | `ReplicatedStorage/MonsterVisuals/yeti_de_crete` | 130 à 159 | 7.15 × 7 × 2.91 | second, corps, detail, ivoire, sombre | 5 | non | aucun | — | 0.695 | Massif | haute |
| Revenant gelé | `revenant_gele` | `ReplicatedStorage/MonsterVisuals/revenant_gele` | 130 à 159 | 3.94 × 5.6 × 2.27 | detail, corps, second, sombre, bois, metal | 6 | non | aucun | epee | 0.657 | Bipede | haute |
| Gelée de givre | `gelee_de_givre` | `ReplicatedStorage/MonsterVisuals/gelee_de_givre` | 130 à 159 | 3.69 × 3.4 × 3.24 | second, corps, ivoire, sombre | 4 | non | aucun | — | 0.831 | Amorphe | haute |
| Harfang tranchant | `harfang_tranchant` | `ReplicatedStorage/MonsterVisuals/harfang_tranchant` | 130 à 159 | 9.39 × 4 × 4.97 | corps, ivoire, detail, second, sombre | 5 | non | aucun | — | 0.793 | Volant | haute |
| Tique des neiges | `tique_des_neiges` | `ReplicatedStorage/MonsterVisuals/tique_des_neiges` | 130 à 159 | 4.56 × 2.8 × 4.3 | second, ivoire, corps, detail, sombre | 5 | non | mandibules | — | 0.536 | Hexapode | moyenne |
| Gardien du Col Glacé (boss) | `gardien_du_col_glace` | `ReplicatedStorage/MonsterVisuals/gardien_du_col_glace` | 130 à 159 | 14.05 × 13 × 9.42 | detail, or, corps, second, sombre | 5 | non | aucun | epee_geante | 0.748 | Massif | haute |

## Coulées de Brasillon (région cendres_vives, niveaux 150 à 179)

| Nom | Id | Chemin | Niveaux | l × h × L (studs) | Maillages (rôles) | Nb | Humanoid/Motor6D | Membres visibles | Arme tenue | Luminance | Morphotype | Confiance |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Salamandre | `salamandre` | `ReplicatedStorage/MonsterVisuals/salamandre` | 150 à 179 | 3.24 × 2.8 × 7.91 | corps, detail, sombre, second | 4 | non | queue | — | 0.329 | Quadrupede | haute |
| Élémentaire de lave | `elementaire_de_lave` | `ReplicatedStorage/MonsterVisuals/elementaire_de_lave` | 150 à 179 | 6.72 × 6.4 × 2.74 | detail, corps, second | 3 | non | aucun | — | 0.599 | Massif | haute |
| Forgeron calciné | `forgeron_calcine` | `ReplicatedStorage/MonsterVisuals/forgeron_calcine` | 150 à 179 | 5 × 6 × 2.36 | corps, detail, second, sombre, metal, bois | 6 | non | aucun | marteau | 0.337 | Bipede | haute |
| Scarabée-braise | `scarabee_braise` | `ReplicatedStorage/MonsterVisuals/scarabee_braise` | 150 à 179 | 4.58 × 2.8 × 4.34 | second, ivoire, sombre, corps, detail | 5 | non | antennes | — | 0.506 | Hexapode | moyenne |
| Phalène de cendre | `phalene_de_cendre` | `ReplicatedStorage/MonsterVisuals/phalene_de_cendre` | 150 à 179 | 5.31 × 3.6 × 3.76 | corps, detail, second, sombre | 4 | non | ailes, antennes | — | 0.578 | Volant | haute |
| Scorie bouillante | `scorie_bouillante` | `ReplicatedStorage/MonsterVisuals/scorie_bouillante` | 150 à 179 | 3.91 × 3.6 × 3.48 | corps, second, ivoire, detail, sombre | 5 | non | aucun | — | 0.47 | Amorphe | haute |
| Cendrier Premier (boss) | `cendrier_premier` | `ReplicatedStorage/MonsterVisuals/cendrier_premier` | 150 à 179 | 17.55 × 14 × 11.86 | detail, or, corps, second, sombre, bois, metal | 7 | non | aucun | marteau | 0.627 | Massif | haute |
| Wyrm de la Faille (boss) | `wyrm_de_la_faille` | `ReplicatedStorage/MonsterVisuals/wyrm_de_la_faille` | 150 à 179 | 18.61 × 12 × 17.31 | corps, detail, or, ivoire, second, sombre | 6 | non | nageoires | — | 0.505 | Serpentiforme | haute |

## Ruines de la Couronne (région antique_couronne, niveaux 170 à 199)

| Nom | Id | Chemin | Niveaux | l × h × L (studs) | Maillages (rôles) | Nb | Humanoid/Motor6D | Membres visibles | Arme tenue | Luminance | Morphotype | Confiance |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Sentinelle de pierre | `sentinelle_de_pierre` | `ReplicatedStorage/MonsterVisuals/sentinelle_de_pierre` | 170 à 199 | 6.24 × 7 × 2.51 | detail, corps, second, bois, or, metal | 6 | non | aucun | lance | 0.656 | Massif | haute |
| Ombre des Archives | `ombre_des_archives` | `ReplicatedStorage/MonsterVisuals/ombre_des_archives` | 170 à 199 | 5.23 × 5.4 × 2.92 | detail, corps, second, sombre, bois, ivoire | 6 | non | aucun | — | 0.418 | Flottant | haute |
| Gargouille ébréchée | `gargouille_ebrechee` | `ReplicatedStorage/MonsterVisuals/gargouille_ebrechee` | 170 à 199 | 7.74 × 4.4 × 3.53 | sombre, corps, detail, second, ivoire | 5 | non | ailes | — | 0.483 | Volant | haute |
| Limier de marbre | `limier_de_marbre` | `ReplicatedStorage/MonsterVisuals/limier_de_marbre` | 170 à 199 | 2.46 × 4 × 8.07 | corps, detail, second, sombre | 4 | non | queue | — | 0.599 | Quadrupede | haute |
| Scribe mécanique | `scribe_mecanique` | `ReplicatedStorage/MonsterVisuals/scribe_mecanique` | 170 à 199 | 6.43 × 3.4 × 4.15 | second, ivoire, sombre, corps, detail | 5 | non | huit pattes, antennes | — | 0.428 | Octopode | haute |
| Encre vivante | `encre_vivante` | `ReplicatedStorage/MonsterVisuals/encre_vivante` | 170 à 199 | 5.96 × 3.8 × 4.97 | corps, second, ivoire, detail, sombre | 5 | non | tentacules | — | 0.379 | Amorphe | haute |
| Statue Veilleuse (boss) | `statue_veilleuse` | `ReplicatedStorage/MonsterVisuals/statue_veilleuse` | 170 à 199 | 19.64 × 15 × 10.55 | detail, or, corps, second, sombre, bois, metal | 7 | non | ailes | lance | 0.698 | Massif | haute |
| Souvenir du Premier Forgeron (boss) | `souvenir_du_premier_forgeron` | `ReplicatedStorage/MonsterVisuals/souvenir_du_premier_forgeron` | 170 à 199 | 16.63 × 13 × 12.86 | or, detail, corps, sombre, second, bois, metal | 7 | non | aucun | marteau | 0.65 | Flottant | haute |

## À valider par le créateur

- `heron_de_sel` (basse) : volant avec « échasses » : Volant par règle, alors qu'un échassier marche. Confirmer.
- `crapaud_de_tourbe` (basse) : silhouette slime (Amorphe) alors qu'il a des « pattes ». Amorphe reste-t-il le bon morphotype, ou un Quadrupede (Melee/Morsure) ?
- `tortue_de_fange` (basse) : carapace sans pinces ni abdomen : Hexapode par règle, alors qu'une tortue a quatre pattes. Confirmer le morphotype.
- `scolopendre_de_veine` (basse) : serpent avec « pattes » (nombreuses pattes) : Serpentiforme par règle. Confirmer, ou passer en Hexapode ou Octopode.
- `cloporte_de_minerai` (moyenne) : carapace sans pinces, abdomen ni huit pattes : Hexapode par défaut, à confirmer.
- `scorpion_de_verre` (moyenne) : carapace avec « pinces » et « dard » : la règle Octopode (dard) l'emporte, donc Melee/Queue et non Crustace. Confirmer.
- `tique_des_neiges` (moyenne) : carapace sans pinces, abdomen ni huit pattes : Hexapode par défaut, à confirmer.
- `scarabee_braise` (moyenne) : carapace sans pinces, abdomen ni huit pattes : Hexapode par défaut, à confirmer.

- Boss : `attaqueReprise` et `competences` (exigés par `BossDef`) ne sont pas définis. Le catalogue ne fournit que `MonstreDef`, comme demandé.
- Boss : `coups` = 1 et `cadenceKey` « lente » par règle (« distance » pour la Mère des Noyés, dont l'attaque est à distance).

## Contrôles automatiques

- `vieux_crabe_roi` : hauteur JSON 8.5 pour une taille Bestiary de 9.4
- `meunier_fendu` : hauteur JSON 11 pour une taille Bestiary de 10.4
- `cerf_blanc_des_brumes` : hauteur JSON 12 pour une taille Bestiary de 10.1
- `mere_des_noyes` : hauteur JSON 12 pour une taille Bestiary de 9.7
- `contremaitre_de_fer` : hauteur JSON 12.5 pour une taille Bestiary de 11.5
- `matriarche_des_galeries` : hauteur JSON 9.5 pour une taille Bestiary de 7.6
- `archiviste_desseche` : hauteur JSON 11 pour une taille Bestiary de 10.1
- `gardien_du_col_glace` : hauteur JSON 13 pour une taille Bestiary de 12.6
- `cendrier_premier` : hauteur JSON 14 pour une taille Bestiary de 11.5
- `wyrm_de_la_faille` : hauteur JSON 12 pour une taille Bestiary de 10.8
- `statue_veilleuse` : hauteur JSON 15 pour une taille Bestiary de 12.6
- `souvenir_du_premier_forgeron` : hauteur JSON 13 pour une taille Bestiary de 9.7
