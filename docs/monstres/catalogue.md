# Catalogue des monstres

> Fichier généré par `lune run tools/lune/generer_catalogue` : ne pas modifier à la main.

297 entrées : 285 espèces et 12 boss. Source : `src/shared/data/monstres/catalogue.lua`.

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
| Gélatin | `gelatin` | `ReplicatedStorage/MonsterVisuals/gelatin` | 1 à 30 | 3.97 × 2.8 × 3.38 | corps, second, ivoire, sombre, detail | 5 | non | aucun | — | 0.706 | Amorphe | haute |
| Crabe de roche | `crabe_de_roche` | `ReplicatedStorage/MonsterVisuals/crabe_de_roche` | 1 à 30 | 5.59 × 2.2 × 3.54 | corps, second, sombre, detail, ivoire | 5 | non | pinces, antennes | — | 0.477 | Crustace | haute |
| Mouette charognarde | `mouette_charognarde` | `ReplicatedStorage/MonsterVisuals/mouette_charognarde` | 1 à 30 | 7.44 × 3 × 5.06 | corps, ivoire, detail, second, sombre | 5 | non | aucun | — | 0.809 | Volant | haute |
| Rat des cales | `rat_des_cales` | `ReplicatedStorage/MonsterVisuals/rat_des_cales` | 1 à 30 | 1.1 × 1.9 × 3.92 | corps, second, sombre, ivoire | 4 | non | queue | — | 0.456 | Quadrupede | haute |
| Lamproie des marées | `lamproie_des_marees` | `ReplicatedStorage/MonsterVisuals/lamproie_des_marees` | 1 à 30 | 2.93 × 3.2 × 5.16 | corps, second, detail, ivoire, sombre | 5 | non | nageoires | — | 0.453 | Serpentiforme | haute |
| Naufragé errant | `naufrage_errant` | `ReplicatedStorage/MonsterVisuals/naufrage_errant` | 1 à 30 | 3.42 × 5.2 × 1.81 | corps, second, sombre, detail, metal, bois | 6 | non | aucun | crochet | 0.444 | Bipede | haute |
| Rainette perlée | `rainette_perlee` | `ReplicatedStorage/MonsterVisuals/rainette_perlee` | 1 à 30 | 1.15 × 1.8 × 2.73 | corps, sombre, ivoire, second | 4 | non | aucun | — | 0.595 | Quadrupede | haute |
| Tamanoir des marées | `tamanoir_des_marees` | `ReplicatedStorage/MonsterVisuals/tamanoir_des_marees` | 1 à 30 | 5.29 × 3.3 × 13.29 | corps, sombre, ivoire, second, detail | 5 | non | queue | — | 0.504 | Quadrupede | haute |
| Brigand du phare | `brigand_du_phare` | `ReplicatedStorage/MonsterVisuals/brigand_du_phare` | 1 à 30 | 2.41 × 3.9 × 1.13 | corps, second, sombre, detail, bois, metal, or | 7 | non | aucun | lance | 0.642 | Bipede | haute |
| Perroquet des dunes | `perroquet_des_dunes` | `ReplicatedStorage/MonsterVisuals/perroquet_des_dunes` | 1 à 30 | 5.32 × 2.9 × 3.65 | corps, detail, sombre, second | 4 | non | ailes | — | 0.563 | Volant | haute |
| Harpie de sable | `harpie_de_sable` | `ReplicatedStorage/MonsterVisuals/harpie_de_sable` | 1 à 30 | 6.42 × 3.5 × 3.84 | corps, detail, sombre, second | 4 | non | ailes | — | 0.37 | Volant | haute |
| Ours brumeux | `ours_brumeux` | `ReplicatedStorage/MonsterVisuals/ours_brumeux` | 1 à 30 | 1.72 × 2.7 × 4.1 | corps, sombre, ivoire, second | 4 | non | aucun | — | 0.712 | Quadrupede | haute |
| Serpent côtier | `serpent_cotier` | `ReplicatedStorage/MonsterVisuals/serpent_cotier` | 1 à 30 | 2.74 × 3.4 × 4.83 | corps, second, detail, ivoire, sombre | 5 | non | nageoires | — | 0.606 | Serpentiforme | haute |
| Mangouste salée | `mangouste_salee` | `ReplicatedStorage/MonsterVisuals/mangouste_salee` | 1 à 30 | 1.52 × 2.7 × 3.62 | corps, sombre, second, ivoire | 4 | non | aucun | — | 0.316 | Quadrupede | haute |
| Ours de l'écume | `ours_de_l_ecume` | `ReplicatedStorage/MonsterVisuals/ours_de_l_ecume` | 1 à 30 | 2.18 × 2.5 × 2.67 | corps, second, sombre, detail, ivoire | 5 | non | aucun | — | 0.354 | Quadrupede | haute |
| Esprit des falaises | `esprit_des_falaises` | `ReplicatedStorage/MonsterVisuals/esprit_des_falaises` | 1 à 30 | 3.62 × 4.6 × 1.74 | corps, second, metal, detail, sombre | 5 | non | aucun | — | 0.801 | Flottant | haute |
| Scorpion des falaises | `scorpion_des_falaises` | `ReplicatedStorage/MonsterVisuals/scorpion_des_falaises` | 1 à 30 | 5.52 × 2.3 × 3.63 | second, corps, ivoire, sombre | 4 | non | pinces | — | 0.527 | Crustace | haute |
| Fantôme de l'écume | `fantome_de_l_ecume` | `ReplicatedStorage/MonsterVisuals/fantome_de_l_ecume` | 1 à 30 | 3.1 × 4.5 × 3.1 | corps, second, detail, sombre | 4 | non | aucun | — | 0.604 | Flottant | haute |
| Rainette du phare | `rainette_du_phare` | `ReplicatedStorage/MonsterVisuals/rainette_du_phare` | 1 à 30 | 2.45 × 2.9 × 3.01 | corps, sombre, detail, second, ivoire | 5 | non | aucun | — | 0.441 | Quadrupede | haute |
| Mucilage de l'écume | `mucilage_de_l_ecume` | `ReplicatedStorage/MonsterVisuals/mucilage_de_l_ecume` | 1 à 30 | 5.77 × 4.2 × 4.85 | corps, second, ivoire, sombre, detail | 5 | non | aucun | — | 0.559 | Amorphe | haute |
| Menhir des récifs | `menhir_des_recifs` | `ReplicatedStorage/MonsterVisuals/menhir_des_recifs` | 1 à 30 | 5.39 × 5.4 × 2.23 | detail, second, corps, ivoire | 4 | non | aucun | — | 0.79 | Massif | haute |
| Flamant des falaises | `flamant_des_falaises` | `ReplicatedStorage/MonsterVisuals/flamant_des_falaises` | 1 à 30 | 7.9 × 4.3 × 5.23 | corps, ivoire, detail, second, sombre | 5 | non | aucun | — | 0.587 | Volant | haute |
| Chat des marées | `chat_des_marees` | `ReplicatedStorage/MonsterVisuals/chat_des_marees` | 1 à 30 | 1.3 × 2.7 × 4.64 | corps, second, sombre, detail, ivoire | 5 | non | queue | — | 0.481 | Quadrupede | haute |
| Homard du phare | `homard_du_phare` | `ReplicatedStorage/MonsterVisuals/homard_du_phare` | 1 à 30 | 4.54 × 3.3 × 3.61 | corps, second, sombre, detail, ivoire | 5 | non | antennes | — | 0.503 | Hexapode | moyenne |
| Chasseur du phare | `chasseur_du_phare` | `ReplicatedStorage/MonsterVisuals/chasseur_du_phare` | 1 à 30 | 4.28 × 6.3 × 1.44 | corps, second, detail, sombre, or, metal, bois | 7 | non | aucun | epee | 0.55 | Bipede | haute |
| Lancier salé | `lancier_sale` | `ReplicatedStorage/MonsterVisuals/lancier_sale` | 1 à 30 | 3.1 × 4.8 × 1.54 | corps, second, detail, sombre, metal | 5 | non | aucun | — | 0.617 | Bipede | haute |
| Sorcière des dunes | `sorciere_des_dunes` | `ReplicatedStorage/MonsterVisuals/sorciere_des_dunes` | 1 à 30 | 2.28 × 3.8 × 1.32 | corps, second, detail, sombre, metal | 5 | non | aucun | — | 0.489 | Bipede | haute |
| Pie des marées | `pie_des_marees` | `ReplicatedStorage/MonsterVisuals/pie_des_marees` | 1 à 30 | 5.7 × 3.1 × 3.33 | corps, ivoire, detail, second, sombre | 5 | non | aucun | — | 0.549 | Volant | haute |
| Gardien des falaises | `gardien_des_falaises` | `ReplicatedStorage/MonsterVisuals/gardien_des_falaises` | 1 à 30 | 4.81 × 4.9 × 3 | second, corps, detail, ivoire | 4 | non | aucun | — | 0.697 | Massif | haute |
| Cerf du phare | `cerf_du_phare` | `ReplicatedStorage/MonsterVisuals/cerf_du_phare` | 1 à 30 | 1.52 × 2.7 × 3.62 | corps, second, sombre, ivoire | 4 | non | aucun | — | 0.53 | Quadrupede | haute |
| Singe des récifs | `singe_des_recifs` | `ReplicatedStorage/MonsterVisuals/singe_des_recifs` | 1 à 30 | 1.43 × 2.6 × 3.4 | corps, sombre, detail, second, ivoire | 5 | non | aucun | — | 0.704 | Quadrupede | haute |
| Serpent des marées | `serpent_des_marees` | `ReplicatedStorage/MonsterVisuals/serpent_des_marees` | 1 à 30 | 4.11 × 4.5 × 7.26 | corps, second, detail, ivoire, sombre | 5 | non | nageoires | — | 0.494 | Serpentiforme | haute |
| Vieux Crabe-Roi (boss) | `vieux_crabe_roi` | `ReplicatedStorage/MonsterVisuals/vieux_crabe_roi` | 1 à 30 | 24.42 × 9.4 × 16.29 | corps, second, sombre, ivoire, detail | 5 | non | pinces, antennes | — | 0.393 | Crustace | haute |

## Sillons de sel (région champs_de_sel, niveaux 21 à 50)

