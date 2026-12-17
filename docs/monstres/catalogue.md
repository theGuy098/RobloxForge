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
| Gélatin | `gelatin` | `ReplicatedStorage/MonsterVisuals/gelatin` | 1 à 30 | 3.13 × 2.8 × 2.78 | corps, ivoire, second, sombre | 4 | non | aucun | — | 0.679 | Amorphe | haute |
| Crabe de roche | `crabe_de_roche` | `ReplicatedStorage/MonsterVisuals/crabe_de_roche` | 1 à 30 | 4.11 × 2.2 × 3.64 | second, corps, ivoire, sombre, detail | 5 | non | pinces, antennes | — | 0.572 | Crustace | haute |
| Mouette charognarde | `mouette_charognarde` | `ReplicatedStorage/MonsterVisuals/mouette_charognarde` | 1 à 30 | 8.35 × 3 × 4.42 | corps, ivoire, detail, second, sombre | 5 | non | aucun | — | 0.714 | Volant | haute |
| Rat des cales | `rat_des_cales` | `ReplicatedStorage/MonsterVisuals/rat_des_cales` | 1 à 30 | 1.09 × 1.9 × 3.81 | corps, second, ivoire, sombre | 4 | non | queue | — | 0.507 | Quadrupede | haute |
| Lamproie des marées | `lamproie_des_marees` | `ReplicatedStorage/MonsterVisuals/lamproie_des_marees` | 1 à 30 | 2.95 × 3.2 × 5.3 | corps, detail, ivoire, second, sombre | 5 | non | nageoires | — | 0.426 | Serpentiforme | haute |
| Naufragé errant | `naufrage_errant` | `ReplicatedStorage/MonsterVisuals/naufrage_errant` | 1 à 30 | 3.8 × 5.2 × 2.01 | corps, second, detail, metal, sombre, bois | 6 | non | aucun | crochet | 0.482 | Bipede | haute |
| Rainette perlée | `rainette_perlee` | `ReplicatedStorage/MonsterVisuals/rainette_perlee` | 1 à 30 | 1.12 × 1.8 × 2.77 | corps, second, ivoire, sombre | 4 | non | aucun | — | 0.651 | Quadrupede | haute |
| Tamanoir des marées | `tamanoir_des_marees` | `ReplicatedStorage/MonsterVisuals/tamanoir_des_marees` | 1 à 30 | 5.1 × 3.3 × 12.47 | corps, ivoire, second, sombre, detail | 5 | non | queue | — | 0.596 | Quadrupede | haute |
| Brigand du phare | `brigand_du_phare` | `ReplicatedStorage/MonsterVisuals/brigand_du_phare` | 1 à 30 | 2.34 × 3.9 × 1.4 | corps, detail, second, sombre, bois, or, metal | 7 | non | aucun | lance | 0.664 | Bipede | haute |
| Perroquet des dunes | `perroquet_des_dunes` | `ReplicatedStorage/MonsterVisuals/perroquet_des_dunes` | 1 à 30 | 5.35 × 2.9 × 2.74 | detail, sombre, corps, second | 4 | non | ailes | — | 0.501 | Volant | haute |
| Harpie de sable | `harpie_de_sable` | `ReplicatedStorage/MonsterVisuals/harpie_de_sable` | 1 à 30 | 6.46 × 3.5 × 2.83 | sombre, detail, corps, second | 4 | non | ailes | — | 0.426 | Volant | haute |
| Ours brumeux | `ours_brumeux` | `ReplicatedStorage/MonsterVisuals/ours_brumeux` | 1 à 30 | 1.68 × 2.7 × 4.16 | corps, second, ivoire, sombre | 4 | non | aucun | — | 0.726 | Quadrupede | haute |
| Serpent côtier | `serpent_cotier` | `ReplicatedStorage/MonsterVisuals/serpent_cotier` | 1 à 30 | 2.73 × 3.4 × 4.92 | corps, detail, ivoire, second, sombre | 5 | non | nageoires | — | 0.594 | Serpentiforme | haute |
| Mangouste salée | `mangouste_salee` | `ReplicatedStorage/MonsterVisuals/mangouste_salee` | 1 à 30 | 1.48 × 2.7 × 3.67 | corps, second, ivoire, sombre | 4 | non | aucun | — | 0.393 | Quadrupede | haute |
| Ours de l'écume | `ours_de_l_ecume` | `ReplicatedStorage/MonsterVisuals/ours_de_l_ecume` | 1 à 30 | 2.2 × 2.5 × 2.71 | second, corps, detail, sombre | 4 | non | aucun | — | 0.493 | Quadrupede | haute |
| Esprit des falaises | `esprit_des_falaises` | `ReplicatedStorage/MonsterVisuals/esprit_des_falaises` | 1 à 30 | 3.92 × 4.6 × 2.36 | detail, metal, corps, second, sombre | 5 | non | aucun | — | 0.635 | Flottant | haute |
| Scorpion des falaises | `scorpion_des_falaises` | `ReplicatedStorage/MonsterVisuals/scorpion_des_falaises` | 1 à 30 | 5.38 × 2.3 × 4.83 | second, corps, ivoire, sombre | 4 | non | pinces | — | 0.576 | Crustace | haute |
| Fantôme de l'écume | `fantome_de_l_ecume` | `ReplicatedStorage/MonsterVisuals/fantome_de_l_ecume` | 1 à 30 | 3.84 × 4.5 × 3.82 | second, detail, corps, sombre | 4 | non | aucun | — | 0.552 | Flottant | haute |
| Rainette du phare | `rainette_du_phare` | `ReplicatedStorage/MonsterVisuals/rainette_du_phare` | 1 à 30 | 2.47 × 2.9 × 3.05 | corps, detail, second, sombre | 4 | non | aucun | — | 0.562 | Quadrupede | haute |
| Mucilage de l'écume | `mucilage_de_l_ecume` | `ReplicatedStorage/MonsterVisuals/mucilage_de_l_ecume` | 1 à 30 | 4.56 × 4.2 × 3.82 | corps, second, ivoire, sombre | 4 | non | aucun | — | 0.6 | Amorphe | haute |
| Menhir des récifs | `menhir_des_recifs` | `ReplicatedStorage/MonsterVisuals/menhir_des_recifs` | 1 à 30 | 6.13 × 5.4 × 2.47 | detail, corps, second | 3 | non | aucun | — | 0.802 | Massif | haute |
| Flamant des falaises | `flamant_des_falaises` | `ReplicatedStorage/MonsterVisuals/flamant_des_falaises` | 1 à 30 | 9.75 × 4.3 × 3.92 | corps, ivoire, detail, second, sombre | 5 | non | aucun | — | 0.566 | Volant | haute |
| Chat des marées | `chat_des_marees` | `ReplicatedStorage/MonsterVisuals/chat_des_marees` | 1 à 30 | 1.25 × 2.7 × 4.69 | detail, corps, second, sombre | 4 | non | queue | — | 0.429 | Quadrupede | haute |
| Homard du phare | `homard_du_phare` | `ReplicatedStorage/MonsterVisuals/homard_du_phare` | 1 à 30 | 5.2 × 3.3 × 3.5 | detail, second, ivoire, sombre, corps | 5 | non | antennes | — | 0.662 | Hexapode | moyenne |
| Chasseur du phare | `chasseur_du_phare` | `ReplicatedStorage/MonsterVisuals/chasseur_du_phare` | 1 à 30 | 4.19 × 6.3 × 2.05 | corps, detail, second, or, bois, sombre, metal | 7 | non | aucun | epee | 0.603 | Bipede | haute |
| Lancier salé | `lancier_sale` | `ReplicatedStorage/MonsterVisuals/lancier_sale` | 1 à 30 | 3.37 × 4.8 × 2.01 | corps, detail, second, metal, sombre | 5 | non | aucun | — | 0.614 | Bipede | haute |
| Sorcière des dunes | `sorciere_des_dunes` | `ReplicatedStorage/MonsterVisuals/sorciere_des_dunes` | 1 à 30 | 2.55 × 3.8 × 1.54 | corps, detail, second, sombre, metal | 5 | non | aucun | — | 0.522 | Bipede | haute |
| Pie des marées | `pie_des_marees` | `ReplicatedStorage/MonsterVisuals/pie_des_marees` | 1 à 30 | 7.03 × 3.1 × 2.46 | ivoire, corps, second, detail, sombre | 5 | non | aucun | — | 0.648 | Volant | haute |
| Gardien des falaises | `gardien_des_falaises` | `ReplicatedStorage/MonsterVisuals/gardien_des_falaises` | 1 à 30 | 4.72 × 4.9 × 2.93 | detail, corps, second | 3 | non | aucun | — | 0.744 | Massif | haute |
| Cerf du phare | `cerf_du_phare` | `ReplicatedStorage/MonsterVisuals/cerf_du_phare` | 1 à 30 | 1.48 × 2.7 × 3.67 | second, corps, ivoire, sombre | 4 | non | aucun | — | 0.649 | Quadrupede | haute |
| Singe des récifs | `singe_des_recifs` | `ReplicatedStorage/MonsterVisuals/singe_des_recifs` | 1 à 30 | 1.39 × 2.6 × 3.45 | corps, detail, second, sombre | 4 | non | aucun | — | 0.604 | Quadrupede | haute |
| Serpent des marées | `serpent_des_marees` | `ReplicatedStorage/MonsterVisuals/serpent_des_marees` | 1 à 30 | 4.14 × 4.5 × 7.46 | corps, detail, second, ivoire, sombre | 5 | non | nageoires | — | 0.506 | Serpentiforme | haute |
| Vieux Crabe-Roi (boss) | `vieux_crabe_roi` | `ReplicatedStorage/MonsterVisuals/vieux_crabe_roi` | 1 à 30 | 18.84 × 9.4 × 18.02 | second, corps, ivoire, sombre, detail | 5 | non | pinces, antennes | — | 0.55 | Crustace | haute |

## Sillons de sel (région champs_de_sel, niveaux 21 à 50)

