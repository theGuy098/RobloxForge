# Rapport W4_T1_succes_classements (succès, classements, réputation)

Suggestions #78, #79, #55. Documentation de référence : `docs/succes_classements_reputation.md`.

## 1. Fichiers créés (aucun fichier existant modifié)

- `src/shared/data/AchievementData.lua` : 294 succès, 834 paliers, 22 cachés. 42 généraux, 12 par boss réel (12 boss), 12 par zone réelle (9 zones).
- `src/shared/logic/Achievements.lua` : suivi, paliers, sauvegarde compacte, validation des données.
- `src/shared/logic/Leaderboard.lua` : entrées, fusion, tri, rang, semaine ISO UTC, plafonds anti-triche.
- `src/shared/data/ReputationData.lua` : rangs, gains, pertes, remises, offres exclusives, 14 villes réelles.
- `src/shared/logic/Reputation.lua` : gain, perte, rang, remise, offres (fonctions pures).
- `tests/Achievements.spec.lua`, `tests/Leaderboard.spec.lua`, `tests/Reputation.spec.lua`.
- `docs/succes_classements_reputation.md`.
- `docs/rapports_agents/W4_T1_succes_classements.md` (ce fichier).

## 2. Comportement

- Succès : un palier se débloque une fois, quand la progression franchit sa cible. Un montant nul ne fait rien ; un montant négatif, décimal, NaN, infini ou textuel est refusé ; un montant est borné à 10000 par événement. Titre et cosmétique ne sont accordés qu'au dernier palier.
- Sauvegarde : un tableau dense d'entiers, une case par succès, dans l'ordre des données. Plein à 100 % : moins de 4 Ko (testé). Une case corrompue est ramenée à 0.
- Classement : score décroissant, puis instant le plus ancien, puis identifiant. Semaine ISO `AAAA-Sww`, lundi 00:00 UTC (valeurs de référence vérifiées par calcul indépendant).
- Anti-triche : gain entier positif ou nul ; plafond horaire 5000 avec plancher d'une minute ; rafraîchissement au plus toutes les 60 s.
- Réputation : gains et pertes plafonnés par ville et par jour UTC ; points bornés entre 0 et 3000 ; remise maximale 12 %.

## 3. Lignes de branchement (à faire par l'orchestrateur, je ne les ai pas écrites)

1. `src/shared/logic/DataSchema.lua`, dans `validate`, après le bloc `d.discovered` : accepter deux champs facultatifs.
   - `achievements` : si présent, table dont chaque valeur est un entier >= 0 (`isNonNegativeInteger`).
   - `reputation` : si présent, table `{ [cityId] = { points, day, gained, lost } }` dont les quatre champs sont des entiers >= 0.
   - Aucun changement de `CURRENT_VERSION` : les deux champs sont facultatifs.
2. Service de succès (nouveau fichier côté `src/server/services`, hors de ma liste) : charger `Achievements.new(AchievementData, profile.achievements)`, appeler `record` depuis les événements de jeu, écrire `achievements = achievements:serialize()` dans le profil.
3. Service de classement : `Leaderboard.entry`, `Leaderboard.merge`, `Leaderboard.weekKey(os.time())` comme clé de l'OrderedDataStore hebdomadaire ; `Leaderboard.applyGain` avant toute écriture ; `Leaderboard.shouldRefresh` pour la lecture.
4. Remote (si notification de déblocage) : déclarer dans `src/shared/data/RemoteDefinitions.lua` un événement serveur-vers-client, par exemple `AchievementUnlocked`, avec l'identifiant du succès, le palier et les écus.
5. Ordre de chargement : rien dans `init.server.lua` ni `init.client.lua` n'est nécessaire pour la logique pure ; seul le service ci-dessus doit être branché.

## 4. Résultats des commandes

- `lune run tools/lune/run_tests Achievements` : 36 passés, 0 échoué.
- `lune run tools/lune/run_tests Leaderboard` : 41 passés, 0 échoué.
- `lune run tools/lune/run_tests Reputation` : 31 passés, 0 échoué.
- Total : 108 tests, 0 échoué.
- `stylua` : fichiers formatés.
- `selene` : 0 erreur, 0 avertissement sur les fichiers de logique et de données.
- `luau-lsp analyze` : aucune erreur sur les fichiers de logique et de données. Les messages `UnknownGlobal` des specs viennent du schéma `--!nocheck` partagé par tous les tests du dépôt.

## 5. Limites et points fragiles

- Le test de référence des données (`Achievements.validate`) vérifie les boss, zones et sources réels, mais pas les identifiants d'objets : les offres de réputation sont des consommables réels, vérifiés par `Reputation.spec.lua`.
- La sauvegarde est indexée par la position du succès. Ne jamais réordonner ni retirer un succès (un commentaire le rappelle en tête de `AchievementData.lua`).
- Les métriques de combat (`boss_damage`, `boss_dodges`, `combo_hits`, `parries`, `perfect_dodges`, `boss_comeback`, etc.) supposent que le combat les émette. Elles sont définies mais pas encore câblées.
- Interprétation retenue : « au moins 12 succès par boss ou zone » est appliqué à chaque boss réel et à chaque zone réelle, soit 252 succès d'entité. Ce nombre est élevé ; il est à valider par le concepteur.
- Non validé en Studio : OrderedDataStore, DataStore, comportement réel des événements. Seule la logique pure est testée sous Lune.
