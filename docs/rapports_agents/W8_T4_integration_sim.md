# Rapport W8_T4 : tests d'intégration « simulation de joueur »

Statut : OK. Les cinq specs passent (108 tests), chacune en moins de 10 s, `stylua --check` et `selene` propres.

## Fichiers créés

- `tests/IntegrationEconomie.spec.lua` : 18 tests
- `tests/IntegrationProgression.spec.lua` : 21 tests
- `tests/IntegrationCombat.spec.lua` : 22 tests
- `tests/IntegrationMonde.spec.lua` : 20 tests
- `tests/IntegrationSocial.spec.lua` : 27 tests
- `docs/tests_integration.md` : scénarios, relance, tableau des bugs, limites

Ce rapport est dans `docs/rapports_agents/W8_T4_integration_sim.md`.

Aucun fichier de `src/` modifié. Aucun fichier partagé touché (`default.project.json`, `RemoteDefinitions.lua`, `docs/journal.md`, entrées serveur ou client : non modifiés). Aucune commande git exécutée.

## Ce que font les tests

Chaque spec enchaîne les vrais modules purs sur les vraies données, sans mock, avec temps injecté et séquences seedées (Park-Miller). Résumé par parcours :

- Économie : butin vers `Transaction`, hôtel des ventes (escrow, taxe, expiration), échanges, coffre de stockage, reçus, DataHealth, pitié de butin. Simulation de 500 pas économiques avec conservation à chaque pas.
- Progression : création de personnage, tutoriel réel, quête principale enchaînée sur 8 quêtes, courbe de niveau et joueur simulé 1 à 30, respec, succès, réputation, récompense quotidienne.
- Combat : 63 classes, équilibrage des boss, phases de boss, mise à l'échelle et butin de groupe, effets de statut, mort et tombe, durabilité sur 2000 coups.
- Monde : jour et nuit sur 48 h, météo, musique sur 48 h, donjons (50 seeds × 2 difficultés), boss mondiaux, événements saisonniers, falaises et grottes.
- Social : groupes (200 actions seedées), guildes et coffre de guilde adossé à `Transaction` (200 actions seedées), chat (routage, cadence, anti-spam, 200 messages seedés), limiteur de débit.

## Bugs trouvés (marqués « BUG CONNU » dans les specs)

1. `src/shared/logic/BalanceSim.lua` l. 380 (`speciesAnomalies`) : 91 espèces plus faibles que la référence de 10 niveaux plus bas (ratios 0,67 à 0,99). Données, `IntegrationCombat`.
2. `src/shared/logic/BalanceSim.lua` l. 321 et 359 (`evaluate`) : à niveau égal, les classes à DPS ≈ 66 et plus sont signalées « boss non dangereux » (ratio > 3). `IntegrationCombat`.
3. `src/shared/logic/Guild.lua` l. 166 et 147 (`validateName`, `comparisonKey`) : faux positif, « Badminton Club » refusé car la sous-chaîne « admin » est présente. `IntegrationSocial`.
4. `src/shared/logic/ChatChannels.lua` l. 203 (`reaches`) : le canal « system » n'atteint personne, donc les annonces serveur ne sont pas routées par ce module. `IntegrationSocial`.

Les corrections proposées sont dans `docs/tests_integration.md`, section « Bugs trouvés ». Aucun crash ni corruption d'état trouvé.

## Lignes de branchement pour l'orchestrateur

Aucune. Le runner Lune découvre `tests/*.spec.lua` par nom. Dans `default.project.json` (l. 19), le dossier `tests` est déjà mappé vers `Tests`, donc les specs sont déjà visibles dans Studio.

## Résultats

- `lune run tools/lune/run_tests IntegrationEconomie` : 18/18
- `lune run tools/lune/run_tests IntegrationProgression` : 21/21
- `lune run tools/lune/run_tests IntegrationCombat` : 22/22
- `lune run tools/lune/run_tests IntegrationMonde` : 20/20 (environ 1 s, le plus long)
- `lune run tools/lune/run_tests IntegrationSocial` : 27/27
- `stylua --check` sur les cinq fichiers : OK
- `selene` sur les cinq fichiers : 0 erreur, 0 avertissement

Le filtre `lune run tools/lune/run_tests Integration` lance aussi des specs qui ne sont pas les miennes. Pendant mes lancements, `SocialIntegration.spec.lua` (orchestration sociale, faux serveur) a échoué à deux tests. Ce fichier ne m'appartient pas, je ne l'ai pas touché.

Lors de mes lancements, `IntegrationEconomie` a échoué deux fois de suite sur DataHealth, puis est repassé au vert. Les fichiers `src/shared/logic/DataHealth.lua` et `DataSchema.lua` ont été modifiés pendant mon travail par un autre agent. Le test dépend de ces règles de réparation.

## Limites et points à valider dans Studio

- Tests purement logiques sous Lune. Ni `RemoteEvent`, ni `TextService` (le filtre de chat est supposé fait par le service), ni `DataStore`, ni `Players`.
- La branche `Loader` Studio (`ReplicatedStorage.Shared` + TestEZ) n'est pas exécutée ici : à valider dans Studio.
- Le temps est simulé, sans tick serveur ni délai réseau.
- Les boss mondiaux utilisent des identifiants réels de `Bestiary`, mais des décalages horaires choisis par le test (il n'existe pas de fichier de planning à tester).
- `Party.accept` ne vérifie pas l'appartenance à un autre groupe : le service doit annuler les invitations en attente. Point de service, non testé ici.
- Les bugs 1 et 2 portent sur les données actuelles uniquement.
- `IntegrationEconomie` dépend de `DataHealth`, susceptible de changer pendant le travail d'autres agents.
- Non exécuté : `luau-lsp analyze` (le typage des specs n'a pas été vérifié).