| Nom | Id | Chemin | Niveaux | l × h × L (studs) | Maillages (rôles) | Nb | Humanoid/Motor6D | Membres visibles | Arme tenue | Luminance | Morphotype | Confiance |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Épouvantail cendré | `epouvantail_cendre` | `ReplicatedStorage/MonsterVisuals/epouvantail_cendre` | 21 à 50 | 3.72 × 5.8 × 2.4 | corps, detail, second, bois, sombre, metal | 6 | non | aucun | faux | 0.472 | Bipede | haute |
| Loup des sillons | `loup_gris` | `ReplicatedStorage/MonsterVisuals/loup_gris` | 21 à 50 | 2.11 × 3.4 × 6.94 | second, corps, ivoire, sombre | 4 | non | queue | — | 0.565 | Quadrupede | haute |
| Héron de sel | `heron_de_sel` | `ReplicatedStorage/MonsterVisuals/heron_de_sel` | 21 à 50 | 8.66 × 5.6 × 4.02 | corps, detail, ivoire, second, sombre | 5 | non | échasses | — | 0.746 | Volant | basse |
| Saunier creux | `saunier_creux` | `ReplicatedStorage/MonsterVisuals/saunier_creux` | 21 à 50 | 4.09 × 5.4 × 2.79 | corps, detail, second, sombre, bois | 5 | non | aucun | rateau | 0.578 | Bipede | haute |
| Croûte vive | `croute_vive` | `ReplicatedStorage/MonsterVisuals/croute_vive` | 21 à 50 | 3.47 × 3.2 × 2.91 | corps, second, ivoire, sombre | 4 | non | aucun | — | 0.836 | Amorphe | haute |
| Mulot meunier | `mulot_meunier` | `ReplicatedStorage/MonsterVisuals/mulot_meunier` | 21 à 50 | 1.26 × 2.2 × 4.42 | corps, second, ivoire, sombre | 4 | non | queue | — | 0.66 | Quadrupede | haute |
| Paon de cristal | `paon_de_cristal` | `ReplicatedStorage/MonsterVisuals/paon_de_cristal` | 21 à 50 | 7.51 × 3.2 × 3.58 | corps, ivoire, detail, second, sombre | 5 | non | aucun | — | 0.669 | Volant | haute |
| Marmotte blanche | `marmotte_blanche` | `ReplicatedStorage/MonsterVisuals/marmotte_blanche` | 21 à 50 | 1.26 × 2.3 × 3.14 | corps, ivoire, second, sombre | 4 | non | aucun | — | 0.599 | Quadrupede | haute |
| Pillard des salines | `pillard_des_salines` | `ReplicatedStorage/MonsterVisuals/pillard_des_salines` | 21 à 50 | 2.52 × 3.4 × 1.3 | corps, detail, second, or, sombre | 5 | non | aucun | sceptre | 0.477 | Bipede | haute |
| Tapir des digues | `tapir_des_digues` | `ReplicatedStorage/MonsterVisuals/tapir_des_digues` | 21 à 50 | 1.72 × 2.8 × 6.48 | corps, ivoire, second, sombre | 4 | non | queue | — | 0.774 | Quadrupede | haute |
| Murène des bassins | `murene_des_bassins` | `ReplicatedStorage/MonsterVisuals/murene_des_bassins` | 21 à 50 | 4.79 × 5.2 × 8.62 | corps, detail, second, ivoire, sombre | 5 | non | nageoires | — | 0.505 | Serpentiforme | haute |
| Gardien des bassins | `gardien_des_bassins` | `ReplicatedStorage/MonsterVisuals/gardien_des_bassins` | 21 à 50 | 7.6 × 7.9 × 4.73 | second, detail, corps | 3 | non | aucun | — | 0.596 | Massif | haute |
| Prêtre des salines | `pretre_des_salines` | `ReplicatedStorage/MonsterVisuals/pretre_des_salines` | 21 à 50 | 3.16 × 4.1 × 1.49 | corps, detail, second, or, bois, sombre, metal | 7 | non | aucun | sceptre | 0.535 | Bipede | haute |
| Garde des moulins | `garde_des_moulins` | `ReplicatedStorage/MonsterVisuals/garde_des_moulins` | 21 à 50 | 3.79 × 4.9 × 2.24 | corps, detail, second, sombre, bois, metal | 6 | non | aucun | marteau | 0.601 | Bipede | haute |
| Écrevisse cristalline | `ecrevisse_cristalline` | `ReplicatedStorage/MonsterVisuals/ecrevisse_cristalline` | 21 à 50 | 4.91 × 2.1 × 4.41 | second, corps, ivoire, sombre | 4 | non | pinces | — | 0.582 | Crustace | haute |
| Statue des digues | `statue_des_digues` | `ReplicatedStorage/MonsterVisuals/statue_des_digues` | 21 à 50 | 5.34 × 4.7 × 2.05 | second, corps, detail | 3 | non | aucun | — | 0.439 | Massif | haute |
| Grue rose | `grue_rose` | `ReplicatedStorage/MonsterVisuals/grue_rose` | 21 à 50 | 6.64 × 2.7 × 3.17 | corps, ivoire, second, detail, sombre | 5 | non | aucun | — | 0.632 | Volant | haute |
| Mouflon des bassins | `mouflon_des_bassins` | `ReplicatedStorage/MonsterVisuals/mouflon_des_bassins` | 21 à 50 | 1.75 × 3.1 × 4.34 | corps, detail, second, ivoire, sombre | 5 | non | aucun | — | 0.582 | Quadrupede | haute |
| Faucon des digues | `faucon_des_digues` | `ReplicatedStorage/MonsterVisuals/faucon_des_digues` | 21 à 50 | 8.97 × 4.1 × 5.38 | sombre, corps, detail, second | 4 | non | ailes | — | 0.392 | Volant | haute |
| Crapaud cristallin | `crapaud_cristallin` | `ReplicatedStorage/MonsterVisuals/crapaud_cristallin` | 21 à 50 | 1.32 × 2.4 × 4.33 | corps, ivoire, second, sombre | 4 | non | queue | — | 0.475 | Quadrupede | haute |
| Hérisson des digues | `herisson_des_digues` | `ReplicatedStorage/MonsterVisuals/herisson_des_digues` | 21 à 50 | 3.68 × 3.3 × 7.04 | corps, second, ivoire, sombre, detail | 5 | non | queue | — | 0.459 | Quadrupede | haute |
| Rainette cristalline | `rainette_cristalline` | `ReplicatedStorage/MonsterVisuals/rainette_cristalline` | 21 à 50 | 1.48 × 2.7 × 3.67 | corps, detail, second, sombre | 4 | non | aucun | — | 0.448 | Quadrupede | haute |
| Hibou des moulins | `hibou_des_moulins` | `ReplicatedStorage/MonsterVisuals/hibou_des_moulins` | 21 à 50 | 10.82 × 4.4 × 5.16 | corps, ivoire, second, detail, sombre | 5 | non | aucun | — | 0.755 | Volant | haute |
| Chasseur des salines | `chasseur_des_salines` | `ReplicatedStorage/MonsterVisuals/chasseur_des_salines` | 21 à 50 | 3.12 × 3.5 × 1.5 | corps, detail, second, bois, sombre, ivoire, metal | 7 | non | aucun | marteau | 0.658 | Bipede | haute |
| Crabe des bassins | `crabe_des_bassins` | `ReplicatedStorage/MonsterVisuals/crabe_des_bassins` | 21 à 50 | 4.46 × 3.4 × 3.76 | second, detail, ivoire, corps, sombre | 5 | non | aucun | — | 0.726 | Hexapode | moyenne |
| Serpent des bassins | `serpent_des_bassins` | `ReplicatedStorage/MonsterVisuals/serpent_des_bassins` | 21 à 50 | 4.79 × 5.1 × 8.45 | corps, second, detail, ivoire, sombre | 5 | non | nageoires | — | 0.689 | Serpentiforme | haute |
| Limon des salines | `limon_des_salines` | `ReplicatedStorage/MonsterVisuals/limon_des_salines` | 21 à 50 | 3.8 × 2.7 × 3.17 | second, corps, ivoire, detail, sombre | 5 | non | tentacules | — | 0.642 | Amorphe | haute |
| Fantôme blanc | `fantome_blanc` | `ReplicatedStorage/MonsterVisuals/fantome_blanc` | 21 à 50 | 2.56 × 3 × 1.54 | detail, corps, second, sombre | 4 | non | aucun | — | 0.38 | Flottant | haute |
| Corbeau des moulins | `corbeau_des_moulins` | `ReplicatedStorage/MonsterVisuals/corbeau_des_moulins` | 21 à 50 | 10.1 × 4.3 × 3.53 | ivoire, corps, detail, second, sombre | 5 | non | aucun | — | 0.624 | Volant | haute |
| Feu follet de sel | `feu_follet_de_sel` | `ReplicatedStorage/MonsterVisuals/feu_follet_de_sel` | 21 à 50 | 3.49 × 4.1 × 3.3 | second, detail, corps, sombre | 4 | non | aucun | — | 0.696 | Flottant | haute |
| Meunier Fendu (boss) | `meunier_fendu` | `ReplicatedStorage/MonsterVisuals/meunier_fendu` | 21 à 50 | 9.04 × 10.4 × 4.83 | second, detail, corps, ivoire | 4 | non | ailes | — | 0.49 | Massif | haute |

## Futaies grises (région sylve_grise, niveaux 40 à 69)

