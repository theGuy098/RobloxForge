# W16_T3_boss_mondial : mort d'un boss mondial relayée à WorldEventService (recordKill)

Documentation : `docs/evenements_jeu.md` (§3 bis). Contexte : W15_T7 notait que `recordKill` n'était appelé par aucun système.

## 1. Fichiers

Modifiés :
- `src/shared/logic/GameEventMap.lua` : ajout de `GameEventMap.worldBossKill(payload, announcedIds, enabled, serviceReady)` (pur).
- `src/server/services/GameEvents.lua` : fait `kill` traité à part, avant `GameEventMap.plan` ; require de `WorldEventFlow` (pur) pour la liste des boss annoncés.
- `src/server/services/WorldEventService.lua` : `recordKill` valide l'instant (NaN et infini remplacés par l'horloge du service).
- `src/server/services/WorldService.lua` : une ligne, dans la branche boss de `kill` (voir §3).
- `tests/GameEventMap.spec.lua` : +13 tests (`worldBossKill`).
- `tests/WorldEventFlow.spec.lua` : +5 tests (mort enregistrée).
- `docs/evenements_jeu.md` : §3 (ligne `kill` de WorldService) et §3 bis (fait `kill`), §4 (identifiant de boss à vérifier).
- `docs/rapports_agents/W16_T3_boss_mondial.md` (ce fichier).

Non touchés : `init.client.lua`, `init.server.lua`, `default.project.json`, `RemoteDefinitions.lua`, `docs/journal.md`, `ServerConfig.lua` (le drapeau `worldEvents` reste `false`).

Fichier régénéré, ignoré par git : `sourcemap.json`.

## 2. Comportement

- `GameEvents.emit(player, "kill", { target = bossId })` :
  - Fait traité à part : il ne passe pas par `GameEventMap.plan` et ne produit ni évènement de quête ni succès.
  - `GameEventMap.worldBossKill` décide. Raisons de refus, dans cet ordre : `disabled` (drapeau `worldEvents` coupé, prime sur tout), `no_service`, `no_boss` (monstre ordinaire ou charge absente), `invalid_payload` (charge non table, identifiant vide, trop long ou non textuel), `not_announced` (identifiant absent de `WorldEventFlow.bosses`).
  - Si accepté : `WorldEventService.recordKill(bossId, os.time())`, résolu paresseusement (`serviceNamed`, drapeau vérifié) et appelé en `pcall`.
  - Les refus ne produisent aucun avertissement : c'est le cas normal pour un monstre ordinaire.
- `WorldService.kill` : dans la branche `monster.body.boss`, un `pcall(GameEvents.emit, player, "kill", { target = monster.vfxId })` après `bossKilled`. Aucune autre ligne de combat modifiée.
- `WorldEventService.recordKill(bossId, at?)` : un instant NaN, infini ou non numérique est remplacé par `clock()`. Une seconde mort du même boss écrase la première.
- Drapeau `worldEvents` = `false` : aucun appel n'atteint `WorldEventService`. Le comportement de jeu est inchangé.

## 3. Lignes de branchement à faire par l'orchestrateur

Aucune ligne obligatoire pour cette tâche : `WorldService.lua` est déjà modifié (ligne `kill`) et `GameEvents.lua` ne requiert que des modules purs existants.

Rappel : les lignes de W15_T7 (`docs/rapports_agents/W15_T7_evenements.md`, §3) restent à brancher pour que la mort soit visible (`RemoteDefinitionsExtra`, `ServerConfig.worldEvents`, `init.server.lua`, `init.client.lua`, `FeatureFlags.spec`, textes). Tant que `worldEvents` est à `false`, rien de ce lot n'a d'effet.

## 4. Résultats des commandes

- `lune run tools/lune/run_tests GameEventMap` : 32 passés, 0 échoué (19 existants + 13 nouveaux).
- `lune run tools/lune/run_tests WorldEventFlow` : 35 passés, 0 échoué (30 existants + 5 nouveaux).
- `lune run tools/lune/run_tests Integration` : 122 passés, 0 échoué (6 fichiers).
- `stylua` : formaté sur les 5 fichiers Lua propres. `stylua --check` OK sur `WorldService.lua`.
- `selene` : 0 erreur, 0 avertissement sur mes fichiers. Sur `WorldService.lua` : 2 avertissements préexistants (`shadowing` de `random` et `position`), hors de ma ligne.
- `luau-lsp analyze` : aucune erreur dans `GameEvents.lua`, `GameEventMap.lua`, `WorldEventService.lua`. Dans les deux specs, seules les globales TestEZ (`describe`, `it`, `expect`) sont signalées, comme dans les autres specs du dépôt.

## 5. Limites, points fragiles, à valider en Studio

- Rien n'est testé en Studio. Les tests couvrent la décision pure, pas `GameEvents.emit` lui-même : `serviceNamed`, le `pcall` et la résolution du service restent non exécutés sous Lune.
- Les tests « service absent » et « drapeau coupé » portent sur les paramètres `serviceReady` et `enabled` de la fonction pure. La vraie résolution du service (`FindFirstChild`, `require`) n'est pas couverte.
- L'identifiant transmis est `monster.vfxId`. Il doit correspondre à `vieux_crabe_roi`, `meunier_fendu` ou `cerf_blanc_des_brumes` (planning de `WorldEventFlow.bosses`). Sinon la mort n'est jamais enregistrée. À vérifier dans les données de monstres.
- Le planning des boss n'est pas validé par le design (voir W15_T7).
- Une mort est enregistrée même si `WorldEventService` n'est pas démarré (le module est chargé, seul `recordKill` s'exécute). Sans effet visible tant que le bandeau n'est pas branché, mais à savoir.
- `recordKill` reçoit l'heure UTC `os.time()` : elle est comparée aux créneaux UTC de `WorldBossSchedule`. Cohérent avec W15_T7, non vérifié en situation réelle.