| Nom | Id | Chemin | Niveaux | l × h × L (studs) | Maillages (rôles) | Nb | Humanoid/Motor6D | Membres visibles | Arme tenue | Luminance | Morphotype | Confiance |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Épouvantail cendré | `epouvantail_cendre` | `ReplicatedStorage/MonsterVisuals/epouvantail_cendre` | 21 à 50 | 3.33 × 5.8 × 2.28 | corps, second, sombre, detail, bois, metal | 6 | non | aucun | faux | 0.455 | Bipede | haute |
| Loup des sillons | `loup_gris` | `ReplicatedStorage/MonsterVisuals/loup_gris` | 21 à 50 | 2.17 × 3.4 × 6.44 | corps, second, sombre, ivoire | 4 | non | queue | — | 0.487 | Quadrupede | haute |
| Héron de sel | `heron_de_sel` | `ReplicatedStorage/MonsterVisuals/heron_de_sel` | 21 à 50 | 7.19 × 5.6 × 5.4 | corps, ivoire, detail, second, sombre | 5 | non | échasses | — | 0.807 | Volant | basse |
| Saunier creux | `saunier_creux` | `ReplicatedStorage/MonsterVisuals/saunier_creux` | 21 à 50 | 3.63 × 5.4 × 1.74 | second, corps, detail, bois, sombre | 5 | non | aucun | rateau | 0.555 | Bipede | haute |
| Croûte vive | `croute_vive` | `ReplicatedStorage/MonsterVisuals/croute_vive` | 21 à 50 | 4.4 × 3.2 × 3.7 | corps, second, ivoire, sombre, detail | 5 | non | aucun | — | 0.848 | Amorphe | haute |
| Mulot meunier | `mulot_meunier` | `ReplicatedStorage/MonsterVisuals/mulot_meunier` | 21 à 50 | 1.28 × 2.2 × 4.55 | corps, second, sombre, ivoire | 4 | non | queue | — | 0.602 | Quadrupede | haute |
| Paon de cristal | `paon_de_cristal` | `ReplicatedStorage/MonsterVisuals/paon_de_cristal` | 21 à 50 | 6.08 × 3.2 × 3.66 | corps, ivoire, detail, second, sombre | 5 | non | aucun | — | 0.599 | Volant | haute |
| Marmotte blanche | `marmotte_blanche` | `ReplicatedStorage/MonsterVisuals/marmotte_blanche` | 21 à 50 | 1.3 × 2.3 × 3.09 | corps, sombre, ivoire, second | 4 | non | aucun | — | 0.523 | Quadrupede | haute |
| Pillard des salines | `pillard_des_salines` | `ReplicatedStorage/MonsterVisuals/pillard_des_salines` | 21 à 50 | 2.37 × 3.4 × 1.12 | corps, second, detail, sombre, or | 5 | non | aucun | sceptre | 0.391 | Bipede | haute |
| Tapir des digues | `tapir_des_digues` | `ReplicatedStorage/MonsterVisuals/tapir_des_digues` | 21 à 50 | 1.92 × 2.8 × 6.82 | corps, second, sombre, ivoire | 4 | non | queue | — | 0.746 | Quadrupede | haute |
| Murène des bassins | `murene_des_bassins` | `ReplicatedStorage/MonsterVisuals/murene_des_bassins` | 21 à 50 | 4.75 × 5.2 × 8.39 | corps, second, detail, ivoire, sombre | 5 | non | nageoires | — | 0.528 | Serpentiforme | haute |
| Gardien des bassins | `gardien_des_bassins` | `ReplicatedStorage/MonsterVisuals/gardien_des_bassins` | 21 à 50 | 7.04 × 7.9 × 4.39 | second, corps, detail, ivoire | 4 | non | aucun | — | 0.5 | Massif | haute |
| Prêtre des salines | `pretre_des_salines` | `ReplicatedStorage/MonsterVisuals/pretre_des_salines` | 21 à 50 | 2.97 × 4.1 × 0.96 | corps, second, detail, sombre, metal, or, bois | 7 | non | aucun | sceptre | 0.45 | Bipede | haute |
| Garde des moulins | `garde_des_moulins` | `ReplicatedStorage/MonsterVisuals/garde_des_moulins` | 21 à 50 | 3.43 × 4.9 × 1.98 | corps, second, detail, sombre, metal, bois | 6 | non | aucun | marteau | 0.598 | Bipede | haute |
| Écrevisse cristalline | `ecrevisse_cristalline` | `ReplicatedStorage/MonsterVisuals/ecrevisse_cristalline` | 21 à 50 | 5.04 × 2.1 × 3.31 | second, corps, ivoire, sombre | 4 | non | pinces | — | 0.536 | Crustace | haute |
| Statue des digues | `statue_des_digues` | `ReplicatedStorage/MonsterVisuals/statue_des_digues` | 21 à 50 | 4.19 × 4.7 × 1.67 | second, corps, detail, ivoire | 4 | non | aucun | — | 0.438 | Massif | haute |
| Grue rose | `grue_rose` | `ReplicatedStorage/MonsterVisuals/grue_rose` | 21 à 50 | 5.37 × 2.7 × 3.23 | corps, ivoire, detail, second, sombre | 5 | non | aucun | — | 0.61 | Volant | haute |
| Mouflon des bassins | `mouflon_des_bassins` | `ReplicatedStorage/MonsterVisuals/mouflon_des_bassins` | 21 à 50 | 1.8 × 3.1 × 4.27 | corps, sombre, second, detail, ivoire | 5 | non | aucun | — | 0.563 | Quadrupede | haute |
| Faucon des digues | `faucon_des_digues` | `ReplicatedStorage/MonsterVisuals/faucon_des_digues` | 21 à 50 | 9.01 × 4.1 × 5.56 | corps, detail, sombre, second | 4 | non | ailes | — | 0.398 | Volant | haute |
| Crapaud cristallin | `crapaud_cristallin` | `ReplicatedStorage/MonsterVisuals/crapaud_cristallin` | 21 à 50 | 1.35 × 2.4 × 4.02 | corps, sombre, ivoire, second | 4 | non | queue | — | 0.332 | Quadrupede | haute |
| Hérisson des digues | `herisson_des_digues` | `ReplicatedStorage/MonsterVisuals/herisson_des_digues` | 21 à 50 | 3.67 × 3.3 × 7.06 | corps, sombre, second, ivoire, detail | 5 | non | queue | — | 0.369 | Quadrupede | haute |
| Rainette cristalline | `rainette_cristalline` | `ReplicatedStorage/MonsterVisuals/rainette_cristalline` | 21 à 50 | 1.52 × 2.7 × 3.62 | corps, sombre, second, detail, ivoire | 5 | non | aucun | — | 0.475 | Quadrupede | haute |
| Hibou des moulins | `hibou_des_moulins` | `ReplicatedStorage/MonsterVisuals/hibou_des_moulins` | 21 à 50 | 8.76 × 4.4 × 5.27 | corps, ivoire, detail, second, sombre | 5 | non | aucun | — | 0.782 | Volant | haute |
| Chasseur des salines | `chasseur_des_salines` | `ReplicatedStorage/MonsterVisuals/chasseur_des_salines` | 21 à 50 | 2.76 × 3.5 × 1.31 | corps, second, detail, sombre, bois, ivoire, metal | 7 | non | aucun | marteau | 0.73 | Bipede | haute |
| Crabe des bassins | `crabe_des_bassins` | `ReplicatedStorage/MonsterVisuals/crabe_des_bassins` | 21 à 50 | 4.41 × 3.4 × 3.27 | second, corps, detail, ivoire, sombre | 5 | non | aucun | — | 0.671 | Hexapode | moyenne |
| Serpent des bassins | `serpent_des_bassins` | `ReplicatedStorage/MonsterVisuals/serpent_des_bassins` | 21 à 50 | 4.66 × 5.1 × 8.22 | corps, second, detail, ivoire, sombre | 5 | non | nageoires | — | 0.69 | Serpentiforme | haute |
| Limon des salines | `limon_des_salines` | `ReplicatedStorage/MonsterVisuals/limon_des_salines` | 21 à 50 | 4.23 × 2.7 × 3.89 | corps, second, ivoire, detail, sombre | 5 | non | tentacules | — | 0.609 | Amorphe | haute |
| Fantôme blanc | `fantome_blanc` | `ReplicatedStorage/MonsterVisuals/fantome_blanc` | 21 à 50 | 2.17 × 3 × 1.11 | corps, second, detail, sombre | 4 | non | aucun | — | 0.42 | Flottant | haute |
| Corbeau des moulins | `corbeau_des_moulins` | `ReplicatedStorage/MonsterVisuals/corbeau_des_moulins` | 21 à 50 | 8.18 × 4.3 × 4.78 | corps, ivoire, detail, second, sombre | 5 | non | aucun | — | 0.528 | Volant | haute |
| Feu follet de sel | `feu_follet_de_sel` | `ReplicatedStorage/MonsterVisuals/feu_follet_de_sel` | 21 à 50 | 2.65 × 4.1 × 2.53 | second, corps, detail, sombre | 4 | non | aucun | — | 0.664 | Flottant | haute |
| Meunier Fendu (boss) | `meunier_fendu` | `ReplicatedStorage/MonsterVisuals/meunier_fendu` | 21 à 50 | 9.21 × 10.4 × 4.66 | second, corps, detail, ivoire | 4 | non | ailes | — | 0.5 | Massif | haute |

## Futaies grises (région sylve_grise, niveaux 40 à 69)

