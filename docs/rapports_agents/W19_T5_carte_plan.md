# Rapport W19_T5_carte_plan : plan de refonte de la carte

## 1. Fichiers créés (aucun fichier existant modifié)

- `tools/lune/check_map_zones.luau` (nouveau) : contrôle de cohérence des zones, lecture seule.
- `tests/MapZonesConsistency.spec.lua` (nouveau) : 27 tests.
- `docs/refonte_carte_plan.md` (nouveau) : état des items 41 à 51 de la section E, étapes restantes, ce qui exige Studio.
- `docs/rapports_agents/W19_T5_carte_plan.md` (nouveau) : ce rapport.

Aucune donnée de terrain ni de carte n'a été modifiée. `sourcemap.json` a été régénéré par `rojo sourcemap` (commande demandée par les règles communes).

## 2. Comportement

`lune run tools/lune/check_map_zones --rapport` lit `ContinentData`, `PlateauData`, `PoiExtraData`, `MusicData` et `WeatherData`, puis applique les règles :

- a. régions : identifiant en minuscules, unique, centre dans le continent ;
- b. centres de régions espacés d'au moins `regionBlend` ;
- c. villes : genre connu, rayon positif, dans le continent, sans chevauchement ;
- d. plateau : capitale à `PlateauData.capital`, villages dans le plateau, hors du disque de la capitale, nommés ;
- e. routes et fleuve dans le continent ;
- f. points d'intérêt : zone bien formée, centrée sur leur région, dans le continent ;
- g. références croisées : identifiants de région cités par la musique, la météo et les points d'intérêt existent, et chaque région a sa piste et son poids météo.

`audit(sources)` accepte des données fabriquées, ce qui permet aux tests d'injecter une faute par règle.

Résultat sur les données actuelles : 9 régions, 12 villes, 7 villages, 5 tracés, 22 points d'intérêt, 0 anomalie.

## 3. Lignes de branchement

Aucune. Le contrôle ne touche à aucun point d'entrée et n'a pas besoin de `RemoteDefinitions`. `tests/MapZonesConsistency.spec.lua` est découvert automatiquement par `tools/lune/run_tests`.

## 4. Résultats des commandes

- `lune run tools/lune/run_tests MapZonesConsistency` : 27 passés, 0 échoué.
- `lune run tools/lune/check_map_zones --rapport` : code de sortie 0.
- `stylua` : formaté. `selene` : 0 erreur, 0 avertissement.
- `luau-lsp analyze` sur `tools/lune/check_map_zones.luau` : aucune erreur. Sur le spec : seulement des `UnknownGlobal` pour `it` et `expect`, comme dans tous les specs existants (85 dans `tests/MapMath.spec.lua`).

## 5. Limites et points fragiles

- Les points d'intérêt de `PoiData` ne sont pas contrôlés : ils sont placés par `PoiPlan` à l'exécution, sans position statique.
- Les noms affichés des villes ne sont pas dans `ContinentData` : leur présence n'est pas contrôlée.
- La règle d (villages hors du disque de la capitale) utilise le rayon du secteur « capitale » de `PlateauData` (1 000 studs) ; c'est un choix de conception, à confirmer.
- Rien n'a été vérifié dans Studio. Le contrôle porte sur les données, pas sur le rendu.
- Incohérences relevées et non corrigées (hors périmètre, décision du créateur) : nom du continent « Valdrenne » dans `ContinentData` contre « Orrevane » ailleurs ; `MapLayout.lua` dit être remplacé alors que trois modules l'utilisent encore ; question 46 toujours « en attente » alors que la décision est prise dans le journal.
