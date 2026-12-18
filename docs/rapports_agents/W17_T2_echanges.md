# Rapport W17_T2_echanges : service d'échanges entre joueurs (TradeService), drapeau désactivé

## 1. Fichiers créés (aucun fichier existant modifié)
- `src/shared/logic/TradeFlow.lua` : coordination pure des échanges (demandes, cadence, un échange par joueur, plafond de valeur, gel, annulations, expiration).
- `tests/TradeFlow.spec.lua` : 55 tests.
- `src/shared/data/remotes/Trade.lua` : remotes `TradeRequest`, `TradeRespond`, `TradeOffer`, `TradeConfirm`, `TradeCancel` (fonctions) et `TradeState` (événement serveur vers client).
- `src/server/services/TradeService.lua` : couche Roblox. Lit présence, vie, proximité et inventaires ; applique l'échange via `deps.applyOps` ; journalise (AuditLog) ; sauvegarde les deux profils après succès (`pcall(DataService.flush, …)`).
- `src/client/controllers/TradeController.lua` : contrôleur sans interface (intentions + dernier `TradeState`).
- `docs/echanges_integration.md` : déroulé, contrats, branchements.
- `docs/rapports_agents/W17_T2_echanges.md` : ce rapport.

Fichier existant réutilisé en lecture seule : `src/shared/logic/TradeSession.lua` (W3), qui fournit les règles d'une session (verrous, confirmations, opérations ordonnées retraits puis ajouts).

## 2. Comportement
- **Serveur seul autorité.** La possession est revérifiée à chaque étape (demande, offre, verrouillage, confirmation, conclusion). Aucune donnée d'inventaire ne vient du client.
- **Service inactif par défaut.** `TradeService.configure(deps)` est requis (`valueOf`, `applyOps`). Sans lui, chaque remote répond `inactif` et rien n'est lu ni écrit.
- **Demandes.** Une seule réponse par demande ; double acceptation sans effet ; expiration à 30 s ; cadence de 3 s par émetteur ; 3 demandes en attente au plus ; refus si l'un des deux est déjà en échange ; acceptation exige deux joueurs vivants et proches.
- **Offres.** Plafond de valeur par côté (`maxValuePerSide`, hypothèse 200 000 écus) ; objet sans valeur connue refusé ; toute modification réouvre les verrous.
- **Conclusion atomique.** `TradeFlow.settle` revérifie tout, puis `deps.applyOps` applique. Un échec (possession changée, `applyOps` en erreur ou refus) annule l'échange, et l'état d'avant conclusion reste celui qui est retourné (immutabilité). Rejeu sans effet : un échange conclu ou annulé n'est plus stocké.
- **Annulations.** Déconnexion, mort, éloignement (> 12 studs) ou absence, inactivité de 60 s, annulation explicite.
- **Gel.** `TradeService.frozenQuantity(player, itemKey)` donne la quantité gelée par l'échange en cours.
- **Journal.** `trade_request`, `trade_respond`, `trade_done` (avec opérations et journal de session), `trade_failed`, `trade_cancelled`.

## 3. Lignes de branchement pour l'orchestrateur
Détail et contrats complets dans `docs/echanges_integration.md`, section 6. Résumé :

1. `src/shared/data/RemoteDefinitionsExtra.lua`, table `builders`, après `require("./remotes/WorldEvents") :: any,` :
   `require("./remotes/Trade") :: any,`
2. `src/shared/data/ServerConfig.lua`, dans `features`, après `liveOps = false,` :
   `trade = false, -- échanges directs entre joueurs : à valider en Studio`
3. `src/server/init.server.lua`, après le bloc `startFeature("worldEvents", …)` :
   ```lua
   startFeature("trade", "TradeService", function()
   	local TradeService = require(script.services.TradeService)
   	TradeService.configure({ valueOf = --[[ à fournir ]], applyOps = --[[ atomique, à fournir ]] })
   	return TradeService
   end)
   ```
4. `src/client/init.client.lua` : démarrer `TradeController` derrière `ServerConfig.features.trade`, comme `MountController`.

Le drapeau reste à `false` : aucune de ces lignes n'est à activer avant validation en Studio.

## 4. Résultats des commandes
- `lune run tools/lune/run_tests TradeFlow` : **55 passés, 0 échoué**.
- `lune run tools/lune/run_tests TradeSession` (module W3, vérifié au passage) : 43 passés, 0 échoué.
- `stylua` sur mes 5 fichiers Lua : formaté.
- `selene` sur mes 5 fichiers : 0 erreur, 0 avertissement.
- `luau-lsp analyze` sur mes 5 fichiers : aucune erreur réelle. Les seules sorties restantes sont `UnknownGlobal` pour `describe`, `it`, `expect` dans le spec, comme pour les autres specs du dépôt (globales TestEZ).
- Sourcemap Rojo généré dans `/tmp/claude-0/s/968063736133/scratchpad/sourcemap_w17.json` et non dans `sourcemap.json` du dépôt, qui ne fait pas partie de ma liste.

## 5. Limites, points fragiles, à valider
- **Aucun test Studio.** Remotes, `Players.PlayerRemoving`, `Humanoid.Died`, distance et `task.spawn` de sauvegarde ne sont vérifiés qu'en Studio.
- **`applyOps` n'existe pas encore.** Il n'existe aucune API atomique pour retirer ou ajouter un objet unique (`data.items`, `data.books`). `Transaction.apply` (existant, atomique) peut servir au calcul sur un état plat, mais l'écriture dans les profils reste à écrire. C'est le point bloquant principal.
- **`valueOf` incomplet.** Les matériaux ont une valeur (`CraftingData.materialBaseValue × level`). Les objets uniques et les consommables n'ont pas de valeur dans les données lues. Sans elle, ces objets sont refusés à l'échange (comportement sûr).
- **Gel non branché.** Marché, boutique et forge ne consultent pas encore `TradeService.frozenQuantity`. Un objet mis en vente pendant un échange sera refusé à la confirmation (`objet non possédé`) : pas de duplication, mais une expérience dégradée.
- **Temps.** `os.time()` (secondes entières) : l'expiration de 60 s est à ±1 s.
- **Hypothèses non validées** : `maxValuePerSide` 200 000, `requestTtlSeconds` 30, `requestCooldownSeconds` 3, `maxPendingRequests` 3, `MAX_DISTANCE` 12 studs. À régler après `docs/simulation_economie.md` et en jeu.
- **`cancelFor` efface les demandes du joueur** (entrantes comme sortantes) lors d'une annulation explicite ou d'une mort. Voulu pour la déconnexion, plus discutable pour la simple annulation : à confirmer.
- Le contrôleur client n'a pas d'interface : c'est volontaire, l'écran viendra plus tard.