| Nom | Id | Chemin | Niveaux | l × h × L (studs) | Maillages (rôles) | Nb | Humanoid/Motor6D | Membres visibles | Arme tenue | Luminance | Morphotype | Confiance |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Sanglier cuirassé | `sanglier_cuirasse` | `ReplicatedStorage/MonsterVisuals/sanglier_cuirasse` | 40 à 69 | 2.31 × 3.6 × 5.73 | second, corps, ivoire, sombre | 4 | non | aucun | — | 0.47 | Quadrupede | haute |
| Araignée de bruine | `araignee_de_bruine` | `ReplicatedStorage/MonsterVisuals/araignee_de_bruine` | 40 à 69 | 6.22 × 2.8 × 4.88 | corps, detail, second | 3 | non | mandibules, huit pattes | — | 0.575 | Octopode | haute |
| Cerf-spectre | `cerf_spectre` | `ReplicatedStorage/MonsterVisuals/cerf_spectre` | 40 à 69 | 3.55 × 5.6 × 4.59 | corps, second, detail, sombre | 4 | non | aucun | — | 0.739 | Quadrupede | haute |
| Souche marcheuse | `souche_marcheuse` | `ReplicatedStorage/MonsterVisuals/souche_marcheuse` | 40 à 69 | 5.16 × 5.4 × 2.69 | second, corps, detail | 3 | non | aucun | — | 0.43 | Massif | haute |
| Chouette grise | `chouette_grise` | `ReplicatedStorage/MonsterVisuals/chouette_grise` | 40 à 69 | 8.36 × 3.4 × 4.43 | corps, ivoire, detail, second, sombre | 5 | non | aucun | — | 0.64 | Volant | haute |
| Spore errante | `spore_errante` | `ReplicatedStorage/MonsterVisuals/spore_errante` | 40 à 69 | 3.17 × 3.8 × 2.6 | detail, corps, second, ivoire | 4 | non | aucun | — | 0.728 | Flottant | haute |
| Mage des brumes | `mage_des_brumes` | `ReplicatedStorage/MonsterVisuals/mage_des_brumes` | 40 à 69 | 3.35 × 5 × 2.03 | corps, detail, second, sombre | 4 | non | aucun | — | 0.565 | Bipede | haute |
| Chauve-souris des racines | `chauve_souris_des_racines` | `ReplicatedStorage/MonsterVisuals/chauve_souris_des_racines` | 40 à 69 | 5.4 × 2.3 × 2.17 | corps, ivoire, detail, second, sombre | 5 | non | aucun | — | 0.727 | Volant | haute |
| Ermite de la sylve | `ermite_de_la_sylve` | `ReplicatedStorage/MonsterVisuals/ermite_de_la_sylve` | 40 à 69 | 2.14 × 3.4 × 1.4 | corps, detail, second, bois, sombre, metal | 6 | non | aucun | epee | 0.483 | Bipede | haute |
| Héron de la sylve | `heron_de_la_sylve` | `ReplicatedStorage/MonsterVisuals/heron_de_la_sylve` | 40 à 69 | 4.28 × 2.4 × 1.87 | sombre, ivoire, corps, detail, second | 5 | non | ailes | — | 0.586 | Volant | haute |
| Ours des fougères | `ours_des_fougeres` | `ReplicatedStorage/MonsterVisuals/ours_des_fougeres` | 40 à 69 | 1.23 × 2.3 × 3.05 | corps, detail, second, ivoire, sombre | 5 | non | aucun | — | 0.574 | Quadrupede | haute |
| Anguille des clairières | `anguille_des_clairieres` | `ReplicatedStorage/MonsterVisuals/anguille_des_clairieres` | 40 à 69 | 3.53 × 4 × 6.9 | corps, detail, second, ivoire, sombre | 5 | non | aucun | — | 0.521 | Serpentiforme | haute |
| Bûcheron moussu | `bucheron_moussu` | `ReplicatedStorage/MonsterVisuals/bucheron_moussu` | 40 à 69 | 3.89 × 5.8 × 2.35 | detail, corps, second, sombre, metal | 5 | non | aucun | — | 0.631 | Bipede | haute |
| Panthère des chênes | `panthere_des_chenes` | `ReplicatedStorage/MonsterVisuals/panthere_des_chenes` | 40 à 69 | 2.11 × 2.4 × 3.41 | second, corps, ivoire, sombre | 4 | non | queue | — | 0.606 | Quadrupede | haute |
| Coléoptère des fougères | `coleoptere_des_fougeres` | `ReplicatedStorage/MonsterVisuals/coleoptere_des_fougeres` | 40 à 69 | 4.72 × 3 × 2.89 | second, detail, ivoire, corps, sombre | 5 | non | aucun | — | 0.733 | Hexapode | moyenne |
| Colosse des chênes | `colosse_des_chenes` | `ReplicatedStorage/MonsterVisuals/colosse_des_chenes` | 40 à 69 | 8.06 × 7.1 × 3.1 | second, detail, corps | 3 | non | aucun | — | 0.752 | Massif | haute |
| Spectre-lanterne des clairières | `spectre_lanterne_des_clairieres` | `ReplicatedStorage/MonsterVisuals/spectre_lanterne_des_clairieres` | 40 à 69 | 3.37 × 3.9 × 3.37 | second, corps, detail, metal, sombre | 5 | non | aucun | — | 0.598 | Flottant | haute |
| Corbeau des chênes | `corbeau_des_chenes` | `ReplicatedStorage/MonsterVisuals/corbeau_des_chenes` | 40 à 69 | 5.9 × 2.6 × 2.06 | ivoire, corps, second, detail, sombre | 5 | non | aucun | — | 0.598 | Volant | haute |
| Yack moussu | `yack_moussu` | `ReplicatedStorage/MonsterVisuals/yack_moussu` | 40 à 69 | 2.09 × 3.5 × 5.19 | corps, detail, second, sombre | 4 | non | aucun | — | 0.611 | Quadrupede | haute |
| Antilope des chênes | `antilope_des_chenes` | `ReplicatedStorage/MonsterVisuals/antilope_des_chenes` | 40 à 69 | 1.93 × 3.1 × 4.78 | corps, second, ivoire, sombre | 4 | non | aucun | — | 0.426 | Quadrupede | haute |
| Chacal des fougères | `chacal_des_fougeres` | `ReplicatedStorage/MonsterVisuals/chacal_des_fougeres` | 40 à 69 | 1.81 × 3.3 × 5.95 | corps, second, ivoire, sombre | 4 | non | queue | — | 0.395 | Quadrupede | haute |
| Taureau des racines | `taureau_des_racines` | `ReplicatedStorage/MonsterVisuals/taureau_des_racines` | 40 à 69 | 3.56 × 2.3 × 8.69 | corps, ivoire, second, sombre, detail | 5 | non | queue | — | 0.676 | Quadrupede | haute |
| Pangolin enchanté | `pangolin_enchante` | `ReplicatedStorage/MonsterVisuals/pangolin_enchante` | 40 à 69 | 2.55 × 2.9 × 4.13 | corps, second, ivoire, sombre | 4 | non | queue | — | 0.54 | Quadrupede | haute |
| Spadassin sylvestre | `spadassin_sylvestre` | `ReplicatedStorage/MonsterVisuals/spadassin_sylvestre` | 40 à 69 | 5.4 × 5.3 × 2.18 | detail, corps, second, bois, sombre, ivoire, metal | 7 | non | aucun | epee | 0.578 | Bipede | haute |
| Homard moussu | `homard_moussu` | `ReplicatedStorage/MonsterVisuals/homard_moussu` | 40 à 69 | 7.21 × 3.3 × 7.07 | second, corps, ivoire, detail, sombre | 5 | non | pinces, mandibules | — | 0.754 | Crustace | haute |
| Nécromant des clairières | `necromant_des_clairieres` | `ReplicatedStorage/MonsterVisuals/necromant_des_clairieres` | 40 à 69 | 2.96 × 4.7 × 1.94 | corps, detail, second, bois, sombre, metal | 6 | non | aucun | epee | 0.467 | Bipede | haute |
| Gargouille des chênes | `gargouille_des_chenes` | `ReplicatedStorage/MonsterVisuals/gargouille_des_chenes` | 40 à 69 | 8.18 × 7.2 × 3.04 | detail, corps, second | 3 | non | aucun | — | 0.663 | Massif | haute |
| Mouette murmurante | `mouette_murmurante` | `ReplicatedStorage/MonsterVisuals/mouette_murmurante` | 40 à 69 | 9.53 × 4.2 × 3.83 | corps, ivoire, detail, second, sombre | 5 | non | aucun | — | 0.616 | Volant | haute |
| Spectre enchanté | `spectre_enchante` | `ReplicatedStorage/MonsterVisuals/spectre_enchante` | 40 à 69 | 2.55 × 3 × 1.3 | detail, corps, second, sombre | 4 | non | aucun | — | 0.686 | Flottant | haute |
| Slime des clairières | `slime_des_clairieres` | `ReplicatedStorage/MonsterVisuals/slime_des_clairieres` | 40 à 69 | 2.6 × 2.4 × 2.18 | corps, second, ivoire, detail, sombre | 5 | non | aucun | — | 0.543 | Amorphe | haute |
| Murène des sous-bois | `murene_des_sous_bois` | `ReplicatedStorage/MonsterVisuals/murene_des_sous_bois` | 40 à 69 | 2.8 × 3.6 × 5.01 | corps, second, ivoire, sombre | 4 | non | aucun | — | 0.738 | Serpentiforme | haute |
| Cerf Blanc des Brumes (boss) | `cerf_blanc_des_brumes` | `ReplicatedStorage/MonsterVisuals/cerf_blanc_des_brumes` | 40 à 69 | 7.88 × 10.1 × 7.1 | corps, second, detail, or, sombre | 5 | non | aucun | — | 0.779 | Quadrupede | haute |

## Tourbières noires (région brume_noire, niveaux 60 à 89)

