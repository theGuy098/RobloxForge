# Rapport W1_T5_telemetrie : journal d'erreurs, écran de chargement, récompense quotidienne

Suggestions couvertes : #4 (télémétrie d'erreurs), #28 (écran de chargement), #26 (récompense quotidienne sans punition).

## 1. Fichiers créés (aucun fichier existant modifié)

- `src/shared/logic/ErrorLog.lua` (pur)
- `tests/ErrorLog.spec.lua` (25 tests)
- `src/server/services/ErrorTelemetryService.lua`
- `src/shared/data/LoadingTips.lua` (données, 45 astuces)
- `src/shared/logic/LoadingTips.lua` (pur)
- `tests/LoadingTips.spec.lua` (16 tests)
- `src/client/ui/LoadingScreen.lua`
- `src/shared/logic/DailyReward.lua` (pur)
- `tests/DailyReward.spec.lua` (22 tests)
- `docs/rapports_agents/W1_T5_telemetrie.md` (ce rapport)

## 2. Comportement

**ErrorLog** : tampon circulaire de `capacity` entrées (défaut 100, borné 1 à 1000). `record(source, message, trace, now)` renvoie un identifiant, ou nil si l'erreur est refusée.
- Dédoublonnage par source et signature. La signature remplace les nombres par `N` et les adresses `0x...` par `X`. Les chemins d'instance (`Workspace.Monster_12`) sont conservés.
- Une répétition d'une erreur connue n'est jamais refusée : elle incrémente le compteur et met à jour `lastSeen` (une horloge reculée ne fait pas reculer `lastSeen`).
- Limite de débit : au plus 20 nouveaux messages distincts par fenêtre d'une minute. Au-delà, l'enregistrement est refusé et compté dans `dropped()`.
- Troncature : message à 300 caractères, trace à 800, « ... » compris. Les caractères accentués ne sont pas coupés.
- `summary(topN)` renvoie des copies, triées par occurrences décroissantes.
- `serialize()` renvoie au plus 50 entrées, au format JSON. `ErrorLog.deserialize(data, capacity?)` ignore les entrées malformées et fusionne les doublons.

**ErrorTelemetryService** :
- `start()` branche `ScriptContext.Error` et `game:BindToClose` (écriture finale).
- `recordClient(player, message, trace)` n'enregistre ni le joueur ni son identifiant.
- Persistance dans le DataStore `ErrorLog_v1`, clé = jour UTC `AAAA-MM-JJ`, avec `UpdateAsync`. Seules les différences depuis la dernière écriture réussie sont envoyées, pour qu'un compteur ne soit pas compté deux fois. Au plus une écriture par minute. Rien n'est écrit en Studio.
- Chaque point d'entrée passe par pcall. Les erreurs du service ne sont pas journalisées, pour éviter une boucle sur `ScriptContext.Error`.

**LoadingTips** : `pick(seed, lastIndex, isTouch, tips?)` renvoie `(indice, texte)`. Jamais la même astuce deux fois de suite (sauf si une seule astuce existe pour l'appareil). Filtre `all` / `pc` / `touch`. Une graine NaN, négative ou infinie ne lève jamais d'erreur.

**LoadingScreen** (client) : `show()` (fondu via `CanvasGroup.GroupTransparency`), `hide()` (fondu puis désactivation), `setProgress(0..1)` (NaN ignoré), `preload(instances)` (dans `task.spawn` + pcall). Une astuce change toutes les 6 s, en fondu. Titre « ORREVANE », comme le menu d'arrivée. Utilise `Theme` pour toutes les couleurs et polices.

**DailyReward** : `claim(state, nowUtcSeconds, rewards?) -> (reward?, newState, info)`.
- `info.status` vaut `claimed`, `alreadyClaimed`, `clockBackwards` ou `invalidTime`. L'état d'entrée n'est jamais modifié.
- Première réclamation : série à 1. Jour suivant : série +1. Jours manqués : la série recule d'un cran (min 1), elle ne repart jamais de zéro.
- Cycle de 7 récompenses, qui recommence ensuite. Table par défaut `DailyReward.DEFAULT_REWARDS`, remplaçable par paramètre. Les matériaux par défaut existent dans `MaterialCatalog`.
- `status(state, now)` renvoie `{ claimable, secondsUntilNext }`.
- `initialState()` renvoie `{ lastClaimDay = -1, streak = 0 }`.

## 3. Lignes de branchement à faire par l'orchestrateur

**a) `src/shared/data/RemoteDefinitions.lua`** : ajouter dans la liste des remotes (par exemple après le remote `DebugEcho`) :
```lua
{
	name = "ReportClientError",
	kind = "event",
	args = { validators.string(1, 300), validators.string(0, 800) },
	rate = { capacity = 5, refill = 0.2 },
},
```
Vérifier que `validators.string(0, 800)` accepte une chaîne vide, car le client envoie `""` quand il n'a pas de trace.