| Nom | Id | Chemin | Niveaux | l × h × L (studs) | Maillages (rôles) | Nb | Humanoid/Motor6D | Membres visibles | Arme tenue | Luminance | Morphotype | Confiance |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Sanglier cuirassé | `sanglier_cuirasse` | `ReplicatedStorage/MonsterVisuals/sanglier_cuirasse` | 40 à 69 | 2.36 × 3.6 × 5.63 | corps, second, sombre, ivoire | 4 | non | aucun | — | 0.399 | Quadrupede | haute |
| Araignée de bruine | `araignee_de_bruine` | `ReplicatedStorage/MonsterVisuals/araignee_de_bruine` | 40 à 69 | 6.8 × 2.8 × 4.94 | second, detail, corps | 3 | non | mandibules, huit pattes | — | 0.668 | Octopode | haute |
| Cerf-spectre | `cerf_spectre` | `ReplicatedStorage/MonsterVisuals/cerf_spectre` | 40 à 69 | 3.53 × 5.6 × 4.54 | corps, sombre, second, detail, ivoire | 5 | non | aucun | — | 0.634 | Quadrupede | haute |
| Souche marcheuse | `souche_marcheuse` | `ReplicatedStorage/MonsterVisuals/souche_marcheuse` | 40 à 69 | 6.39 × 5.4 × 3.26 | corps, second, detail | 3 | non | aucun | — | 0.436 | Massif | haute |
| Chouette grise | `chouette_grise` | `ReplicatedStorage/MonsterVisuals/chouette_grise` | 40 à 69 | 6.77 × 3.4 × 4.6 | corps, ivoire, detail, second, sombre | 5 | non | aucun | — | 0.611 | Volant | haute |
| Spore errante | `spore_errante` | `ReplicatedStorage/MonsterVisuals/spore_errante` | 40 à 69 | 2.58 × 3.8 × 2.11 | corps, second, detail, ivoire, sombre | 5 | non | aucun | — | 0.644 | Flottant | haute |
| Mage des brumes | `mage_des_brumes` | `ReplicatedStorage/MonsterVisuals/mage_des_brumes` | 40 à 69 | 3 × 5 × 1.64 | corps, second, detail, sombre | 4 | non | aucun | — | 0.561 | Bipede | haute |
| Chauve-souris des racines | `chauve_souris_des_racines` | `ReplicatedStorage/MonsterVisuals/chauve_souris_des_racines` | 40 à 69 | 4.37 × 2.3 × 2.89 | corps, ivoire, detail, second, sombre | 5 | non | aucun | — | 0.709 | Volant | haute |
| Ermite de la sylve | `ermite_de_la_sylve` | `ReplicatedStorage/MonsterVisuals/ermite_de_la_sylve` | 40 à 69 | 1.97 × 3.4 × 1.36 | corps, second, sombre, detail, bois, metal | 6 | non | aucun | epee | 0.441 | Bipede | haute |
| Héron de la sylve | `heron_de_la_sylve` | `ReplicatedStorage/MonsterVisuals/heron_de_la_sylve` | 40 à 69 | 4.25 × 2.4 × 2.55 | corps, detail, sombre, ivoire, second | 5 | non | ailes | — | 0.472 | Volant | haute |
| Ours des fougères | `ours_des_fougeres` | `ReplicatedStorage/MonsterVisuals/ours_des_fougeres` | 40 à 69 | 1.26 × 2.3 × 3.01 | corps, sombre, detail, second, ivoire | 5 | non | aucun | — | 0.432 | Quadrupede | haute |
| Anguille des clairières | `anguille_des_clairieres` | `ReplicatedStorage/MonsterVisuals/anguille_des_clairieres` | 40 à 69 | 3.02 × 4 × 6.94 | corps, second, detail, ivoire, sombre | 5 | non | aucun | — | 0.512 | Serpentiforme | haute |
| Bûcheron moussu | `bucheron_moussu` | `ReplicatedStorage/MonsterVisuals/bucheron_moussu` | 40 à 69 | 3.48 × 5.8 × 2.02 | corps, second, detail, sombre, metal | 5 | non | aucun | — | 0.782 | Bipede | haute |
| Panthère des chênes | `panthere_des_chenes` | `ReplicatedStorage/MonsterVisuals/panthere_des_chenes` | 40 à 69 | 2.09 × 2.4 × 3.37 | corps, second, sombre, ivoire | 4 | non | queue | — | 0.553 | Quadrupede | haute |
| Coléoptère des fougères | `coleoptere_des_fougeres` | `ReplicatedStorage/MonsterVisuals/coleoptere_des_fougeres` | 40 à 69 | 4.13 × 3 × 2.93 | second, corps, detail, ivoire, sombre | 5 | non | aucun | — | 0.691 | Hexapode | moyenne |
| Colosse des chênes | `colosse_des_chenes` | `ReplicatedStorage/MonsterVisuals/colosse_des_chenes` | 40 à 69 | 6.32 × 7.1 × 2.53 | second, corps, detail, ivoire | 4 | non | aucun | — | 0.738 | Massif | haute |
| Spectre-lanterne des clairières | `spectre_lanterne_des_clairieres` | `ReplicatedStorage/MonsterVisuals/spectre_lanterne_des_clairieres` | 40 à 69 | 2.37 × 3.9 × 2.36 | second, corps, metal, detail, sombre | 5 | non | aucun | — | 0.63 | Flottant | haute |
| Corbeau des chênes | `corbeau_des_chenes` | `ReplicatedStorage/MonsterVisuals/corbeau_des_chenes` | 40 à 69 | 4.78 × 2.6 × 2.79 | corps, ivoire, detail, second, sombre | 5 | non | aucun | — | 0.479 | Volant | haute |
| Yack moussu | `yack_moussu` | `ReplicatedStorage/MonsterVisuals/yack_moussu` | 40 à 69 | 2.15 × 3.5 × 5.11 | corps, sombre, detail, second, ivoire | 5 | non | aucun | — | 0.551 | Quadrupede | haute |
| Antilope des chênes | `antilope_des_chenes` | `ReplicatedStorage/MonsterVisuals/antilope_des_chenes` | 40 à 69 | 1.98 × 3.1 × 4.7 | corps, sombre, ivoire, second | 4 | non | aucun | — | 0.331 | Quadrupede | haute |
| Chacal des fougères | `chacal_des_fougeres` | `ReplicatedStorage/MonsterVisuals/chacal_des_fougeres` | 40 à 69 | 1.86 × 3.3 × 5.53 | corps, sombre, ivoire, second | 4 | non | queue | — | 0.33 | Quadrupede | haute |
| Taureau des racines | `taureau_des_racines` | `ReplicatedStorage/MonsterVisuals/taureau_des_racines` | 40 à 69 | 3.68 × 2.3 × 9.27 | corps, sombre, ivoire, second, detail | 5 | non | queue | — | 0.601 | Quadrupede | haute |
| Pangolin enchanté | `pangolin_enchante` | `ReplicatedStorage/MonsterVisuals/pangolin_enchante` | 40 à 69 | 2.53 × 2.9 × 4.08 | corps, second, sombre, ivoire | 4 | non | queue | — | 0.473 | Quadrupede | haute |
| Spadassin sylvestre | `spadassin_sylvestre` | `ReplicatedStorage/MonsterVisuals/spadassin_sylvestre` | 40 à 69 | 5.4 × 5.3 × 2.15 | corps, second, detail, sombre, bois, ivoire, metal | 7 | non | aucun | epee | 0.495 | Bipede | haute |
| Homard moussu | `homard_moussu` | `ReplicatedStorage/MonsterVisuals/homard_moussu` | 40 à 69 | 8.73 × 3.3 × 5.93 | corps, second, detail, ivoire, sombre | 5 | non | pinces, mandibules | — | 0.722 | Crustace | haute |
| Nécromant des clairières | `necromant_des_clairieres` | `ReplicatedStorage/MonsterVisuals/necromant_des_clairieres` | 40 à 69 | 2.73 × 4.7 × 1.88 | corps, second, sombre, detail, bois, metal | 6 | non | aucun | epee | 0.479 | Bipede | haute |
| Gargouille des chênes | `gargouille_des_chenes` | `ReplicatedStorage/MonsterVisuals/gargouille_des_chenes` | 40 à 69 | 7.19 × 7.2 × 2.87 | detail, second, corps, ivoire | 4 | non | aucun | — | 0.648 | Massif | haute |
| Mouette murmurante | `mouette_murmurante` | `ReplicatedStorage/MonsterVisuals/mouette_murmurante` | 40 à 69 | 7.72 × 4.2 × 5.11 | corps, ivoire, detail, second, sombre | 5 | non | aucun | — | 0.564 | Volant | haute |
| Spectre enchanté | `spectre_enchante` | `ReplicatedStorage/MonsterVisuals/spectre_enchante` | 40 à 69 | 1.94 × 3 × 0.78 | corps, second, detail, sombre | 4 | non | aucun | — | 0.612 | Flottant | haute |
| Slime des clairières | `slime_des_clairieres` | `ReplicatedStorage/MonsterVisuals/slime_des_clairieres` | 40 à 69 | 3.3 × 2.4 × 2.77 | corps, second, ivoire, detail, sombre | 5 | non | aucun | — | 0.502 | Amorphe | haute |
| Murène des sous-bois | `murene_des_sous_bois` | `ReplicatedStorage/MonsterVisuals/murene_des_sous_bois` | 40 à 69 | 2.61 × 3.6 × 5.1 | corps, second, ivoire, sombre | 4 | non | aucun | — | 0.75 | Serpentiforme | haute |
| Cerf Blanc des Brumes (boss) | `cerf_blanc_des_brumes` | `ReplicatedStorage/MonsterVisuals/cerf_blanc_des_brumes` | 40 à 69 | 7.85 × 10.1 × 7.04 | corps, sombre, second, detail, or, ivoire | 6 | non | aucun | — | 0.761 | Quadrupede | haute |

## Tourbières noires (région brume_noire, niveaux 60 à 89)

| Nom | Id | Chemin | Niveaux | l × h × L (studs) | Maillages (rôles) | Nb | Humanoid/Motor6D | Membres visibles | Arme tenue | Luminance | Morphotype | Confiance |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Crapaud de tourbe | `crapaud_de_tourbe` | `ReplicatedStorage/MonsterVisuals/crapaud_de_tourbe` | 60 à 89 | 7.28 × 3.2 × 5.79 | corps, second, ivoire, sombre, detail | 5 | non | pattes | — | 0.484 | Amorphe | basse |
| Noyé | `noye` | `ReplicatedStorage/MonsterVisuals/noye` | 60 à 89 | 3.55 × 5.4 × 1.87 | corps, second, sombre, detail | 4 | non | aucun | — | 0.428 | Bipede | haute |
| Feu-follet | `feu_follet` | `ReplicatedStorage/MonsterVisuals/feu_follet` | 60 à 89 | 2.5 × 3.4 × 1.77 | corps, second, detail, sombre | 4 | non | aucun | — | 0.808 | Flottant | haute |
| Sangsue géante | `sangsue_geante` | `ReplicatedStorage/MonsterVisuals/sangsue_geante` | 60 à 89 | 2.66 × 3 × 5.21 | corps, second, detail, ivoire, sombre | 5 | non | aucun | — | 0.316 | Serpentiforme | haute |
| Libellule des vases | `libellule_des_vases` | `ReplicatedStorage/MonsterVisuals/libellule_des_vases` | 60 à 89 | 5.39 × 3 × 4.34 | detail, sombre, corps, second | 4 | non | ailes, dard | — | 0.529 | Volant | haute |
| Tortue de fange | `tortue_de_fange` | `ReplicatedStorage/MonsterVisuals/tortue_de_fange` | 60 à 89 | 4.97 × 3.4 × 4.69 | second, corps, ivoire, sombre, detail | 5 | non | aucun | — | 0.466 | Hexapode | basse |
| Héron pâle | `heron_pale` | `ReplicatedStorage/MonsterVisuals/heron_pale` | 60 à 89 | 8.76 × 4.4 × 5.11 | corps, ivoire, detail, second, sombre | 5 | non | aucun | — | 0.878 | Volant | haute |
| Esprit pâle | `esprit_pale` | `ReplicatedStorage/MonsterVisuals/esprit_pale` | 60 à 89 | 2.96 × 4.8 × 2.96 | second, corps, detail, sombre | 4 | non | aucun | — | 0.828 | Flottant | haute |
| Lémur des marécages | `lemur_des_marecages` | `ReplicatedStorage/MonsterVisuals/lemur_des_marecages` | 60 à 89 | 1.03 × 2.1 × 3.61 | corps, second, sombre, detail, ivoire | 5 | non | queue | — | 0.409 | Quadrupede | haute |
| Lancier égaré | `lancier_egare` | `ReplicatedStorage/MonsterVisuals/lancier_egare` | 60 à 89 | 3.29 × 5 × 1.57 | corps, second, sombre, detail, metal | 5 | non | aucun | — | 0.317 | Bipede | haute |
| Papillon des lanternes | `papillon_des_lanternes` | `ReplicatedStorage/MonsterVisuals/papillon_des_lanternes` | 60 à 89 | 7.96 × 4 × 4.79 | corps, ivoire, detail, second, sombre | 5 | non | aucun | — | 0.703 | Volant | haute |
| Antilope des tourbières | `antilope_des_tourbieres` | `ReplicatedStorage/MonsterVisuals/antilope_des_tourbieres` | 60 à 89 | 1.81 × 3.3 × 4.31 | corps, sombre, detail, second, ivoire | 5 | non | aucun | — | 0.701 | Quadrupede | haute |
| Lancier fantomatique | `lancier_fantomatique` | `ReplicatedStorage/MonsterVisuals/lancier_fantomatique` | 60 à 89 | 2.2 × 4.2 × 1.57 | corps, second, sombre, detail, bois, metal, or | 7 | non | aucun | lance | 0.376 | Bipede | haute |
| Chèvre égarée | `chevre_egaree` | `ReplicatedStorage/MonsterVisuals/chevre_egaree` | 60 à 89 | 1.41 × 2.5 × 3.36 | corps, sombre, second, detail, ivoire | 5 | non | aucun | — | 0.309 | Quadrupede | haute |
| Coléoptère des joncs | `coleoptere_des_joncs` | `ReplicatedStorage/MonsterVisuals/coleoptere_des_joncs` | 60 à 89 | 5.23 × 3.8 × 3.71 | second, corps, detail, ivoire, sombre | 5 | non | aucun | — | 0.709 | Hexapode | moyenne |
| Renard luisant | `renard_luisant` | `ReplicatedStorage/MonsterVisuals/renard_luisant` | 60 à 89 | 1.83 × 2.1 × 2.25 | corps, second, sombre, ivoire | 4 | non | aucun | — | 0.522 | Quadrupede | haute |
| Basilic des brumes | `basilic_des_brumes` | `ReplicatedStorage/MonsterVisuals/basilic_des_brumes` | 60 à 89 | 4.48 × 4.9 × 7.9 | corps, second, detail, ivoire, sombre | 5 | non | nageoires | — | 0.675 | Serpentiforme | haute |
| Chevalier luisant | `chevalier_luisant` | `ReplicatedStorage/MonsterVisuals/chevalier_luisant` | 60 à 89 | 2.78 × 4.5 × 0.99 | corps, second, detail, sombre, bois, metal, or | 7 | non | aucun | lance | 0.47 | Bipede | haute |
| Paon des tourbières | `paon_des_tourbieres` | `ReplicatedStorage/MonsterVisuals/paon_des_tourbieres` | 60 à 89 | 6.33 × 3.3 × 3.91 | corps, detail, sombre, second | 4 | non | ailes | — | 0.39 | Volant | haute |
| Chacal des brumes | `chacal_des_brumes` | `ReplicatedStorage/MonsterVisuals/chacal_des_brumes` | 60 à 89 | 1.78 × 2.6 × 6.33 | corps, second, sombre, detail, ivoire | 5 | non | queue | — | 0.756 | Quadrupede | haute |
| Revenant égaré | `revenant_egare` | `ReplicatedStorage/MonsterVisuals/revenant_egare` | 60 à 89 | 4.04 × 5.2 × 4.02 | second, corps, metal, detail, sombre | 5 | non | aucun | — | 0.474 | Flottant | haute |
| Mille-pattes fantomatique | `mille_pattes_fantomatique` | `ReplicatedStorage/MonsterVisuals/mille_pattes_fantomatique` | 60 à 89 | 5.67 × 2.9 × 3.92 | second, corps, ivoire, sombre | 4 | non | aucun | — | 0.58 | Hexapode | moyenne |
| Cigogne des joncs | `cigogne_des_joncs` | `ReplicatedStorage/MonsterVisuals/cigogne_des_joncs` | 60 à 89 | 5.88 × 3.2 × 3.44 | corps, ivoire, detail, second, sombre | 5 | non | aucun | — | 0.693 | Volant | haute |
| Colosse égaré | `colosse_egare` | `ReplicatedStorage/MonsterVisuals/colosse_egare` | 60 à 89 | 5.17 × 5.8 × 2.07 | second, corps, detail, ivoire | 4 | non | aucun | — | 0.73 | Massif | haute |
| Libellule pâle | `libellule_pale` | `ReplicatedStorage/MonsterVisuals/libellule_pale` | 60 à 89 | 7.03 × 3.7 × 4.11 | corps, ivoire, detail, second, sombre | 5 | non | aucun | — | 0.847 | Volant | haute |
| Naga nocturne | `naga_nocturne` | `ReplicatedStorage/MonsterVisuals/naga_nocturne` | 60 à 89 | 2.47 × 3.4 × 4.81 | corps, second, ivoire, sombre | 4 | non | aucun | — | 0.399 | Serpentiforme | haute |
| Lémur des tourbières | `lemur_des_tourbieres` | `ReplicatedStorage/MonsterVisuals/lemur_des_tourbieres` | 60 à 89 | 1.32 × 2.4 × 3.14 | corps, sombre, detail, second, ivoire | 5 | non | aucun | — | 0.465 | Quadrupede | haute |
| Cerf des nénuphars | `cerf_des_nenuphars` | `ReplicatedStorage/MonsterVisuals/cerf_des_nenuphars` | 60 à 89 | 2.18 × 2.5 × 2.67 | corps, second, sombre, detail, ivoire | 5 | non | aucun | — | 0.576 | Quadrupede | haute |
| Gelée pâle | `gelee_pale` | `ReplicatedStorage/MonsterVisuals/gelee_pale` | 60 à 89 | 3.54 × 2.5 × 3.02 | corps, second, ivoire, sombre, detail | 5 | non | aucun | — | 0.71 | Amorphe | haute |
| Bûcheron des nénuphars | `bucheron_des_nenuphars` | `ReplicatedStorage/MonsterVisuals/bucheron_des_nenuphars` | 60 à 89 | 3.75 × 5.7 × 1.56 | corps, second, detail, sombre, metal | 5 | non | aucun | — | 0.744 | Bipede | haute |
| Éboulis du bourbier | `eboulis_du_bourbier` | `ReplicatedStorage/MonsterVisuals/eboulis_du_bourbier` | 60 à 89 | 4.93 × 5.7 × 2.04 | second, corps, detail, ivoire, bois, metal, or | 7 | non | aucun | lance | 0.522 | Massif | haute |
| Tapir fantomatique | `tapir_fantomatique` | `ReplicatedStorage/MonsterVisuals/tapir_fantomatique` | 60 à 89 | 1.83 × 2.1 × 2.25 | corps, sombre, second, detail, ivoire | 5 | non | aucun | — | 0.691 | Quadrupede | haute |
| Mère des Noyés (boss) | `mere_des_noyes` | `ReplicatedStorage/MonsterVisuals/mere_des_noyes` | 60 à 89 | 8.01 × 9.7 × 7.69 | corps, second, metal, detail, sombre | 5 | non | tentacules | — | 0.394 | Flottant | haute |