| Nom | Id | Chemin | Niveaux | l × h × L (studs) | Maillages (rôles) | Nb | Humanoid/Motor6D | Membres visibles | Arme tenue | Luminance | Morphotype | Confiance |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Crapaud de tourbe | `crapaud_de_tourbe` | `ReplicatedStorage/MonsterVisuals/crapaud_de_tourbe` | 60 à 89 | 5.58 × 3.2 × 4.12 | corps, second, ivoire, sombre | 4 | non | pattes | — | 0.511 | Amorphe | basse |
| Noyé | `noye` | `ReplicatedStorage/MonsterVisuals/noye` | 60 à 89 | 3.94 × 5.4 × 2.09 | corps, sombre, second, detail | 4 | non | aucun | — | 0.443 | Bipede | haute |
| Feu-follet | `feu_follet` | `ReplicatedStorage/MonsterVisuals/feu_follet` | 60 à 89 | 3.54 × 3.4 × 2.51 | detail, corps, second, sombre | 4 | non | aucun | — | 0.845 | Flottant | haute |
| Sangsue géante | `sangsue_geante` | `ReplicatedStorage/MonsterVisuals/sangsue_geante` | 60 à 89 | 2.78 × 3 × 5.18 | corps, second, detail, ivoire, sombre | 5 | non | aucun | — | 0.323 | Serpentiforme | haute |
| Libellule des vases | `libellule_des_vases` | `ReplicatedStorage/MonsterVisuals/libellule_des_vases` | 60 à 89 | 5.5 × 3 × 4.43 | corps, second, detail, sombre | 4 | non | ailes, dard | — | 0.566 | Volant | haute |
| Tortue de fange | `tortue_de_fange` | `ReplicatedStorage/MonsterVisuals/tortue_de_fange` | 60 à 89 | 5 × 3.4 × 4.97 | second, ivoire, corps, sombre, detail | 5 | non | aucun | — | 0.493 | Hexapode | basse |
| Héron pâle | `heron_pale` | `ReplicatedStorage/MonsterVisuals/heron_pale` | 60 à 89 | 10.82 × 4.4 × 3.78 | corps, ivoire, second, detail, sombre | 5 | non | aucun | — | 0.81 | Volant | haute |
| Esprit pâle | `esprit_pale` | `ReplicatedStorage/MonsterVisuals/esprit_pale` | 60 à 89 | 4.14 × 4.8 × 4.15 | second, corps, detail, sombre | 4 | non | aucun | — | 0.77 | Flottant | haute |
| Lémur des marécages | `lemur_des_marecages` | `ReplicatedStorage/MonsterVisuals/lemur_des_marecages` | 60 à 89 | 0.97 × 2.1 × 3.65 | detail, corps, second, sombre | 4 | non | queue | — | 0.523 | Quadrupede | haute |
| Lancier égaré | `lancier_egare` | `ReplicatedStorage/MonsterVisuals/lancier_egare` | 60 à 89 | 3.65 × 5 × 2.18 | corps, second, detail, sombre, metal | 5 | non | aucun | — | 0.385 | Bipede | haute |
| Papillon des lanternes | `papillon_des_lanternes` | `ReplicatedStorage/MonsterVisuals/papillon_des_lanternes` | 60 à 89 | 9.84 × 4 × 4.69 | corps, ivoire, second, detail, sombre | 5 | non | aucun | — | 0.717 | Volant | haute |
| Antilope des tourbières | `antilope_des_tourbieres` | `ReplicatedStorage/MonsterVisuals/antilope_des_tourbieres` | 60 à 89 | 1.77 × 3.3 × 4.38 | corps, detail, second, ivoire, sombre | 5 | non | aucun | — | 0.632 | Quadrupede | haute |
| Lancier fantomatique | `lancier_fantomatique` | `ReplicatedStorage/MonsterVisuals/lancier_fantomatique` | 60 à 89 | 2.52 × 4.2 × 1.73 | corps, detail, second, bois, sombre, or, metal | 7 | non | aucun | lance | 0.43 | Bipede | haute |
| Chèvre égarée | `chevre_egaree` | `ReplicatedStorage/MonsterVisuals/chevre_egaree` | 60 à 89 | 1.37 × 2.5 × 3.4 | corps, detail, second, sombre | 4 | non | aucun | — | 0.399 | Quadrupede | haute |
| Coléoptère des joncs | `coleoptere_des_joncs` | `ReplicatedStorage/MonsterVisuals/coleoptere_des_joncs` | 60 à 89 | 5.98 × 3.8 × 3.66 | second, detail, ivoire, corps, sombre | 5 | non | aucun | — | 0.64 | Hexapode | moyenne |
| Renard luisant | `renard_luisant` | `ReplicatedStorage/MonsterVisuals/renard_luisant` | 60 à 89 | 1.85 × 2.1 × 2.28 | second, corps, ivoire, sombre | 4 | non | aucun | — | 0.57 | Quadrupede | haute |
| Basilic des brumes | `basilic_des_brumes` | `ReplicatedStorage/MonsterVisuals/basilic_des_brumes` | 60 à 89 | 4.6 × 4.9 × 8.12 | corps, second, detail, ivoire, sombre | 5 | non | nageoires | — | 0.654 | Serpentiforme | haute |
| Chevalier luisant | `chevalier_luisant` | `ReplicatedStorage/MonsterVisuals/chevalier_luisant` | 60 à 89 | 2.7 × 4.5 × 1.35 | corps, detail, second, sombre, bois, or, metal | 7 | non | aucun | lance | 0.597 | Bipede | haute |
| Paon des tourbières | `paon_des_tourbieres` | `ReplicatedStorage/MonsterVisuals/paon_des_tourbieres` | 60 à 89 | 6.38 × 3.3 × 3.83 | sombre, corps, detail, second | 4 | non | ailes | — | 0.439 | Volant | haute |
| Chacal des brumes | `chacal_des_brumes` | `ReplicatedStorage/MonsterVisuals/chacal_des_brumes` | 60 à 89 | 1.69 × 2.6 × 6.01 | corps, detail, second, sombre | 4 | non | queue | — | 0.693 | Quadrupede | haute |
| Revenant égaré | `revenant_egare` | `ReplicatedStorage/MonsterVisuals/revenant_egare` | 60 à 89 | 4.75 × 5.2 × 4.73 | second, metal, corps, detail, sombre | 5 | non | aucun | — | 0.531 | Flottant | haute |
| Mille-pattes fantomatique | `mille_pattes_fantomatique` | `ReplicatedStorage/MonsterVisuals/mille_pattes_fantomatique` | 60 à 89 | 5.39 × 2.9 × 3.89 | second, ivoire, corps, sombre | 4 | non | aucun | — | 0.591 | Hexapode | moyenne |
| Cigogne des joncs | `cigogne_des_joncs` | `ReplicatedStorage/MonsterVisuals/cigogne_des_joncs` | 60 à 89 | 7.26 × 3.2 × 2.54 | ivoire, corps, second, detail, sombre | 5 | non | aucun | — | 0.719 | Volant | haute |
| Colosse égaré | `colosse_egare` | `ReplicatedStorage/MonsterVisuals/colosse_egare` | 60 à 89 | 6.59 × 5.8 × 2.54 | second, detail, corps | 3 | non | aucun | — | 0.703 | Massif | haute |
| Libellule pâle | `libellule_pale` | `ReplicatedStorage/MonsterVisuals/libellule_pale` | 60 à 89 | 8.69 × 3.7 × 3.04 | corps, ivoire, detail, second, sombre | 5 | non | aucun | — | 0.788 | Volant | haute |
| Naga nocturne | `naga_nocturne` | `ReplicatedStorage/MonsterVisuals/naga_nocturne` | 60 à 89 | 2.64 × 3.4 × 4.73 | corps, second, ivoire, sombre | 4 | non | aucun | — | 0.406 | Serpentiforme | haute |
| Lémur des tourbières | `lemur_des_tourbieres` | `ReplicatedStorage/MonsterVisuals/lemur_des_tourbieres` | 60 à 89 | 1.28 × 2.4 × 3.18 | corps, detail, second, sombre | 4 | non | aucun | — | 0.43 | Quadrupede | haute |
| Cerf des nénuphars | `cerf_des_nenuphars` | `ReplicatedStorage/MonsterVisuals/cerf_des_nenuphars` | 60 à 89 | 2.2 × 2.5 × 2.71 | second, corps, detail, sombre | 4 | non | aucun | — | 0.691 | Quadrupede | haute |
| Gelée pâle | `gelee_pale` | `ReplicatedStorage/MonsterVisuals/gelee_pale` | 60 à 89 | 2.8 × 2.5 × 2.6 | corps, second, ivoire, sombre | 4 | non | aucun | — | 0.7 | Amorphe | haute |
| Bûcheron des nénuphars | `bucheron_des_nenuphars` | `ReplicatedStorage/MonsterVisuals/bucheron_des_nenuphars` | 60 à 89 | 4.16 × 5.7 × 2.08 | corps, detail, second, sombre, metal | 5 | non | aucun | — | 0.67 | Bipede | haute |
| Éboulis du bourbier | `eboulis_du_bourbier` | `ReplicatedStorage/MonsterVisuals/eboulis_du_bourbier` | 60 à 89 | 5.08 × 5.7 × 2.04 | corps, detail, second, bois, or, metal | 6 | non | aucun | lance | 0.56 | Massif | haute |
| Tapir fantomatique | `tapir_fantomatique` | `ReplicatedStorage/MonsterVisuals/tapir_fantomatique` | 60 à 89 | 1.85 × 2.1 × 2.28 | corps, second, detail, sombre | 4 | non | aucun | — | 0.673 | Quadrupede | haute |
| Mère des Noyés (boss) | `mere_des_noyes` | `ReplicatedStorage/MonsterVisuals/mere_des_noyes` | 60 à 89 | 10.04 × 9.7 × 9.65 | detail, second, corps, metal, sombre | 5 | non | tentacules | — | 0.512 | Flottant | haute |

## Fosses du Col (région col_noir, niveaux 80 à 109)

| Nom | Id | Chemin | Niveaux | l × h × L (studs) | Maillages (rôles) | Nb | Humanoid/Motor6D | Membres visibles | Arme tenue | Luminance | Morphotype | Confiance |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Gobelin mineur | `gobelin_mineur` | `ReplicatedStorage/MonsterVisuals/gobelin_mineur` | 80 à 109 | 3.36 × 3.8 × 1.76 | corps, ivoire, second, metal, sombre, bois, detail | 7 | non | aucun | pioche | 0.537 | Bipede | haute |
| Golem de schiste | `golem_de_schiste` | `ReplicatedStorage/MonsterVisuals/golem_de_schiste` | 80 à 109 | 6.16 × 6.4 × 3.83 | detail, corps, second | 3 | non | aucun | — | 0.509 | Massif | haute |
| Chauve-souris de fosse | `chauve_souris_de_fosse` | `ReplicatedStorage/MonsterVisuals/chauve_souris_de_fosse` | 80 à 109 | 5.35 × 3 × 2.44 | sombre, corps, detail, second, ivoire | 5 | non | ailes | — | 0.329 | Volant | haute |
| Scolopendre de veine | `scolopendre_de_veine` | `ReplicatedStorage/MonsterVisuals/scolopendre_de_veine` | 80 à 109 | 2.67 × 2.6 × 3.88 | corps, sombre, second, ivoire, detail | 5 | non | pattes, mandibules | — | 0.406 | Serpentiforme | basse |
| Bouquetin ferreux | `bouquetin_ferreux` | `ReplicatedStorage/MonsterVisuals/bouquetin_ferreux` | 80 à 109 | 2.37 × 4.2 × 5.88 | corps, ivoire, second, sombre | 4 | non | aucun | — | 0.506 | Quadrupede | haute |
| Cloporte de minerai | `cloporte_de_minerai` | `ReplicatedStorage/MonsterVisuals/cloporte_de_minerai` | 80 à 109 | 3.79 × 2.6 × 2.98 | second, detail, corps, ivoire, sombre | 5 | non | antennes | — | 0.504 | Hexapode | moyenne |
| Yack blanc | `yack_blanc` | `ReplicatedStorage/MonsterVisuals/yack_blanc` | 80 à 109 | 2.6 × 4.6 × 6.44 | corps, second, ivoire, sombre | 4 | non | aucun | — | 0.829 | Quadrupede | haute |
| Tamanoir alpin | `tamanoir_alpin` | `ReplicatedStorage/MonsterVisuals/tamanoir_alpin` | 80 à 109 | 1.71 × 3.2 × 4.25 | corps, detail, ivoire, second, sombre | 5 | non | aucun | — | 0.492 | Quadrupede | haute |
| Rat des pics | `rat_des_pics` | `ReplicatedStorage/MonsterVisuals/rat_des_pics` | 80 à 109 | 1.28 × 2 × 4.21 | corps, second, ivoire, sombre | 4 | non | queue | — | 0.554 | Quadrupede | haute |
| Homard des gorges | `homard_des_gorges` | `ReplicatedStorage/MonsterVisuals/homard_des_gorges` | 80 à 109 | 8.07 × 3.9 × 7.66 | second, corps, ivoire, detail, sombre | 5 | non | mandibules | — | 0.72 | Hexapode | moyenne |
| Couleuvre de granit | `couleuvre_de_granit` | `ReplicatedStorage/MonsterVisuals/couleuvre_de_granit` | 80 à 109 | 5 × 5.4 × 9.32 | corps, second, detail, ivoire, sombre | 5 | non | aucun | — | 0.779 | Serpentiforme | haute |
| Python de givre | `python_de_givre` | `ReplicatedStorage/MonsterVisuals/python_de_givre` | 80 à 109 | 4.7 × 5.1 × 8.12 | corps, second, ivoire, sombre | 4 | non | nageoires | — | 0.691 | Serpentiforme | haute |
| Phénix de granit | `phenix_de_granit` | `ReplicatedStorage/MonsterVisuals/phenix_de_granit` | 80 à 109 | 7.85 × 4.4 × 3.43 | sombre, detail, corps, second | 4 | non | ailes | — | 0.399 | Volant | haute |
| Lémur des éboulis | `lemur_des_eboulis` | `ReplicatedStorage/MonsterVisuals/lemur_des_eboulis` | 80 à 109 | 1.23 × 2.3 × 3.05 | second, corps, detail, sombre | 4 | non | aucun | — | 0.514 | Quadrupede | haute |
| Mucilage de granit | `mucilage_de_granit` | `ReplicatedStorage/MonsterVisuals/mucilage_de_granit` | 80 à 109 | 2.99 × 2.6 × 2.64 | corps, second, ivoire, detail, sombre | 5 | non | aucun | — | 0.552 | Amorphe | haute |
| Héron des cimes | `heron_des_cimes` | `ReplicatedStorage/MonsterVisuals/heron_des_cimes` | 80 à 109 | 6.58 × 2.9 × 2.3 | ivoire, corps, second, detail, sombre | 5 | non | aucun | — | 0.668 | Volant | haute |
| Pillard des crêtes | `pillard_des_cretes` | `ReplicatedStorage/MonsterVisuals/pillard_des_cretes` | 80 à 109 | 4.04 × 5.6 × 1.95 | corps, detail, second, metal, sombre, bois | 6 | non | aucun | epee | 0.484 | Bipede | haute |
| Nécromant des glaciers | `necromant_des_glaciers` | `ReplicatedStorage/MonsterVisuals/necromant_des_glaciers` | 80 à 109 | 5.96 × 5.5 × 2.41 | corps, detail, second, sombre, bois, ivoire | 6 | non | aucun | — | 0.652 | Bipede | haute |
| Colosse des gorges | `colosse_des_gorges` | `ReplicatedStorage/MonsterVisuals/colosse_des_gorges` | 80 à 109 | 5.79 × 5.1 × 2.15 | detail, corps, second | 3 | non | aucun | — | 0.541 | Massif | haute |
| Loup des cimes | `loup_des_cimes` | `ReplicatedStorage/MonsterVisuals/loup_des_cimes` | 80 à 109 | 1.65 × 3 × 5.41 | corps, second, ivoire, sombre | 4 | non | queue | — | 0.7 | Quadrupede | haute |
| Fantôme du vent | `fantome_du_vent` | `ReplicatedStorage/MonsterVisuals/fantome_du_vent` | 80 à 109 | 3.58 × 4.2 × 2.27 | detail, corps, metal, second, sombre | 5 | non | aucun | — | 0.566 | Flottant | haute |
| Grenouille alpine | `grenouille_alpine` | `ReplicatedStorage/MonsterVisuals/grenouille_alpine` | 80 à 109 | 1.87 × 3.5 × 4.65 | corps, detail, second, sombre, ivoire | 5 | non | aucun | — | 0.69 | Quadrupede | haute |
| Rat des glaciers | `rat_des_glaciers` | `ReplicatedStorage/MonsterVisuals/rat_des_glaciers` | 80 à 109 | 2.2 × 2.5 × 2.71 | corps, second, ivoire, sombre | 4 | non | aucun | — | 0.773 | Quadrupede | haute |
| Pangolin des gorges | `pangolin_des_gorges` | `ReplicatedStorage/MonsterVisuals/pangolin_des_gorges` | 80 à 109 | 3.56 × 2.3 × 8.68 | corps, ivoire, second, sombre, detail | 5 | non | queue | — | 0.416 | Quadrupede | haute |
| Chauve-souris des gorges | `chauve_souris_des_gorges` | `ReplicatedStorage/MonsterVisuals/chauve_souris_des_gorges` | 80 à 109 | 5.61 × 2.9 × 2.45 | sombre, ivoire, corps, detail, second | 5 | non | ailes | — | 0.634 | Volant | haute |
| Revenant alpin | `revenant_alpin` | `ReplicatedStorage/MonsterVisuals/revenant_alpin` | 80 à 109 | 3.16 × 3.8 × 1.77 | corps, detail, second, metal, sombre | 5 | non | aucun | — | 0.567 | Flottant | haute |
| Mangouste des neiges | `mangouste_des_neiges` | `ReplicatedStorage/MonsterVisuals/mangouste_des_neiges` | 80 à 109 | 3.53 × 3 × 8.64 | corps, ivoire, second, sombre, detail | 5 | non | queue | — | 0.796 | Quadrupede | haute |
| Prophète des cimes | `prophete_des_cimes` | `ReplicatedStorage/MonsterVisuals/prophete_des_cimes` | 80 à 109 | 2.88 × 4.1 × 1.72 | corps, detail, second, metal, sombre | 5 | non | aucun | — | 0.438 | Bipede | haute |
| Tortue-tank des éboulis | `tortue_tank_des_eboulis` | `ReplicatedStorage/MonsterVisuals/tortue_tank_des_eboulis` | 80 à 109 | 4.09 × 2.5 × 3.75 | second, ivoire, sombre, corps, detail | 5 | non | antennes | — | 0.702 | Hexapode | moyenne |
| Éboulis du col | `eboulis_du_col` | `ReplicatedStorage/MonsterVisuals/eboulis_du_col` | 80 à 109 | 4.33 × 4.5 × 2.69 | detail, corps, second | 3 | non | aucun | — | 0.644 | Massif | haute |
| Garde de givre | `garde_de_givre` | `ReplicatedStorage/MonsterVisuals/garde_de_givre` | 80 à 109 | 3.15 × 4.7 × 1.91 | corps, detail, second, sombre, metal | 5 | non | aucun | — | 0.527 | Bipede | haute |
| Vautour alpin | `vautour_alpin` | `ReplicatedStorage/MonsterVisuals/vautour_alpin` | 80 à 109 | 6.8 × 3 × 2.38 | corps, ivoire, detail, second, sombre | 5 | non | aucun | — | 0.747 | Volant | haute |
| Contremaître de Fer (boss) | `contremaitre_de_fer` | `ReplicatedStorage/MonsterVisuals/contremaitre_de_fer` | 80 à 109 | 11.62 × 11.5 × 5.66 | detail, second, corps, metal, or, bois | 6 | non | aucun | marteau | 0.518 | Massif | haute |
| Matriarche des galeries (boss) | `matriarche_des_galeries` | `ReplicatedStorage/MonsterVisuals/matriarche_des_galeries` | 80 à 109 | 13.36 × 7.6 × 6.09 | sombre, corps, detail, second, ivoire | 5 | non | ailes | — | 0.368 | Volant | haute |