**b) `src/server/init.server.lua`** :
- Après la ligne `local AuditLog = require(script.services.AuditLog)` (ligne 12) : `local ErrorTelemetryService = require(script.services.ErrorTelemetryService)`
- Après `RemoteService.start({ enableDebug = RunService:IsStudio() })` (ligne 47) :
```lua
ErrorTelemetryService.start()
RemoteService.on("ReportClientError", function(player: Player, message: string, trace: string)
	ErrorTelemetryService.recordClient(player, message, trace)
end)
```

**c) Côté client (`src/client/init.client.lua`, ou le contrôleur de démarrage)** :
- `local LoadingScreen = require(script.ui.LoadingScreen)`. Appeler `LoadingScreen.show()` au démarrage, `LoadingScreen.setProgress(x)` pendant le chargement, et `LoadingScreen.hide()` quand le monde est prêt.
- Facultatif : brancher `ScriptContext.Error` sur `RemoteClient.fire("ReportClientError", message, trace or "")`, avec un garde anti-boucle (ne pas réémettre pendant l'envoi).

**d) Récompense quotidienne (`src/shared/logic/DataSchema.lua` et `src/shared/data/PlayerDefaults.lua`)** : ajouter au profil le champ
`dailyReward: { lastClaimDay: number, streak: number }` dans le type `PlayerData`, avec la valeur par défaut `dailyReward = { lastClaimDay = -1, streak = 0 }`. Vérifier si `DataSchema` exige un passage de `schemaVersion` avec migration. La réclamation elle-même (un `RemoteDefinitions` `ClaimDailyReward` de type function, et le service qui appelle `DailyReward.claim`) reste à brancher.

## 4. Résultats des commandes

- `lune run tools/lune/run_tests ErrorLog` : 25 passés, 0 échoué.
- `lune run tools/lune/run_tests LoadingTips` : 16 passés, 0 échoué.
- `lune run tools/lune/run_tests DailyReward` : 22 passés, 0 échoué.
- Total : 63 tests, 0 échoué.
- `stylua` appliqué aux fichiers à moi. `selene` : 0 erreur, 0 avertissement sur les fichiers source et les specs.
- `luau-lsp analyze` avec `globalTypes.d.luau` : aucune erreur sur mes fichiers source. Il reste les `UnknownGlobal` (describe, it, expect) dans les specs, comme pour les specs existantes.
- `sourcemap.json` généré hors du dépôt (dans le scratchpad), donc rien de versionné.

## 5. Limites et points fragiles

- **Non testé en Studio** : `ErrorTelemetryService` (DataStore, `ScriptContext.Error`, `BindToClose`) et `LoadingScreen` (rendu, fondus, `ContentProvider:PreloadAsync`). À valider en Studio, avec un test du remote `ReportClientError` et de l'écran de chargement.
- **Ordre de démarrage** : l'écran de chargement suppose que `Theme` est chargé. C'est le cas, car `Theme` est dans `src/client/ui/`.
- **Limite de débit par joueur** : `recordClient` ne limite pas par joueur. Il s'appuie sur le `rate` du remote et sur la limite de nouveaux messages distincts (20 par minute) du journal. Un client peut répéter la même erreur, ce qui ne fait qu'incrémenter un compteur.
- **Changement de jour UTC** : une erreur survenue juste après minuit et avant la prochaine écriture est comptée sur le jour qui se termine. C'est une approximation d'une minute au plus.
- **Persistance partielle** : seules les 50 erreurs les plus fréquentes de la session sont envoyées. Une erreur rare, hors du top 50, n'est pas persistée.
- **Plusieurs serveurs** : les différences de chaque serveur s'additionnent dans l'entrée du jour, grâce à `UpdateAsync`. La taille du résumé reste bornée à 50 entrées.
- **Contenu des astuces** : chaque astuce a été vérifiée contre `docs/glossaire.md`, `docs/zones.md`, `docs/economie.md` et le code (raccourcis du HUD, `ZoneTitle`, `MaterialCatalog`). Les astuces sur les protections débutant, le bestiaire, les grottes et les coffres restent générales. Une relecture de contenu est conseillée avant publication.
- **Récompense quotidienne** : le format « un cran en moins » s'applique à toute absence, quelle que soit sa durée. C'est la règle demandée (« pas de punition »). Les matériaux par défaut sont des exemples ; l'équilibrage est à valider avec `docs/economie.md`.
- Les constantes (fenêtre d'une minute, 20 messages, 300 et 800 caractères, 60 s d'écriture, 7 jours) sont annotées dans le code.
