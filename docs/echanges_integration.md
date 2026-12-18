# Échanges entre joueurs : intégration serveur et client (W17_T2)

Ce document décrit le service d'échanges directs entre joueurs, les remotes qu'il expose et ce qui reste
à brancher. **Rien n'est activé** : le drapeau `ServerConfig.features.trade` reste à `false`, aucune ligne
de démarrage n'est ajoutée, et le service refuse toute demande tant que ses dépendances ne sont pas fournies.
Tout est à valider en Studio (aucun test Studio n'a été fait).

## 1. Architecture

| Fichier | Rôle |
|---|---|
| `src/shared/logic/TradeSession.lua` | Session à deux côtés : offres, verrous, confirmations, opérations (existant, W3) |
| `src/shared/logic/TradeFlow.lua` | **Nouveau, pur** : demandes, cadence, un échange par joueur, plafond de valeur, gel, annulations, expiration |
| `src/shared/data/remotes/Trade.lua` | **Nouveau** : remotes `TradeRequest`, `TradeRespond`, `TradeOffer`, `TradeConfirm`, `TradeCancel`, `TradeState` |
| `src/server/services/TradeService.lua` | **Nouveau** : lit présence, vie, proximité et inventaires ; applique l'échange ; journalise ; prévient les joueurs |
| `src/client/controllers/TradeController.lua` | **Nouveau, sans interface** : envoie les intentions, garde le dernier `TradeState` |
| `tests/TradeFlow.spec.lua` | **Nouveau** : 55 tests purs |

Le serveur décide de tout. Le client n'envoie que des intentions. Aucun écu ni objet « possédé » ne vient du client :
la possession est revérifiée à chaque étape (demande, offre, verrouillage, confirmation, conclusion).

## 2. Déroulé d'un échange

1. `TradeRequest(targetUserId)` : cible présente sur le serveur, proche, pas déjà en échange, cadence respectée.
   La demande expire après `requestTtlSeconds` (30 s).
2. `TradeRespond(requestId, accept)` : seul le destinataire répond, une seule fois. Accepter exige que les deux
   joueurs soient vivants et proches. Une double acceptation ne fait rien (la demande est retirée à la première réponse).
3. `TradeOffer(items, ecus)` : remplace l'offre. Toute modification réelle rouvre les deux verrous.
   Refus si la valeur de l'offre dépasse `maxValuePerSide`, si un objet n'a pas de valeur connue, ou si un objet
   n'est pas possédé.
4. `TradeConfirm("lock" | "unlock" | "confirm")` : verrouillage puis double confirmation.
5. Quand les deux ont confirmé, le serveur conclut : `TradeFlow.settle` revérifie tout, puis `deps.applyOps`
   applique les opérations. En cas d'échec à n'importe quelle étape, l'échange est annulé et rien n'est appliqué.
6. Après succès, les deux profils sont sauvegardés (`pcall(DataService.flush, player)`, dans une tâche à part).

Annulations automatiques : déconnexion (`Players.PlayerRemoving`), mort (`Humanoid.Died`), éloignement ou absence
(contrôle toutes les `TICK_SECONDS` = 1 s, distance `MAX_DISTANCE` = 12 studs), inactivité de 60 s (contrôle via
`TradeFlow.sweep`).

## 3. Remotes

| Nom | Type | Entrée | Sortie |
|---|---|---|---|
| `TradeRequest` | `function` | identifiant utilisateur (entier) | `{ ok, reason?, requestId? }` |
| `TradeRespond` | `function` | identifiant de demande, booléen | `{ ok, reason? }` |
| `TradeOffer` | `function` | liste de `{ key, quantity }` (12 lignes au plus), écus (entier) | `{ ok, reason? }` |
| `TradeConfirm` | `function` | `"lock"`, `"unlock"` ou `"confirm"` | `{ ok, reason? }` |
| `TradeCancel` | `function` | aucune | `{ ok, reason? }` |
| `TradeState` | `serverEvent` | aucune | `{ inTrade, state, you?, other?, incoming }` |

Raisons de refus possibles (non exhaustives) : `inactif`, `trop_loin`, `joueur introuvable sur ce serveur`,
`aucun échange en cours`, `joueur déjà en échange`, `demande trop rapprochée`, `demande déjà en attente`,
`trop de demandes en attente`, `demande inconnue`, `demande expirée`, `valeur de l'offre au-delà du plafond`,
`objet non possédé : <clé>`, `objet sans valeur connue : <clé>`, `échange inconnu`, `rien à échanger`.

## 4. Dépendances à fournir (`TradeService.configure`)

`TradeService.configure(deps)` renvoie `false` et laisse le service inactif si `deps` est incomplet.

| Champ | Contrat |
|---|---|
| `valueOf(itemKey) -> number?` | Valeur unitaire en écus d'une clé d'objet (`material:…`, `consumable:…`, `item:<uid>`, `book:<id>`). `nil` = objet refusé à l'échange. |
| `applyOps(ops) -> (boolean, reason?)` | Applique les opérations de `TradeSession.ops` (`ecus:<id>`, `goods:<id>\|<clé>`, `kind` = `remove` ou `add`). **Doit être atomique** : tout ou rien. Renvoie `true` seulement si tout est écrit. |

Pistes (non implémentées, à valider) :
- `applyOps` peut s'appuyer sur `Transaction.apply` (existant, atomique, sur un état plat) pour le calcul, puis
  écrire le résultat dans les profils. Il n'existe **aucune** API existante pour retirer ou ajouter un objet
  unique (`data.items`, `data.books`) de façon atomique : c'est le point bloquant principal.
- `valueOf` pour les matériaux : `CraftingData.materialBaseValue × material.level`, comme `ShopService.materialValue`.
  Pour les objets uniques et les consommables, la valeur n'existe pas encore dans les données lues.

## 5. Gel des objets proposés

`TradeService.frozenQuantity(player, itemKey)` renvoie la quantité gelée par l'échange en cours. Les services qui
cèdent des objets (marché, boutique, forge, dépôts) doivent la retrancher de ce qu'ils peuvent céder. **Aucun ne le
fait encore.** Sans ce branchement, un objet mis en vente pendant un échange sera simplement refusé à la confirmation
(`objet non possédé`) : pas de duplication, mais une expérience dégradée.

## 6. Branchements à faire par l'orchestrateur

Rien n'est branché par ce chantier. Lignes exactes :

1. `src/shared/data/RemoteDefinitionsExtra.lua`, dans la table `builders`, après `require("./remotes/WorldEvents") :: any,` :
   ```lua
   require("./remotes/Trade") :: any,
   ```
2. `src/shared/data/ServerConfig.lua`, dans `features`, après `liveOps = false,` (ou à la fin du bloc) :
   ```lua
   trade = false, -- échanges directs entre joueurs : à valider en Studio
   ```
3. `src/server/init.server.lua`, après le bloc `startFeature("worldEvents", ...)` :
   ```lua
   startFeature("trade", "TradeService", function()
   	local TradeService = require(script.services.TradeService)
   	TradeService.configure({
   		valueOf = --[[ à fournir, cf. section 4 ]],
   		applyOps = --[[ à fournir, atomique, cf. section 4 ]],
   	})
   	return TradeService
   end)
   ```
   `startFeature` appelle `start()` sur la valeur renvoyée. `configure` doit donc être appelé avant `start`, ce que fait
   cette fonction. Si `configure` renvoie `false`, `start` s'exécute quand même : les remotes répondent alors `inactif`.
4. `src/client/init.client.lua` : démarrer `TradeController` derrière le même drapeau (`ServerConfig.features.trade`),
   exactement comme `MountController`. Ce chantier n'a pas touché ce fichier.

## 7. Limites

- Aucun test Studio. Les remotes, `Players.PlayerRemoving`, `Humanoid.Died` et la distance ne sont vérifiés qu'en Studio.
- Le temps est lu avec `os.time()` (secondes entières), comme le marché ; l'expiration à 60 s est donc à ±1 s.
- Les valeurs `maxValuePerSide` (200 000 écus), `requestTtlSeconds` (30 s), `requestCooldownSeconds` (3 s),
  `maxPendingRequests` (3), `MAX_DISTANCE` (12 studs) sont des [HYPOTHESE] : à régler après la simulation économique
  (`docs/simulation_economie.md`) et en jeu.
- Pas d'interface : le contrôleur expose des fonctions et l'état, l'écran viendra plus tard.