## Dunes de verre (région sablerune, niveaux 105 à 134)

| Nom | Id | Chemin | Niveaux | l × h × L (studs) | Maillages (rôles) | Nb | Humanoid/Motor6D | Membres visibles | Arme tenue | Luminance | Morphotype | Confiance |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Scorpion de verre | `scorpion_de_verre` | `ReplicatedStorage/MonsterVisuals/scorpion_de_verre` | 105 à 134 | 4.8 × 3.2 × 5.25 | second, corps, detail, ivoire, sombre | 5 | non | pinces, dard | — | 0.743 | Octopode | moyenne |
| Momie de sel | `momie_de_sel` | `ReplicatedStorage/MonsterVisuals/momie_de_sel` | 105 à 134 | 4.09 × 5.6 × 2.17 | ivoire, corps, second, detail, sombre | 5 | non | aucun | — | 0.781 | Bipede | haute |
| Ver des dunes | `ver_des_dunes` | `ReplicatedStorage/MonsterVisuals/ver_des_dunes` | 105 à 134 | 4.59 × 5.2 × 8.97 | corps, detail, second, ivoire, sombre | 5 | non | aucun | — | 0.572 | Serpentiforme | haute |
| Chacal vitreux | `chacal_vitreux` | `ReplicatedStorage/MonsterVisuals/chacal_vitreux` | 105 à 134 | 1.82 × 3.4 × 5.98 | corps, detail, second, sombre | 4 | non | queue | — | 0.572 | Quadrupede | haute |
| Vautour des ruines | `vautour_des_ruines` | `ReplicatedStorage/MonsterVisuals/vautour_des_ruines` | 105 à 134 | 11.51 × 4.2 × 5.83 | ivoire, second, corps, detail, sombre | 5 | non | aucun | — | 0.68 | Volant | haute |
| Mirage | `mirage` | `ReplicatedStorage/MonsterVisuals/mirage` | 105 à 134 | 5.49 × 5 × 4.55 | second, detail, corps, sombre | 4 | non | aucun | — | 0.788 | Flottant | haute |
| Renard flamboyant | `renard_flamboyant` | `ReplicatedStorage/MonsterVisuals/renard_flamboyant` | 105 à 134 | 1.56 × 2.6 × 5.11 | corps, detail, second, sombre | 4 | non | queue | — | 0.603 | Quadrupede | haute |
| Gardien des dunes | `gardien_des_dunes` | `ReplicatedStorage/MonsterVisuals/gardien_des_dunes` | 105 à 134 | 6.83 × 7.1 × 3.99 | detail, corps, second | 3 | non | aucun | — | 0.67 | Massif | haute |
| Singe runique | `singe_runique` | `ReplicatedStorage/MonsterVisuals/singe_runique` | 105 à 134 | 2.15 × 3.6 × 5.34 | corps, second, detail, sombre | 4 | non | aucun | — | 0.59 | Quadrupede | haute |
| Antilope de l'ergs | `antilope_de_l_ergs` | `ReplicatedStorage/MonsterVisuals/antilope_de_l_ergs` | 105 à 134 | 1.3 × 2.1 × 4.29 | second, corps, ivoire, sombre | 4 | non | queue | — | 0.834 | Quadrupede | haute |
| Cerf des tombes | `cerf_des_tombes` | `ReplicatedStorage/MonsterVisuals/cerf_des_tombes` | 105 à 134 | 1.66 × 3.1 × 6.26 | corps, second, ivoire, sombre | 4 | non | queue | — | 0.442 | Quadrupede | haute |
| Corbeau des sables | `corbeau_des_sables` | `ReplicatedStorage/MonsterVisuals/corbeau_des_sables` | 105 à 134 | 9.07 × 4 × 3.17 | ivoire, corps, detail, second, sombre | 5 | non | aucun | — | 0.658 | Volant | haute |
| Naga des caravanes | `naga_des_caravanes` | `ReplicatedStorage/MonsterVisuals/naga_des_caravanes` | 105 à 134 | 2.52 × 3.4 × 4.92 | corps, detail, ivoire, second, sombre | 5 | non | aucun | — | 0.526 | Serpentiforme | haute |
| Gardien des sables | `gardien_des_sables` | `ReplicatedStorage/MonsterVisuals/gardien_des_sables` | 105 à 134 | 6.15 × 6.9 × 2.28 | detail, corps, second, bois, or, metal | 6 | non | aucun | lance | 0.636 | Massif | haute |
| Corbeau des canyons | `corbeau_des_canyons` | `ReplicatedStorage/MonsterVisuals/corbeau_des_canyons` | 105 à 134 | 7.94 × 3.5 × 2.77 | corps, ivoire, second, detail, sombre | 5 | non | aucun | — | 0.728 | Volant | haute |
| Spectre-lanterne des oasis | `spectre_lanterne_des_oasis` | `ReplicatedStorage/MonsterVisuals/spectre_lanterne_des_oasis` | 105 à 134 | 4.76 × 5.6 × 2.42 | detail, corps, second, sombre | 4 | non | aucun | — | 0.596 | Flottant | haute |
| Antilope solaire | `antilope_solaire` | `ReplicatedStorage/MonsterVisuals/antilope_solaire` | 105 à 134 | 1.44 × 2.4 × 3.56 | second, corps, detail, sombre | 4 | non | aucun | — | 0.467 | Quadrupede | haute |
| Mouflon des dunes | `mouflon_des_dunes` | `ReplicatedStorage/MonsterVisuals/mouflon_des_dunes` | 105 à 134 | 1.21 × 2.2 × 2.99 | corps, second, ivoire, sombre | 4 | non | aucun | — | 0.561 | Quadrupede | haute |
| Forgeron des caravanes | `forgeron_des_caravanes` | `ReplicatedStorage/MonsterVisuals/forgeron_des_caravanes` | 105 à 134 | 3.26 × 4.4 × 1.6 | corps, detail, second, or, sombre | 5 | non | aucun | sceptre | 0.543 | Bipede | haute |
| Basilic d'ocre | `basilic_d_ocre` | `ReplicatedStorage/MonsterVisuals/basilic_d_ocre` | 105 à 134 | 3.66 × 3.9 × 6.46 | corps, second, detail, ivoire, sombre | 5 | non | nageoires | — | 0.452 | Serpentiforme | haute |
| Buffle des canyons | `buffle_des_canyons` | `ReplicatedStorage/MonsterVisuals/buffle_des_canyons` | 105 à 134 | 1.29 × 2.1 × 4.86 | corps, ivoire, second, sombre | 4 | non | queue | — | 0.643 | Quadrupede | haute |
| Lézard des canyons | `lezard_des_canyons` | `ReplicatedStorage/MonsterVisuals/lezard_des_canyons` | 105 à 134 | 1.55 × 2.9 × 3.85 | detail, corps, second, sombre | 4 | non | aucun | — | 0.445 | Quadrupede | haute |
| Coléoptère des tombes | `coleoptere_des_tombes` | `ReplicatedStorage/MonsterVisuals/coleoptere_des_tombes` | 105 à 134 | 4.42 × 2.7 × 4.05 | second, ivoire, sombre, corps, detail | 5 | non | antennes | — | 0.67 | Hexapode | moyenne |
| Lancier des canyons | `lancier_des_canyons` | `ReplicatedStorage/MonsterVisuals/lancier_des_canyons` | 105 à 134 | 3.79 × 5.4 × 1.92 | corps, detail, second, metal, sombre | 5 | non | aucun | — | 0.491 | Bipede | haute |
| Slime des tombes | `slime_des_tombes` | `ReplicatedStorage/MonsterVisuals/slime_des_tombes` | 105 à 134 | 4.28 × 3.8 × 3.78 | corps, second, ivoire, detail, sombre | 5 | non | aucun | — | 0.648 | Amorphe | haute |
| Spectre-lanterne des sables | `spectre_lanterne_des_sables` | `ReplicatedStorage/MonsterVisuals/spectre_lanterne_des_sables` | 105 à 134 | 4.48 × 4.3 × 3.72 | second, detail, corps, sombre | 4 | non | aucun | — | 0.719 | Flottant | haute |
| Tamanoir des tombes | `tamanoir_des_tombes` | `ReplicatedStorage/MonsterVisuals/tamanoir_des_tombes` | 105 à 134 | 1.93 × 3.6 × 4.78 | detail, corps, second, sombre | 4 | non | aucun | — | 0.473 | Quadrupede | haute |
| Hibou des dunes | `hibou_des_dunes` | `ReplicatedStorage/MonsterVisuals/hibou_des_dunes` | 105 à 134 | 7.13 × 4 × 4.28 | sombre, corps, detail, second | 4 | non | ailes | — | 0.465 | Volant | haute |
| Alchimiste des mirages | `alchimiste_des_mirages` | `ReplicatedStorage/MonsterVisuals/alchimiste_des_mirages` | 105 à 134 | 3.46 × 5 × 2.07 | corps, detail, second, bois, sombre, metal | 6 | non | aucun | marteau | 0.589 | Bipede | haute |
| Barde des tombes | `barde_des_tombes` | `ReplicatedStorage/MonsterVisuals/barde_des_tombes` | 105 à 134 | 2.75 × 4.1 × 1.66 | corps, detail, second, sombre | 4 | non | aucun | — | 0.522 | Bipede | haute |
| Mante solaire | `mante_solaire` | `ReplicatedStorage/MonsterVisuals/mante_solaire` | 105 à 134 | 4.72 × 2.9 × 4.46 | second, ivoire, corps, detail, sombre | 5 | non | mandibules | — | 0.709 | Hexapode | moyenne |
| Hibou de l'ergs | `hibou_de_l_ergs` | `ReplicatedStorage/MonsterVisuals/hibou_de_l_ergs` | 105 à 134 | 5.91 × 2.7 × 3.54 | sombre, corps, detail, second | 4 | non | ailes | — | 0.575 | Volant | haute |
| Archiviste Desséché (boss) | `archiviste_desseche` | `ReplicatedStorage/MonsterVisuals/archiviste_desseche` | 105 à 134 | 10.01 × 10.1 × 5.2 | ivoire, detail, corps, second, sombre, or, bois | 7 | non | aucun | sceptre | 0.694 | Bipede | haute |

