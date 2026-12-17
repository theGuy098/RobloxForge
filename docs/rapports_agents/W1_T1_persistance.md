# W1_T1_persistance : fiabilité de la sauvegarde (suggestions #8, #9, #12)

## 0. Audit (section demandée)

Ce que le code fait déjà, avant cette tâche :

| Point | Où | État | Action |
|---|---|---|---|
| Version de schéma et chaîne de migrations | `DataSchema.lua` (`CURRENT_VERSION = 6`, migrations 1 à 6, chaque étape sous `pcall`, refus d'un profil écrit par une version plus récente) | Présent et correct | Aucune |
| Validation des champs | `DataSchema.validate` | Présent, mais **aucune réparation** : un champ abîmé renvoyait le joueur hors du jeu à chaque connexion (`dataInvalid`) | Réparation ajoutée avant validation (`DataHealth`, branché dans `DataService`) |
| Validation : infini | `DataSchema.isNonNegativeInteger` | **Lacune** : `math.floor(inf) == inf`, donc `+inf` passait comme entier positif | Corrigé : `value ~= math.huge` |
| Verrou de session | `ProfileStore:StartSessionAsync` + `SessionRegistry` (anti double session locale) + `OnSessionEnd` (expulsion si reprise ailleurs) | Présent | Aucune |
| Sauvegarde à la fermeture | `DataService.release` (PlayerRemoving -> `EndSession`) ; `ProfileStore.luau` appelle `game:BindToClose` (lignes ~2199 et ~2208) | Présent (délégué à la lib) | Aucune |
| Échec de chargement | `DataService.loadAsync` : `profile == nil` -> `registry:release` + `AuditLog` + expulsion avec `ServerConfig.kickMessages.sessionStartFailed`, sans aucune écriture | Présent. Le joueur voit un écran d'expulsion avec « Impossible de charger vos données. Reconnectez-vous dans un instant. » | Message trop générique, voir section 3 |
| Sauvegarde automatique | Gérée par ProfileStore (liste `AutoSaveList` interne) | Présente, non configurée dans `DataService` | Aucune |

Remarque : `ProfileStore` renvoie `nil` aussi bien quand le DataStore est injoignable que lorsque le verrou reste tenu ailleurs jusqu'au délai d'attente. `DataService` ne peut pas distinguer les deux cas.

## 1. Fichiers créés ou modifiés

- `src/shared/logic/DataHealth.lua` (NOUVEAU, logique pure)
- `src/shared/logic/Transaction.lua` (NOUVEAU, logique pure)
- `src/shared/logic/DataSchema.lua` (modifié : `isNonNegativeInteger` refuse `+inf`, API inchangée)
- `src/server/persistence/DataService.lua` (modifié : require de `DataHealth`, fonction locale `repairLoaded`, appel entre `migrate` et `validate`, écriture dans `profile.Data` élargie aux réparations)
- `tests/DataHealth.spec.lua` (NOUVEAU, 23 tests)
- `tests/Transaction.spec.lua` (NOUVEAU, 27 tests)
- `tests/DataSchema.spec.lua` (modifié : 2 tests ajoutés, un pour la migration v5 vers v6 seule, un pour le rejet d'un écu NaN ou infini)
- `docs/rapports_agents/W1_T1_persistance.md` (ce rapport)

Fichiers non touchés : `src/client/init.client.lua`, `src/server/init.server.lua`, `default.project.json`, `src/shared/data/RemoteDefinitions.lua`, `docs/journal.md`, `src/shared/data/ServerConfig.lua`, `src/shared/logic/SessionRegistry.lua`, `src/shared/data/PlayerDefaults.lua`.

## 2. Comportement

**DataHealth.inspect(data) -> { ok, problems }** : liste les anomalies sans rien modifier. Contrôle : `level` entier dans [1, `DataHealth.MAX_PLAUSIBLE_LEVEL` = 10000] ; `xp`, `ecus`, `unspentPoints`, `forgeLevel`, `forgeXp`, `classChangedAt` entiers positifs ou nuls ; `stats`, `materials`, `consumables`, quantités de `market` et `shopBuys`, quêtes actives entiers positifs ou nuls ; nombres finis (NaN et infinis refusés) pour `createdAt`, `lastSeen`, `vip.expiresAt`, scores de matchmaking, `items[*].power`, `windowStart`, `destiny` (positifs ou nuls) ; formes des tables (`items`, `books`, `skills`, `market`, `quests`, `vip`, `matchmaking`, etc.) ; clés non textuelles.

**DataHealth.repair(data) -> (copie réparée, réparations)** : travaille sur une copie. Règles, toutes conçues pour ne jamais créer de richesse :
- nombre impossible ou absent : minimum (0, ou 1 pour le niveau) ;
- entier fractionnaire : arrondi vers le bas ;
- fini hors bornes : ramené à la borne ;
- objet ou livre illisible (sans `defId`, `rarity` ou `classId` textuels) : retiré ;
- état de livre inconnu : `free` ;
- booléen invalide : `false` ;
- cas sans réparation sûre (date de réouverture de coffre illisible, catégorie de matchmaking non textuelle) : laissé tel quel et signalé seulement dans `inspect`.

**Transaction.apply(state, ops) -> (true, nouvel état) | (false, raison)** : `ops` = `{ kind = "add"|"remove", key, amount }`, appliquées dans l'ordre sur une copie (`table.clone`). Tout ou rien : en cas d'échec, l'état d'origine n'est jamais modifié. Refuse : type d'opération inconnu, clé vide ou non textuelle, montant non entier, nul, négatif, NaN ou infini, retrait sous 0 (une clé absente vaut 0), dépassement de `Transaction.MAX_AMOUNT` (2^53 - 1), état déjà corrompu. Un ajout sur une clé absente la crée.

**Transaction.conserved(before, after, ops) -> boolean** : vérifie que chaque clé vaut exactement sa valeur d'avant plus la somme nette de ses opérations, et que les clés non visées sont inchangées. Refuse les opérations invalides et toute valeur hors de [0, MAX_AMOUNT].

**DataService.loadAsync** (seul changement de flux) : après `migrate`, `repairLoaded` appelle `DataHealth.repair` sur la copie migrée, puis `validate` s'applique aux données réparées.
- Si la réparation échoue (erreur levée), elle est journalisée (`data_repair_failed`) et la validation s'applique aux données telles quelles. La connexion n'est jamais bloquée par `DataHealth`.
- Chaque réparation est journalisée (`data_repaired`, niveau warn) avec la liste des changements.
- Le contenu de `profile.Data` n'est remplacé que s'il y a eu une migration ou une réparation. En cas de rejet par `validate`, rien n'est écrit, comme avant.

## 3. Lignes de branchement pour l'orchestrateur

Aucune ligne à brancher hors de mes fichiers : `DataService.lua` est dans ma liste et le `require` de `DataHealth` y est déjà ajouté. `DataHealth` et `Transaction` sont des modules purs, sans consommateur pour l'instant.

**Texte à remplacer dans `src/shared/data/ServerConfig.lua`** (fichier non possédé, non modifié) : clé `sessionStartFailed`, actuellement :
```lua
sessionStartFailed = "Impossible de charger vos données. Reconnectez-vous dans un instant.",
```
Proposition, qui couvre les deux causes que `DataService` ne distingue pas (DataStore injoignable, session encore ouverte sur un autre serveur) :
```lua
sessionStartFailed = "Vos données sont momentanément indisponibles (sauvegarde en ligne injoignable ou session encore ouverte ailleurs). Réessayez dans quelques minutes.",
```

## 4. Résultats des commandes

Lancées depuis `/home/user/RobloxForge` :
- `lune run tools/lune/run_tests DataSchema` : 19 passés, 0 échoué (17 avant, +2)
- `lune run tools/lune/run_tests DataHealth` : 23 passés, 0 échoué
- `lune run tools/lune/run_tests Transaction` : 27 passés, 0 échoué
- `lune run tools/lune/run_tests SessionRegistry` : 4 passés, 0 échoué
- `stylua` sur les 7 fichiers touchés : formaté
- `selene` sur les 7 fichiers : 0 erreur, 0 avertissement
- `rojo sourcemap` : régénéré sans erreur
- `luau-lsp analyze` sur les 4 fichiers `src` : aucune erreur. Les erreurs sur les specs (`describe`, `expect`, globaux TestEZ) sont attendues : les specs sont `--!nocheck` et ne sont pas concernées.

`DataService.lua` dépend de services Roblox : il n'est pas exécutable sous Lune. Il n'a été vérifié que par relecture et par le linter.

## 5. Limites, points fragiles, à valider en Studio

- **Décision de produit à valider** : un profil qui était refusé (`dataInvalid`) est désormais chargé après réparation, puis sauvegardé réparé. Des valeurs sont perdues, jamais créées : objets, livres ou dépôts de marché illisibles retirés ; niveau hors bornes ramené à 10000. Les réparations ne sont tracées que dans `AuditLog`, qui est un tampon en mémoire et sans persistance durable.
- **Plafond de plausibilité du niveau (10000)** : garde-fou choisi par cette tâche, pas un plafond de jeu (la progression n'a pas de niveau maximum, `docs/design_systemes.md`). À faire valider par le design.
- **Réparation partielle** : si une réparation modifie `level` ou `stats`, le total de points peut devenir incohérent. `validate` refusera alors le profil (`inconsistent point total`) : le comportement reste celui d'avant, sans régression.
- **Cas non réparés** : date de réouverture de coffre illisible (NaN, infini) et catégorie de matchmaking non textuelle. Ils sont signalés par `inspect` mais laissés tels quels.
- **Message d'expulsion** : le texte proposé en section 3 est à valider en Studio pour la lisibilité ; `ServerConfig.lua` n'a pas été modifié.
- **Transaction** : module pur, non branché. Les appelants qui déplacent objets ou écus devront l'utiliser et vérifier `conserved`. Aucune commande de jeu ne l'appelle encore.
- **À tester en Studio** (impossible ici) : charger un profil dont `ecus = 0/0` (ou `xp = -1`) ; vérifier que le joueur entre dans le jeu, que `data_repaired` apparaît dans la sortie, et que la valeur sauvegardée est corrigée au prochain enregistrement. Vérifier aussi qu'un profil `schemaVersion` inconnu est toujours refusé.
- `DataHealth.inspect` n'est appelé par aucun code de production (il sert aux outils et aux tests).
