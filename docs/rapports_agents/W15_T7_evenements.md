# W15_T7_evenements : évènements mondiaux (boss mondial, saisons), annonce serveur et bandeau client

## 1. Fichiers créés (aucun fichier existant modifié)

- `src/shared/logic/WorldEventFlow.lua` (pur : instantané à l'instant `now`, empreinte, planning proposé des boss)
- `tests/WorldEventFlow.spec.lua` (30 tests)
- `src/shared/data/remotes/WorldEvents.lua` (remote `WorldEventState`, serveur vers client)
- `src/server/services/WorldEventService.lua` (annonce serveur, sans monstre)
- `src/client/controllers/WorldEventController.lua` (écoute, état courant, abonnements ; sans UI)
- `src/client/ui/WorldEventBanner.lua` (bandeau)
- `docs/evenements_integration.md`
- `docs/rapports_agents/W15_T7_evenements.md` (ce fichier)

Fichier généré et ignoré par git : `sourcemap.json` (rojo).

## 2. Comportement

- `WorldEventFlow.snapshot(now, bosses?, killedAt?)` renvoie `{ boss, seasons, nextSeason }` :
  - `boss` : la fenêtre ouverte l'emporte sur une préparation ; sinon le début le plus proche. Phases : `prealerte` (10 min avant), `alerte` (1 min avant), `apparition` (fenêtre ouverte, temps restant), `mort` (tué pendant ce créneau). Minutes arrondies au-dessus.
  - `seasons` : saisons actives (`SeasonEvents.active`) ; `nextSeason` : prochaine (`SeasonEvents.upcoming(now, 1)`).
  - Instant non fini : instantané vide, sans erreur.
- `WorldEventFlow.keyOf(snapshot)` : empreinte qui ne change que si ce qui s'affiche change (phase, minute, saison).
- `WorldEventService.start()` : idempotent. Chaque seconde, calcule l'instantané (`WorldEventService.clock`, `os.time` par défaut, injectable avant `start`), envoie à tous les joueurs si l'empreinte a changé. À la connexion, envoi après 3 s pour laisser le client brancher son écouteur.
- `WorldEventService.recordKill(bossId, at?)` : enregistre une mort de boss mondial (point d'entrée pour le combat, non branché).
- Le client reçoit `WorldEventState`, le garde dans `WorldEventController.current()` et notifie `onChanged`. `WorldEventBanner` affiche le texte.

## 3. Lignes de branchement à faire par l'orchestrateur

1. `src/shared/data/RemoteDefinitionsExtra.lua`, dans la liste `builders`, après la ligne `require("./remotes/House") :: any,` :
   ```lua
   	require("./remotes/WorldEvents") :: any,
   ```
2. `src/shared/data/ServerConfig.lua`, dans `features`, après `characterSheet = false, ...` :
   ```lua
   		worldEvents = false, -- évènements mondiaux (boss mondial, saisons) : bandeau et remote, à valider en Studio
   ```
3. `src/server/init.server.lua`, après le bloc `startFeature("bossTelegraph", "BossPhaseService", ...)` :
   ```lua
   startFeature("worldEvents", "WorldEventService", function()
   	return require(script.services.WorldEventService)
   end)
   ```
4. `src/client/init.client.lua`, après le bloc `startOptional("bossTelegraph", "BossTelegraphController", ...)` :
   ```lua
   	startOptional("worldEvents", "WorldEventController", function()
   		return require(script.controllers.WorldEventController)
   	end)
   	startOptional("worldEvents", "WorldEventBanner", function()
   		return require(script.ui.WorldEventBanner)
   	end)
   ```
   Le contrôleur doit démarrer avant le bandeau (ordre des lignes ci-dessus).
5. `tests/FeatureFlags.spec.lua` : ajouter `"worldEvents"` à `RISKY_FLAGS` et à `EXPECTED_FLAGS` (même motif que `bossTelegraph`), sinon le test de garde-fou échoue dès que le drapeau existe dans `ServerConfig`.
6. Textes : ajouter dans `src/shared/data/Strings.lua` ET `src/shared/data/StringsEn.lua` les 5 clés suivantes (parité exigée par `Locale.verify`) :
   | Clé | Français | Arguments |
   |---|---|---|
   | `ui_evenement_prealerte` | `Boss mondial dans %d min : %s` | minutes, nom |
   | `ui_evenement_alerte` | `Boss mondial dans moins d'une minute : %s` | nom |
   | `ui_evenement_apparition` | `Boss mondial : %s est là, il reste %d min` | nom, minutes |
   | `ui_evenement_mort` | `Boss mondial : %s a été vaincu` | nom |
   | `ui_evenement_saison` | `Événement en cours : %s` | nom de la saison |

   Anglais suggéré : `World boss in %d min: %s`, `World boss in less than a minute: %s`, `World boss: %s is here, %d min left`, `World boss: %s was defeated`, `Event in progress: %s`. Tant que les clés manquent, le bandeau affiche la clé brute.

## 4. Résultats des commandes

- `lune run tools/lune/run_tests WorldEventFlow` : 30 passés, 0 échoué.
- `stylua` sur les 6 fichiers : formatés.
- `selene` sur les 6 fichiers : 0 erreur, 0 avertissement.
- `luau-lsp analyze` : aucune erreur de type dans les 6 fichiers. Restent seulement les globales TestEZ (`describe`, `it`, `expect`) dans le spec, comme les autres specs.

## 5. Limites, points fragiles, à valider en Studio

- Tout est vérifié sous Lune uniquement. Rien n'est testé dans Roblox Studio : position du bandeau par rapport à la BossBar et au ZoneTitle, réception de la remote après la connexion (délai de 3 s), coût de l'envoi chaque seconde (uniquement à chaque changement d'empreinte).
- `recordKill` n'est appelé par aucun système : sans branchement au combat, la phase « vaincu » n'apparaît jamais.
- Le planning des boss (`WorldEventFlow.bosses`) reprend la proposition de `docs/donjons_evenements.md` §2, non validée par le design. Il n'y a pas de données de boss dans `WorldEventService`.
- Aucun monstre n'apparaît : l'apparition réelle du boss reste à écrire (hors de ce lot).
- Une mort enregistrée dans le futur (horloge qui recule après `recordKill`) reste « vaincue » pour le créneau : choix voulu pour qu'un boss mort ne réapparaisse pas.
- Le drapeau reste `false` : aucun démarrage automatique tant que les lignes 2 à 6 ne sont pas branchées et validées.