## Crêtes gelées (région couronne_blanche, niveaux 130 à 159)

| Nom | Id | Chemin | Niveaux | l × h × L (studs) | Maillages (rôles) | Nb | Humanoid/Motor6D | Membres visibles | Arme tenue | Luminance | Morphotype | Confiance |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Loup blanc | `loup_blanc` | `ReplicatedStorage/MonsterVisuals/loup_blanc` | 130 à 159 | 2.36 × 3.8 × 7.76 | second, corps, ivoire, sombre | 4 | non | queue | — | 0.773 | Quadrupede | haute |
| Yéti de crête | `yeti_de_crete` | `ReplicatedStorage/MonsterVisuals/yeti_de_crete` | 130 à 159 | 7.15 × 7 × 2.91 | second, corps, detail, ivoire, sombre | 5 | non | aucun | — | 0.697 | Massif | haute |
| Revenant gelé | `revenant_gele` | `ReplicatedStorage/MonsterVisuals/revenant_gele` | 130 à 159 | 3.94 × 5.6 × 2.27 | detail, corps, second, sombre, bois, metal | 6 | non | aucun | epee | 0.668 | Bipede | haute |
| Gelée de givre | `gelee_de_givre` | `ReplicatedStorage/MonsterVisuals/gelee_de_givre` | 130 à 159 | 3.69 × 3.4 × 3.24 | second, corps, ivoire, sombre | 4 | non | aucun | — | 0.838 | Amorphe | haute |
| Harfang tranchant | `harfang_tranchant` | `ReplicatedStorage/MonsterVisuals/harfang_tranchant` | 130 à 159 | 9.39 × 4 × 4.97 | corps, ivoire, detail, second, sombre | 5 | non | aucun | — | 0.801 | Volant | haute |
| Tique des neiges | `tique_des_neiges` | `ReplicatedStorage/MonsterVisuals/tique_des_neiges` | 130 à 159 | 4.56 × 2.8 × 4.3 | second, ivoire, corps, detail, sombre | 5 | non | mandibules | — | 0.542 | Hexapode | moyenne |
| Lion de cristal | `lion_de_cristal` | `ReplicatedStorage/MonsterVisuals/lion_de_cristal` | 130 à 159 | 2.14 × 4 × 5.31 | corps, detail, second, sombre | 4 | non | aucun | — | 0.722 | Quadrupede | haute |
| Basilic de la couronne | `basilic_de_la_couronne` | `ReplicatedStorage/MonsterVisuals/basilic_de_la_couronne` | 130 à 159 | 4.35 × 5.3 × 7.37 | corps, second, ivoire, sombre | 4 | non | nageoires | — | 0.481 | Serpentiforme | haute |
| Fennec de glace | `fennec_de_glace` | `ReplicatedStorage/MonsterVisuals/fennec_de_glace` | 130 à 159 | 1.61 × 3.4 × 6.06 | corps, second, ivoire, sombre | 4 | non | queue | — | 0.518 | Quadrupede | haute |
| Phénix de glace | `phenix_de_glace` | `ReplicatedStorage/MonsterVisuals/phenix_de_glace` | 130 à 159 | 9.86 × 4.2 × 4.7 | ivoire, corps, detail, second, sombre | 5 | non | aucun | — | 0.719 | Volant | haute |
| Faucon des congères | `faucon_des_congeres` | `ReplicatedStorage/MonsterVisuals/faucon_des_congeres` | 130 à 159 | 9.74 × 3.5 × 5.16 | corps, ivoire, detail, second, sombre | 5 | non | aucun | — | 0.61 | Volant | haute |
| Antilope des neiges | `antilope_des_neiges` | `ReplicatedStorage/MonsterVisuals/antilope_des_neiges` | 130 à 159 | 1.67 × 2.6 × 4.13 | corps, second, ivoire, sombre | 4 | non | aucun | — | 0.56 | Quadrupede | haute |
| Blaireau scintillant | `blaireau_scintillant` | `ReplicatedStorage/MonsterVisuals/blaireau_scintillant` | 130 à 159 | 1.98 × 3.5 × 4.9 | corps, detail, second, ivoire, sombre | 5 | non | aucun | — | 0.536 | Quadrupede | haute |
| Ours des igloos | `ours_des_igloos` | `ReplicatedStorage/MonsterVisuals/ours_des_igloos` | 130 à 159 | 1.55 × 2.9 × 3.85 | corps, detail, second, sombre | 4 | non | aucun | — | 0.452 | Quadrupede | haute |
| Python scintillant | `python_scintillant` | `ReplicatedStorage/MonsterVisuals/python_scintillant` | 130 à 159 | 3.18 × 4.3 × 6.23 | corps, detail, ivoire, second, sombre | 5 | non | aucun | — | 0.694 | Serpentiforme | haute |
| Scarabée de glace | `scarabee_de_glace` | `ReplicatedStorage/MonsterVisuals/scarabee_de_glace` | 130 à 159 | 6.16 × 3.3 × 5.46 | second, corps, ivoire, detail, sombre | 5 | non | mandibules, pinces, antennes | — | 0.669 | Crustace | haute |
| Papillon scintillant | `papillon_scintillant` | `ReplicatedStorage/MonsterVisuals/papillon_scintillant` | 130 à 159 | 5.87 × 2.5 × 3.11 | corps, ivoire, detail, second, sombre | 5 | non | aucun | — | 0.509 | Volant | haute |
| Sorcière de la couronne | `sorciere_de_la_couronne` | `ReplicatedStorage/MonsterVisuals/sorciere_de_la_couronne` | 130 à 159 | 2.75 × 3.3 × 1.42 | corps, detail, second, sombre, bois, metal | 6 | non | aucun | marteau | 0.509 | Bipede | haute |
| Mouflon cristallin | `mouflon_cristallin` | `ReplicatedStorage/MonsterVisuals/mouflon_cristallin` | 130 à 159 | 4.54 × 3.6 × 11.08 | corps, second, detail, sombre | 4 | non | queue | — | 0.711 | Quadrupede | haute |
| Nautile des banquises | `nautile_des_banquises` | `ReplicatedStorage/MonsterVisuals/nautile_des_banquises` | 130 à 159 | 6.6 × 2.8 × 6.5 | corps, second, ivoire, sombre | 4 | non | pinces | — | 0.617 | Crustace | haute |
| Âme des congères | `ame_des_congeres` | `ReplicatedStorage/MonsterVisuals/ame_des_congeres` | 130 à 159 | 4.94 × 4.5 × 3.5 | detail, corps, second, sombre | 4 | non | aucun | — | 0.621 | Flottant | haute |
| Totem des congères | `totem_des_congeres` | `ReplicatedStorage/MonsterVisuals/totem_des_congeres` | 130 à 159 | 6.64 × 6.9 × 3.92 | detail, corps, second | 3 | non | aucun | — | 0.464 | Massif | haute |
| Brigand des congères | `brigand_des_congeres` | `ReplicatedStorage/MonsterVisuals/brigand_des_congeres` | 130 à 159 | 3.8 × 5.2 × 1.9 | corps, detail, second, sombre | 4 | non | aucun | — | 0.6 | Bipede | haute |
| Faucheur des banquises | `faucheur_des_banquises` | `ReplicatedStorage/MonsterVisuals/faucheur_des_banquises` | 130 à 159 | 2.19 × 3.3 × 1.07 | corps, detail, second, or, sombre, metal, bois | 7 | non | aucun | sceptre | 0.689 | Bipede | haute |
| Gélatin des aurores | `gelatin_des_aurores` | `ReplicatedStorage/MonsterVisuals/gelatin_des_aurores` | 130 à 159 | 4.08 × 2.9 × 3.4 | second, corps, ivoire, sombre | 4 | non | tentacules | — | 0.489 | Amorphe | haute |
| Grenouille des neiges | `grenouille_des_neiges` | `ReplicatedStorage/MonsterVisuals/grenouille_des_neiges` | 130 à 159 | 1.76 × 3.4 × 6.62 | corps, detail, second, sombre, ivoire | 5 | non | queue | — | 0.501 | Quadrupede | haute |
| Paon des aurores | `paon_des_aurores` | `ReplicatedStorage/MonsterVisuals/paon_des_aurores` | 130 à 159 | 6.38 × 3.3 × 3.26 | sombre, detail, corps, second | 4 | non | ailes | — | 0.392 | Volant | haute |
| Lionne de la couronne | `lionne_de_la_couronne` | `ReplicatedStorage/MonsterVisuals/lionne_de_la_couronne` | 130 à 159 | 1.12 × 2.1 × 2.79 | detail, corps, second, sombre | 4 | non | aucun | — | 0.626 | Quadrupede | haute |
| Lynx des congères | `lynx_des_congeres` | `ReplicatedStorage/MonsterVisuals/lynx_des_congeres` | 130 à 159 | 2.37 × 2.7 × 3.88 | corps, second, ivoire, sombre | 4 | non | queue | — | 0.824 | Quadrupede | haute |
| Statue des igloos | `statue_des_igloos` | `ReplicatedStorage/MonsterVisuals/statue_des_igloos` | 130 à 159 | 5 × 5.2 × 3.11 | detail, corps, second | 3 | non | aucun | — | 0.714 | Massif | haute |
| Barde des igloos | `barde_des_igloos` | `ReplicatedStorage/MonsterVisuals/barde_des_igloos` | 130 à 159 | 2.28 × 3.8 × 1.36 | corps, detail, second, sombre, bois, or, metal | 7 | non | aucun | lance | 0.485 | Bipede | haute |
| Esprit givré | `esprit_givre` | `ReplicatedStorage/MonsterVisuals/esprit_givre` | 130 à 159 | 3.92 × 4.6 × 2.36 | detail, corps, second, sombre | 4 | non | aucun | — | 0.538 | Flottant | haute |
| Gardien du Col Glacé (boss) | `gardien_du_col_glace` | `ReplicatedStorage/MonsterVisuals/gardien_du_col_glace` | 130 à 159 | 11.7 × 12.6 × 6.8 | detail, corps, second, or | 4 | non | aucun | epee_geante | 0.787 | Massif | haute |

