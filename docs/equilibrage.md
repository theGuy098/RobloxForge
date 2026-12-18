# Équilibrage du combat : simulation

Généré par `lune run tools/lune/equilibrage` (depuis la racine du dépôt). Ne pas éditer à la main : relancer le script.

Logique : `src/shared/logic/BalanceSim.lua`. Aucune donnée de jeu n'est modifiée ; les recommandations restent à arbitrer.

## Méthode et hypothèses

- Joueur : répartition équilibrée des points (comme `ProgressionService.referenceDamage`), bonus de classe sur Force, avancements inclus ; sans compétences actives, sans destinée, sans soins.
- Dégâts d'un coup = Force effective × (1 + bonus de classe) × facteur d'arme ; cadence = `CombatConfig.attackCooldown` sans arme, `autoAttack[catégorie].cooldown` avec arme. Coups critiques inclus en moyenne.
- PV du monstre = `referenceDamage(niveau) × killSecondsTarget / attackCooldown × facteur d'espèce` (comme `WorldService`). Boss : facteur du bestiaire.
- PV du joueur = `referenceDamage(niveau) × playerHealthInHits`.
- TTK idéal = PV monstre / dps joueur (100 % de réussite). TTK réaliste = TTK idéal / 0,6 (efficacité réaliste).
- Temps avant mort : une attaque de référence = dégâts du monstre (`MonsterAI.damageFraction`) × 0,65 (M1 de `monstres/equilibrage.lua`), une attaque toutes les 1,7 s, sans esquive ni garde. Borne basse, hypothèse à valider.
- Boss « dangereux » : temps avant mort ≤ 3 × TTK réaliste. Monstre normal : TTK réaliste entre 2 s et 60 s.
- Niveaux évalués : 1, 5, 10, 20, 30, 40, 60, 80, 100, 120, 140, 160, 180, 199 (le niveau max = 199, dernier niveau des zones de chasse). Classes : 63.
- Élites : le bestiaire ne définit aucun monstre élite ; seuls les monstres normaux et les boss sont évalués.

## Constats