## Fosses du Col (région col_noir, niveaux 80 à 109)

| Nom | Id | Chemin | Niveaux | l × h × L (studs) | Maillages (rôles) | Nb | Humanoid/Motor6D | Membres visibles | Arme tenue | Luminance | Morphotype | Confiance |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Gobelin mineur | `gobelin_mineur` | `ReplicatedStorage/MonsterVisuals/gobelin_mineur` | 80 à 109 | 3.41 × 3.8 × 1.71 | corps, second, ivoire, sombre, metal, bois, detail | 7 | non | aucun | pioche | 0.505 | Bipede | haute |
| Golem de schiste | `golem_de_schiste` | `ReplicatedStorage/MonsterVisuals/golem_de_schiste` | 80 à 109 | 6.28 × 6.4 × 3.91 | second, corps, detail, ivoire | 4 | non | aucun | — | 0.354 | Massif | haute |
| Chauve-souris de fosse | `chauve_souris_de_fosse` | `ReplicatedStorage/MonsterVisuals/chauve_souris_de_fosse` | 80 à 109 | 5.32 × 3 × 3.3 | corps, detail, sombre, second, ivoire | 5 | non | ailes | — | 0.296 | Volant | haute |
| Scolopendre de veine | `scolopendre_de_veine` | `ReplicatedStorage/MonsterVisuals/scolopendre_de_veine` | 80 à 109 | 2.39 × 2.6 × 3.75 | corps, second, sombre, ivoire, detail | 5 | non | pattes, mandibules | — | 0.426 | Serpentiforme | basse |
| Bouquetin ferreux | `bouquetin_ferreux` | `ReplicatedStorage/MonsterVisuals/bouquetin_ferreux` | 80 à 109 | 2.43 × 4.2 × 5.79 | corps, sombre, ivoire, second | 4 | non | aucun | — | 0.453 | Quadrupede | haute |
| Cloporte de minerai | `cloporte_de_minerai` | `ReplicatedStorage/MonsterVisuals/cloporte_de_minerai` | 80 à 109 | 3.94 × 2.6 × 2.99 | corps, second, sombre, detail, ivoire | 5 | non | antennes | — | 0.363 | Hexapode | moyenne |
| Yack blanc | `yack_blanc` | `ReplicatedStorage/MonsterVisuals/yack_blanc` | 80 à 109 | 2.66 × 4.6 × 6.34 | corps, sombre, second, ivoire | 4 | non | aucun | — | 0.827 | Quadrupede | haute |
| Tamanoir alpin | `tamanoir_alpin` | `ReplicatedStorage/MonsterVisuals/tamanoir_alpin` | 80 à 109 | 1.76 × 3.2 × 4.19 | corps, sombre, detail, second, ivoire | 5 | non | aucun | — | 0.447 | Quadrupede | haute |
| Rat des pics | `rat_des_pics` | `ReplicatedStorage/MonsterVisuals/rat_des_pics` | 80 à 109 | 1.31 × 2 × 3.9 | corps, sombre, second, ivoire | 4 | non | queue | — | 0.512 | Quadrupede | haute |
| Homard des gorges | `homard_des_gorges` | `ReplicatedStorage/MonsterVisuals/homard_des_gorges` | 80 à 109 | 8.02 × 3.9 × 6.44 | second, corps, detail, ivoire, sombre | 5 | non | mandibules | — | 0.697 | Hexapode | moyenne |
| Couleuvre de granit | `couleuvre_de_granit` | `ReplicatedStorage/MonsterVisuals/couleuvre_de_granit` | 80 à 109 | 4.79 × 5.4 × 9.37 | corps, second, detail, ivoire, sombre | 5 | non | aucun | — | 0.786 | Serpentiforme | haute |
| Python de givre | `python_de_givre` | `ReplicatedStorage/MonsterVisuals/python_de_givre` | 80 à 109 | 4.66 × 5.1 × 8.21 | corps, second, ivoire, sombre | 4 | non | nageoires | — | 0.705 | Serpentiforme | haute |
| Phénix de granit | `phenix_de_granit` | `ReplicatedStorage/MonsterVisuals/phenix_de_granit` | 80 à 109 | 7.8 × 4.4 × 4.67 | corps, detail, sombre, second | 4 | non | ailes | — | 0.412 | Volant | haute |
| Lémur des éboulis | `lemur_des_eboulis` | `ReplicatedStorage/MonsterVisuals/lemur_des_eboulis` | 80 à 109 | 1.26 × 2.3 × 3.01 | corps, second, sombre, detail, ivoire | 5 | non | aucun | — | 0.387 | Quadrupede | haute |
| Mucilage de granit | `mucilage_de_granit` | `ReplicatedStorage/MonsterVisuals/mucilage_de_granit` | 80 à 109 | 5.53 × 2.6 × 4.71 | corps, second, ivoire, detail, sombre | 5 | non | aucun | — | 0.499 | Amorphe | haute |
| Héron des cimes | `heron_des_cimes` | `ReplicatedStorage/MonsterVisuals/heron_des_cimes` | 80 à 109 | 5.33 × 2.9 × 3.11 | corps, ivoire, detail, second, sombre | 5 | non | aucun | — | 0.644 | Volant | haute |
| Pillard des crêtes | `pillard_des_cretes` | `ReplicatedStorage/MonsterVisuals/pillard_des_cretes` | 80 à 109 | 3.21 × 5.6 × 1.09 | corps, second, detail, sombre, metal, bois | 6 | non | aucun | epee | 0.495 | Bipede | haute |
| Nécromant des glaciers | `necromant_des_glaciers` | `ReplicatedStorage/MonsterVisuals/necromant_des_glaciers` | 80 à 109 | 5.6 × 5.5 × 2.23 | corps, second, sombre, detail, bois, ivoire | 6 | non | aucun | — | 0.701 | Bipede | haute |
| Colosse des gorges | `colosse_des_gorges` | `ReplicatedStorage/MonsterVisuals/colosse_des_gorges` | 80 à 109 | 5.09 × 5.1 × 2.04 | second, corps, detail, ivoire | 4 | non | aucun | — | 0.645 | Massif | haute |
| Loup des cimes | `loup_des_cimes` | `ReplicatedStorage/MonsterVisuals/loup_des_cimes` | 80 à 109 | 1.69 × 3 × 5.03 | corps, sombre, second, ivoire | 4 | non | queue | — | 0.679 | Quadrupede | haute |
| Fantôme du vent | `fantome_du_vent` | `ReplicatedStorage/MonsterVisuals/fantome_du_vent` | 80 à 109 | 2.87 × 4.2 × 1.9 | corps, second, metal, detail, sombre | 5 | non | aucun | — | 0.601 | Flottant | haute |
| Grenouille alpine | `grenouille_alpine` | `ReplicatedStorage/MonsterVisuals/grenouille_alpine` | 80 à 109 | 1.92 × 3.5 × 4.58 | corps, sombre, detail, second, ivoire | 5 | non | aucun | — | 0.615 | Quadrupede | haute |
| Rat des glaciers | `rat_des_glaciers` | `ReplicatedStorage/MonsterVisuals/rat_des_glaciers` | 80 à 109 | 2.18 × 2.5 × 2.67 | corps, sombre, second, ivoire | 4 | non | aucun | — | 0.731 | Quadrupede | haute |
| Pangolin des gorges | `pangolin_des_gorges` | `ReplicatedStorage/MonsterVisuals/pangolin_des_gorges` | 80 à 109 | 3.68 × 2.3 × 9.26 | corps, sombre, ivoire, second, detail | 5 | non | queue | — | 0.33 | Quadrupede | haute |
| Chauve-souris des gorges | `chauve_souris_des_gorges` | `ReplicatedStorage/MonsterVisuals/chauve_souris_des_gorges` | 80 à 109 | 5.56 × 2.9 × 3.33 | corps, detail, sombre, ivoire, second | 5 | non | ailes | — | 0.595 | Volant | haute |
| Revenant alpin | `revenant_alpin` | `ReplicatedStorage/MonsterVisuals/revenant_alpin` | 80 à 109 | 2.29 × 3.8 × 1.26 | corps, second, metal, detail, sombre | 5 | non | aucun | — | 0.584 | Flottant | haute |
| Mangouste des neiges | `mangouste_des_neiges` | `ReplicatedStorage/MonsterVisuals/mangouste_des_neiges` | 80 à 109 | 3.44 × 3 × 8.66 | corps, sombre, ivoire, second, detail | 5 | non | queue | — | 0.777 | Quadrupede | haute |
| Prophète des cimes | `prophete_des_cimes` | `ReplicatedStorage/MonsterVisuals/prophete_des_cimes` | 80 à 109 | 2.65 × 4.1 × 1.32 | corps, second, detail, sombre, metal | 5 | non | aucun | — | 0.452 | Bipede | haute |
| Tortue-tank des éboulis | `tortue_tank_des_eboulis` | `ReplicatedStorage/MonsterVisuals/tortue_tank_des_eboulis` | 80 à 109 | 4.58 × 2.5 × 3.93 | corps, second, sombre, detail, ivoire | 5 | non | antennes | — | 0.642 | Hexapode | moyenne |
| Éboulis du col | `eboulis_du_col` | `ReplicatedStorage/MonsterVisuals/eboulis_du_col` | 80 à 109 | 4.42 × 4.5 × 2.75 | second, corps, detail, ivoire | 4 | non | aucun | — | 0.666 | Massif | haute |
| Garde de givre | `garde_de_givre` | `ReplicatedStorage/MonsterVisuals/garde_de_givre` | 80 à 109 | 2.82 × 4.7 × 1.64 | corps, second, detail, sombre, metal | 5 | non | aucun | — | 0.489 | Bipede | haute |
| Vautour alpin | `vautour_alpin` | `ReplicatedStorage/MonsterVisuals/vautour_alpin` | 80 à 109 | 5.51 × 3 × 3.22 | corps, ivoire, detail, second, sombre | 5 | non | aucun | — | 0.782 | Volant | haute |
| Contremaître de Fer (boss) | `contremaitre_de_fer` | `ReplicatedStorage/MonsterVisuals/contremaitre_de_fer` | 80 à 109 | 7.97 × 11.5 × 4.18 | second, corps, detail, or, metal, ivoire, bois | 7 | non | aucun | marteau | 0.47 | Massif | haute |
| Matriarche des galeries (boss) | `matriarche_des_galeries` | `ReplicatedStorage/MonsterVisuals/matriarche_des_galeries` | 80 à 109 | 13.28 × 7.6 × 8.23 | corps, detail, sombre, ivoire, second | 5 | non | ailes | — | 0.3 | Volant | haute |

