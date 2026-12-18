# W10_T4_corrections : rapport

## 1) Fichiers modifiés
- `src/shared/logic/Guild.lua` : filtre de mots interdits passé de la sous-chaîne au mot entier (nouvelle fonction locale `containsBannedWord`, appelée par `Guild.validateName`).
- `src/shared/logic/ChatChannels.lua` : `ChatChannels.reaches` renvoie vrai pour le canal « system ».
- `tests/Guild.spec.lua` : 6 tests ajoutés (noms acceptés, refus de « Admin », « ADMIN guild », « admin-team », « Le Modérateur », pluriel « Admins », séparation aux tirets).
- `tests/ChatChannels.spec.lua` : 2 tests ajoutés (portée du canal système, absence de commande vers ce canal).
- `tests/IntegrationSocial.spec.lua` : les 2 marqueurs « BUG CONNU » sont retirés ; les assertions provisoires sont devenues le comportement correct.
- `docs/rapports_agents/W10_T4_corrections.md` : ce rapport.
- `sourcemap.json` : régénéré par la commande rojo prescrite (fichier généré).

## 2) Comportement
- **Filtre de noms** : chaque mot du nom (séparé par espace ou tiret, après retrait des accents, minuscules, leetspeak et lettres répétées) est comparé à chaque terme de `SocialConfig.guild.bannedWords`. Le pluriel d'un terme est refusé aussi (« Les Admins », « 4dm1ns »), pour que la liste ne se contourne pas par un simple « s ». La liste n'a pas de distinction de gravité : les mots entiers valent pour tous les termes.
- **Canal système** : `reaches("system", …)` vaut vrai quelle que soit la distance, avec ou sans groupe ou guilde. Le filtrage des blocages reste dans `route`. Aucune commande de chat ne mène au canal système, donc un joueur ne peut pas l'émettre.

## 3) Lignes de branchement à faire par l'orchestrateur
Aucune. Les modifications concernent uniquement des modules purs et leurs tests, sans nouvel appel depuis `init.*.lua`, `default.project.json` ou `RemoteDefinitions.lua`.

Mise à jour recommandée hors de mon périmètre : `docs/tests_integration.md` décrit encore les « BUG CONNU » (lignes 78-79 et 127). Ces passages sont désormais obsolètes.

## 4) Résultats des commandes
- `lune run tools/lune/run_tests Guild` : 75 passés, 0 échoué
- `lune run tools/lune/run_tests ChatChannels` : 41 passés, 0 échoué
- `lune run tools/lune/run_tests IntegrationSocial` : 27 passés, 0 échoué
- `lune run tools/lune/run_tests SocialIntegration` : 14 passés, 0 échoué
- `stylua` : formatage appliqué, `stylua --check` OK
- `selene` : 0 erreur, 0 avertissement sur mes fichiers
- `luau-lsp analyze` sur `Guild.lua` et `ChatChannels.lua` : aucune erreur hors `Catalog.lua`

## 5) Limites et points fragiles
- « admin_team » est refusé par le contrôle de caractères (le « _ » n'est pas autorisé dans un nom), pas par le filtre de mots. Le refus est correct, mais la raison affichée est « caractères ou espaces non autorisés ».
- Le découpage n'accepte que espace et tiret comme séparateurs, car le nom ne peut contenir que lettres, chiffres, espaces et tirets. Un terme coupé par un autre séparateur (« Mo.do ») ne serait pas détecté, mais le contrôle de caractères le refuse déjà.
- Rien à valider en Studio pour cette tâche : elle est purement logique et testée sous Lune.
