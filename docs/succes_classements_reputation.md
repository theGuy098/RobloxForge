# Succès, classements et réputation

Document de référence de la tâche W4_T1 (suggestions #78, #79, #55). Logique pure dans `src/shared/logic/`, données dans `src/shared/data/`, tests `tests/Achievements.spec.lua`, `tests/Leaderboard.spec.lua`, `tests/Reputation.spec.lua`.

Aucun branchement n'est fait dans `init.server.lua`, `DataSchema.lua` ni `default.project.json` : ces lignes sont décrites dans `docs/rapports_agents/W4_T1_succes_classements.md`.

## 1. Succès

294 succès, 834 paliers, 22 succès cachés. Chaque boss réel (12) et chaque zone réelle (9) reçoit 12 succès. Les 42 succès généraux couvrent les sept catégories.

Règles :
- un palier se débloque une seule fois, quand la progression franchit sa cible ;
- la métrique d'une entité s'écrit `prefixe:identifiant` (ex. `boss_killed:vieux_crabe_roi`) et s'enregistre avec `record(prefixe, montant, identifiant)` ;
- les récompenses sont des écus, un titre ou un cosmétique ; aucune statistique de combat n'est accordée.

| Identifiant | Catégorie | Nom | Description | Métrique | Paliers | Récompense | Caché |
|---|---|---|---|---|---|---|---|
| `premier_sang` | combat | Premier sang | Vaincre des monstres sur tout le continent. | `monsters_killed` | bronze 10, argent 100, or 1000 | 2000 écus au total | non |
| `fin_des_geants` | combat | Fin des géants | Vaincre des boss, où qu'ils se trouvent. | `bosses_killed` | bronze 1, argent 5, or 12 | 2000 écus au total, titre `titre_fin_des_geants` | non |
| `cendres_et_renaissance` | combat | Cendres et renaissance | Mourir puis revenir sur ses pas. | `deaths` | bronze 1, argent 10, or 50 | 2000 écus au total | oui |
| `poids_lourd` | combat | Poids lourd | Infliger des dégâts cumulés, tous combats confondus. | `damage_dealt` | bronze 10000, argent 200000, or 2000000 | 2000 écus au total | non |
| `rude_journee` | combat | Rude journée | Encaisser des coups tout au long de l'aventure. | `damage_taken` | bronze 5000, argent 100000, or 1000000 | 2000 écus au total | non |
| `enchainement` | combat | Enchaînement | Enchaîner les coups sans jamais reprendre son souffle. | `combo_hits` | bronze 50, argent 500, or 3000 | 2000 écus au total | non |
| `garde_haute` | combat | Garde haute | Parer des attaques ennemies au bon moment. | `parries` | bronze 20, argent 200, or 1000 | 2000 écus au total | non |
| `pas_de_danse` | combat | Pas de danse | Esquiver une attaque au dernier instant. | `perfect_dodges` | bronze 20, argent 200, or 1000 | 2000 écus au total | non |
| `terres_connues` | exploration | Terres connues | Découvrir les régions de Valdrenne. | `zones_discovered` | bronze 1, argent 4, or 9 | 2000 écus au total | non |
| `carte_vivante` | exploration | Carte vivante | Découvrir des lieux notés sur la carte. | `places_discovered` | bronze 5, argent 20, or 40 | 2000 écus au total | non |
| `hote_de_passage` | exploration | Hôte de passage | Entrer dans les villes et relais de Valdrenne. | `towns_visited` | bronze 1, argent 6, or 14 | 2000 écus au total | non |
| `semelles_de_cuir` | exploration | Semelles de cuir | Parcourir des mètres de chemins sous le ciel. | `distance_walked` | bronze 10000, argent 200000, or 1000000 | 2000 écus au total | non |
| `sentier_des_curieux` | exploration | Sentier des curieux | Atteindre des points d'intérêt signalés. | `poi_reached` | bronze 5, argent 25, or 60 | 2000 écus au total | non |
| `premier_ouvrage` | artisanat | Premier ouvrage | Fabriquer des objets à la forge ou à l'établi. | `items_crafted` | bronze 1, argent 25, or 200 | 2000 écus au total | non |
| `feu_de_forge` | artisanat | Feu de forge | Monter le niveau de la forge. | `forge_level_reached` | bronze 1, argent 5, or 10 | 2000 écus au total | non |
| `main_sure` | artisanat | Main sûre | Atteindre un niveau dans une compétence d'artisanat. | `skill_level_reached` | bronze 5, argent 20, or 50 | 2000 écus au total | non |
| `cuisine_de_route` | artisanat | Cuisine de route | Préparer des plats et des potions. | `consumables_crafted` | bronze 10, argent 100, or 500 | 2000 écus au total | non |
| `lame_du_forgeron` | artisanat | Lame du forgeron | Forger des armes complètes. | `weapons_forged` | bronze 1, argent 10, or 50 | 2000 écus au total | non |
| `mains_pleines` | recolte | Mains pleines | Récolter des matériaux, toutes sources confondues. | `materials_gathered` | bronze 20, argent 300, or 3000 | 2000 écus au total | non |
| `gueule_de_mine` | recolte | Gueule de mine | Extraire des minerais des filons. | `materials_gathered:mine` | bronze 10, argent 100, or 800 | 2000 écus au total | non |
| `bras_de_bucheron` | recolte | Bras de bûcheron | Abattre des arbres pour leur bois. | `materials_gathered:coupe` | bronze 10, argent 100, or 800 | 2000 écus au total | non |
| `doigts_verts` | recolte | Doigts verts | Cueillir herbes et champignons. | `materials_gathered:cueillette` | bronze 10, argent 100, or 800 | 2000 écus au total | non |
| `main_du_champ` | recolte | Main du champ | Récolter les champs cultivés. | `materials_gathered:champ` | bronze 10, argent 100, or 800 | 2000 écus au total | non |
| `bavard` | social | Bavard | Discuter avec les habitants et les marchands. | `npc_conversations` | bronze 5, argent 50, or 200 | 2000 écus au total | non |
| `compagnons` | social | Compagnons | Rejoindre un groupe de combat. | `party_joined` | bronze 1, argent 10, or 50 | 2000 écus au total | non |
| `porte_de_guilde` | social | Porte de guilde | Rejoindre une guilde. | `guild_joined` | or 1 | 200 écus au total | non |
| `client_fidele` | social | Client fidèle | Acheter chez les marchands des villes. | `shop_purchases` | bronze 1, argent 20, or 150 | 2000 écus au total | non |
| `bourse_pleine` | social | Bourse pleine | Gagner des écus, par quête, vente ou butin. | `gold_earned` | bronze 1000, argent 50000, or 1000000 | 2000 écus au total | non |
| `vendeur_du_marche` | social | Vendeur du marché | Vendre des biens au marché des villes. | `market_sales` | bronze 1, argent 20, or 150 | 2000 écus au total | non |
| `parole_donnee` | social | Parole donnée | Atteindre le rang Allié dans plusieurs villes. | `cities_allied` | bronze 1, argent 3, or 14 | 2000 écus au total | non |
| `premier_chapitre` | histoire | Premier chapitre | Franchir des étapes de la quête principale. | `main_quests_done` | bronze 1, argent 5, or 12 | 2000 écus au total | non |
| `mains_utiles` | histoire | Mains utiles | Terminer des quêtes secondaires. | `quests_done` | bronze 5, argent 25, or 100 | 2000 écus au total | non |
| `arrivee_a_valdrenne` | histoire | Arrivée à Valdrenne | Terminer la cinématique d'arrivée. | `intro_seen` | or 1 | 200 écus au total | non |
| `destinee_tracee` | histoire | Destinée tracée | Investir de l'expérience dans les branches du destin. | `destiny_xp` | bronze 100, argent 1000, or 10000 | 2000 écus au total | non |
| `ascension` | histoire | Ascension | Atteindre un niveau de personnage. | `level_reached` | bronze 10, argent 50, or 100 | 2000 écus au total | non |
| `une_voie` | histoire | Une voie | Choisir une classe. | `class_chosen` | or 1 | 200 écus au total | non |
| `bibliophile` | collection | Bibliophile | Obtenir des livres de classe. | `books_obtained` | bronze 1, argent 3, or 8 | 2000 écus au total | non |
| `ratelier` | collection | Râtelier | Posséder des armes différentes. | `weapons_owned` | bronze 5, argent 30, or 150 | 2000 écus au total | non |
| `harnais_complet` | collection | Harnais complet | Porter des pièces d'armure. | `armor_pieces_worn` | bronze 3, argent 10, or 30 | 2000 écus au total | non |
| `carnet_du_chasseur` | collection | Carnet du chasseur | Observer des espèces différentes du bestiaire. | `species_seen` | bronze 10, argent 50, or 150 | 2000 écus au total | non |
| `eclat_legendaire` | collection | Éclat légendaire | Obtenir des objets légendaires. | `legendary_items` | bronze 1, argent 3, or 10 | 2000 écus au total | non |
| `clefs_en_poche` | collection | Clés en poche | Ouvrir des coffres à travers Valdrenne. | `chests_opened` | bronze 5, argent 30, or 120 | 2000 écus au total | non |
| `boss_vieux_crabe_roi_vainqueur` | combat | Vainqueur de Vieux Crabe-Roi | Vaincre Vieux Crabe-Roi, le boss de Grèves de Mareval. | `boss_killed:vieux_crabe_roi` | bronze 1, argent 5, or 20 | 2000 écus au total, titre `titre_vainqueur_vieux_crabe_roi` | non |
| `boss_vieux_crabe_roi_trophees` | combat | Trophées de Vieux Crabe-Roi | Ramasser le butin laissé par Vieux Crabe-Roi. | `boss_loot:vieux_crabe_roi` | bronze 1, argent 5, or 15 | 2000 écus au total, cosmétique `trophee_vieux_crabe_roi` | non |
| `boss_vieux_crabe_roi_assaut` | combat | Assaut contre Vieux Crabe-Roi | Engager un combat contre Vieux Crabe-Roi, victoire ou défaite. | `boss_attempts:vieux_crabe_roi` | bronze 1, argent 10, or 50 | 2000 écus au total | non |
| `boss_vieux_crabe_roi_marque` | combat | Marque de Vieux Crabe-Roi | Infliger des dégâts cumulés à Vieux Crabe-Roi. | `boss_damage:vieux_crabe_roi` | bronze 5000, argent 50000, or 300000 | 2000 écus au total | non |
| `boss_vieux_crabe_roi_tombe` | combat | Tombé face à Vieux Crabe-Roi | Mourir au cours d'un combat contre Vieux Crabe-Roi. | `boss_deaths:vieux_crabe_roi` | bronze 1, argent 5, or 15 | 2000 écus au total | oui |
| `boss_vieux_crabe_roi_seul` | combat | Seul face à Vieux Crabe-Roi | Vaincre Vieux Crabe-Roi sans groupe. | `boss_solo_kill:vieux_crabe_roi` | bronze 1, argent 5, or 20 | 2000 écus au total | non |
| `boss_vieux_crabe_roi_ensemble` | combat | Ensemble contre Vieux Crabe-Roi | Vaincre Vieux Crabe-Roi en groupe. | `boss_party_kill:vieux_crabe_roi` | bronze 1, argent 5, or 20 | 2000 écus au total | non |
| `boss_vieux_crabe_roi_phases` | combat | Phases de Vieux Crabe-Roi | Franchir les phases de combat de Vieux Crabe-Roi. | `boss_phases_cleared:vieux_crabe_roi` | bronze 3, argent 15, or 60 | 2000 écus au total | non |
| `boss_vieux_crabe_roi_pas_de_cote` | combat | Pas de côté face à Vieux Crabe-Roi | Esquiver les attaques de Vieux Crabe-Roi. | `boss_dodges:vieux_crabe_roi` | bronze 10, argent 100, or 500 | 2000 écus au total | non |
| `boss_vieux_crabe_roi_coup_de_maitre` | combat | Coup de maître sur Vieux Crabe-Roi | Vaincre Vieux Crabe-Roi en moins de 90 secondes. | `boss_fast_kill:vieux_crabe_roi` | or 1 | 200 écus au total | non |
| `boss_vieux_crabe_roi_revenant` | combat | Revenant de Vieux Crabe-Roi | Vaincre Vieux Crabe-Roi après avoir été mis à terre. | `boss_comeback:vieux_crabe_roi` | bronze 1, argent 3, or 10 | 2000 écus au total | non |
| `boss_vieux_crabe_roi_dernier_coup` | combat | Dernier coup sur Vieux Crabe-Roi | Porter le coup final contre Vieux Crabe-Roi. | `boss_final_blow:vieux_crabe_roi` | bronze 1, argent 5, or 20 | 2000 écus au total | non |
| `boss_meunier_fendu_vainqueur` | combat | Vainqueur de Meunier Fendu | Vaincre Meunier Fendu, le boss de Sillons de sel. | `boss_killed:meunier_fendu` | bronze 1, argent 5, or 20 | 2000 écus au total, titre `titre_vainqueur_meunier_fendu` | non |
| `boss_meunier_fendu_trophees` | combat | Trophées de Meunier Fendu | Ramasser le butin laissé par Meunier Fendu. | `boss_loot:meunier_fendu` | bronze 1, argent 5, or 15 | 2000 écus au total, cosmétique `trophee_meunier_fendu` | non |
| `boss_meunier_fendu_assaut` | combat | Assaut contre Meunier Fendu | Engager un combat contre Meunier Fendu, victoire ou défaite. | `boss_attempts:meunier_fendu` | bronze 1, argent 10, or 50 | 2000 écus au total | non |
| `boss_meunier_fendu_marque` | combat | Marque de Meunier Fendu | Infliger des dégâts cumulés à Meunier Fendu. | `boss_damage:meunier_fendu` | bronze 5000, argent 50000, or 300000 | 2000 écus au total | non |
| `boss_meunier_fendu_tombe` | combat | Tombé face à Meunier Fendu | Mourir au cours d'un combat contre Meunier Fendu. | `boss_deaths:meunier_fendu` | bronze 1, argent 5, or 15 | 2000 écus au total | oui |
| `boss_meunier_fendu_seul` | combat | Seul face à Meunier Fendu | Vaincre Meunier Fendu sans groupe. | `boss_solo_kill:meunier_fendu` | bronze 1, argent 5, or 20 | 2000 écus au total | non |
| `boss_meunier_fendu_ensemble` | combat | Ensemble contre Meunier Fendu | Vaincre Meunier Fendu en groupe. | `boss_party_kill:meunier_fendu` | bronze 1, argent 5, or 20 | 2000 écus au total | non |
| `boss_meunier_fendu_phases` | combat | Phases de Meunier Fendu | Franchir les phases de combat de Meunier Fendu. | `boss_phases_cleared:meunier_fendu` | bronze 3, argent 15, or 60 | 2000 écus au total | non |
| `boss_meunier_fendu_pas_de_cote` | combat | Pas de côté face à Meunier Fendu | Esquiver les attaques de Meunier Fendu. | `boss_dodges:meunier_fendu` | bronze 10, argent 100, or 500 | 2000 écus au total | non |
| `boss_meunier_fendu_coup_de_maitre` | combat | Coup de maître sur Meunier Fendu | Vaincre Meunier Fendu en moins de 90 secondes. | `boss_fast_kill:meunier_fendu` | or 1 | 200 écus au total | non |
| `boss_meunier_fendu_revenant` | combat | Revenant de Meunier Fendu | Vaincre Meunier Fendu après avoir été mis à terre. | `boss_comeback:meunier_fendu` | bronze 1, argent 3, or 10 | 2000 écus au total | non |
| `boss_meunier_fendu_dernier_coup` | combat | Dernier coup sur Meunier Fendu | Porter le coup final contre Meunier Fendu. | `boss_final_blow:meunier_fendu` | bronze 1, argent 5, or 20 | 2000 écus au total | non |
| `boss_cerf_blanc_des_brumes_vainqueur` | combat | Vainqueur de Cerf Blanc des Brumes | Vaincre Cerf Blanc des Brumes, le boss de Futaies grises. | `boss_killed:cerf_blanc_des_brumes` | bronze 1, argent 5, or 20 | 2000 écus au total, titre `titre_vainqueur_cerf_blanc_des_brumes` | non |
| `boss_cerf_blanc_des_brumes_trophees` | combat | Trophées de Cerf Blanc des Brumes | Ramasser le butin laissé par Cerf Blanc des Brumes. | `boss_loot:cerf_blanc_des_brumes` | bronze 1, argent 5, or 15 | 2000 écus au total, cosmétique `trophee_cerf_blanc_des_brumes` | non |
| `boss_cerf_blanc_des_brumes_assaut` | combat | Assaut contre Cerf Blanc des Brumes | Engager un combat contre Cerf Blanc des Brumes, victoire ou défaite. | `boss_attempts:cerf_blanc_des_brumes` | bronze 1, argent 10, or 50 | 2000 écus au total | non |
| `boss_cerf_blanc_des_brumes_marque` | combat | Marque de Cerf Blanc des Brumes | Infliger des dégâts cumulés à Cerf Blanc des Brumes. | `boss_damage:cerf_blanc_des_brumes` | bronze 5000, argent 50000, or 300000 | 2000 écus au total | non |
| `boss_cerf_blanc_des_brumes_tombe` | combat | Tombé face à Cerf Blanc des Brumes | Mourir au cours d'un combat contre Cerf Blanc des Brumes. | `boss_deaths:cerf_blanc_des_brumes` | bronze 1, argent 5, or 15 | 2000 écus au total | oui |
| `boss_cerf_blanc_des_brumes_seul` | combat | Seul face à Cerf Blanc des Brumes | Vaincre Cerf Blanc des Brumes sans groupe. | `boss_solo_kill:cerf_blanc_des_brumes` | bronze 1, argent 5, or 20 | 2000 écus au total | non |
| `boss_cerf_blanc_des_brumes_ensemble` | combat | Ensemble contre Cerf Blanc des Brumes | Vaincre Cerf Blanc des Brumes en groupe. | `boss_party_kill:cerf_blanc_des_brumes` | bronze 1, argent 5, or 20 | 2000 écus au total | non |
| `boss_cerf_blanc_des_brumes_phases` | combat | Phases de Cerf Blanc des Brumes | Franchir les phases de combat de Cerf Blanc des Brumes. | `boss_phases_cleared:cerf_blanc_des_brumes` | bronze 3, argent 15, or 60 | 2000 écus au total | non |
| `boss_cerf_blanc_des_brumes_pas_de_cote` | combat | Pas de côté face à Cerf Blanc des Brumes | Esquiver les attaques de Cerf Blanc des Brumes. | `boss_dodges:cerf_blanc_des_brumes` | bronze 10, argent 100, or 500 | 2000 écus au total | non |
| `boss_cerf_blanc_des_brumes_coup_de_maitre` | combat | Coup de maître sur Cerf Blanc des Brumes | Vaincre Cerf Blanc des Brumes en moins de 90 secondes. | `boss_fast_kill:cerf_blanc_des_brumes` | or 1 | 200 écus au total | non |
| `boss_cerf_blanc_des_brumes_revenant` | combat | Revenant de Cerf Blanc des Brumes | Vaincre Cerf Blanc des Brumes après avoir été mis à terre. | `boss_comeback:cerf_blanc_des_brumes` | bronze 1, argent 3, or 10 | 2000 écus au total | non |
| `boss_cerf_blanc_des_brumes_dernier_coup` | combat | Dernier coup sur Cerf Blanc des Brumes | Porter le coup final contre Cerf Blanc des Brumes. | `boss_final_blow:cerf_blanc_des_brumes` | bronze 1, argent 5, or 20 | 2000 écus au total | non |
| `boss_mere_des_noyes_vainqueur` | combat | Vainqueur de Mère des Noyés | Vaincre Mère des Noyés, le boss de Tourbières noires. | `boss_killed:mere_des_noyes` | bronze 1, argent 5, or 20 | 2000 écus au total, titre `titre_vainqueur_mere_des_noyes` | non |
| `boss_mere_des_noyes_trophees` | combat | Trophées de Mère des Noyés | Ramasser le butin laissé par Mère des Noyés. | `boss_loot:mere_des_noyes` | bronze 1, argent 5, or 15 | 2000 écus au total, cosmétique `trophee_mere_des_noyes` | non |
| `boss_mere_des_noyes_assaut` | combat | Assaut contre Mère des Noyés | Engager un combat contre Mère des Noyés, victoire ou défaite. | `boss_attempts:mere_des_noyes` | bronze 1, argent 10, or 50 | 2000 écus au total | non |
| `boss_mere_des_noyes_marque` | combat | Marque de Mère des Noyés | Infliger des dégâts cumulés à Mère des Noyés. | `boss_damage:mere_des_noyes` | bronze 5000, argent 50000, or 300000 | 2000 écus au total | non |
| `boss_mere_des_noyes_tombe` | combat | Tombé face à Mère des Noyés | Mourir au cours d'un combat contre Mère des Noyés. | `boss_deaths:mere_des_noyes` | bronze 1, argent 5, or 15 | 2000 écus au total | oui |
| `boss_mere_des_noyes_seul` | combat | Seul face à Mère des Noyés | Vaincre Mère des Noyés sans groupe. | `boss_solo_kill:mere_des_noyes` | bronze 1, argent 5, or 20 | 2000 écus au total | non |
| `boss_mere_des_noyes_ensemble` | combat | Ensemble contre Mère des Noyés | Vaincre Mère des Noyés en groupe. | `boss_party_kill:mere_des_noyes` | bronze 1, argent 5, or 20 | 2000 écus au total | non |
| `boss_mere_des_noyes_phases` | combat | Phases de Mère des Noyés | Franchir les phases de combat de Mère des Noyés. | `boss_phases_cleared:mere_des_noyes` | bronze 3, argent 15, or 60 | 2000 écus au total | non |
| `boss_mere_des_noyes_pas_de_cote` | combat | Pas de côté face à Mère des Noyés | Esquiver les attaques de Mère des Noyés. | `boss_dodges:mere_des_noyes` | bronze 10, argent 100, or 500 | 2000 écus au total | non |
| `boss_mere_des_noyes_coup_de_maitre` | combat | Coup de maître sur Mère des Noyés | Vaincre Mère des Noyés en moins de 90 secondes. | `boss_fast_kill:mere_des_noyes` | or 1 | 200 écus au total | non |
| `boss_mere_des_noyes_revenant` | combat | Revenant de Mère des Noyés | Vaincre Mère des Noyés après avoir été mis à terre. | `boss_comeback:mere_des_noyes` | bronze 1, argent 3, or 10 | 2000 écus au total | non |
| `boss_mere_des_noyes_dernier_coup` | combat | Dernier coup sur Mère des Noyés | Porter le coup final contre Mère des Noyés. | `boss_final_blow:mere_des_noyes` | bronze 1, argent 5, or 20 | 2000 écus au total | non |
| `boss_contremaitre_de_fer_vainqueur` | combat | Vainqueur de Contremaître de Fer | Vaincre Contremaître de Fer, le boss de Fosses du Col. | `boss_killed:contremaitre_de_fer` | bronze 1, argent 5, or 20 | 2000 écus au total, titre `titre_vainqueur_contremaitre_de_fer` | non |
| `boss_contremaitre_de_fer_trophees` | combat | Trophées de Contremaître de Fer | Ramasser le butin laissé par Contremaître de Fer. | `boss_loot:contremaitre_de_fer` | bronze 1, argent 5, or 15 | 2000 écus au total, cosmétique `trophee_contremaitre_de_fer` | non |
| `boss_contremaitre_de_fer_assaut` | combat | Assaut contre Contremaître de Fer | Engager un combat contre Contremaître de Fer, victoire ou défaite. | `boss_attempts:contremaitre_de_fer` | bronze 1, argent 10, or 50 | 2000 écus au total | non |
| `boss_contremaitre_de_fer_marque` | combat | Marque de Contremaître de Fer | Infliger des dégâts cumulés à Contremaître de Fer. | `boss_damage:contremaitre_de_fer` | bronze 5000, argent 50000, or 300000 | 2000 écus au total | non |
| `boss_contremaitre_de_fer_tombe` | combat | Tombé face à Contremaître de Fer | Mourir au cours d'un combat contre Contremaître de Fer. | `boss_deaths:contremaitre_de_fer` | bronze 1, argent 5, or 15 | 2000 écus au total | oui |
| `boss_contremaitre_de_fer_seul` | combat | Seul face à Contremaître de Fer | Vaincre Contremaître de Fer sans groupe. | `boss_solo_kill:contremaitre_de_fer` | bronze 1, argent 5, or 20 | 2000 écus au total | non |
| `boss_contremaitre_de_fer_ensemble` | combat | Ensemble contre Contremaître de Fer | Vaincre Contremaître de Fer en groupe. | `boss_party_kill:contremaitre_de_fer` | bronze 1, argent 5, or 20 | 2000 écus au total | non |
| `boss_contremaitre_de_fer_phases` | combat | Phases de Contremaître de Fer | Franchir les phases de combat de Contremaître de Fer. | `boss_phases_cleared:contremaitre_de_fer` | bronze 3, argent 15, or 60 | 2000 écus au total | non |
| `boss_contremaitre_de_fer_pas_de_cote` | combat | Pas de côté face à Contremaître de Fer | Esquiver les attaques de Contremaître de Fer. | `boss_dodges:contremaitre_de_fer` | bronze 10, argent 100, or 500 | 2000 écus au total | non |
| `boss_contremaitre_de_fer_coup_de_maitre` | combat | Coup de maître sur Contremaître de Fer | Vaincre Contremaître de Fer en moins de 90 secondes. | `boss_fast_kill:contremaitre_de_fer` | or 1 | 200 écus au total | non |
| `boss_contremaitre_de_fer_revenant` | combat | Revenant de Contremaître de Fer | Vaincre Contremaître de Fer après avoir été mis à terre. | `boss_comeback:contremaitre_de_fer` | bronze 1, argent 3, or 10 | 2000 écus au total | non |
| `boss_contremaitre_de_fer_dernier_coup` | combat | Dernier coup sur Contremaître de Fer | Porter le coup final contre Contremaître de Fer. | `boss_final_blow:contremaitre_de_fer` | bronze 1, argent 5, or 20 | 2000 écus au total | non |
| `boss_matriarche_des_galeries_vainqueur` | combat | Vainqueur de Matriarche des galeries | Vaincre Matriarche des galeries, le boss de Fosses du Col. | `boss_killed:matriarche_des_galeries` | bronze 1, argent 5, or 20 | 2000 écus au total, titre `titre_vainqueur_matriarche_des_galeries` | non |
| `boss_matriarche_des_galeries_trophees` | combat | Trophées de Matriarche des galeries | Ramasser le butin laissé par Matriarche des galeries. | `boss_loot:matriarche_des_galeries` | bronze 1, argent 5, or 15 | 2000 écus au total, cosmétique `trophee_matriarche_des_galeries` | non |
| `boss_matriarche_des_galeries_assaut` | combat | Assaut contre Matriarche des galeries | Engager un combat contre Matriarche des galeries, victoire ou défaite. | `boss_attempts:matriarche_des_galeries` | bronze 1, argent 10, or 50 | 2000 écus au total | non |
| `boss_matriarche_des_galeries_marque` | combat | Marque de Matriarche des galeries | Infliger des dégâts cumulés à Matriarche des galeries. | `boss_damage:matriarche_des_galeries` | bronze 5000, argent 50000, or 300000 | 2000 écus au total | non |
| `boss_matriarche_des_galeries_tombe` | combat | Tombé face à Matriarche des galeries | Mourir au cours d'un combat contre Matriarche des galeries. | `boss_deaths:matriarche_des_galeries` | bronze 1, argent 5, or 15 | 2000 écus au total | oui |
| `boss_matriarche_des_galeries_seul` | combat | Seul face à Matriarche des galeries | Vaincre Matriarche des galeries sans groupe. | `boss_solo_kill:matriarche_des_galeries` | bronze 1, argent 5, or 20 | 2000 écus au total | non |
| `boss_matriarche_des_galeries_ensemble` | combat | Ensemble contre Matriarche des galeries | Vaincre Matriarche des galeries en groupe. | `boss_party_kill:matriarche_des_galeries` | bronze 1, argent 5, or 20 | 2000 écus au total | non |
| `boss_matriarche_des_galeries_phases` | combat | Phases de Matriarche des galeries | Franchir les phases de combat de Matriarche des galeries. | `boss_phases_cleared:matriarche_des_galeries` | bronze 3, argent 15, or 60 | 2000 écus au total | non |
| `boss_matriarche_des_galeries_pas_de_cote` | combat | Pas de côté face à Matriarche des galeries | Esquiver les attaques de Matriarche des galeries. | `boss_dodges:matriarche_des_galeries` | bronze 10, argent 100, or 500 | 2000 écus au total | non |
| `boss_matriarche_des_galeries_coup_de_maitre` | combat | Coup de maître sur Matriarche des galeries | Vaincre Matriarche des galeries en moins de 90 secondes. | `boss_fast_kill:matriarche_des_galeries` | or 1 | 200 écus au total | non |
| `boss_matriarche_des_galeries_revenant` | combat | Revenant de Matriarche des galeries | Vaincre Matriarche des galeries après avoir été mis à terre. | `boss_comeback:matriarche_des_galeries` | bronze 1, argent 3, or 10 | 2000 écus au total | non |
| `boss_matriarche_des_galeries_dernier_coup` | combat | Dernier coup sur Matriarche des galeries | Porter le coup final contre Matriarche des galeries. | `boss_final_blow:matriarche_des_galeries` | bronze 1, argent 5, or 20 | 2000 écus au total | non |
| `boss_archiviste_desseche_vainqueur` | combat | Vainqueur de Archiviste Desséché | Vaincre Archiviste Desséché, le boss de Dunes de verre. | `boss_killed:archiviste_desseche` | bronze 1, argent 5, or 20 | 2000 écus au total, titre `titre_vainqueur_archiviste_desseche` | non |
| `boss_archiviste_desseche_trophees` | combat | Trophées de Archiviste Desséché | Ramasser le butin laissé par Archiviste Desséché. | `boss_loot:archiviste_desseche` | bronze 1, argent 5, or 15 | 2000 écus au total, cosmétique `trophee_archiviste_desseche` | non |
| `boss_archiviste_desseche_assaut` | combat | Assaut contre Archiviste Desséché | Engager un combat contre Archiviste Desséché, victoire ou défaite. | `boss_attempts:archiviste_desseche` | bronze 1, argent 10, or 50 | 2000 écus au total | non |
| `boss_archiviste_desseche_marque` | combat | Marque de Archiviste Desséché | Infliger des dégâts cumulés à Archiviste Desséché. | `boss_damage:archiviste_desseche` | bronze 5000, argent 50000, or 300000 | 2000 écus au total | non |
| `boss_archiviste_desseche_tombe` | combat | Tombé face à Archiviste Desséché | Mourir au cours d'un combat contre Archiviste Desséché. | `boss_deaths:archiviste_desseche` | bronze 1, argent 5, or 15 | 2000 écus au total | oui |
| `boss_archiviste_desseche_seul` | combat | Seul face à Archiviste Desséché | Vaincre Archiviste Desséché sans groupe. | `boss_solo_kill:archiviste_desseche` | bronze 1, argent 5, or 20 | 2000 écus au total | non |
| `boss_archiviste_desseche_ensemble` | combat | Ensemble contre Archiviste Desséché | Vaincre Archiviste Desséché en groupe. | `boss_party_kill:archiviste_desseche` | bronze 1, argent 5, or 20 | 2000 écus au total | non |
| `boss_archiviste_desseche_phases` | combat | Phases de Archiviste Desséché | Franchir les phases de combat de Archiviste Desséché. | `boss_phases_cleared:archiviste_desseche` | bronze 3, argent 15, or 60 | 2000 écus au total | non |
| `boss_archiviste_desseche_pas_de_cote` | combat | Pas de côté face à Archiviste Desséché | Esquiver les attaques de Archiviste Desséché. | `boss_dodges:archiviste_desseche` | bronze 10, argent 100, or 500 | 2000 écus au total | non |
| `boss_archiviste_desseche_coup_de_maitre` | combat | Coup de maître sur Archiviste Desséché | Vaincre Archiviste Desséché en moins de 90 secondes. | `boss_fast_kill:archiviste_desseche` | or 1 | 200 écus au total | non |
| `boss_archiviste_desseche_revenant` | combat | Revenant de Archiviste Desséché | Vaincre Archiviste Desséché après avoir été mis à terre. | `boss_comeback:archiviste_desseche` | bronze 1, argent 3, or 10 | 2000 écus au total | non |
| `boss_archiviste_desseche_dernier_coup` | combat | Dernier coup sur Archiviste Desséché | Porter le coup final contre Archiviste Desséché. | `boss_final_blow:archiviste_desseche` | bronze 1, argent 5, or 20 | 2000 écus au total | non |
| `boss_gardien_du_col_glace_vainqueur` | combat | Vainqueur de Gardien du Col Glacé | Vaincre Gardien du Col Glacé, le boss de Crêtes gelées. | `boss_killed:gardien_du_col_glace` | bronze 1, argent 5, or 20 | 2000 écus au total, titre `titre_vainqueur_gardien_du_col_glace` | non |
| `boss_gardien_du_col_glace_trophees` | combat | Trophées de Gardien du Col Glacé | Ramasser le butin laissé par Gardien du Col Glacé. | `boss_loot:gardien_du_col_glace` | bronze 1, argent 5, or 15 | 2000 écus au total, cosmétique `trophee_gardien_du_col_glace` | non |
| `boss_gardien_du_col_glace_assaut` | combat | Assaut contre Gardien du Col Glacé | Engager un combat contre Gardien du Col Glacé, victoire ou défaite. | `boss_attempts:gardien_du_col_glace` | bronze 1, argent 10, or 50 | 2000 écus au total | non |
| `boss_gardien_du_col_glace_marque` | combat | Marque de Gardien du Col Glacé | Infliger des dégâts cumulés à Gardien du Col Glacé. | `boss_damage:gardien_du_col_glace` | bronze 5000, argent 50000, or 300000 | 2000 écus au total | non |
| `boss_gardien_du_col_glace_tombe` | combat | Tombé face à Gardien du Col Glacé | Mourir au cours d'un combat contre Gardien du Col Glacé. | `boss_deaths:gardien_du_col_glace` | bronze 1, argent 5, or 15 | 2000 écus au total | oui |
| `boss_gardien_du_col_glace_seul` | combat | Seul face à Gardien du Col Glacé | Vaincre Gardien du Col Glacé sans groupe. | `boss_solo_kill:gardien_du_col_glace` | bronze 1, argent 5, or 20 | 2000 écus au total | non |
| `boss_gardien_du_col_glace_ensemble` | combat | Ensemble contre Gardien du Col Glacé | Vaincre Gardien du Col Glacé en groupe. | `boss_party_kill:gardien_du_col_glace` | bronze 1, argent 5, or 20 | 2000 écus au total | non |
| `boss_gardien_du_col_glace_phases` | combat | Phases de Gardien du Col Glacé | Franchir les phases de combat de Gardien du Col Glacé. | `boss_phases_cleared:gardien_du_col_glace` | bronze 3, argent 15, or 60 | 2000 écus au total | non |
| `boss_gardien_du_col_glace_pas_de_cote` | combat | Pas de côté face à Gardien du Col Glacé | Esquiver les attaques de Gardien du Col Glacé. | `boss_dodges:gardien_du_col_glace` | bronze 10, argent 100, or 500 | 2000 écus au total | non |
| `boss_gardien_du_col_glace_coup_de_maitre` | combat | Coup de maître sur Gardien du Col Glacé | Vaincre Gardien du Col Glacé en moins de 90 secondes. | `boss_fast_kill:gardien_du_col_glace` | or 1 | 200 écus au total | non |
| `boss_gardien_du_col_glace_revenant` | combat | Revenant de Gardien du Col Glacé | Vaincre Gardien du Col Glacé après avoir été mis à terre. | `boss_comeback:gardien_du_col_glace` | bronze 1, argent 3, or 10 | 2000 écus au total | non |
| `boss_gardien_du_col_glace_dernier_coup` | combat | Dernier coup sur Gardien du Col Glacé | Porter le coup final contre Gardien du Col Glacé. | `boss_final_blow:gardien_du_col_glace` | bronze 1, argent 5, or 20 | 2000 écus au total | non |
| `boss_cendrier_premier_vainqueur` | combat | Vainqueur de Cendrier Premier | Vaincre Cendrier Premier, le boss de Coulées de Brasillon. | `boss_killed:cendrier_premier` | bronze 1, argent 5, or 20 | 2000 écus au total, titre `titre_vainqueur_cendrier_premier` | non |
| `boss_cendrier_premier_trophees` | combat | Trophées de Cendrier Premier | Ramasser le butin laissé par Cendrier Premier. | `boss_loot:cendrier_premier` | bronze 1, argent 5, or 15 | 2000 écus au total, cosmétique `trophee_cendrier_premier` | non |
| `boss_cendrier_premier_assaut` | combat | Assaut contre Cendrier Premier | Engager un combat contre Cendrier Premier, victoire ou défaite. | `boss_attempts:cendrier_premier` | bronze 1, argent 10, or 50 | 2000 écus au total | non |
| `boss_cendrier_premier_marque` | combat | Marque de Cendrier Premier | Infliger des dégâts cumulés à Cendrier Premier. | `boss_damage:cendrier_premier` | bronze 5000, argent 50000, or 300000 | 2000 écus au total | non |
| `boss_cendrier_premier_tombe` | combat | Tombé face à Cendrier Premier | Mourir au cours d'un combat contre Cendrier Premier. | `boss_deaths:cendrier_premier` | bronze 1, argent 5, or 15 | 2000 écus au total | oui |
| `boss_cendrier_premier_seul` | combat | Seul face à Cendrier Premier | Vaincre Cendrier Premier sans groupe. | `boss_solo_kill:cendrier_premier` | bronze 1, argent 5, or 20 | 2000 écus au total | non |
| `boss_cendrier_premier_ensemble` | combat | Ensemble contre Cendrier Premier | Vaincre Cendrier Premier en groupe. | `boss_party_kill:cendrier_premier` | bronze 1, argent 5, or 20 | 2000 écus au total | non |
| `boss_cendrier_premier_phases` | combat | Phases de Cendrier Premier | Franchir les phases de combat de Cendrier Premier. | `boss_phases_cleared:cendrier_premier` | bronze 3, argent 15, or 60 | 2000 écus au total | non |
| `boss_cendrier_premier_pas_de_cote` | combat | Pas de côté face à Cendrier Premier | Esquiver les attaques de Cendrier Premier. | `boss_dodges:cendrier_premier` | bronze 10, argent 100, or 500 | 2000 écus au total | non |
| `boss_cendrier_premier_coup_de_maitre` | combat | Coup de maître sur Cendrier Premier | Vaincre Cendrier Premier en moins de 90 secondes. | `boss_fast_kill:cendrier_premier` | or 1 | 200 écus au total | non |
| `boss_cendrier_premier_revenant` | combat | Revenant de Cendrier Premier | Vaincre Cendrier Premier après avoir été mis à terre. | `boss_comeback:cendrier_premier` | bronze 1, argent 3, or 10 | 2000 écus au total | non |
| `boss_cendrier_premier_dernier_coup` | combat | Dernier coup sur Cendrier Premier | Porter le coup final contre Cendrier Premier. | `boss_final_blow:cendrier_premier` | bronze 1, argent 5, or 20 | 2000 écus au total | non |
| `boss_wyrm_de_la_faille_vainqueur` | combat | Vainqueur de Wyrm de la Faille | Vaincre Wyrm de la Faille, le boss de Coulées de Brasillon. | `boss_killed:wyrm_de_la_faille` | bronze 1, argent 5, or 20 | 2000 écus au total, titre `titre_vainqueur_wyrm_de_la_faille` | non |
| `boss_wyrm_de_la_faille_trophees` | combat | Trophées de Wyrm de la Faille | Ramasser le butin laissé par Wyrm de la Faille. | `boss_loot:wyrm_de_la_faille` | bronze 1, argent 5, or 15 | 2000 écus au total, cosmétique `trophee_wyrm_de_la_faille` | non |
| `boss_wyrm_de_la_faille_assaut` | combat | Assaut contre Wyrm de la Faille | Engager un combat contre Wyrm de la Faille, victoire ou défaite. | `boss_attempts:wyrm_de_la_faille` | bronze 1, argent 10, or 50 | 2000 écus au total | non |
| `boss_wyrm_de_la_faille_marque` | combat | Marque de Wyrm de la Faille | Infliger des dégâts cumulés à Wyrm de la Faille. | `boss_damage:wyrm_de_la_faille` | bronze 5000, argent 50000, or 300000 | 2000 écus au total | non |
| `boss_wyrm_de_la_faille_tombe` | combat | Tombé face à Wyrm de la Faille | Mourir au cours d'un combat contre Wyrm de la Faille. | `boss_deaths:wyrm_de_la_faille` | bronze 1, argent 5, or 15 | 2000 écus au total | oui |
| `boss_wyrm_de_la_faille_seul` | combat | Seul face à Wyrm de la Faille | Vaincre Wyrm de la Faille sans groupe. | `boss_solo_kill:wyrm_de_la_faille` | bronze 1, argent 5, or 20 | 2000 écus au total | non |
| `boss_wyrm_de_la_faille_ensemble` | combat | Ensemble contre Wyrm de la Faille | Vaincre Wyrm de la Faille en groupe. | `boss_party_kill:wyrm_de_la_faille` | bronze 1, argent 5, or 20 | 2000 écus au total | non |
| `boss_wyrm_de_la_faille_phases` | combat | Phases de Wyrm de la Faille | Franchir les phases de combat de Wyrm de la Faille. | `boss_phases_cleared:wyrm_de_la_faille` | bronze 3, argent 15, or 60 | 2000 écus au total | non |
| `boss_wyrm_de_la_faille_pas_de_cote` | combat | Pas de côté face à Wyrm de la Faille | Esquiver les attaques de Wyrm de la Faille. | `boss_dodges:wyrm_de_la_faille` | bronze 10, argent 100, or 500 | 2000 écus au total | non |
| `boss_wyrm_de_la_faille_coup_de_maitre` | combat | Coup de maître sur Wyrm de la Faille | Vaincre Wyrm de la Faille en moins de 90 secondes. | `boss_fast_kill:wyrm_de_la_faille` | or 1 | 200 écus au total | non |
| `boss_wyrm_de_la_faille_revenant` | combat | Revenant de Wyrm de la Faille | Vaincre Wyrm de la Faille après avoir été mis à terre. | `boss_comeback:wyrm_de_la_faille` | bronze 1, argent 3, or 10 | 2000 écus au total | non |
| `boss_wyrm_de_la_faille_dernier_coup` | combat | Dernier coup sur Wyrm de la Faille | Porter le coup final contre Wyrm de la Faille. | `boss_final_blow:wyrm_de_la_faille` | bronze 1, argent 5, or 20 | 2000 écus au total | non |
| `boss_statue_veilleuse_vainqueur` | combat | Vainqueur de Statue Veilleuse | Vaincre Statue Veilleuse, le boss de Ruines de la Couronne. | `boss_killed:statue_veilleuse` | bronze 1, argent 5, or 20 | 2000 écus au total, titre `titre_vainqueur_statue_veilleuse` | non |
| `boss_statue_veilleuse_trophees` | combat | Trophées de Statue Veilleuse | Ramasser le butin laissé par Statue Veilleuse. | `boss_loot:statue_veilleuse` | bronze 1, argent 5, or 15 | 2000 écus au total, cosmétique `trophee_statue_veilleuse` | non |
| `boss_statue_veilleuse_assaut` | combat | Assaut contre Statue Veilleuse | Engager un combat contre Statue Veilleuse, victoire ou défaite. | `boss_attempts:statue_veilleuse` | bronze 1, argent 10, or 50 | 2000 écus au total | non |
| `boss_statue_veilleuse_marque` | combat | Marque de Statue Veilleuse | Infliger des dégâts cumulés à Statue Veilleuse. | `boss_damage:statue_veilleuse` | bronze 5000, argent 50000, or 300000 | 2000 écus au total | non |
| `boss_statue_veilleuse_tombe` | combat | Tombé face à Statue Veilleuse | Mourir au cours d'un combat contre Statue Veilleuse. | `boss_deaths:statue_veilleuse` | bronze 1, argent 5, or 15 | 2000 écus au total | oui |
| `boss_statue_veilleuse_seul` | combat | Seul face à Statue Veilleuse | Vaincre Statue Veilleuse sans groupe. | `boss_solo_kill:statue_veilleuse` | bronze 1, argent 5, or 20 | 2000 écus au total | non |
| `boss_statue_veilleuse_ensemble` | combat | Ensemble contre Statue Veilleuse | Vaincre Statue Veilleuse en groupe. | `boss_party_kill:statue_veilleuse` | bronze 1, argent 5, or 20 | 2000 écus au total | non |
| `boss_statue_veilleuse_phases` | combat | Phases de Statue Veilleuse | Franchir les phases de combat de Statue Veilleuse. | `boss_phases_cleared:statue_veilleuse` | bronze 3, argent 15, or 60 | 2000 écus au total | non |
| `boss_statue_veilleuse_pas_de_cote` | combat | Pas de côté face à Statue Veilleuse | Esquiver les attaques de Statue Veilleuse. | `boss_dodges:statue_veilleuse` | bronze 10, argent 100, or 500 | 2000 écus au total | non |
| `boss_statue_veilleuse_coup_de_maitre` | combat | Coup de maître sur Statue Veilleuse | Vaincre Statue Veilleuse en moins de 90 secondes. | `boss_fast_kill:statue_veilleuse` | or 1 | 200 écus au total | non |
| `boss_statue_veilleuse_revenant` | combat | Revenant de Statue Veilleuse | Vaincre Statue Veilleuse après avoir été mis à terre. | `boss_comeback:statue_veilleuse` | bronze 1, argent 3, or 10 | 2000 écus au total | non |
| `boss_statue_veilleuse_dernier_coup` | combat | Dernier coup sur Statue Veilleuse | Porter le coup final contre Statue Veilleuse. | `boss_final_blow:statue_veilleuse` | bronze 1, argent 5, or 20 | 2000 écus au total | non |
| `boss_souvenir_du_premier_forgeron_vainqueur` | combat | Vainqueur de Souvenir du Premier Forgeron | Vaincre Souvenir du Premier Forgeron, le boss de Ruines de la Couronne. | `boss_killed:souvenir_du_premier_forgeron` | bronze 1, argent 5, or 20 | 2000 écus au total, titre `titre_vainqueur_souvenir_du_premier_forgeron` | non |
| `boss_souvenir_du_premier_forgeron_trophees` | combat | Trophées de Souvenir du Premier Forgeron | Ramasser le butin laissé par Souvenir du Premier Forgeron. | `boss_loot:souvenir_du_premier_forgeron` | bronze 1, argent 5, or 15 | 2000 écus au total, cosmétique `trophee_souvenir_du_premier_forgeron` | non |
| `boss_souvenir_du_premier_forgeron_assaut` | combat | Assaut contre Souvenir du Premier Forgeron | Engager un combat contre Souvenir du Premier Forgeron, victoire ou défaite. | `boss_attempts:souvenir_du_premier_forgeron` | bronze 1, argent 10, or 50 | 2000 écus au total | non |
| `boss_souvenir_du_premier_forgeron_marque` | combat | Marque de Souvenir du Premier Forgeron | Infliger des dégâts cumulés à Souvenir du Premier Forgeron. | `boss_damage:souvenir_du_premier_forgeron` | bronze 5000, argent 50000, or 300000 | 2000 écus au total | non |
| `boss_souvenir_du_premier_forgeron_tombe` | combat | Tombé face à Souvenir du Premier Forgeron | Mourir au cours d'un combat contre Souvenir du Premier Forgeron. | `boss_deaths:souvenir_du_premier_forgeron` | bronze 1, argent 5, or 15 | 2000 écus au total | oui |
| `boss_souvenir_du_premier_forgeron_seul` | combat | Seul face à Souvenir du Premier Forgeron | Vaincre Souvenir du Premier Forgeron sans groupe. | `boss_solo_kill:souvenir_du_premier_forgeron` | bronze 1, argent 5, or 20 | 2000 écus au total | non |
| `boss_souvenir_du_premier_forgeron_ensemble` | combat | Ensemble contre Souvenir du Premier Forgeron | Vaincre Souvenir du Premier Forgeron en groupe. | `boss_party_kill:souvenir_du_premier_forgeron` | bronze 1, argent 5, or 20 | 2000 écus au total | non |
| `boss_souvenir_du_premier_forgeron_phases` | combat | Phases de Souvenir du Premier Forgeron | Franchir les phases de combat de Souvenir du Premier Forgeron. | `boss_phases_cleared:souvenir_du_premier_forgeron` | bronze 3, argent 15, or 60 | 2000 écus au total | non |
| `boss_souvenir_du_premier_forgeron_pas_de_cote` | combat | Pas de côté face à Souvenir du Premier Forgeron | Esquiver les attaques de Souvenir du Premier Forgeron. | `boss_dodges:souvenir_du_premier_forgeron` | bronze 10, argent 100, or 500 | 2000 écus au total | non |
| `boss_souvenir_du_premier_forgeron_coup_de_maitre` | combat | Coup de maître sur Souvenir du Premier Forgeron | Vaincre Souvenir du Premier Forgeron en moins de 90 secondes. | `boss_fast_kill:souvenir_du_premier_forgeron` | or 1 | 200 écus au total | non |
| `boss_souvenir_du_premier_forgeron_revenant` | combat | Revenant de Souvenir du Premier Forgeron | Vaincre Souvenir du Premier Forgeron après avoir été mis à terre. | `boss_comeback:souvenir_du_premier_forgeron` | bronze 1, argent 3, or 10 | 2000 écus au total | non |
| `boss_souvenir_du_premier_forgeron_dernier_coup` | combat | Dernier coup sur Souvenir du Premier Forgeron | Porter le coup final contre Souvenir du Premier Forgeron. | `boss_final_blow:souvenir_du_premier_forgeron` | bronze 1, argent 5, or 20 | 2000 écus au total | non |
| `zone_rives_decouvreur` | exploration | Découvreur de Grèves de Mareval | Découvrir la région de Grèves de Mareval. | `zone_discovered:zone_rives` | or 1 | 200 écus au total | non |
| `zone_rives_chasseur` | combat | Chasseur de Grèves de Mareval | Vaincre des monstres dans Grèves de Mareval. | `zone_monsters_killed:zone_rives` | bronze 50, argent 300, or 1500 | 2000 écus au total, titre `titre_chasseur_zone_rives` | non |
| `zone_rives_proie` | combat | Proie de Grèves de Mareval | Mourir dans Grèves de Mareval. | `zone_deaths:zone_rives` | bronze 1, argent 10, or 50 | 2000 écus au total | oui |
| `zone_rives_recoltant` | recolte | Récoltant de Grèves de Mareval | Récolter des matériaux dans Grèves de Mareval. | `zone_materials_gathered:zone_rives` | bronze 20, argent 150, or 800 | 2000 écus au total | non |
| `zone_rives_bourse` | social | Bourse de Grèves de Mareval | Gagner des écus dans Grèves de Mareval. | `zone_gold_earned:zone_rives` | bronze 500, argent 5000, or 50000 | 2000 écus au total | non |
| `zone_rives_quetes` | histoire | Quêtes de Grèves de Mareval | Terminer des quêtes secondaires dans Grèves de Mareval. | `zone_quests_done:zone_rives` | bronze 3, argent 15, or 40 | 2000 écus au total | non |
| `zone_rives_elite` | combat | Élite de Grèves de Mareval | Vaincre des monstres de haut niveau dans Grèves de Mareval. | `zone_elite_kills:zone_rives` | bronze 10, argent 100, or 400 | 2000 écus au total | non |
| `zone_rives_curieux` | exploration | Curieux de Grèves de Mareval | Visiter des lieux remarquables de Grèves de Mareval. | `zone_points_visited:zone_rives` | bronze 5, argent 25, or 60 | 2000 écus au total | non |
| `zone_rives_marcheur` | exploration | Marcheur de Grèves de Mareval | Parcourir Grèves de Mareval à pied ou en monture. | `zone_distance_walked:zone_rives` | bronze 1000, argent 10000, or 50000 | 2000 écus au total | non |
| `zone_rives_coffres` | collection | Coffres de Grèves de Mareval | Ouvrir des coffres dans Grèves de Mareval. | `zone_chests_opened:zone_rives` | bronze 3, argent 15, or 50 | 2000 écus au total | non |
| `zone_rives_faune` | collection | Faune de Grèves de Mareval | Observer la faune de Grèves de Mareval. | `zone_wildlife_seen:zone_rives` | bronze 5, argent 25, or 80 | 2000 écus au total | non |
| `zone_rives_nuit` | combat | Nuit de Grèves de Mareval | Vaincre des monstres la nuit dans Grèves de Mareval. | `zone_night_kills:zone_rives` | bronze 10, argent 100, or 400 | 2000 écus au total | non |
| `zone_champs_de_sel_decouvreur` | exploration | Découvreur de Sillons de sel | Découvrir la région de Sillons de sel. | `zone_discovered:zone_champs_de_sel` | or 1 | 200 écus au total | non |
| `zone_champs_de_sel_chasseur` | combat | Chasseur de Sillons de sel | Vaincre des monstres dans Sillons de sel. | `zone_monsters_killed:zone_champs_de_sel` | bronze 50, argent 300, or 1500 | 2000 écus au total, titre `titre_chasseur_zone_champs_de_sel` | non |
| `zone_champs_de_sel_proie` | combat | Proie de Sillons de sel | Mourir dans Sillons de sel. | `zone_deaths:zone_champs_de_sel` | bronze 1, argent 10, or 50 | 2000 écus au total | oui |
| `zone_champs_de_sel_recoltant` | recolte | Récoltant de Sillons de sel | Récolter des matériaux dans Sillons de sel. | `zone_materials_gathered:zone_champs_de_sel` | bronze 20, argent 150, or 800 | 2000 écus au total | non |
| `zone_champs_de_sel_bourse` | social | Bourse de Sillons de sel | Gagner des écus dans Sillons de sel. | `zone_gold_earned:zone_champs_de_sel` | bronze 500, argent 5000, or 50000 | 2000 écus au total | non |
| `zone_champs_de_sel_quetes` | histoire | Quêtes de Sillons de sel | Terminer des quêtes secondaires dans Sillons de sel. | `zone_quests_done:zone_champs_de_sel` | bronze 3, argent 15, or 40 | 2000 écus au total | non |
| `zone_champs_de_sel_elite` | combat | Élite de Sillons de sel | Vaincre des monstres de haut niveau dans Sillons de sel. | `zone_elite_kills:zone_champs_de_sel` | bronze 10, argent 100, or 400 | 2000 écus au total | non |
| `zone_champs_de_sel_curieux` | exploration | Curieux de Sillons de sel | Visiter des lieux remarquables de Sillons de sel. | `zone_points_visited:zone_champs_de_sel` | bronze 5, argent 25, or 60 | 2000 écus au total | non |
| `zone_champs_de_sel_marcheur` | exploration | Marcheur de Sillons de sel | Parcourir Sillons de sel à pied ou en monture. | `zone_distance_walked:zone_champs_de_sel` | bronze 1000, argent 10000, or 50000 | 2000 écus au total | non |
| `zone_champs_de_sel_coffres` | collection | Coffres de Sillons de sel | Ouvrir des coffres dans Sillons de sel. | `zone_chests_opened:zone_champs_de_sel` | bronze 3, argent 15, or 50 | 2000 écus au total | non |
| `zone_champs_de_sel_faune` | collection | Faune de Sillons de sel | Observer la faune de Sillons de sel. | `zone_wildlife_seen:zone_champs_de_sel` | bronze 5, argent 25, or 80 | 2000 écus au total | non |
| `zone_champs_de_sel_nuit` | combat | Nuit de Sillons de sel | Vaincre des monstres la nuit dans Sillons de sel. | `zone_night_kills:zone_champs_de_sel` | bronze 10, argent 100, or 400 | 2000 écus au total | non |
| `zone_sylve_grise_decouvreur` | exploration | Découvreur de Futaies grises | Découvrir la région de Futaies grises. | `zone_discovered:zone_sylve_grise` | or 1 | 200 écus au total | non |
| `zone_sylve_grise_chasseur` | combat | Chasseur de Futaies grises | Vaincre des monstres dans Futaies grises. | `zone_monsters_killed:zone_sylve_grise` | bronze 50, argent 300, or 1500 | 2000 écus au total, titre `titre_chasseur_zone_sylve_grise` | non |
| `zone_sylve_grise_proie` | combat | Proie de Futaies grises | Mourir dans Futaies grises. | `zone_deaths:zone_sylve_grise` | bronze 1, argent 10, or 50 | 2000 écus au total | oui |
| `zone_sylve_grise_recoltant` | recolte | Récoltant de Futaies grises | Récolter des matériaux dans Futaies grises. | `zone_materials_gathered:zone_sylve_grise` | bronze 20, argent 150, or 800 | 2000 écus au total | non |
| `zone_sylve_grise_bourse` | social | Bourse de Futaies grises | Gagner des écus dans Futaies grises. | `zone_gold_earned:zone_sylve_grise` | bronze 500, argent 5000, or 50000 | 2000 écus au total | non |
| `zone_sylve_grise_quetes` | histoire | Quêtes de Futaies grises | Terminer des quêtes secondaires dans Futaies grises. | `zone_quests_done:zone_sylve_grise` | bronze 3, argent 15, or 40 | 2000 écus au total | non |
| `zone_sylve_grise_elite` | combat | Élite de Futaies grises | Vaincre des monstres de haut niveau dans Futaies grises. | `zone_elite_kills:zone_sylve_grise` | bronze 10, argent 100, or 400 | 2000 écus au total | non |
| `zone_sylve_grise_curieux` | exploration | Curieux de Futaies grises | Visiter des lieux remarquables de Futaies grises. | `zone_points_visited:zone_sylve_grise` | bronze 5, argent 25, or 60 | 2000 écus au total | non |
| `zone_sylve_grise_marcheur` | exploration | Marcheur de Futaies grises | Parcourir Futaies grises à pied ou en monture. | `zone_distance_walked:zone_sylve_grise` | bronze 1000, argent 10000, or 50000 | 2000 écus au total | non |
| `zone_sylve_grise_coffres` | collection | Coffres de Futaies grises | Ouvrir des coffres dans Futaies grises. | `zone_chests_opened:zone_sylve_grise` | bronze 3, argent 15, or 50 | 2000 écus au total | non |
| `zone_sylve_grise_faune` | collection | Faune de Futaies grises | Observer la faune de Futaies grises. | `zone_wildlife_seen:zone_sylve_grise` | bronze 5, argent 25, or 80 | 2000 écus au total | non |
| `zone_sylve_grise_nuit` | combat | Nuit de Futaies grises | Vaincre des monstres la nuit dans Futaies grises. | `zone_night_kills:zone_sylve_grise` | bronze 10, argent 100, or 400 | 2000 écus au total | non |
| `zone_brume_noire_decouvreur` | exploration | Découvreur de Tourbières noires | Découvrir la région de Tourbières noires. | `zone_discovered:zone_brume_noire` | or 1 | 200 écus au total | non |
| `zone_brume_noire_chasseur` | combat | Chasseur de Tourbières noires | Vaincre des monstres dans Tourbières noires. | `zone_monsters_killed:zone_brume_noire` | bronze 50, argent 300, or 1500 | 2000 écus au total, titre `titre_chasseur_zone_brume_noire` | non |
| `zone_brume_noire_proie` | combat | Proie de Tourbières noires | Mourir dans Tourbières noires. | `zone_deaths:zone_brume_noire` | bronze 1, argent 10, or 50 | 2000 écus au total | oui |
| `zone_brume_noire_recoltant` | recolte | Récoltant de Tourbières noires | Récolter des matériaux dans Tourbières noires. | `zone_materials_gathered:zone_brume_noire` | bronze 20, argent 150, or 800 | 2000 écus au total | non |
| `zone_brume_noire_bourse` | social | Bourse de Tourbières noires | Gagner des écus dans Tourbières noires. | `zone_gold_earned:zone_brume_noire` | bronze 500, argent 5000, or 50000 | 2000 écus au total | non |
| `zone_brume_noire_quetes` | histoire | Quêtes de Tourbières noires | Terminer des quêtes secondaires dans Tourbières noires. | `zone_quests_done:zone_brume_noire` | bronze 3, argent 15, or 40 | 2000 écus au total | non |
| `zone_brume_noire_elite` | combat | Élite de Tourbières noires | Vaincre des monstres de haut niveau dans Tourbières noires. | `zone_elite_kills:zone_brume_noire` | bronze 10, argent 100, or 400 | 2000 écus au total | non |
| `zone_brume_noire_curieux` | exploration | Curieux de Tourbières noires | Visiter des lieux remarquables de Tourbières noires. | `zone_points_visited:zone_brume_noire` | bronze 5, argent 25, or 60 | 2000 écus au total | non |
| `zone_brume_noire_marcheur` | exploration | Marcheur de Tourbières noires | Parcourir Tourbières noires à pied ou en monture. | `zone_distance_walked:zone_brume_noire` | bronze 1000, argent 10000, or 50000 | 2000 écus au total | non |
| `zone_brume_noire_coffres` | collection | Coffres de Tourbières noires | Ouvrir des coffres dans Tourbières noires. | `zone_chests_opened:zone_brume_noire` | bronze 3, argent 15, or 50 | 2000 écus au total | non |
| `zone_brume_noire_faune` | collection | Faune de Tourbières noires | Observer la faune de Tourbières noires. | `zone_wildlife_seen:zone_brume_noire` | bronze 5, argent 25, or 80 | 2000 écus au total | non |
| `zone_brume_noire_nuit` | combat | Nuit de Tourbières noires | Vaincre des monstres la nuit dans Tourbières noires. | `zone_night_kills:zone_brume_noire` | bronze 10, argent 100, or 400 | 2000 écus au total | non |
| `zone_col_noir_decouvreur` | exploration | Découvreur de Fosses du Col | Découvrir la région de Fosses du Col. | `zone_discovered:zone_col_noir` | or 1 | 200 écus au total | non |
| `zone_col_noir_chasseur` | combat | Chasseur de Fosses du Col | Vaincre des monstres dans Fosses du Col. | `zone_monsters_killed:zone_col_noir` | bronze 50, argent 300, or 1500 | 2000 écus au total, titre `titre_chasseur_zone_col_noir` | non |
| `zone_col_noir_proie` | combat | Proie de Fosses du Col | Mourir dans Fosses du Col. | `zone_deaths:zone_col_noir` | bronze 1, argent 10, or 50 | 2000 écus au total | oui |
| `zone_col_noir_recoltant` | recolte | Récoltant de Fosses du Col | Récolter des matériaux dans Fosses du Col. | `zone_materials_gathered:zone_col_noir` | bronze 20, argent 150, or 800 | 2000 écus au total | non |
| `zone_col_noir_bourse` | social | Bourse de Fosses du Col | Gagner des écus dans Fosses du Col. | `zone_gold_earned:zone_col_noir` | bronze 500, argent 5000, or 50000 | 2000 écus au total | non |
| `zone_col_noir_quetes` | histoire | Quêtes de Fosses du Col | Terminer des quêtes secondaires dans Fosses du Col. | `zone_quests_done:zone_col_noir` | bronze 3, argent 15, or 40 | 2000 écus au total | non |
| `zone_col_noir_elite` | combat | Élite de Fosses du Col | Vaincre des monstres de haut niveau dans Fosses du Col. | `zone_elite_kills:zone_col_noir` | bronze 10, argent 100, or 400 | 2000 écus au total | non |
| `zone_col_noir_curieux` | exploration | Curieux de Fosses du Col | Visiter des lieux remarquables de Fosses du Col. | `zone_points_visited:zone_col_noir` | bronze 5, argent 25, or 60 | 2000 écus au total | non |
| `zone_col_noir_marcheur` | exploration | Marcheur de Fosses du Col | Parcourir Fosses du Col à pied ou en monture. | `zone_distance_walked:zone_col_noir` | bronze 1000, argent 10000, or 50000 | 2000 écus au total | non |
| `zone_col_noir_coffres` | collection | Coffres de Fosses du Col | Ouvrir des coffres dans Fosses du Col. | `zone_chests_opened:zone_col_noir` | bronze 3, argent 15, or 50 | 2000 écus au total | non |
| `zone_col_noir_faune` | collection | Faune de Fosses du Col | Observer la faune de Fosses du Col. | `zone_wildlife_seen:zone_col_noir` | bronze 5, argent 25, or 80 | 2000 écus au total | non |
| `zone_col_noir_nuit` | combat | Nuit de Fosses du Col | Vaincre des monstres la nuit dans Fosses du Col. | `zone_night_kills:zone_col_noir` | bronze 10, argent 100, or 400 | 2000 écus au total | non |
| `zone_sablerune_decouvreur` | exploration | Découvreur de Dunes de verre | Découvrir la région de Dunes de verre. | `zone_discovered:zone_sablerune` | or 1 | 200 écus au total | non |
| `zone_sablerune_chasseur` | combat | Chasseur de Dunes de verre | Vaincre des monstres dans Dunes de verre. | `zone_monsters_killed:zone_sablerune` | bronze 50, argent 300, or 1500 | 2000 écus au total, titre `titre_chasseur_zone_sablerune` | non |
| `zone_sablerune_proie` | combat | Proie de Dunes de verre | Mourir dans Dunes de verre. | `zone_deaths:zone_sablerune` | bronze 1, argent 10, or 50 | 2000 écus au total | oui |
| `zone_sablerune_recoltant` | recolte | Récoltant de Dunes de verre | Récolter des matériaux dans Dunes de verre. | `zone_materials_gathered:zone_sablerune` | bronze 20, argent 150, or 800 | 2000 écus au total | non |
| `zone_sablerune_bourse` | social | Bourse de Dunes de verre | Gagner des écus dans Dunes de verre. | `zone_gold_earned:zone_sablerune` | bronze 500, argent 5000, or 50000 | 2000 écus au total | non |
| `zone_sablerune_quetes` | histoire | Quêtes de Dunes de verre | Terminer des quêtes secondaires dans Dunes de verre. | `zone_quests_done:zone_sablerune` | bronze 3, argent 15, or 40 | 2000 écus au total | non |
| `zone_sablerune_elite` | combat | Élite de Dunes de verre | Vaincre des monstres de haut niveau dans Dunes de verre. | `zone_elite_kills:zone_sablerune` | bronze 10, argent 100, or 400 | 2000 écus au total | non |
| `zone_sablerune_curieux` | exploration | Curieux de Dunes de verre | Visiter des lieux remarquables de Dunes de verre. | `zone_points_visited:zone_sablerune` | bronze 5, argent 25, or 60 | 2000 écus au total | non |
| `zone_sablerune_marcheur` | exploration | Marcheur de Dunes de verre | Parcourir Dunes de verre à pied ou en monture. | `zone_distance_walked:zone_sablerune` | bronze 1000, argent 10000, or 50000 | 2000 écus au total | non |
| `zone_sablerune_coffres` | collection | Coffres de Dunes de verre | Ouvrir des coffres dans Dunes de verre. | `zone_chests_opened:zone_sablerune` | bronze 3, argent 15, or 50 | 2000 écus au total | non |
| `zone_sablerune_faune` | collection | Faune de Dunes de verre | Observer la faune de Dunes de verre. | `zone_wildlife_seen:zone_sablerune` | bronze 5, argent 25, or 80 | 2000 écus au total | non |
| `zone_sablerune_nuit` | combat | Nuit de Dunes de verre | Vaincre des monstres la nuit dans Dunes de verre. | `zone_night_kills:zone_sablerune` | bronze 10, argent 100, or 400 | 2000 écus au total | non |
| `zone_couronne_blanche_decouvreur` | exploration | Découvreur de Crêtes gelées | Découvrir la région de Crêtes gelées. | `zone_discovered:zone_couronne_blanche` | or 1 | 200 écus au total | non |
| `zone_couronne_blanche_chasseur` | combat | Chasseur de Crêtes gelées | Vaincre des monstres dans Crêtes gelées. | `zone_monsters_killed:zone_couronne_blanche` | bronze 50, argent 300, or 1500 | 2000 écus au total, titre `titre_chasseur_zone_couronne_blanche` | non |
| `zone_couronne_blanche_proie` | combat | Proie de Crêtes gelées | Mourir dans Crêtes gelées. | `zone_deaths:zone_couronne_blanche` | bronze 1, argent 10, or 50 | 2000 écus au total | oui |
| `zone_couronne_blanche_recoltant` | recolte | Récoltant de Crêtes gelées | Récolter des matériaux dans Crêtes gelées. | `zone_materials_gathered:zone_couronne_blanche` | bronze 20, argent 150, or 800 | 2000 écus au total | non |
| `zone_couronne_blanche_bourse` | social | Bourse de Crêtes gelées | Gagner des écus dans Crêtes gelées. | `zone_gold_earned:zone_couronne_blanche` | bronze 500, argent 5000, or 50000 | 2000 écus au total | non |
| `zone_couronne_blanche_quetes` | histoire | Quêtes de Crêtes gelées | Terminer des quêtes secondaires dans Crêtes gelées. | `zone_quests_done:zone_couronne_blanche` | bronze 3, argent 15, or 40 | 2000 écus au total | non |
| `zone_couronne_blanche_elite` | combat | Élite de Crêtes gelées | Vaincre des monstres de haut niveau dans Crêtes gelées. | `zone_elite_kills:zone_couronne_blanche` | bronze 10, argent 100, or 400 | 2000 écus au total | non |
| `zone_couronne_blanche_curieux` | exploration | Curieux de Crêtes gelées | Visiter des lieux remarquables de Crêtes gelées. | `zone_points_visited:zone_couronne_blanche` | bronze 5, argent 25, or 60 | 2000 écus au total | non |
| `zone_couronne_blanche_marcheur` | exploration | Marcheur de Crêtes gelées | Parcourir Crêtes gelées à pied ou en monture. | `zone_distance_walked:zone_couronne_blanche` | bronze 1000, argent 10000, or 50000 | 2000 écus au total | non |
| `zone_couronne_blanche_coffres` | collection | Coffres de Crêtes gelées | Ouvrir des coffres dans Crêtes gelées. | `zone_chests_opened:zone_couronne_blanche` | bronze 3, argent 15, or 50 | 2000 écus au total | non |
| `zone_couronne_blanche_faune` | collection | Faune de Crêtes gelées | Observer la faune de Crêtes gelées. | `zone_wildlife_seen:zone_couronne_blanche` | bronze 5, argent 25, or 80 | 2000 écus au total | non |
| `zone_couronne_blanche_nuit` | combat | Nuit de Crêtes gelées | Vaincre des monstres la nuit dans Crêtes gelées. | `zone_night_kills:zone_couronne_blanche` | bronze 10, argent 100, or 400 | 2000 écus au total | non |
| `zone_cendres_vives_decouvreur` | exploration | Découvreur de Coulées de Brasillon | Découvrir la région de Coulées de Brasillon. | `zone_discovered:zone_cendres_vives` | or 1 | 200 écus au total | non |
| `zone_cendres_vives_chasseur` | combat | Chasseur de Coulées de Brasillon | Vaincre des monstres dans Coulées de Brasillon. | `zone_monsters_killed:zone_cendres_vives` | bronze 50, argent 300, or 1500 | 2000 écus au total, titre `titre_chasseur_zone_cendres_vives` | non |
| `zone_cendres_vives_proie` | combat | Proie de Coulées de Brasillon | Mourir dans Coulées de Brasillon. | `zone_deaths:zone_cendres_vives` | bronze 1, argent 10, or 50 | 2000 écus au total | oui |
| `zone_cendres_vives_recoltant` | recolte | Récoltant de Coulées de Brasillon | Récolter des matériaux dans Coulées de Brasillon. | `zone_materials_gathered:zone_cendres_vives` | bronze 20, argent 150, or 800 | 2000 écus au total | non |
| `zone_cendres_vives_bourse` | social | Bourse de Coulées de Brasillon | Gagner des écus dans Coulées de Brasillon. | `zone_gold_earned:zone_cendres_vives` | bronze 500, argent 5000, or 50000 | 2000 écus au total | non |
| `zone_cendres_vives_quetes` | histoire | Quêtes de Coulées de Brasillon | Terminer des quêtes secondaires dans Coulées de Brasillon. | `zone_quests_done:zone_cendres_vives` | bronze 3, argent 15, or 40 | 2000 écus au total | non |
| `zone_cendres_vives_elite` | combat | Élite de Coulées de Brasillon | Vaincre des monstres de haut niveau dans Coulées de Brasillon. | `zone_elite_kills:zone_cendres_vives` | bronze 10, argent 100, or 400 | 2000 écus au total | non |
| `zone_cendres_vives_curieux` | exploration | Curieux de Coulées de Brasillon | Visiter des lieux remarquables de Coulées de Brasillon. | `zone_points_visited:zone_cendres_vives` | bronze 5, argent 25, or 60 | 2000 écus au total | non |
| `zone_cendres_vives_marcheur` | exploration | Marcheur de Coulées de Brasillon | Parcourir Coulées de Brasillon à pied ou en monture. | `zone_distance_walked:zone_cendres_vives` | bronze 1000, argent 10000, or 50000 | 2000 écus au total | non |
| `zone_cendres_vives_coffres` | collection | Coffres de Coulées de Brasillon | Ouvrir des coffres dans Coulées de Brasillon. | `zone_chests_opened:zone_cendres_vives` | bronze 3, argent 15, or 50 | 2000 écus au total | non |
| `zone_cendres_vives_faune` | collection | Faune de Coulées de Brasillon | Observer la faune de Coulées de Brasillon. | `zone_wildlife_seen:zone_cendres_vives` | bronze 5, argent 25, or 80 | 2000 écus au total | non |
| `zone_cendres_vives_nuit` | combat | Nuit de Coulées de Brasillon | Vaincre des monstres la nuit dans Coulées de Brasillon. | `zone_night_kills:zone_cendres_vives` | bronze 10, argent 100, or 400 | 2000 écus au total | non |
| `zone_antique_couronne_decouvreur` | exploration | Découvreur de Ruines de la Couronne | Découvrir la région de Ruines de la Couronne. | `zone_discovered:zone_antique_couronne` | or 1 | 200 écus au total | non |
| `zone_antique_couronne_chasseur` | combat | Chasseur de Ruines de la Couronne | Vaincre des monstres dans Ruines de la Couronne. | `zone_monsters_killed:zone_antique_couronne` | bronze 50, argent 300, or 1500 | 2000 écus au total, titre `titre_chasseur_zone_antique_couronne` | non |
| `zone_antique_couronne_proie` | combat | Proie de Ruines de la Couronne | Mourir dans Ruines de la Couronne. | `zone_deaths:zone_antique_couronne` | bronze 1, argent 10, or 50 | 2000 écus au total | oui |
| `zone_antique_couronne_recoltant` | recolte | Récoltant de Ruines de la Couronne | Récolter des matériaux dans Ruines de la Couronne. | `zone_materials_gathered:zone_antique_couronne` | bronze 20, argent 150, or 800 | 2000 écus au total | non |
| `zone_antique_couronne_bourse` | social | Bourse de Ruines de la Couronne | Gagner des écus dans Ruines de la Couronne. | `zone_gold_earned:zone_antique_couronne` | bronze 500, argent 5000, or 50000 | 2000 écus au total | non |
| `zone_antique_couronne_quetes` | histoire | Quêtes de Ruines de la Couronne | Terminer des quêtes secondaires dans Ruines de la Couronne. | `zone_quests_done:zone_antique_couronne` | bronze 3, argent 15, or 40 | 2000 écus au total | non |
| `zone_antique_couronne_elite` | combat | Élite de Ruines de la Couronne | Vaincre des monstres de haut niveau dans Ruines de la Couronne. | `zone_elite_kills:zone_antique_couronne` | bronze 10, argent 100, or 400 | 2000 écus au total | non |
| `zone_antique_couronne_curieux` | exploration | Curieux de Ruines de la Couronne | Visiter des lieux remarquables de Ruines de la Couronne. | `zone_points_visited:zone_antique_couronne` | bronze 5, argent 25, or 60 | 2000 écus au total | non |
| `zone_antique_couronne_marcheur` | exploration | Marcheur de Ruines de la Couronne | Parcourir Ruines de la Couronne à pied ou en monture. | `zone_distance_walked:zone_antique_couronne` | bronze 1000, argent 10000, or 50000 | 2000 écus au total | non |
| `zone_antique_couronne_coffres` | collection | Coffres de Ruines de la Couronne | Ouvrir des coffres dans Ruines de la Couronne. | `zone_chests_opened:zone_antique_couronne` | bronze 3, argent 15, or 50 | 2000 écus au total | non |
| `zone_antique_couronne_faune` | collection | Faune de Ruines de la Couronne | Observer la faune de Ruines de la Couronne. | `zone_wildlife_seen:zone_antique_couronne` | bronze 5, argent 25, or 80 | 2000 écus au total | non |
| `zone_antique_couronne_nuit` | combat | Nuit de Ruines de la Couronne | Vaincre des monstres la nuit dans Ruines de la Couronne. | `zone_night_kills:zone_antique_couronne` | bronze 10, argent 100, or 400 | 2000 écus au total | non |

## 2. Réputation

Rangs (`src/shared/data/ReputationData.lua`) :

| Rang | Seuil | Remise |
|---|---|---|
| Inconnu | 0 | 0 % |
| Connu | 100 | 2 % |
| Apprécié | 300 | 5 % |
| Honoré | 700 | 8 % |
| Allié | 1500 | 12 % |

- Gains par source : quête 25, livraison 10, monstre près de la ville 1 ; plafond journalier de gain par ville 150 ; plafond de points 3000.
- Pertes par source : quête abandonnée 15, voleur attrapé 30 ; plafond journalier de perte par ville 60 ; les points ne descendent jamais sous zéro.
- Offres exclusives : Apprécié `festin` ; Honoré `potion_soin_majeure`, `banquet` ; Allié `elixir_vital`, `panacee` (consommables réels). Les rangs inférieurs gardent leurs offres.
- Villes : les 14 lieux de `NpcData.places` (identifiants réels).
- Jour : UTC, `math.floor(now / 86400)`. Le compteur journalier repart à zéro quand le jour change.

## 3. Classements

- `Leaderboard.weekKey(t)` : semaine ISO, lundi 00:00 UTC, format `AAAA-Sww` (ex. `2026-S51`).
- Ordre : score décroissant, puis instant d'atteinte le plus ancien, puis identifiant de compte croissant. L'ordre est total : le rang est unique.
- `Leaderboard.merge` garde le meilleur score par joueur ; à score égal, l'instant le plus ancien.
- Anti-triche : gain entier positif ou nul (sinon rejeté), plafond horaire `maxProgressPerHour` = 5000 avec plancher d'une minute ; `shouldRefresh` impose 60 s entre deux lectures.

## 4. Champs de profil à ajouter

À ajouter à `PlayerData` (facultatifs, donc sans changement de version de schéma) :

```json
{
  "achievements": [0, 12, 0, 3],
  "reputation": {
    "brechemoulin": { "points": 120, "day": 20439, "gained": 25, "lost": 0 }
  }
}
```

- `achievements` : tableau dense produit par `Achievements:serialize()`, une case par succès dans l'ordre de `AchievementData.achievements`. **Ne jamais réordonner ni retirer un succès** : ajouter en fin de liste uniquement. Taille vérifiée sous 4 Ko avec tous les succès au maximum.
- `reputation` : une entrée par identifiant de ville de `ReputationData.cities`.

## 5. Événements à émettre

| Événement | Appel de logique |
|---|---|
| Monstre tué | `record("monsters_killed", 1)`, `record("zone_monsters_killed", 1, zoneId)`, et `record("zone_night_kills", 1, zoneId)` la nuit |
| Boss vaincu | `record("boss_killed", 1, bossId)`, `record("bosses_killed", 1)` |
| Butin de boss | `record("boss_loot", n, bossId)` |
| Mort | `record("deaths", 1)`, `record("zone_deaths", 1, zoneId)` |
| Récolte | `record("materials_gathered", n)` et `record("materials_gathered", n, source)` |
| Zone découverte | `record("zone_discovered", 1, zoneId)`, `record("zones_discovered", 1)` |
| Écus gagnés | `record("gold_earned", n)` et `record("zone_gold_earned", n, zoneId)` |

Un montant est borné par `Achievements.DEFAULT_MAX_PER_EVENT` (10000).

## 6. Limites

- Les métriques de combat (`boss_damage`, `boss_dodges`, `combo_hits`, `parries`…) supposent que le combat les émette : elles restent à câbler.
- Les tests vérifient la logique et les données, pas le rendu ni le comportement réel de Roblox (OrderedDataStore, DataStore).