## Dunes de verre (région sablerune, niveaux 105 à 134)

| Nom | Id | Chemin | Niveaux | l × h × L (studs) | Maillages (rôles) | Nb | Humanoid/Motor6D | Membres visibles | Arme tenue | Luminance | Morphotype | Confiance |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Scorpion de verre | `scorpion_de_verre` | `ReplicatedStorage/MonsterVisuals/scorpion_de_verre` | 105 à 134 | 5.81 × 3.2 × 4.76 | second, corps, detail, ivoire, sombre | 5 | non | pinces, dard | — | 0.787 | Octopode | moyenne |
| Momie de sel | `momie_de_sel` | `ReplicatedStorage/MonsterVisuals/momie_de_sel` | 105 à 134 | 3.74 × 5.6 × 1.97 | corps, second, ivoire, detail, sombre | 5 | non | aucun | — | 0.729 | Bipede | haute |
| Ver des dunes | `ver_des_dunes` | `ReplicatedStorage/MonsterVisuals/ver_des_dunes` | 105 à 134 | 3.93 × 5.2 × 9.02 | corps, second, detail, ivoire, sombre | 5 | non | aucun | — | 0.62 | Serpentiforme | haute |
| Chacal vitreux | `chacal_vitreux` | `ReplicatedStorage/MonsterVisuals/chacal_vitreux` | 105 à 134 | 1.87 × 3.4 × 5.55 | corps, sombre, detail, second, ivoire | 5 | non | queue | — | 0.569 | Quadrupede | haute |
| Vautour des ruines | `vautour_des_ruines` | `ReplicatedStorage/MonsterVisuals/vautour_des_ruines` | 105 à 134 | 9.75 × 4.2 × 6.34 | corps, ivoire, detail, second, sombre | 5 | non | aucun | — | 0.55 | Volant | haute |
| Mirage | `mirage` | `ReplicatedStorage/MonsterVisuals/mirage` | 105 à 134 | 4.65 × 5 × 3.89 | second, corps, detail, sombre | 4 | non | aucun | — | 0.817 | Flottant | haute |
| Renard flamboyant | `renard_flamboyant` | `ReplicatedStorage/MonsterVisuals/renard_flamboyant` | 105 à 134 | 1.59 × 2.6 × 4.74 | corps, sombre, second, detail, ivoire | 5 | non | queue | — | 0.481 | Quadrupede | haute |
| Gardien des dunes | `gardien_des_dunes` | `ReplicatedStorage/MonsterVisuals/gardien_des_dunes` | 105 à 134 | 6.97 × 7.1 × 4.25 | second, corps, detail, ivoire | 4 | non | aucun | — | 0.671 | Massif | haute |
| Singe runique | `singe_runique` | `ReplicatedStorage/MonsterVisuals/singe_runique` | 105 à 134 | 2.21 × 3.6 × 5.25 | corps, sombre, second, detail, ivoire | 5 | non | aucun | — | 0.576 | Quadrupede | haute |
| Antilope de l'ergs | `antilope_de_l_ergs` | `ReplicatedStorage/MonsterVisuals/antilope_de_l_ergs` | 105 à 134 | 1.34 × 2.1 × 3.98 | corps, second, sombre, ivoire | 4 | non | queue | — | 0.791 | Quadrupede | haute |
| Cerf des tombes | `cerf_des_tombes` | `ReplicatedStorage/MonsterVisuals/cerf_des_tombes` | 105 à 134 | 1.74 × 3.1 × 6.18 | corps, second, sombre, ivoire | 4 | non | queue | — | 0.395 | Quadrupede | haute |
| Corbeau des sables | `corbeau_des_sables` | `ReplicatedStorage/MonsterVisuals/corbeau_des_sables` | 105 à 134 | 7.35 × 4 × 4.29 | corps, ivoire, detail, second, sombre | 5 | non | aucun | — | 0.578 | Volant | haute |
| Naga des caravanes | `naga_des_caravanes` | `ReplicatedStorage/MonsterVisuals/naga_des_caravanes` | 105 à 134 | 2.1 × 3.4 × 4.83 | corps, second, detail, ivoire, sombre | 5 | non | aucun | — | 0.541 | Serpentiforme | haute |
| Gardien des sables | `gardien_des_sables` | `ReplicatedStorage/MonsterVisuals/gardien_des_sables` | 105 à 134 | 5.97 × 6.9 × 2.39 | detail, second, corps, ivoire, bois, metal, or | 7 | non | aucun | lance | 0.621 | Massif | haute |
| Corbeau des canyons | `corbeau_des_canyons` | `ReplicatedStorage/MonsterVisuals/corbeau_des_canyons` | 105 à 134 | 6.43 × 3.5 × 3.76 | corps, ivoire, detail, second, sombre | 5 | non | aucun | — | 0.717 | Volant | haute |
| Spectre-lanterne des oasis | `spectre_lanterne_des_oasis` | `ReplicatedStorage/MonsterVisuals/spectre_lanterne_des_oasis` | 105 à 134 | 3.61 × 5.6 × 1.46 | corps, second, detail, sombre | 4 | non | aucun | — | 0.503 | Flottant | haute |
| Antilope solaire | `antilope_solaire` | `ReplicatedStorage/MonsterVisuals/antilope_solaire` | 105 à 134 | 1.47 × 2.4 × 3.5 | corps, second, sombre, detail, ivoire | 5 | non | aucun | — | 0.353 | Quadrupede | haute |
| Mouflon des dunes | `mouflon_des_dunes` | `ReplicatedStorage/MonsterVisuals/mouflon_des_dunes` | 105 à 134 | 1.24 × 2.2 × 2.95 | corps, sombre, ivoire, second | 4 | non | aucun | — | 0.524 | Quadrupede | haute |
| Forgeron des caravanes | `forgeron_des_caravanes` | `ReplicatedStorage/MonsterVisuals/forgeron_des_caravanes` | 105 à 134 | 3.07 × 4.4 × 1.03 | corps, second, detail, sombre, or | 5 | non | aucun | sceptre | 0.461 | Bipede | haute |
| Basilic d'ocre | `basilic_d_ocre` | `ReplicatedStorage/MonsterVisuals/basilic_d_ocre` | 105 à 134 | 3.57 × 3.9 × 6.29 | corps, second, detail, ivoire, sombre | 5 | non | nageoires | — | 0.441 | Serpentiforme | haute |
| Buffle des canyons | `buffle_des_canyons` | `ReplicatedStorage/MonsterVisuals/buffle_des_canyons` | 105 à 134 | 1.44 × 2.1 × 5.12 | corps, second, sombre, ivoire | 4 | non | queue | — | 0.606 | Quadrupede | haute |
| Lézard des canyons | `lezard_des_canyons` | `ReplicatedStorage/MonsterVisuals/lezard_des_canyons` | 105 à 134 | 1.59 × 2.9 × 3.79 | corps, detail, sombre, second, ivoire | 5 | non | aucun | — | 0.481 | Quadrupede | haute |
| Coléoptère des tombes | `coleoptere_des_tombes` | `ReplicatedStorage/MonsterVisuals/coleoptere_des_tombes` | 105 à 134 | 4.95 × 2.7 × 4.24 | corps, second, sombre, detail, ivoire | 5 | non | antennes | — | 0.428 | Hexapode | moyenne |
| Lancier des canyons | `lancier_des_canyons` | `ReplicatedStorage/MonsterVisuals/lancier_des_canyons` | 105 à 134 | 3.49 × 5.4 × 1.47 | corps, second, detail, sombre, metal | 5 | non | aucun | — | 0.453 | Bipede | haute |
| Slime des tombes | `slime_des_tombes` | `ReplicatedStorage/MonsterVisuals/slime_des_tombes` | 105 à 134 | 5.38 × 3.8 × 4.58 | corps, second, ivoire, detail, sombre | 5 | non | aucun | — | 0.681 | Amorphe | haute |
| Spectre-lanterne des sables | `spectre_lanterne_des_sables` | `ReplicatedStorage/MonsterVisuals/spectre_lanterne_des_sables` | 105 à 134 | 3.16 × 4.3 × 2.65 | second, corps, detail, sombre | 4 | non | aucun | — | 0.795 | Flottant | haute |
| Tamanoir des tombes | `tamanoir_des_tombes` | `ReplicatedStorage/MonsterVisuals/tamanoir_des_tombes` | 105 à 134 | 1.98 × 3.6 × 4.71 | corps, sombre, detail, second, ivoire | 5 | non | aucun | — | 0.332 | Quadrupede | haute |
| Hibou des dunes | `hibou_des_dunes` | `ReplicatedStorage/MonsterVisuals/hibou_des_dunes` | 105 à 134 | 7.09 × 4 × 4.38 | corps, detail, sombre, second | 4 | non | ailes | — | 0.456 | Volant | haute |
| Alchimiste des mirages | `alchimiste_des_mirages` | `ReplicatedStorage/MonsterVisuals/alchimiste_des_mirages` | 105 à 134 | 3.2 × 5 × 2 | corps, second, detail, sombre, bois, metal | 6 | non | aucun | marteau | 0.689 | Bipede | haute |
| Barde des tombes | `barde_des_tombes` | `ReplicatedStorage/MonsterVisuals/barde_des_tombes` | 105 à 134 | 2.46 × 4.1 × 1.35 | corps, second, detail, sombre | 4 | non | aucun | — | 0.472 | Bipede | haute |
| Mante solaire | `mante_solaire` | `ReplicatedStorage/MonsterVisuals/mante_solaire` | 105 à 134 | 4.66 × 2.9 × 4.19 | second, corps, detail, ivoire, sombre | 5 | non | mandibules | — | 0.586 | Hexapode | moyenne |
| Hibou de l'ergs | `hibou_de_l_ergs` | `ReplicatedStorage/MonsterVisuals/hibou_de_l_ergs` | 105 à 134 | 5.93 × 2.7 × 3.66 | corps, detail, sombre, second | 4 | non | ailes | — | 0.586 | Volant | haute |
| Archiviste Desséché (boss) | `archiviste_desseche` | `ReplicatedStorage/MonsterVisuals/archiviste_desseche` | 105 à 134 | 8.93 × 10.1 × 3.55 | corps, ivoire, second, detail, bois, sombre, or | 7 | non | aucun | sceptre | 0.641 | Bipede | haute |

