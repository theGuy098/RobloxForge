# Rapport W12_T4_smoke : test de fumée et cohérence des nouveaux services

## 1) Fichiers

Créés :
- `tests/ExtraRemotes.spec.lua`
- `tests/FeatureFlags.spec.lua`
- `tools/lune/check_flags.luau`
- `docs/rapports_agents/W12_T4_smoke.md` (ce rapport)

Modifiés :
- `tools/studio/smoke_test.luau` (vérification des modules des drapeaux actifs, ajoutée avant l'affichage final)
- `docs/diagnostic_mobile.md` (nouvelle section « Avant un essai Studio : drapeaux et test de fumée », en fin de fichier)

## 2) Comportement

- **ExtraRemotes** : charge les six builders de `src/shared/data/remotes/` (Social, BossPhases, Rewards, Quests,
  Cinematics, Dialogue) et vérifie : noms uniques entre modules, pas de collision avec `RemoteDefinitions.build`,
  noms en PascalCase, `kind` parmi `function`, `event`, `serverEvent`, `args` = fonctions, cadence strictement positive.
  Un remote client vers serveur sans argument doit figurer dans la liste explicite `NO_ARGUMENT_REMOTES`
  (`DailyRewardClaim`, `PartyLeave`). Un remote serveur vers client ne déclare aucun validateur.
  Les validateurs d'entrée sont testés sur des cas réels (DialogueChoose, CinematicSeen, DialogueOpen, QuestTrack,
  TutorialSkip, ChatSend, PartyInvite/PartyKick, PartyRespond).
- **FeatureFlags** : tous les drapeaux sont booléens, en camelCase ; la liste attendue (14 drapeaux) est exacte ;
  les 11 drapeaux risqués (social, quests, rewards, cinematics, dialogue, monetisation, bossTelegraph, settingsScreen,
  loadingScreen, dayNightWeather, audioMix) sont tous à `false` ; les 3 sûrs (cliffWalls, caveAmbience, music)
  forment avec eux la partition complète.
- **check_flags** (`lune run tools/lune/check_flags`) : affiche les drapeaux triés, leur état et une marque
  « risqué » ; sort en code 1 si une valeur n'est pas booléenne.
- **smoke_test** : pour chaque drapeau `true`, `pcall(require)` des modules déclarés dans la table `FEATURE_MODULES`
  (ServerScriptService.Server, StarterPlayerScripts.Client, ReplicatedStorage.Shared). Aucun `start()` n'est appelé.
  Un drapeau actif sans entrée dans la table, ou un module introuvable, est compté en échec. Le résumé existant
  est inchangé ; une ligne supplémentaire donne le nombre de drapeaux actifs et de modules vérifiés.

## 3) Lignes de branchement à faire par l'orchestrateur

Aucune. Aucun fichier réservé (`init.client.lua`, `init.server.lua`, `default.project.json`,
`RemoteDefinitions.lua`, `journal.md`) n'a été touché, et les nouveaux specs sont découverts automatiquement par
`run_tests` (pattern `tests/*.spec.lua`).

## 4) Résultats

- `lune run tools/lune/run_tests ExtraRemotes` : 19 passés, 0 échoué.
- `lune run tools/lune/run_tests FeatureFlags` : 12 passés, 0 échoué.
- `lune run tools/lune/check_flags` : 14 drapeaux, 3 actifs (caveAmbience, cliffWalls, music), 0 risqué actif, 0 invalide.
- `stylua --check` sur les 4 fichiers Lua : propre.
- `selene` sur les 4 fichiers Lua : 0 erreur, 0 avertissement.
- `luau-lsp analyze` : aucune erreur hors globales TestEZ (`expect`, `it`, `describe`) dans les specs. Les specs
  existantes produisent le même type d'avertissement (RemoteGuard.spec.lua : 50 occurrences).

## 5) Limites et points à valider en Studio

- `smoke_test.luau` n'a pas été exécuté : il faut Studio. Les modules client qui lisent le joueur local peuvent
  échouer en mode Édition pour cette seule raison (déjà signalé dans l'en-tête du script).
- La table `FEATURE_MODULES` de `smoke_test.luau` et la liste `RISQUES` de `check_flags.luau` dupliquent la liste
  des drapeaux risqués de `FeatureFlags.spec.lua`. Quand un drapeau est validé, il faut mettre à jour les trois.
- Le chargement des builders de remotes sous Studio passe par `WaitForChild("remotes")` ; ce chemin n'a pas été
  vérifié dans Studio, seule la version Lune est testée.
- Les specs ne vérifient pas que chaque fichier de `remotes/` est branché dans `RemoteDefinitionsExtra` : Studio et
  Lune ne peuvent pas lister un dossier de la même façon. Un oubli de branchement reste donc invisible aux tests.