## Coulées de Brasillon (région cendres_vives, niveaux 150 à 179)

| Nom | Id | Chemin | Niveaux | l × h × L (studs) | Maillages (rôles) | Nb | Humanoid/Motor6D | Membres visibles | Arme tenue | Luminance | Morphotype | Confiance |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Salamandre | `salamandre` | `ReplicatedStorage/MonsterVisuals/salamandre` | 150 à 179 | 3.24 × 2.8 × 7.91 | corps, detail, sombre, second | 4 | non | queue | — | 0.348 | Quadrupede | haute |
| Élémentaire de lave | `elementaire_de_lave` | `ReplicatedStorage/MonsterVisuals/elementaire_de_lave` | 150 à 179 | 6.72 × 6.4 × 2.74 | detail, corps, second | 3 | non | aucun | — | 0.599 | Massif | haute |
| Forgeron calciné | `forgeron_calcine` | `ReplicatedStorage/MonsterVisuals/forgeron_calcine` | 150 à 179 | 5 × 6 × 2.36 | corps, detail, second, sombre, metal, bois | 6 | non | aucun | marteau | 0.343 | Bipede | haute |
| Scarabée-braise | `scarabee_braise` | `ReplicatedStorage/MonsterVisuals/scarabee_braise` | 150 à 179 | 4.58 × 2.8 × 4.34 | second, ivoire, sombre, corps, detail | 5 | non | antennes | — | 0.52 | Hexapode | moyenne |
| Phalène de cendre | `phalene_de_cendre` | `ReplicatedStorage/MonsterVisuals/phalene_de_cendre` | 150 à 179 | 5.31 × 3.6 × 3.76 | corps, detail, second, sombre | 4 | non | ailes, antennes | — | 0.593 | Volant | haute |
| Scorie bouillante | `scorie_bouillante` | `ReplicatedStorage/MonsterVisuals/scorie_bouillante` | 150 à 179 | 3.91 × 3.6 × 3.48 | corps, second, ivoire, detail, sombre | 5 | non | aucun | — | 0.477 | Amorphe | haute |
| Loup rose | `loup_rose` | `ReplicatedStorage/MonsterVisuals/loup_rose` | 150 à 179 | 1.86 × 3 × 6.13 | corps, second, ivoire, sombre | 4 | non | queue | — | 0.753 | Quadrupede | haute |
| Pangolin des forges | `pangolin_des_forges` | `ReplicatedStorage/MonsterVisuals/pangolin_des_forges` | 150 à 179 | 1.29 × 2.5 × 4.86 | corps, detail, second, sombre | 4 | non | queue | — | 0.524 | Quadrupede | haute |
| Gardien ardent | `gardien_ardent` | `ReplicatedStorage/MonsterVisuals/gardien_ardent` | 150 à 179 | 6.67 × 7.5 × 3.94 | detail, corps, second, bois, or, metal | 6 | non | aucun | lance | 0.477 | Massif | haute |
| Naga des forges | `naga_des_forges` | `ReplicatedStorage/MonsterVisuals/naga_des_forges` | 150 à 179 | 2.89 × 3.9 × 5.42 | corps, ivoire, second, sombre | 4 | non | aucun | — | 0.521 | Serpentiforme | haute |
| Paon des cratères | `paon_des_crateres` | `ReplicatedStorage/MonsterVisuals/paon_des_crateres` | 150 à 179 | 8.97 × 4.1 × 4.59 | sombre, detail, ivoire, corps, second | 5 | non | ailes | — | 0.562 | Volant | haute |
| Coléoptère du magma | `coleoptere_du_magma` | `ReplicatedStorage/MonsterVisuals/coleoptere_du_magma` | 150 à 179 | 4.88 × 3.1 × 3.35 | second, detail, ivoire, sombre, corps | 5 | non | antennes | — | 0.745 | Hexapode | moyenne |
| Vautour ardent | `vautour_ardent` | `ReplicatedStorage/MonsterVisuals/vautour_ardent` | 150 à 179 | 6.57 × 3 × 2.87 | sombre, ivoire, corps, detail, second | 5 | non | ailes | — | 0.486 | Volant | haute |
| Kiwi-chat rougeoyant | `kiwi_chat_rougeoyant` | `ReplicatedStorage/MonsterVisuals/kiwi_chat_rougeoyant` | 150 à 179 | 9.3 × 4.1 × 3.25 | corps, ivoire, second, detail, sombre | 5 | non | aucun | — | 0.75 | Volant | haute |
| Loutre incandescente | `loutre_incandescente` | `ReplicatedStorage/MonsterVisuals/loutre_incandescente` | 150 à 179 | 1.7 × 3.1 × 4.23 | corps, ivoire, second, sombre | 4 | non | aucun | — | 0.796 | Quadrupede | haute |
| Crabe du magma | `crabe_du_magma` | `ReplicatedStorage/MonsterVisuals/crabe_du_magma` | 150 à 179 | 6.51 × 4 × 5.48 | second, ivoire, corps, sombre | 4 | non | aucun | — | 0.619 | Hexapode | moyenne |
| Chat incandescent | `chat_incandescent` | `ReplicatedStorage/MonsterVisuals/chat_incandescent` | 150 à 179 | 2.94 × 2.1 × 7.18 | corps, second, ivoire, sombre, detail | 5 | non | queue | — | 0.649 | Quadrupede | haute |
| Garde ardent | `garde_ardent` | `ReplicatedStorage/MonsterVisuals/garde_ardent` | 150 à 179 | 3.7 × 4.8 × 2.47 | corps, detail, second, sombre, or, bois, metal | 7 | non | aucun | sceptre | 0.465 | Bipede | haute |
| Fantôme des cratères | `fantome_des_crateres` | `ReplicatedStorage/MonsterVisuals/fantome_des_crateres` | 150 à 179 | 2.64 × 3.1 × 1.59 | detail, corps, metal, second, sombre | 5 | non | aucun | — | 0.576 | Flottant | haute |
| Crapaud des cendres | `crapaud_des_cendres` | `ReplicatedStorage/MonsterVisuals/crapaud_des_cendres` | 150 à 179 | 1.3 × 2.3 × 3.22 | corps, ivoire, second, sombre | 4 | non | aucun | — | 0.488 | Quadrupede | haute |
| Gelée des cratères | `gelee_des_crateres` | `ReplicatedStorage/MonsterVisuals/gelee_des_crateres` | 150 à 179 | 4.23 × 3.9 × 3.72 | second, corps, ivoire, sombre | 4 | non | aucun | — | 0.57 | Amorphe | haute |
| Hibou des geysers | `hibou_des_geysers` | `ReplicatedStorage/MonsterVisuals/hibou_des_geysers` | 150 à 179 | 7.49 × 4.2 × 3.83 | sombre, detail, corps, second | 4 | non | ailes | — | 0.407 | Volant | haute |
| Lézard du magma | `lezard_du_magma` | `ReplicatedStorage/MonsterVisuals/lezard_du_magma` | 150 à 179 | 3.42 × 2.9 × 8.35 | corps, ivoire, second, sombre, detail | 5 | non | queue | — | 0.68 | Quadrupede | haute |
| Lion de braise | `lion_de_braise` | `ReplicatedStorage/MonsterVisuals/lion_de_braise` | 150 à 179 | 1.44 × 2.7 × 3.58 | second, corps, detail, sombre | 4 | non | aucun | — | 0.711 | Quadrupede | haute |
| Tigre du magma | `tigre_du_magma` | `ReplicatedStorage/MonsterVisuals/tigre_du_magma` | 150 à 179 | 2.11 × 2.4 × 2.6 | corps, second, ivoire, sombre | 4 | non | aucun | — | 0.853 | Quadrupede | haute |
| Tapir des cratères | `tapir_des_crateres` | `ReplicatedStorage/MonsterVisuals/tapir_des_crateres` | 150 à 179 | 1.55 × 2.5 × 3.85 | corps, detail, second, sombre | 4 | non | aucun | — | 0.547 | Quadrupede | haute |
| Gargouille incandescente | `gargouille_incandescente` | `ReplicatedStorage/MonsterVisuals/gargouille_incandescente` | 150 à 179 | 7.4 × 8.3 × 2.75 | detail, corps, second, bois, or, metal | 6 | non | aucun | lance | 0.573 | Massif | haute |
| Faucheur incandescent | `faucheur_incandescent` | `ReplicatedStorage/MonsterVisuals/faucheur_incandescent` | 150 à 179 | 3.09 × 4.4 × 1.57 | corps, detail, second, metal, sombre | 5 | non | aucun | — | 0.626 | Bipede | haute |
| Esprit ardent | `esprit_ardent` | `ReplicatedStorage/MonsterVisuals/esprit_ardent` | 150 à 179 | 3.89 × 4.5 × 3.89 | second, corps, detail, sombre | 4 | non | aucun | — | 0.694 | Flottant | haute |
| Pèlerin des cratères | `pelerin_des_crateres` | `ReplicatedStorage/MonsterVisuals/pelerin_des_crateres` | 150 à 179 | 4.44 × 6 × 2.18 | corps, detail, second, or, sombre, bois, metal | 7 | non | aucun | epee | 0.702 | Bipede | haute |
| Barde de lave | `barde_de_lave` | `ReplicatedStorage/MonsterVisuals/barde_de_lave` | 150 à 179 | 3.95 × 5.9 × 2.69 | corps, detail, second, sombre, metal | 5 | non | aucun | — | 0.447 | Bipede | haute |
| Serpent des fumerolles | `serpent_des_fumerolles` | `ReplicatedStorage/MonsterVisuals/serpent_des_fumerolles` | 150 à 179 | 2.49 × 3.2 × 4.45 | corps, second, ivoire, sombre | 4 | non | aucun | — | 0.739 | Serpentiforme | haute |
| Cendrier Premier (boss) | `cendrier_premier` | `ReplicatedStorage/MonsterVisuals/cendrier_premier` | 150 à 179 | 12.58 × 11.5 × 5.15 | detail, corps, second, or, bois, metal | 6 | non | aucun | marteau | 0.613 | Massif | haute |
| Wyrm de la Faille (boss) | `wyrm_de_la_faille` | `ReplicatedStorage/MonsterVisuals/wyrm_de_la_faille` | 150 à 179 | 8.69 × 10.8 × 15.64 | corps, detail, ivoire, second, sombre | 5 | non | nageoires | — | 0.445 | Serpentiforme | haute |