## Crêtes gelées (région couronne_blanche, niveaux 130 à 159)

| Nom | Id | Chemin | Niveaux | l × h × L (studs) | Maillages (rôles) | Nb | Humanoid/Motor6D | Membres visibles | Arme tenue | Luminance | Morphotype | Confiance |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Loup blanc | `loup_blanc` | `ReplicatedStorage/MonsterVisuals/loup_blanc` | 130 à 159 | 2.42 × 3.8 × 7.19 | corps, second, sombre, ivoire | 4 | non | queue | — | 0.806 | Quadrupede | haute |
| Yéti de crête | `yeti_de_crete` | `ReplicatedStorage/MonsterVisuals/yeti_de_crete` | 130 à 159 | 4.45 × 7 × 1.78 | second, corps, detail, ivoire, sombre | 5 | non | aucun | — | 0.688 | Massif | haute |
| Revenant gelé | `revenant_gele` | `ReplicatedStorage/MonsterVisuals/revenant_gele` | 130 à 159 | 3.56 × 5.6 × 1.84 | corps, second, detail, sombre, metal, bois | 6 | non | aucun | epee | 0.562 | Bipede | haute |
| Gelée de givre | `gelee_de_givre` | `ReplicatedStorage/MonsterVisuals/gelee_de_givre` | 130 à 159 | 4.67 × 3.4 × 3.93 | corps, second, ivoire, sombre, detail | 5 | non | aucun | — | 0.83 | Amorphe | haute |
| Harfang tranchant | `harfang_tranchant` | `ReplicatedStorage/MonsterVisuals/harfang_tranchant` | 130 à 159 | 7.6 × 4 × 5.17 | corps, ivoire, detail, second, sombre | 5 | non | aucun | — | 0.881 | Volant | haute |
| Tique des neiges | `tique_des_neiges` | `ReplicatedStorage/MonsterVisuals/tique_des_neiges` | 130 à 159 | 4.5 × 2.8 × 4.05 | second, corps, detail, ivoire, sombre | 5 | non | mandibules | — | 0.557 | Hexapode | moyenne |
| Lion de cristal | `lion_de_cristal` | `ReplicatedStorage/MonsterVisuals/lion_de_cristal` | 130 à 159 | 2.2 × 4 × 5.23 | corps, sombre, second, detail, ivoire | 5 | non | aucun | — | 0.578 | Quadrupede | haute |
| Basilic de la couronne | `basilic_de_la_couronne` | `ReplicatedStorage/MonsterVisuals/basilic_de_la_couronne` | 130 à 159 | 4.26 × 5.3 × 7.5 | corps, second, ivoire, sombre | 4 | non | nageoires | — | 0.479 | Serpentiforme | haute |
| Fennec de glace | `fennec_de_glace` | `ReplicatedStorage/MonsterVisuals/fennec_de_glace` | 130 à 159 | 1.71 × 3.4 × 6 | corps, second, sombre, ivoire | 4 | non | queue | — | 0.47 | Quadrupede | haute |
| Phénix de glace | `phenix_de_glace` | `ReplicatedStorage/MonsterVisuals/phenix_de_glace` | 130 à 159 | 7.98 × 4.2 × 4.81 | corps, ivoire, detail, second, sombre | 5 | non | aucun | — | 0.709 | Volant | haute |
| Faucon des congères | `faucon_des_congeres` | `ReplicatedStorage/MonsterVisuals/faucon_des_congeres` | 130 à 159 | 8.68 × 3.5 × 5.9 | corps, ivoire, detail, second, sombre | 5 | non | aucun | — | 0.56 | Volant | haute |
| Antilope des neiges | `antilope_des_neiges` | `ReplicatedStorage/MonsterVisuals/antilope_des_neiges` | 130 à 159 | 1.71 × 2.6 × 4.06 | corps, sombre, second, ivoire | 4 | non | aucun | — | 0.501 | Quadrupede | haute |
| Blaireau scintillant | `blaireau_scintillant` | `ReplicatedStorage/MonsterVisuals/blaireau_scintillant` | 130 à 159 | 2.03 × 3.5 × 4.82 | corps, sombre, second, detail, ivoire | 5 | non | aucun | — | 0.529 | Quadrupede | haute |
| Ours des igloos | `ours_des_igloos` | `ReplicatedStorage/MonsterVisuals/ours_des_igloos` | 130 à 159 | 1.59 × 2.9 × 3.79 | corps, sombre, detail, second, ivoire | 5 | non | aucun | — | 0.293 | Quadrupede | haute |
| Python scintillant | `python_scintillant` | `ReplicatedStorage/MonsterVisuals/python_scintillant` | 130 à 159 | 2.66 × 4.3 × 6.1 | corps, second, detail, ivoire, sombre | 5 | non | aucun | — | 0.71 | Serpentiforme | haute |
| Scarabée de glace | `scarabee_de_glace` | `ReplicatedStorage/MonsterVisuals/scarabee_de_glace` | 130 à 159 | 8.38 × 3.3 × 5.31 | corps, second, detail, sombre, ivoire | 5 | non | mandibules, pinces, antennes | — | 0.645 | Crustace | haute |
| Papillon scintillant | `papillon_scintillant` | `ReplicatedStorage/MonsterVisuals/papillon_scintillant` | 130 à 159 | 4.75 × 2.5 × 3.23 | corps, ivoire, detail, second, sombre | 5 | non | aucun | — | 0.482 | Volant | haute |
| Sorcière de la couronne | `sorciere_de_la_couronne` | `ReplicatedStorage/MonsterVisuals/sorciere_de_la_couronne` | 130 à 159 | 2.53 × 3.3 × 1.07 | corps, second, detail, sombre, metal, bois | 6 | non | aucun | marteau | 0.528 | Bipede | haute |
| Mouflon cristallin | `mouflon_cristallin` | `ReplicatedStorage/MonsterVisuals/mouflon_cristallin` | 130 à 159 | 4.41 × 3.6 × 11.09 | corps, sombre, second, detail, ivoire | 5 | non | queue | — | 0.585 | Quadrupede | haute |
| Nautile des banquises | `nautile_des_banquises` | `ReplicatedStorage/MonsterVisuals/nautile_des_banquises` | 130 à 159 | 7.99 × 2.8 × 5.06 | second, corps, ivoire, sombre | 4 | non | pinces | — | 0.616 | Crustace | haute |
| Âme des congères | `ame_des_congeres` | `ReplicatedStorage/MonsterVisuals/ame_des_congeres` | 130 à 159 | 4.19 × 4.5 × 2.97 | corps, second, detail, sombre | 4 | non | aucun | — | 0.552 | Flottant | haute |
| Totem des congères | `totem_des_congeres` | `ReplicatedStorage/MonsterVisuals/totem_des_congeres` | 130 à 159 | 6.77 × 6.9 × 4.13 | second, detail, corps, ivoire | 4 | non | aucun | — | 0.587 | Massif | haute |
| Brigand des congères | `brigand_des_congeres` | `ReplicatedStorage/MonsterVisuals/brigand_des_congeres` | 130 à 159 | 3.42 × 5.2 × 1.25 | corps, second, detail, sombre | 4 | non | aucun | — | 0.491 | Bipede | haute |
| Faucheur des banquises | `faucheur_des_banquises` | `ReplicatedStorage/MonsterVisuals/faucheur_des_banquises` | 130 à 159 | 2.24 × 3.3 × 0.81 | corps, second, detail, sombre, or, metal, bois | 7 | non | aucun | sceptre | 0.737 | Bipede | haute |
| Gélatin des aurores | `gelatin_des_aurores` | `ReplicatedStorage/MonsterVisuals/gelatin_des_aurores` | 130 à 159 | 4.54 × 2.9 × 4.18 | corps, second, ivoire, sombre, detail | 5 | non | tentacules | — | 0.439 | Amorphe | haute |
| Grenouille des neiges | `grenouille_des_neiges` | `ReplicatedStorage/MonsterVisuals/grenouille_des_neiges` | 130 à 159 | 1.83 × 3.4 × 6.53 | corps, second, sombre, detail, ivoire | 5 | non | queue | — | 0.499 | Quadrupede | haute |
| Paon des aurores | `paon_des_aurores` | `ReplicatedStorage/MonsterVisuals/paon_des_aurores` | 130 à 159 | 6.33 × 3.3 × 4.35 | corps, detail, sombre, second | 4 | non | ailes | — | 0.415 | Volant | haute |
| Lionne de la couronne | `lionne_de_la_couronne` | `ReplicatedStorage/MonsterVisuals/lionne_de_la_couronne` | 130 à 159 | 1.15 × 2.1 × 2.74 | corps, detail, sombre, second, ivoire | 5 | non | aucun | — | 0.756 | Quadrupede | haute |
| Lynx des congères | `lynx_des_congeres` | `ReplicatedStorage/MonsterVisuals/lynx_des_congeres` | 130 à 159 | 2.35 × 2.7 × 3.61 | corps, sombre, second, ivoire | 4 | non | queue | — | 0.791 | Quadrupede | haute |
| Statue des igloos | `statue_des_igloos` | `ReplicatedStorage/MonsterVisuals/statue_des_igloos` | 130 à 159 | 5.1 × 5.2 × 3.18 | second, corps, detail, ivoire | 4 | non | aucun | — | 0.553 | Massif | haute |
| Barde des igloos | `barde_des_igloos` | `ReplicatedStorage/MonsterVisuals/barde_des_igloos` | 130 à 159 | 2.35 × 3.8 × 1.1 | corps, second, sombre, detail, bois, metal, or | 7 | non | aucun | lance | 0.485 | Bipede | haute |
| Esprit givré | `esprit_givre` | `ReplicatedStorage/MonsterVisuals/esprit_givre` | 130 à 159 | 3.65 × 4.6 × 1.32 | corps, second, detail, sombre | 4 | non | aucun | — | 0.796 | Flottant | haute |
| Gardien du Col Glacé (boss) | `gardien_du_col_glace` | `ReplicatedStorage/MonsterVisuals/gardien_du_col_glace` | 130 à 159 | 12.47 × 12.6 × 7.23 | second, corps, detail, or, ivoire | 5 | non | aucun | epee_geante | 0.624 | Massif | haute |

## Coulées de Brasillon (région cendres_vives, niveaux 150 à 179)

