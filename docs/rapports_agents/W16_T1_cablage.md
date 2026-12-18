# Rapport W16_T1_cablage : câblage derrière drapeaux désactivés

Drapeaux `liveOps`, `tutorialHints`, `worldEvents` ajoutés à `false`. Aucun drapeau n'est passé à `true`.
Rien n'est testé en Studio : toute la vérification est faite sous Lune, luau-lsp, stylua et selene.

## 1. Fichiers modifiés (aucun fichier créé hors du présent rapport)

| Fichier | Lignes ajoutées | Contenu |
|---|---|---|
| `src/shared/data/ServerConfig.lua` | 6 | `liveOps = false`, `tutorialHints = false`, `worldEvents = false` dans `features`, après `lootTuning` |
| `src/shared/data/RemoteDefinitionsExtra.lua` | 2 | `require("./remotes/LiveOps")` et `require("./remotes/WorldEvents")` dans `builders` |
| `src/server/init.server.lua` | 6 | `startFeature("liveOps", "LiveOpsService", ...)` après le bloc `social` ; `startFeature("worldEvents", "WorldEventService", ...)` après le bloc `bossTelegraph` |
| `src/client/init.client.lua` | 14 | `startOptional("tutorialHints", "TutorialHint", ...)` après le bloc `quests` ; après le bloc `social` : `LiveOpsController`, puis `WorldEventController`, puis `WorldEventBanner` |
| `src/shared/data/Strings.lua` | 28 | 25 clés `ui_notes_*`, `ui_tuto_*`, `ui_evenement_*` + 3 commentaires, en fin de table |
| `src/shared/data/StringsEn.lua` | 28 | mêmes 25 clés, traductions anglaises, + 3 commentaires |
| `tests/FeatureFlags.spec.lua` | 6 | `liveOps`, `tutorialHints`, `worldEvents` dans `RISKY_FLAGS` et `EXPECTED_FLAGS` |
| `tests/ExtraRemotes.spec.lua` | 9 | `BUILDER_NAMES` : `"LiveOps"` et `"WorldEvents"` ; `NO_ARGUMENT_REMOTES` : `"PatchNotesRequest"` |

Clés ajoutées : 3 `ui_notes_*` (titre, compris, masquees), 17 `ui_tuto_*` (titre, fermer, passer, 14 `ui_tuto_etape_*`),
5 `ui_evenement_*`. Les 14 identifiants d'étape correspondent à `src/shared/data/TutorialData.lua`.

## 2. Comportement

- Les trois drapeaux restent à `false` : aucun service ni contrôleur n'est démarré tant qu'ils ne sont pas activés.
- `tutorialHints` lit `QuestController.getState` : il ne doit jamais être activé sans `quests`.
- Les trois ajouts suivent les lignes de branchement des rapports W14_T3, W15_T6 et W15_T7, avec l'ordre imposé
  (contrôleur `WorldEventController` avant le bandeau `WorldEventBanner`).

## 3. Résultats des commandes

- `stylua --check` sur les 8 fichiers : conforme (contrôle seul, aucun reformatage appliqué).
- `selene` sur les 8 fichiers : 0 erreur, 0 avertissement.
- `lune run tools/lune/verifier_traductions` : 0 écart (Strings 529 clés FR = 529 clés EN ; MarketStrings 69/69).
- `luau-lsp analyze` sur les 4 fichiers d'init et les fichiers de données : seules les erreurs déjà connues subsistent
  (`init.server.lua` « Not all codepaths in this function return 'any' », `init.client.lua` « Function only returns 1 value »).
  Les erreurs de `CraftRecipeCatalog.lua` viennent d'un autre chantier, hors périmètre.
- Tests Lune (filtres demandés) :
  - `FeatureFlags` : 12 passés, 0 échoué
  - `ExtraRemotes` : 19 passés, 0 échoué
  - `Remote` (3 fichiers) : 47 passés, 0 échoué
  - `Consistency` : 13 passés, 0 échoué
  - `Strings` (2 fichiers) : 25 passés, 0 échoué
  - `Locale` : 48 passés, 0 échoué
  - `UiStringsCoverage` : 9 passés, 0 échoué
  - `RemotesAudit` : 16 passés, 0 échoué

Sourcemap écrit hors du dépôt (`/tmp/claude-0/s/968063736133/scratchpad/sourcemap_w16.json`) pour ne pas toucher `sourcemap.json`.

## 4. Lignes de branchement restantes

Aucune. Les trois drapeaux sont câblés. Les branchements restent à faire au moment de l'activation, dans l'ordre :
d'abord `quests`, puis `tutorialHints`, puis `liveOps` et `worldEvents`.

## 5. Limites et points à valider

- Rien n'est testé dans Roblox Studio. Les points de rendu, de position et de réception des remotes restent à valider
  (détail dans les rapports W14_T3, W15_T6 et W15_T7).
- `docs/tuto_ui_integration.md` §5 et `docs/evenements_integration.md` §3 disent encore que les clés manquent.
  C'est désormais faux : les clés sont ajoutées. Ces documents n'étaient pas dans le périmètre de cette tâche, à mettre à jour séparément.
- `WorldEventService.recordKill` n'est appelé par aucun système : la phase « vaincu » n'apparaît pas tant que le combat ne l'appelle pas.
- Le contexte joint aux retours joueurs (LiveOps) et la persistance des fermetures du bandeau d'indice restent
  des limites connues des rapports sources.