- Anomalies : 54 graves, 37 moyennes, 0 faibles.
- Boss : 0 boss sur 12 dépassent le seuil de sécurité pour au moins une classe.
- Espèces normales plus faibles que la référence de 10 niveaux plus bas : 91 espèces.
- Courbes non monotones : 0.
- Monstre normal de référence au niveau 100 : TTK réaliste 4,4 – 5,5 s selon la classe.
- Arme forgée de niveau 10 au niveau 100 : facteur de dégâts 0,60 (l'arme ne suit pas le niveau du joueur).
- Boss réels (niveau de zone + 20) : rapport temps avant mort / TTK entre 1,32 et 2,07 selon la classe, seuil 3.

## Tableau A : joueur de référence (epeiste) par niveau

| Niveau | Points par stat | Dégâts par coup | Dps | PV joueur | PV monstre normal | XP requise | XP par monstre | Minutes par niveau |
|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | 10 | 10,9 | 25,6 | 83 | 92 | 440 | 7,3 | 10,0 |
| 5 | 12 | 13,1 | 31,0 | 100 | 111 | 708 | 10,0 | 11,8 |
| 10 | 15 | 16,0 | 37,8 | 122 | 136 | 1133 | 13,3 | 14,2 |
| 20 | 20 | 22,0 | 51,7 | 167 | 186 | 2301 | 20,0 | 19,2 |
| 30 | 25 | 28,1 | 66,1 | 214 | 238 | 3926 | 26,7 | 24,5 |
| 40 | 30 | 34,4 | 81,0 | 262 | 291 | 6040 | 33,3 | 30,2 |
| 60 | 40 | 47,7 | 112,4 | 363 | 404 | 11854 | 46,7 | 42,3 |
| 80 | 50 | 61,9 | 145,8 | 472 | 524 | 19945 | 60,0 | 55,4 |
| 100 | 60 | 88,6 | 208,7 | 587 | 652 | 30485 | 73,3 | 69,3 |
| 120 | 70 | 107,2 | 252,5 | 710 | 789 | 43622 | 86,7 | 83,9 |
| 140 | 80 | 127,0 | 299,0 | 841 | 935 | 59489 | 100,0 | 99,1 |
| 160 | 90 | 148,0 | 348,6 | 981 | 1090 | 78209 | 113,3 | 115,0 |
| 180 | 100 | 170,4 | 401,4 | 1129 | 1254 | 99893 | 126,7 | 131,4 |
| 199 | 109 | 192,6 | 453,7 | 1276 | 1418 | 123331 | 139,3 | 147,5 |

## Tableau B : arme forgée de niveau 10 (epe_10) face à la nudité

| Niveau | Facteur de dégâts | Cadence avec arme (s) |
|---:|---:|---:|
| 1 | 1,09 | 0,80 |
| 5 | 1,09 | 0,80 |
| 10 | 1,09 | 0,80 |
| 20 | 1,00 | 0,80 |
| 30 | 0,92 | 0,80 |
| 40 | 0,85 | 0,80 |
| 60 | 0,75 | 0,80 |
| 80 | 0,66 | 0,80 |
| 100 | 0,60 | 0,80 |
| 120 | 0,54 | 0,80 |
| 140 | 0,50 | 0,80 |
| 160 | 0,46 | 0,80 |
| 180 | 0,43 | 0,80 |
| 199 | 0,40 | 0,80 |

## Tableau C : monstre normal, toutes les classes

| Niveau | PV monstre | TTK réaliste (min – max, s) | TTK réaliste médian (s) | Temps avant mort (s) | Rapport du boss de référence (min – max) |
|---:|---:|---:|---:|---:|---:|
| 1 | 92 | 5,0 – 6,3 | 6,3 | 37,4 | 1,44 – 1,80 |
| 5 | 111 | 5,0 – 6,3 | 6,3 | 37,4 | 1,44 – 1,80 |
| 10 | 136 | 5,0 – 6,3 | 6,3 | 37,4 | 1,44 – 1,80 |
| 20 | 186 | 5,0 – 6,3 | 6,3 | 37,4 | 1,44 – 1,80 |
| 30 | 238 | 5,0 – 6,3 | 6,3 | 37,4 | 1,44 – 1,80 |
| 40 | 291 | 5,0 – 6,3 | 6,3 | 37,4 | 1,44 – 1,80 |
| 60 | 404 | 5,0 – 6,3 | 6,3 | 37,4 | 1,44 – 1,80 |
| 80 | 524 | 5,0 – 6,3 | 6,3 | 37,4 | 1,44 – 1,80 |
| 100 | 652 | 4,4 – 5,5 | 5,5 | 37,4 | 1,66 – 2,07 |
| 120 | 789 | 4,4 – 5,5 | 5,5 | 37,4 | 1,66 – 2,07 |
| 140 | 935 | 4,4 – 5,5 | 5,5 | 37,4 | 1,66 – 2,07 |
| 160 | 1090 | 4,4 – 5,5 | 5,5 | 37,4 | 1,66 – 2,07 |
| 180 | 1254 | 4,4 – 5,5 | 5,5 | 37,4 | 1,66 – 2,07 |
| 199 | 1418 | 4,4 – 5,5 | 5,5 | 37,4 | 1,66 – 2,07 |

## Tableau D : boss réels (niveau de zone + 20)

| Zone | Boss | Niveau | PV | TTK réaliste médian (s) | Temps avant mort (s) | Rapport min – max | Classes au-dessus du seuil |
|---|---|---:|---:|---:|---:|---:|---:|
| Grèves de Mareval | vieux_crabe_roi | 50 | 520 | 9,4 | 13,6 | 1,44 – 1,80 | 0 / 63 |
| Sillons de sel | meunier_fendu | 70 | 694 | 9,4 | 13,6 | 1,44 – 1,80 | 0 / 63 |
| Futaies grises | cerf_blanc_des_brumes | 89 | 870 | 9,4 | 13,6 | 1,44 – 1,80 | 0 / 63 |
| Tourbières noires | mere_des_noyes | 109 | 1067 | 8,2 | 13,6 | 1,66 – 2,07 | 0 / 63 |
| Fosses du Col | contremaitre_de_fer | 129 | 1278 | 8,2 | 13,6 | 1,66 – 2,07 | 0 / 63 |
| Fosses du Col | matriarche_des_galeries | 129 | 1022 | 6,6 | 10,2 | 1,55 – 1,94 | 0 / 63 |
| Dunes de verre | archiviste_desseche | 154 | 1563 | 8,2 | 13,6 | 1,66 – 2,07 | 0 / 63 |
| Crêtes gelées | gardien_du_col_glace | 179 | 1865 | 8,2 | 13,6 | 1,66 – 2,07 | 0 / 63 |
| Coulées de Brasillon | cendrier_premier | 199 | 2127 | 8,2 | 13,6 | 1,66 – 2,07 | 0 / 63 |
| Coulées de Brasillon | wyrm_de_la_faille | 199 | 2340 | 9,0 | 11,9 | 1,32 – 1,65 | 0 / 63 |
| Ruines de la Couronne | statue_veilleuse | 219 | 2405 | 8,2 | 13,6 | 1,66 – 2,07 | 0 / 63 |
| Ruines de la Couronne | souvenir_du_premier_forgeron | 219 | 2164 | 7,4 | 10,2 | 1,38 – 1,73 | 0 / 63 |

## Tableau E : santé selon le bestiaire et selon le serveur

| Niveau | Table `curves.health` (conception) | PV appliqués (serveur, facteur 1) | Rapport serveur / conception |
|---:|---:|---:|---:|
| 1 | 95 | 92 | 0,97 |
| 5 | 113 | 111 | 0,98 |
| 10 | 137 | 136 | 0,99 |
| 20 | 185 | 186 | 1,00 |
| 30 | 236 | 238 | 1,01 |
| 40 | 288 | 291 | 1,01 |
| 60 | 397 | 404 | 1,02 |
| 80 | 512 | 524 | 1,02 |
| 100 | 635 | 652 | 1,03 |
| 120 | 764 | 789 | 1,03 |
| 140 | 901 | 935 | 1,04 |
| 160 | 1044 | 1090 | 1,04 |
| 180 | 1193 | 1254 | 1,05 |
| 199 | 1342 | 1418 | 1,06 |

La table `curves.health` ne sert à aucun calcul de combat (`Spawning.roll` produit `health`, que ni `WorldService` ni `PoiService` ne lisent). Elle reste proche des PV appliqués (écart maximal 5,7 %), mais deux sources de vérité qui dérivent sont un risque : à supprimer ou à aligner.

## Anomalies (triées par gravité)

| Gravité | Sujet | Détail |
|---|---|---|
| grave | basilic_d_ocre | espèce plus faible que la référence de 10 niveaux plus bas au niveau 133 : 89 % (ratio 0.89) |
| grave | basilic_de_la_couronne | espèce plus faible que la référence de 10 niveaux plus bas au niveau 157 : 82 % (ratio 0.82) |
| grave | cerf_des_nenuphars | espèce plus faible que la référence de 10 niveaux plus bas au niveau 89 : 82 % (ratio 0.82) |
| grave | chauve_souris_de_fosse | espèce plus faible que la référence de 10 niveaux plus bas au niveau 109 : 77 % (ratio 0.77) |
| grave | chevre_egaree | espèce plus faible que la référence de 10 niveaux plus bas au niveau 89 : 86 % (ratio 0.86) |
| grave | chevre_royale | espèce plus faible que la référence de 10 niveaux plus bas au niveau 196 : 81 % (ratio 0.81) |
| grave | chouette_grise | espèce plus faible que la référence de 10 niveaux plus bas au niveau 69 : 80 % (ratio 0.80) |
| grave | cigogne_des_joncs | espèce plus faible que la référence de 10 niveaux plus bas au niveau 89 : 86 % (ratio 0.86) |
| grave | coleoptere_des_fougeres | espèce plus faible que la référence de 10 niveaux plus bas au niveau 67 : 82 % (ratio 0.82) |
| grave | corbeau_des_canyons | espèce plus faible que la référence de 10 niveaux plus bas au niveau 134 : 82 % (ratio 0.82) |
| grave | corbeau_des_sables | espèce plus faible que la référence de 10 niveaux plus bas au niveau 132 : 77 % (ratio 0.77) |
| grave | eboulis_du_bourbier | espèce plus faible que la référence de 10 niveaux plus bas au niveau 89 : 87 % (ratio 0.87) |
| grave | esprit_ardent | espèce plus faible que la référence de 10 niveaux plus bas au niveau 179 : 89 % (ratio 0.89) |
| grave | esprit_givre | espèce plus faible que la référence de 10 niveaux plus bas au niveau 157 : 77 % (ratio 0.77) |
| grave | fantome_du_vent | espèce plus faible que la référence de 10 niveaux plus bas au niveau 109 : 80 % (ratio 0.80) |
| grave | faucon_des_congeres | espèce plus faible que la référence de 10 niveaux plus bas au niveau 155 : 86 % (ratio 0.86) |
| grave | feu_follet | espèce plus faible que la référence de 10 niveaux plus bas au niveau 89 : 67 % (ratio 0.67) |
| grave | gardien_ardent | espèce plus faible que la référence de 10 niveaux plus bas au niveau 179 : 88 % (ratio 0.88) |
| grave | gardien_des_sables | espèce plus faible que la référence de 10 niveaux plus bas au niveau 133 : 78 % (ratio 0.78) |
| grave | gazelle_des_colonnes | espèce plus faible que la référence de 10 niveaux plus bas au niveau 199 : 84 % (ratio 0.84) |
| grave | gelee_pale | espèce plus faible que la référence de 10 niveaux plus bas au niveau 89 : 89 % (ratio 0.89) |
| grave | gobelin_des_arenes | espèce plus faible que la référence de 10 niveaux plus bas au niveau 198 : 77 % (ratio 0.77) |
| grave | grenouille_des_neiges | espèce plus faible que la référence de 10 niveaux plus bas au niveau 157 : 85 % (ratio 0.85) |
| grave | grue_rose | espèce plus faible que la référence de 10 niveaux plus bas au niveau 50 : 89 % (ratio 0.89) |
| grave | harfang_tranchant | espèce plus faible que la référence de 10 niveaux plus bas au niveau 155 : 86 % (ratio 0.86) |
| grave | herisson_des_digues | espèce plus faible que la référence de 10 niveaux plus bas au niveau 50 : 86 % (ratio 0.86) |
| grave | heron_des_cimes | espèce plus faible que la référence de 10 niveaux plus bas au niveau 109 : 85 % (ratio 0.85) |
| grave | homard_sacre | espèce plus faible que la référence de 10 niveaux plus bas au niveau 198 : 78 % (ratio 0.78) |
| grave | kiwi_chat_rougeoyant | espèce plus faible que la référence de 10 niveaux plus bas au niveau 176 : 80 % (ratio 0.80) |
| grave | lemur_des_eboulis | espèce plus faible que la référence de 10 niveaux plus bas au niveau 108 : 83 % (ratio 0.83) |
| grave | libellule_des_vases | espèce plus faible que la référence de 10 niveaux plus bas au niveau 88 : 79 % (ratio 0.79) |
| grave | lion_de_braise | espèce plus faible que la référence de 10 niveaux plus bas au niveau 179 : 84 % (ratio 0.84) |
| grave | mangouste_des_neiges | espèce plus faible que la référence de 10 niveaux plus bas au niveau 109 : 80 % (ratio 0.80) |
| grave | mante_solaire | espèce plus faible que la référence de 10 niveaux plus bas au niveau 133 : 79 % (ratio 0.79) |
| grave | marmotte_des_ruines | espèce plus faible que la référence de 10 niveaux plus bas au niveau 198 : 78 % (ratio 0.78) |
| grave | mirage | espèce plus faible que la référence de 10 niveaux plus bas au niveau 133 : 87 % (ratio 0.87) |
| grave | mouette_charognarde | espèce plus faible que la référence de 10 niveaux plus bas au niveau 30 : 89 % (ratio 0.89) |
| grave | mulot_meunier | espèce plus faible que la référence de 10 niveaux plus bas au niveau 50 : 84 % (ratio 0.84) |
| grave | naga_royal | espèce plus faible que la référence de 10 niveaux plus bas au niveau 199 : 90 % (ratio 0.90) |
| grave | ombre_des_temples | espèce plus faible que la référence de 10 niveaux plus bas au niveau 199 : 90 % (ratio 0.90) |
| grave | ours_des_igloos | espèce plus faible que la référence de 10 niveaux plus bas au niveau 159 : 87 % (ratio 0.87) |
| grave | paon_des_aurores | espèce plus faible que la référence de 10 niveaux plus bas au niveau 156 : 76 % (ratio 0.76) |
| grave | paon_des_crateres | espèce plus faible que la référence de 10 niveaux plus bas au niveau 178 : 83 % (ratio 0.83) |
| grave | phalene_de_cendre | espèce plus faible que la référence de 10 niveaux plus bas au niveau 178 : 75 % (ratio 0.75) |
| grave | python_scintillant | espèce plus faible que la référence de 10 niveaux plus bas au niveau 158 : 81 % (ratio 0.81) |
| grave | rat_des_cales | espèce plus faible que la référence de 10 niveaux plus bas au niveau 30 : 89 % (ratio 0.89) |
| grave | renard_luisant | espèce plus faible que la référence de 10 niveaux plus bas au niveau 89 : 81 % (ratio 0.81) |
| grave | serpent_des_fumerolles | espèce plus faible que la référence de 10 niveaux plus bas au niveau 179 : 85 % (ratio 0.85) |
| grave | sorciere_de_la_couronne | espèce plus faible que la référence de 10 niveaux plus bas au niveau 157 : 77 % (ratio 0.77) |
| grave | spectre_lanterne_des_sables | espèce plus faible que la référence de 10 niveaux plus bas au niveau 133 : 79 % (ratio 0.79) |
| grave | tamanoir_des_tombes | espèce plus faible que la référence de 10 niveaux plus bas au niveau 131 : 76 % (ratio 0.76) |
| grave | tigre_du_magma | espèce plus faible que la référence de 10 niveaux plus bas au niveau 176 : 80 % (ratio 0.80) |
| grave | totem_des_congeres | espèce plus faible que la référence de 10 niveaux plus bas au niveau 155 : 86 % (ratio 0.86) |
| grave | vautour_des_ruines | espèce plus faible que la référence de 10 niveaux plus bas au niveau 133 : 87 % (ratio 0.87) |
| moyenne | anguille_des_clairieres | espèce plus faible que la référence de 10 niveaux plus bas au niveau 69 : 96 % (ratio 0.96) |
| moyenne | antilope_des_chenes | espèce plus faible que la référence de 10 niveaux plus bas au niveau 69 : 96 % (ratio 0.96) |
| moyenne | antilope_des_tourbieres | espèce plus faible que la référence de 10 niveaux plus bas au niveau 88 : 99 % (ratio 0.99) |
| moyenne | araignee_de_bruine | espèce plus faible que la référence de 10 niveaux plus bas au niveau 69 : 92 % (ratio 0.92) |
| moyenne | barde_de_lave | espèce plus faible que la référence de 10 niveaux plus bas au niveau 179 : 94 % (ratio 0.94) |
| moyenne | barde_des_tombes | espèce plus faible que la référence de 10 niveaux plus bas au niveau 134 : 94 % (ratio 0.94) |
| moyenne | chacal_vitreux | espèce plus faible que la référence de 10 niveaux plus bas au niveau 133 : 98 % (ratio 0.98) |
| moyenne | chat_incandescent | espèce plus faible que la référence de 10 niveaux plus bas au niveau 177 : 98 % (ratio 0.98) |
| moyenne | couleuvre_de_granit | espèce plus faible que la référence de 10 niveaux plus bas au niveau 109 : 97 % (ratio 0.97) |
| moyenne | crapaud_des_cendres | espèce plus faible que la référence de 10 niveaux plus bas au niveau 178 : 90 % (ratio 0.90) |
| moyenne | faucheur_des_banquises | espèce plus faible que la référence de 10 niveaux plus bas au niveau 159 : 94 % (ratio 0.94) |
| moyenne | faucon_des_digues | espèce plus faible que la référence de 10 niveaux plus bas au niveau 50 : 93 % (ratio 0.93) |
| moyenne | forgeron_des_caravanes | espèce plus faible que la référence de 10 niveaux plus bas au niveau 133 : 90 % (ratio 0.90) |
| moyenne | gardien_des_bassins | espèce plus faible que la référence de 10 niveaux plus bas au niveau 50 : 95 % (ratio 0.95) |
| moyenne | gobelin_mineur | espèce plus faible que la référence de 10 niveaux plus bas au niveau 109 : 99 % (ratio 0.99) |
| moyenne | heron_de_sel | espèce plus faible que la référence de 10 niveaux plus bas au niveau 50 : 95 % (ratio 0.95) |
| moyenne | hibou_des_geysers | espèce plus faible que la référence de 10 niveaux plus bas au niveau 177 : 93 % (ratio 0.93) |
| moyenne | lezard_des_canyons | espèce plus faible que la référence de 10 niveaux plus bas au niveau 133 : 98 % (ratio 0.98) |
| moyenne | loutre_incandescente | espèce plus faible que la référence de 10 niveaux plus bas au niveau 178 : 92 % (ratio 0.92) |
| moyenne | mangouste_salee | espèce plus faible que la référence de 10 niveaux plus bas au niveau 30 : 98 % (ratio 0.98) |
| moyenne | marmotte_des_arenes | espèce plus faible que la référence de 10 niveaux plus bas au niveau 196 : 93 % (ratio 0.93) |
| moyenne | ombre_des_archives | espèce plus faible que la référence de 10 niveaux plus bas au niveau 198 : 96 % (ratio 0.96) |
| moyenne | pangolin_des_gorges | espèce plus faible que la référence de 10 niveaux plus bas au niveau 109 : 97 % (ratio 0.97) |
| moyenne | paon_des_tourbieres | espèce plus faible que la référence de 10 niveaux plus bas au niveau 89 : 92 % (ratio 0.92) |
| moyenne | pelerin_des_crateres | espèce plus faible que la référence de 10 niveaux plus bas au niveau 178 : 95 % (ratio 0.95) |
| moyenne | phenix_de_granit | espèce plus faible que la référence de 10 niveaux plus bas au niveau 109 : 99 % (ratio 0.99) |
| moyenne | pillard_des_cretes | espèce plus faible que la référence de 10 niveaux plus bas au niveau 109 : 98 % (ratio 0.98) |
| moyenne | python_de_givre | espèce plus faible que la référence de 10 niveaux plus bas au niveau 109 : 90 % (ratio 0.90) |
| moyenne | rainette_cristalline | espèce plus faible que la référence de 10 niveaux plus bas au niveau 50 : 97 % (ratio 0.97) |
| moyenne | renard_flamboyant | espèce plus faible que la référence de 10 niveaux plus bas au niveau 133 : 98 % (ratio 0.98) |
| moyenne | singe_runique | espèce plus faible que la référence de 10 niveaux plus bas au niveau 133 : 90 % (ratio 0.90) |
| moyenne | slime_des_clairieres | espèce plus faible que la référence de 10 niveaux plus bas au niveau 68 : 98 % (ratio 0.98) |
| moyenne | spectre_lanterne_des_clairieres | espèce plus faible que la référence de 10 niveaux plus bas au niveau 68 : 95 % (ratio 0.95) |
| moyenne | spectre_lanterne_des_oasis | espèce plus faible que la référence de 10 niveaux plus bas au niveau 133 : 90 % (ratio 0.90) |
| moyenne | spectre_lanterne_royal | espèce plus faible que la référence de 10 niveaux plus bas au niveau 198 : 95 % (ratio 0.95) |
| moyenne | tamanoir_alpin | espèce plus faible que la référence de 10 niveaux plus bas au niveau 109 : 91 % (ratio 0.91) |
| moyenne | taureau_des_mosaiques | espèce plus faible que la référence de 10 niveaux plus bas au niveau 198 : 95 % (ratio 0.95) |

## Recommandations

Chaque chiffre suit la formule du modèle : le TTK est proportionnel aux PV du monstre, le temps avant mort ne dépend que du monstre et du niveau.

### Boss trop peu dangereux

Aucun boss à corriger.

### Espèces plus faibles que la référence de 10 niveaux plus bas

Les 12 plus faibles (sur 91) ; augmenter la vie d'environ 1 / ratio - 1 pour rejoindre la référence :

- **feu_follet** au niveau 89 : ratio 0,67, soit une vie à augmenter de 48,6 %.
- **phalene_de_cendre** au niveau 178 : ratio 0,75, soit une vie à augmenter de 33,3 %.
- **paon_des_aurores** au niveau 156 : ratio 0,76, soit une vie à augmenter de 32,4 %.
- **tamanoir_des_tombes** au niveau 131 : ratio 0,76, soit une vie à augmenter de 31,2 %.
- **sorciere_de_la_couronne** au niveau 157 : ratio 0,77, soit une vie à augmenter de 30,6 %.
- **esprit_givre** au niveau 157 : ratio 0,77, soit une vie à augmenter de 30,6 %.
- **gobelin_des_arenes** au niveau 198 : ratio 0,77, soit une vie à augmenter de 30,2 %.
- **chauve_souris_de_fosse** au niveau 109 : ratio 0,77, soit une vie à augmenter de 29,5 %.
- **corbeau_des_sables** au niveau 132 : ratio 0,77, soit une vie à augmenter de 29,3 %.
- **marmotte_des_ruines** au niveau 198 : ratio 0,78, soit une vie à augmenter de 28,4 %.
- **homard_sacre** au niveau 198 : ratio 0,78, soit une vie à augmenter de 28,4 %.
- **gardien_des_sables** au niveau 133 : ratio 0,78, soit une vie à augmenter de 27,6 %.

## Points fragiles et limites

- Simulation sans Studio : les TTK réels dépendent de la latence, de la portée, des esquives et des gardes, non modélisées.
- Compétences actives (SkillData) non prises en compte : leurs dégâts dépendent de l'exécution.
- Armure : aucune réduction chiffrée dans les données ; le paramètre existe mais ne change pas le résultat.
- Le boss de référence (vie du bestiaire, dégâts = médiane des boss réels : facteur 2,20) des tableaux A à C mesure la sensibilité du modèle ; les boss réels du tableau D ont leurs propres facteurs.
- `referenceDamage` et la santé des monstres sont recopiés dans `BalanceSim` car leurs originaux sont dans des services Roblox.