| Nom | Id | Chemin | Niveaux | l × h × L (studs) | Maillages (rôles) | Nb | Humanoid/Motor6D | Membres visibles | Arme tenue | Luminance | Morphotype | Confiance |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Salamandre | `salamandre` | `ReplicatedStorage/MonsterVisuals/salamandre` | 150 à 179 | 3.15 × 2.8 × 7.92 | corps, sombre, detail, second, ivoire | 5 | non | queue | — | 0.379 | Quadrupede | haute |
| Élémentaire de lave | `elementaire_de_lave` | `ReplicatedStorage/MonsterVisuals/elementaire_de_lave` | 150 à 179 | 6.39 × 6.4 × 2.78 | second, corps, detail, ivoire | 4 | non | aucun | — | 0.483 | Massif | haute |
| Forgeron calciné | `forgeron_calcine` | `ReplicatedStorage/MonsterVisuals/forgeron_calcine` | 150 à 179 | 4.6 × 6 × 1.59 | corps, second, detail, sombre, metal, bois | 6 | non | aucun | marteau | 0.302 | Bipede | haute |
| Scarabée-braise | `scarabee_braise` | `ReplicatedStorage/MonsterVisuals/scarabee_braise` | 150 à 179 | 4.79 × 2.8 × 4.11 | corps, second, sombre, detail, ivoire | 5 | non | antennes | — | 0.255 | Hexapode | moyenne |
| Phalène de cendre | `phalene_de_cendre` | `ReplicatedStorage/MonsterVisuals/phalene_de_cendre` | 150 à 179 | 5.22 × 3.6 × 3.46 | detail, sombre, corps, second | 4 | non | ailes, antennes | — | 0.583 | Volant | haute |
| Scorie bouillante | `scorie_bouillante` | `ReplicatedStorage/MonsterVisuals/scorie_bouillante` | 150 à 179 | 5.22 × 3.6 × 4.45 | corps, second, ivoire, detail, sombre | 5 | non | aucun | — | 0.379 | Amorphe | haute |
| Loup rose | `loup_rose` | `ReplicatedStorage/MonsterVisuals/loup_rose` | 150 à 179 | 1.91 × 3 × 5.68 | corps, sombre, ivoire, second | 4 | non | queue | — | 0.71 | Quadrupede | haute |
| Pangolin des forges | `pangolin_des_forges` | `ReplicatedStorage/MonsterVisuals/pangolin_des_forges` | 150 à 179 | 1.35 × 2.5 × 4.8 | corps, second, sombre, detail, ivoire | 5 | non | queue | — | 0.497 | Quadrupede | haute |
| Gardien ardent | `gardien_ardent` | `ReplicatedStorage/MonsterVisuals/gardien_ardent` | 150 à 179 | 6.39 × 7.5 × 3.9 | second, detail, corps, ivoire, bois, metal, or | 7 | non | aucun | lance | 0.619 | Massif | haute |
| Naga des forges | `naga_des_forges` | `ReplicatedStorage/MonsterVisuals/naga_des_forges` | 150 à 179 | 2.41 × 3.9 × 5.52 | corps, second, ivoire, sombre | 4 | non | aucun | — | 0.556 | Serpentiforme | haute |
| Paon des cratères | `paon_des_crateres` | `ReplicatedStorage/MonsterVisuals/paon_des_crateres` | 150 à 179 | 9.01 × 4.1 × 6.18 | corps, detail, sombre, ivoire, second | 5 | non | ailes | — | 0.456 | Volant | haute |
| Coléoptère du magma | `coleoptere_du_magma` | `ReplicatedStorage/MonsterVisuals/coleoptere_du_magma` | 150 à 179 | 4.27 × 3.1 × 3.53 | corps, second, detail, sombre, ivoire | 5 | non | antennes | — | 0.69 | Hexapode | moyenne |
| Vautour ardent | `vautour_ardent` | `ReplicatedStorage/MonsterVisuals/vautour_ardent` | 150 à 179 | 6.59 × 3 × 3.95 | corps, detail, sombre, ivoire, second | 5 | non | ailes | — | 0.406 | Volant | haute |
| Kiwi-chat rougeoyant | `kiwi_chat_rougeoyant` | `ReplicatedStorage/MonsterVisuals/kiwi_chat_rougeoyant` | 150 à 179 | 7.54 × 4.1 × 4.4 | corps, ivoire, detail, second, sombre | 5 | non | aucun | — | 0.777 | Volant | haute |
| Loutre incandescente | `loutre_incandescente` | `ReplicatedStorage/MonsterVisuals/loutre_incandescente` | 150 à 179 | 1.75 × 3.1 × 4.17 | corps, sombre, ivoire, second | 4 | non | aucun | — | 0.792 | Quadrupede | haute |
| Crabe du magma | `crabe_du_magma` | `ReplicatedStorage/MonsterVisuals/crabe_du_magma` | 150 à 179 | 6.43 × 4 × 4.76 | second, corps, ivoire, sombre | 4 | non | aucun | — | 0.533 | Hexapode | moyenne |
| Chat incandescent | `chat_incandescent` | `ReplicatedStorage/MonsterVisuals/chat_incandescent` | 150 à 179 | 2.86 × 2.1 × 7.2 | corps, sombre, ivoire, second, detail | 5 | non | queue | — | 0.588 | Quadrupede | haute |
| Garde ardent | `garde_ardent` | `ReplicatedStorage/MonsterVisuals/garde_ardent` | 150 à 179 | 3.11 × 4.8 × 1.35 | second, corps, detail, sombre, or, metal, bois | 7 | non | aucun | sceptre | 0.548 | Bipede | haute |
| Fantôme des cratères | `fantome_des_crateres` | `ReplicatedStorage/MonsterVisuals/fantome_des_crateres` | 150 à 179 | 2.22 × 3.1 × 1.4 | corps, second, metal, detail, sombre | 5 | non | aucun | — | 0.789 | Flottant | haute |
| Crapaud des cendres | `crapaud_des_cendres` | `ReplicatedStorage/MonsterVisuals/crapaud_des_cendres` | 150 à 179 | 1.33 × 2.3 × 3.17 | corps, sombre, ivoire, second | 4 | non | aucun | — | 0.371 | Quadrupede | haute |
| Gelée des cratères | `gelee_des_crateres` | `ReplicatedStorage/MonsterVisuals/gelee_des_crateres` | 150 à 179 | 5.36 × 3.9 × 4.51 | corps, second, ivoire, sombre, detail | 5 | non | aucun | — | 0.536 | Amorphe | haute |
| Hibou des geysers | `hibou_des_geysers` | `ReplicatedStorage/MonsterVisuals/hibou_des_geysers` | 150 à 179 | 7.44 × 4.2 × 5.11 | corps, detail, sombre, second | 4 | non | ailes | — | 0.422 | Volant | haute |
| Lézard du magma | `lezard_du_magma` | `ReplicatedStorage/MonsterVisuals/lezard_du_magma` | 150 à 179 | 3.33 × 2.9 × 8.37 | corps, sombre, ivoire, second, detail | 5 | non | queue | — | 0.64 | Quadrupede | haute |
| Lion de braise | `lion_de_braise` | `ReplicatedStorage/MonsterVisuals/lion_de_braise` | 150 à 179 | 1.48 × 2.7 × 3.53 | corps, second, sombre, detail, ivoire | 5 | non | aucun | — | 0.577 | Quadrupede | haute |
| Tigre du magma | `tigre_du_magma` | `ReplicatedStorage/MonsterVisuals/tigre_du_magma` | 150 à 179 | 2.09 × 2.4 × 2.57 | corps, sombre, ivoire, second | 4 | non | aucun | — | 0.83 | Quadrupede | haute |
| Tapir des cratères | `tapir_des_crateres` | `ReplicatedStorage/MonsterVisuals/tapir_des_crateres` | 150 à 179 | 1.59 × 2.5 × 3.79 | corps, sombre, second, detail, ivoire | 5 | non | aucun | — | 0.559 | Quadrupede | haute |
| Gargouille incandescente | `gargouille_incandescente` | `ReplicatedStorage/MonsterVisuals/gargouille_incandescente` | 150 à 179 | 7.18 × 8.3 × 2.87 | second, corps, detail, ivoire, bois, metal, or | 7 | non | aucun | lance | 0.694 | Massif | haute |
| Faucheur incandescent | `faucheur_incandescent` | `ReplicatedStorage/MonsterVisuals/faucheur_incandescent` | 150 à 179 | 2.84 × 4.4 × 1.2 | corps, second, detail, sombre, metal | 5 | non | aucun | — | 0.719 | Bipede | haute |
| Esprit ardent | `esprit_ardent` | `ReplicatedStorage/MonsterVisuals/esprit_ardent` | 150 à 179 | 2.77 × 4.5 × 2.77 | second, corps, detail, sombre | 4 | non | aucun | — | 0.666 | Flottant | haute |
| Pèlerin des cratères | `pelerin_des_crateres` | `ReplicatedStorage/MonsterVisuals/pelerin_des_crateres` | 150 à 179 | 4.19 × 6 × 1.4 | corps, second, detail, sombre, or, metal, bois | 7 | non | aucun | epee | 0.655 | Bipede | haute |
| Barde de lave | `barde_de_lave` | `ReplicatedStorage/MonsterVisuals/barde_de_lave` | 150 à 179 | 3.54 × 5.9 × 2.39 | corps, second, detail, sombre, metal | 5 | non | aucun | — | 0.37 | Bipede | haute |
| Serpent des fumerolles | `serpent_des_fumerolles` | `ReplicatedStorage/MonsterVisuals/serpent_des_fumerolles` | 150 à 179 | 2.32 × 3.2 × 4.53 | corps, second, ivoire, sombre | 4 | non | aucun | — | 0.743 | Serpentiforme | haute |
| Cendrier Premier (boss) | `cendrier_premier` | `ReplicatedStorage/MonsterVisuals/cendrier_premier` | 150 à 179 | 11.15 × 11.5 × 4.65 | second, detail, corps, or, metal, ivoire, bois | 7 | non | aucun | marteau | 0.491 | Massif | haute |
| Wyrm de la Faille (boss) | `wyrm_de_la_faille` | `ReplicatedStorage/MonsterVisuals/wyrm_de_la_faille` | 150 à 179 | 8.69 × 10.8 × 15.33 | corps, second, detail, ivoire, sombre | 5 | non | nageoires | — | 0.422 | Serpentiforme | haute |

## Ruines de la Couronne (région antique_couronne, niveaux 170 à 199)