## Ruines de la Couronne (région antique_couronne, niveaux 170 à 199)

| Nom | Id | Chemin | Niveaux | l × h × L (studs) | Maillages (rôles) | Nb | Humanoid/Motor6D | Membres visibles | Arme tenue | Luminance | Morphotype | Confiance |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Sentinelle de pierre | `sentinelle_de_pierre` | `ReplicatedStorage/MonsterVisuals/sentinelle_de_pierre` | 170 à 199 | 6.24 × 7 × 2.51 | detail, corps, second, bois, or, metal | 6 | non | aucun | lance | 0.656 | Massif | haute |
| Ombre des Archives | `ombre_des_archives` | `ReplicatedStorage/MonsterVisuals/ombre_des_archives` | 170 à 199 | 5.23 × 5.4 × 2.92 | detail, corps, second, sombre, bois, ivoire | 6 | non | aucun | — | 0.43 | Flottant | haute |
| Gargouille ébréchée | `gargouille_ebrechee` | `ReplicatedStorage/MonsterVisuals/gargouille_ebrechee` | 170 à 199 | 7.74 × 4.4 × 3.53 | sombre, corps, detail, second, ivoire | 5 | non | ailes | — | 0.52 | Volant | haute |
| Limier de marbre | `limier_de_marbre` | `ReplicatedStorage/MonsterVisuals/limier_de_marbre` | 170 à 199 | 2.46 × 4 × 8.07 | corps, detail, second, sombre | 4 | non | queue | — | 0.61 | Quadrupede | haute |
| Scribe mécanique | `scribe_mecanique` | `ReplicatedStorage/MonsterVisuals/scribe_mecanique` | 170 à 199 | 6.43 × 3.4 × 4.15 | second, ivoire, sombre, corps, detail | 5 | non | huit pattes, antennes | — | 0.437 | Octopode | haute |
| Encre vivante | `encre_vivante` | `ReplicatedStorage/MonsterVisuals/encre_vivante` | 170 à 199 | 5.96 × 3.8 × 4.97 | corps, second, ivoire, detail, sombre | 5 | non | tentacules | — | 0.386 | Amorphe | haute |
| Chevalier d'azur | `chevalier_azur` | `ReplicatedStorage/MonsterVisuals/chevalier_azur` | 170 à 199 | 3.24 × 5.4 × 1.62 | corps, detail, second, sombre, bois, or, metal | 7 | non | aucun | lance | 0.592 | Bipede | haute |
| Héron de marbre | `heron_de_marbre` | `ReplicatedStorage/MonsterVisuals/heron_de_marbre` | 170 à 199 | 9.98 × 4.4 × 3.49 | corps, ivoire, second, detail, sombre | 5 | non | aucun | — | 0.7 | Volant | haute |
| Marmotte des ruines | `marmotte_des_ruines` | `ReplicatedStorage/MonsterVisuals/marmotte_des_ruines` | 170 à 199 | 3.86 × 2.5 × 9.44 | corps, ivoire, second, sombre, detail | 5 | non | queue | — | 0.386 | Quadrupede | haute |
| Chèvre royale | `chevre_royale` | `ReplicatedStorage/MonsterVisuals/chevre_royale` | 170 à 199 | 2.99 × 3.4 × 3.69 | corps, second, ivoire, sombre | 4 | non | aucun | — | 0.44 | Quadrupede | haute |
| Menhir sacré | `menhir_sacre` | `ReplicatedStorage/MonsterVisuals/menhir_sacre` | 170 à 199 | 8.74 × 7.7 × 3.52 | detail, corps, second | 3 | non | aucun | — | 0.55 | Massif | haute |
| Gazelle des colonnes | `gazelle_des_colonnes` | `ReplicatedStorage/MonsterVisuals/gazelle_des_colonnes` | 170 à 199 | 1.74 × 2.8 × 4.31 | corps, second, ivoire, sombre | 4 | non | aucun | — | 0.573 | Quadrupede | haute |
| Marmotte des arènes | `marmotte_des_arenes` | `ReplicatedStorage/MonsterVisuals/marmotte_des_arenes` | 170 à 199 | 2.94 × 1.9 × 7.17 | corps, detail, second, sombre | 4 | non | queue | — | 0.611 | Quadrupede | haute |
| Gladiateur des ruines | `gladiateur_des_ruines` | `ReplicatedStorage/MonsterVisuals/gladiateur_des_ruines` | 170 à 199 | 2.81 × 3.9 × 1.34 | corps, detail, second, sombre, metal, bois | 6 | non | aucun | epee | 0.452 | Bipede | haute |
| Flamant des mosaïques | `flamant_des_mosaiques` | `ReplicatedStorage/MonsterVisuals/flamant_des_mosaiques` | 170 à 199 | 6.58 × 2.9 × 3.14 | corps, ivoire, second, detail, sombre | 5 | non | aucun | — | 0.716 | Volant | haute |
| Ombre des temples | `ombre_des_temples` | `ReplicatedStorage/MonsterVisuals/ombre_des_temples` | 170 à 199 | 5.13 × 5 × 3.63 | detail, corps, second, sombre | 4 | non | aucun | — | 0.721 | Flottant | haute |
| Statue des mosaïques | `statue_des_mosaiques` | `ReplicatedStorage/MonsterVisuals/statue_des_mosaiques` | 170 à 199 | 6.35 × 6.6 × 3.75 | detail, corps, second | 3 | non | aucun | — | 0.685 | Massif | haute |
| Crabe des colonnes | `crabe_des_colonnes` | `ReplicatedStorage/MonsterVisuals/crabe_des_colonnes` | 170 à 199 | 8.07 × 3.9 × 4.84 | second, ivoire, sombre, corps | 4 | non | aucun | — | 0.637 | Hexapode | moyenne |
| Grue ancestrale | `grue_ancestrale` | `ReplicatedStorage/MonsterVisuals/grue_ancestrale` | 170 à 199 | 5.9 × 2.6 × 2.37 | corps, ivoire, detail, second, sombre | 5 | non | aucun | — | 0.798 | Volant | haute |
| Spectre-lanterne royal | `spectre_lanterne_royal` | `ReplicatedStorage/MonsterVisuals/spectre_lanterne_royal` | 170 à 199 | 4.42 × 5.2 × 2.25 | detail, corps, second, metal, sombre | 5 | non | aucun | — | 0.737 | Flottant | haute |
| Taureau des mosaïques | `taureau_des_mosaiques` | `ReplicatedStorage/MonsterVisuals/taureau_des_mosaiques` | 170 à 199 | 1.18 × 1.9 × 2.93 | corps, second, ivoire, sombre | 4 | non | aucun | — | 0.554 | Quadrupede | haute |
| Naga royal | `naga_royal` | `ReplicatedStorage/MonsterVisuals/naga_royal` | 170 à 199 | 3.54 × 4.4 × 6.12 | corps, ivoire, second, sombre | 4 | non | nageoires | — | 0.635 | Serpentiforme | haute |
| Blob royal | `blob_royal` | `ReplicatedStorage/MonsterVisuals/blob_royal` | 170 à 199 | 2.95 × 2.1 × 2.46 | second, corps, ivoire, sombre | 4 | non | tentacules | — | 0.504 | Amorphe | haute |
| Homard sacré | `homard_sacre` | `ReplicatedStorage/MonsterVisuals/homard_sacre` | 170 à 199 | 5.21 × 2.9 × 4.61 | second, corps, detail, ivoire, sombre | 5 | non | pinces | — | 0.769 | Crustace | haute |
| Gobelin des temples | `gobelin_des_temples` | `ReplicatedStorage/MonsterVisuals/gobelin_des_temples` | 170 à 199 | 2.41 × 3.6 × 1.46 | detail, corps, second, sombre, metal | 5 | non | aucun | — | 0.569 | Bipede | haute |
| Lézard des mosaïques | `lezard_des_mosaiques` | `ReplicatedStorage/MonsterVisuals/lezard_des_mosaiques` | 170 à 199 | 1.1 × 2 × 2.73 | second, corps, ivoire, sombre | 4 | non | aucun | — | 0.411 | Quadrupede | haute |
| Anguille des catacombes | `anguille_des_catacombes` | `ReplicatedStorage/MonsterVisuals/anguille_des_catacombes` | 170 à 199 | 4.04 × 4.3 × 7.13 | corps, second, detail, ivoire, sombre | 5 | non | nageoires | — | 0.548 | Serpentiforme | haute |
| Gobelin des arènes | `gobelin_des_arenes` | `ReplicatedStorage/MonsterVisuals/gobelin_des_arenes` | 170 à 199 | 3.12 × 5.2 × 1.65 | corps, second, detail, sombre, metal, bois, or | 7 | non | aucun | lance | 0.556 | Bipede | haute |
| Renard des mosaïques | `renard_des_mosaiques` | `ReplicatedStorage/MonsterVisuals/renard_des_mosaiques` | 170 à 199 | 1.5 × 2.8 × 4.92 | corps, detail, second, sombre | 4 | non | queue | — | 0.512 | Quadrupede | haute |
| Wyverne antique | `wyverne_antique` | `ReplicatedStorage/MonsterVisuals/wyverne_antique` | 170 à 199 | 10.08 × 4.1 × 4.81 | ivoire, corps, second, detail, sombre | 5 | non | aucun | — | 0.605 | Volant | haute |
| Pillard des arènes | `pillard_des_arenes` | `ReplicatedStorage/MonsterVisuals/pillard_des_arenes` | 170 à 199 | 3.62 × 5.4 × 2.19 | corps, detail, second, sombre, metal | 5 | non | aucun | — | 0.56 | Bipede | haute |
| Tortue des catacombes | `tortue_des_catacombes` | `ReplicatedStorage/MonsterVisuals/tortue_des_catacombes` | 170 à 199 | 1.69 × 3 × 4.2 | corps, ivoire, second, sombre | 4 | non | aucun | — | 0.803 | Quadrupede | haute |
| Statue Veilleuse (boss) | `statue_veilleuse` | `ReplicatedStorage/MonsterVisuals/statue_veilleuse` | 170 à 199 | 16.5 × 12.6 × 4.97 | detail, corps, second, or, bois, metal | 6 | non | ailes | lance | 0.732 | Massif | haute |
| Souvenir du Premier Forgeron (boss) | `souvenir_du_premier_forgeron` | `ReplicatedStorage/MonsterVisuals/souvenir_du_premier_forgeron` | 170 à 199 | 10.15 × 9.7 × 8.24 | detail, or, corps, second, sombre, bois, metal | 7 | non | aucun | marteau | 0.642 | Flottant | haute |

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