| Nom | Id | Chemin | Niveaux | l × h × L (studs) | Maillages (rôles) | Nb | Humanoid/Motor6D | Membres visibles | Arme tenue | Luminance | Morphotype | Confiance |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Sentinelle de pierre | `sentinelle_de_pierre` | `ReplicatedStorage/MonsterVisuals/sentinelle_de_pierre` | 170 à 199 | 6.06 × 7 × 2.5 | second, corps, detail, ivoire, bois, metal, or | 7 | non | aucun | lance | 0.602 | Massif | haute |
| Ombre des Archives | `ombre_des_archives` | `ReplicatedStorage/MonsterVisuals/ombre_des_archives` | 170 à 199 | 4.17 × 5.4 × 1.99 | corps, second, detail, bois, ivoire, sombre | 6 | non | aucun | — | 0.309 | Flottant | haute |
| Gargouille ébréchée | `gargouille_ebrechee` | `ReplicatedStorage/MonsterVisuals/gargouille_ebrechee` | 170 à 199 | 7.69 × 4.4 × 4.77 | corps, detail, sombre, ivoire, second | 5 | non | ailes | — | 0.538 | Volant | haute |
| Limier de marbre | `limier_de_marbre` | `ReplicatedStorage/MonsterVisuals/limier_de_marbre` | 170 à 199 | 2.18 × 4 × 7.23 | corps, second, detail, sombre, ivoire | 5 | non | queue | — | 0.641 | Quadrupede | haute |
| Scribe mécanique | `scribe_mecanique` | `ReplicatedStorage/MonsterVisuals/scribe_mecanique` | 170 à 199 | 5.93 × 3.4 × 4.2 | corps, second, sombre, detail, ivoire | 5 | non | huit pattes, antennes | — | 0.452 | Octopode | haute |
| Encre vivante | `encre_vivante` | `ReplicatedStorage/MonsterVisuals/encre_vivante` | 170 à 199 | 9.33 × 3.8 × 8.59 | corps, second, ivoire, detail, sombre | 5 | non | tentacules | — | 0.291 | Amorphe | haute |
| Chevalier d'azur | `chevalier_azur` | `ReplicatedStorage/MonsterVisuals/chevalier_azur` | 170 à 199 | 3.34 × 5.4 × 1.15 | corps, second, sombre, detail, bois, metal, or | 7 | non | aucun | lance | 0.532 | Bipede | haute |
| Héron de marbre | `heron_de_marbre` | `ReplicatedStorage/MonsterVisuals/heron_de_marbre` | 170 à 199 | 8.09 × 4.4 × 4.72 | corps, ivoire, detail, second, sombre | 5 | non | aucun | — | 0.678 | Volant | haute |
| Marmotte des ruines | `marmotte_des_ruines` | `ReplicatedStorage/MonsterVisuals/marmotte_des_ruines` | 170 à 199 | 4 × 2.5 × 10.06 | corps, sombre, ivoire, second, detail | 5 | non | queue | — | 0.307 | Quadrupede | haute |
| Chèvre royale | `chevre_royale` | `ReplicatedStorage/MonsterVisuals/chevre_royale` | 170 à 199 | 2.96 × 3.4 × 3.64 | corps, sombre, second, ivoire | 4 | non | aucun | — | 0.338 | Quadrupede | haute |
| Menhir sacré | `menhir_sacre` | `ReplicatedStorage/MonsterVisuals/menhir_sacre` | 170 à 199 | 7.69 × 7.7 × 3.18 | second, corps, detail, ivoire | 4 | non | aucun | — | 0.648 | Massif | haute |
| Gazelle des colonnes | `gazelle_des_colonnes` | `ReplicatedStorage/MonsterVisuals/gazelle_des_colonnes` | 170 à 199 | 1.79 × 2.8 × 4.25 | corps, sombre, ivoire, second | 4 | non | aucun | — | 0.53 | Quadrupede | haute |
| Marmotte des arènes | `marmotte_des_arenes` | `ReplicatedStorage/MonsterVisuals/marmotte_des_arenes` | 170 à 199 | 3.04 × 1.9 × 7.65 | corps, sombre, detail, second, ivoire | 5 | non | queue | — | 0.494 | Quadrupede | haute |
| Gladiateur des ruines | `gladiateur_des_ruines` | `ReplicatedStorage/MonsterVisuals/gladiateur_des_ruines` | 170 à 199 | 2.71 × 3.9 × 1.04 | corps, second, sombre, detail, metal, bois | 6 | non | aucun | epee | 0.377 | Bipede | haute |
| Flamant des mosaïques | `flamant_des_mosaiques` | `ReplicatedStorage/MonsterVisuals/flamant_des_mosaiques` | 170 à 199 | 5.33 × 2.9 × 3.21 | corps, ivoire, detail, second, sombre | 5 | non | aucun | — | 0.705 | Volant | haute |
| Ombre des temples | `ombre_des_temples` | `ReplicatedStorage/MonsterVisuals/ombre_des_temples` | 170 à 199 | 4.12 × 5 × 2.92 | corps, second, detail, sombre | 4 | non | aucun | — | 0.732 | Flottant | haute |
| Statue des mosaïques | `statue_des_mosaiques` | `ReplicatedStorage/MonsterVisuals/statue_des_mosaiques` | 170 à 199 | 6.48 × 6.6 × 3.95 | detail, second, corps, ivoire | 4 | non | aucun | — | 0.653 | Massif | haute |
| Crabe des colonnes | `crabe_des_colonnes` | `ReplicatedStorage/MonsterVisuals/crabe_des_colonnes` | 170 à 199 | 7.72 × 3.9 × 5.22 | second, corps, ivoire, sombre | 4 | non | aucun | — | 0.601 | Hexapode | moyenne |
| Grue ancestrale | `grue_ancestrale` | `ReplicatedStorage/MonsterVisuals/grue_ancestrale` | 170 à 199 | 4.78 × 2.6 × 3.16 | corps, ivoire, detail, second, sombre | 5 | non | aucun | — | 0.8 | Volant | haute |
| Spectre-lanterne royal | `spectre_lanterne_royal` | `ReplicatedStorage/MonsterVisuals/spectre_lanterne_royal` | 170 à 199 | 3.29 × 5.2 × 1.72 | corps, second, metal, detail, sombre | 5 | non | aucun | — | 0.799 | Flottant | haute |
| Taureau des mosaïques | `taureau_des_mosaiques` | `ReplicatedStorage/MonsterVisuals/taureau_des_mosaiques` | 170 à 199 | 1.21 × 1.9 × 2.88 | corps, sombre, ivoire, second | 4 | non | aucun | — | 0.521 | Quadrupede | haute |
| Naga royal | `naga_royal` | `ReplicatedStorage/MonsterVisuals/naga_royal` | 170 à 199 | 3.54 × 4.4 × 6.23 | corps, second, ivoire, sombre | 4 | non | nageoires | — | 0.662 | Serpentiforme | haute |
| Blob royal | `blob_royal` | `ReplicatedStorage/MonsterVisuals/blob_royal` | 170 à 199 | 3.29 × 2.1 × 3.03 | corps, second, ivoire, sombre, detail | 5 | non | tentacules | — | 0.439 | Amorphe | haute |
| Homard sacré | `homard_sacre` | `ReplicatedStorage/MonsterVisuals/homard_sacre` | 170 à 199 | 5.53 × 2.9 × 3.5 | second, corps, detail, ivoire, sombre | 5 | non | pinces | — | 0.791 | Crustace | haute |
| Gobelin des temples | `gobelin_des_temples` | `ReplicatedStorage/MonsterVisuals/gobelin_des_temples` | 170 à 199 | 2.16 × 3.6 × 1.25 | corps, second, detail, sombre, metal | 5 | non | aucun | — | 0.67 | Bipede | haute |
| Lézard des mosaïques | `lezard_des_mosaiques` | `ReplicatedStorage/MonsterVisuals/lezard_des_mosaiques` | 170 à 199 | 1.13 × 2 × 2.69 | corps, second, sombre, ivoire | 4 | non | aucun | — | 0.277 | Quadrupede | haute |
| Anguille des catacombes | `anguille_des_catacombes` | `ReplicatedStorage/MonsterVisuals/anguille_des_catacombes` | 170 à 199 | 3.93 × 4.3 × 6.93 | corps, second, detail, ivoire, sombre | 5 | non | nageoires | — | 0.553 | Serpentiforme | haute |
| Gobelin des arènes | `gobelin_des_arenes` | `ReplicatedStorage/MonsterVisuals/gobelin_des_arenes` | 170 à 199 | 3.22 × 5.2 × 1.71 | corps, second, sombre, detail, metal, bois, or | 7 | non | aucun | lance | 0.514 | Bipede | haute |
| Renard des mosaïques | `renard_des_mosaiques` | `ReplicatedStorage/MonsterVisuals/renard_des_mosaiques` | 170 à 199 | 1.54 × 2.8 × 4.57 | corps, sombre, detail, second, ivoire | 5 | non | queue | — | 0.423 | Quadrupede | haute |
| Wyverne antique | `wyverne_antique` | `ReplicatedStorage/MonsterVisuals/wyverne_antique` | 170 à 199 | 8.16 × 4.1 × 4.91 | corps, ivoire, detail, second, sombre | 5 | non | aucun | — | 0.499 | Volant | haute |
| Pillard des arènes | `pillard_des_arenes` | `ReplicatedStorage/MonsterVisuals/pillard_des_arenes` | 170 à 199 | 3.24 × 5.4 × 1.88 | corps, second, detail, sombre, metal | 5 | non | aucun | — | 0.531 | Bipede | haute |
| Tortue des catacombes | `tortue_des_catacombes` | `ReplicatedStorage/MonsterVisuals/tortue_des_catacombes` | 170 à 199 | 1.74 × 3 × 4.13 | corps, sombre, ivoire, second | 4 | non | aucun | — | 0.791 | Quadrupede | haute |
| Statue Veilleuse (boss) | `statue_veilleuse` | `ReplicatedStorage/MonsterVisuals/statue_veilleuse` | 170 à 199 | 15.89 × 12.6 × 4.86 | second, corps, detail, or, ivoire, bois, metal | 7 | non | ailes | lance | 0.721 | Massif | haute |
| Souvenir du Premier Forgeron (boss) | `souvenir_du_premier_forgeron` | `ReplicatedStorage/MonsterVisuals/souvenir_du_premier_forgeron` | 170 à 199 | 7.79 × 9.7 × 6.39 | corps, second, detail, or, metal, bois, sombre | 7 | non | aucun | marteau | 0.522 | Flottant | haute |

## À valider par le créateur

- `homard_du_phare` (moyenne) : carapace sans pinces, abdomen ni huit pattes : Hexapode par défaut, à confirmer.
- `heron_de_sel` (basse) : volant avec « échasses » : Volant par règle, alors qu'un échassier marche. Confirmer.
- `crabe_des_bassins` (moyenne) : carapace sans pinces, abdomen ni huit pattes : Hexapode par défaut, à confirmer.
- `coleoptere_des_fougeres` (moyenne) : carapace sans pinces, abdomen ni huit pattes : Hexapode par défaut, à confirmer.
- `crapaud_de_tourbe` (basse) : silhouette slime (Amorphe) alors qu'il a des « pattes ». Amorphe reste-t-il le bon morphotype, ou un Quadrupede (Melee/Morsure) ?
- `tortue_de_fange` (basse) : carapace sans pinces ni abdomen : Hexapode par règle, alors qu'une tortue a quatre pattes. Confirmer le morphotype.
- `coleoptere_des_joncs` (moyenne) : carapace sans pinces, abdomen ni huit pattes : Hexapode par défaut, à confirmer.
- `mille_pattes_fantomatique` (moyenne) : carapace sans pinces, abdomen ni huit pattes : Hexapode par défaut, à confirmer.
- `scolopendre_de_veine` (basse) : serpent avec « pattes » (nombreuses pattes) : Serpentiforme par règle. Confirmer, ou passer en Hexapode ou Octopode.
- `cloporte_de_minerai` (moyenne) : carapace sans pinces, abdomen ni huit pattes : Hexapode par défaut, à confirmer.
- `homard_des_gorges` (moyenne) : carapace sans pinces, abdomen ni huit pattes : Hexapode par défaut, à confirmer.
- `tortue_tank_des_eboulis` (moyenne) : carapace sans pinces, abdomen ni huit pattes : Hexapode par défaut, à confirmer.
- `scorpion_de_verre` (moyenne) : carapace avec « pinces » et « dard » : la règle Octopode (dard) l'emporte, donc Melee/Queue et non Crustace. Confirmer.
- `coleoptere_des_tombes` (moyenne) : carapace sans pinces, abdomen ni huit pattes : Hexapode par défaut, à confirmer.
- `mante_solaire` (moyenne) : carapace sans pinces, abdomen ni huit pattes : Hexapode par défaut, à confirmer.
- `tique_des_neiges` (moyenne) : carapace sans pinces, abdomen ni huit pattes : Hexapode par défaut, à confirmer.
- `scarabee_braise` (moyenne) : carapace sans pinces, abdomen ni huit pattes : Hexapode par défaut, à confirmer.
- `coleoptere_du_magma` (moyenne) : carapace sans pinces, abdomen ni huit pattes : Hexapode par défaut, à confirmer.
- `crabe_du_magma` (moyenne) : carapace sans pinces, abdomen ni huit pattes : Hexapode par défaut, à confirmer.
- `crabe_des_colonnes` (moyenne) : carapace sans pinces, abdomen ni huit pattes : Hexapode par défaut, à confirmer.

- Boss : `attaqueReprise` et `competences` (exigés par `BossDef`) ne sont pas définis. Le catalogue ne fournit que `MonstreDef`, comme demandé.
- Boss : `coups` = 1 et `cadenceKey` « lente » par règle (« distance » pour la Mère des Noyés, dont l'attaque est à distance).

## Contrôles automatiques

Aucune incohérence entre `Bestiary.lua` et `monstres.json`.
