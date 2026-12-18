# Rapport W16_T5_admin : service de commandes d'administration

## 1. Fichiers créés ou modifiés

Créés (aucun fichier existant modifié) :
- `src/shared/logic/AdminFlow.lua` : déroulé pur d'une commande (droits, analyse, rejeu, cadence, exécution protégée, journal).
- `tests/AdminFlow.spec.lua` : 23 tests.
- `src/shared/data/remotes/Admin.lua` : remote `AdminCommand` (fonction, 1 à 200 caractères, cadence 3 / 0,5).
- `src/server/services/AdminService.lua` : service serveur, actions branchées sur les API existantes.
- `docs/admin_integration.md` : activation, commandes, règles de sécurité, limites.
- `docs/rapports_agents/W16_T5_admin.md` : ce rapport.

Non touchés (lus seulement) : `AdminCommands.lua`, `AdminPolicy.lua`, `AdminConfig.lua` (`adminUserIds = {}` inchangé), `AuditLog.lua`, `RemoteService.lua`, `RemoteDefinitionsExtra.lua`, `ServerConfig.lua`, `init.server.lua`.

## 2. Comportement

- **Console inactive par défaut.** Le builder `Admin.lua` ne déclare aucun remote si `features.admin` est absent ou faux, ou si `AdminConfig.adminUserIds` est vide. `AdminService.start` s'arrête sans enregistrer de handler dans ce cas.
- **Refus silencieux.** Un UserId absent de la liste reçoit `nil`, sans indication, et la tentative est journalisée (`refus:not_admin`). Aucun nom ne décide d'un droit.
- **Ordre des contrôles** (dans `AdminFlow.handle`) : console active, administrateur, analyse (`AdminCommands.parse`), droits sur la commande, disponibilité de l'action (sinon `unavailable`), rejeu (même ligne dans les 2 s : `replay`), cadence (5 actions par 10 s : `rate_limited`), exécution sous `pcall`, journal.
- **Journal.** Chaque action ou refus de la console part dans `AuditLog` (`admin_command`) avec l'UserId de l'administrateur, la commande, ses arguments et le résultat.
- **Actions réelles** (`AdminService`) :
  - `/give` : `ecus` via `ProgressionService.grant` ; autre identifiant via `ForgeService.addMaterial`.
  - `/kick` : `Player:Kick`, refusé si la cible est un administrateur.
  - `/heal` : `Humanoid.Health = MaxHealth`.
  - `/tp` : `Model:PivotTo`, après `AntiCheatService.grantGrace(player, 3)`.
  - `/ban`, `/mute`, `/announce`, `/setlevel`, `/spawn` : aucune API de service existante, donc non branchées (réponse `unavailable`).

## 3. Lignes de branchement (à faire par l'orchestrateur)

1. `src/shared/data/ServerConfig.lua`, dans `features = { ... }`, après la ligne `lootTuning = false,` :
   ```lua
   		admin = false, -- console d'administration : à activer après renseignement de AdminConfig.adminUserIds
   ```
2. `src/server/init.server.lua`, après le bloc `startFeature("training", "SpectateService", ...)` (ligne ~154, après `RemoteService.start`) :
   ```lua
   startFeature("admin", "AdminService", function()
   	return require(script.services.AdminService)
   end)
   ```
3. `src/shared/data/RemoteDefinitionsExtra.lua`, dans la table `builders`, juste après la ligne 24 `require("./remotes/House") :: any,` :
   ```lua
   	require("./remotes/Admin") :: any,
   ```

Ne pas renseigner `adminUserIds` dans le dépôt : c'est au créateur de le faire (voir `docs/admin_integration.md` §2).

## 4. Résultats des commandes

Depuis `/home/user/RobloxForge` :
- `lune run tools/lune/run_tests AdminFlow` : **23 passés, 0 échoué**.
- Non-régression : `AdminCommands` 45 passés, `AdminPolicy` 25 passés, 0 échoué.
- `stylua` appliqué aux 4 fichiers Lua créés.
- `selene` sur les 4 fichiers : 0 erreur, 0 avertissement.
- `luau-lsp analyze` : aucune erreur dans les 4 fichiers (les seules erreurs affichées concernent `CraftRecipeCatalog.lua`, hors périmètre).
- `rojo sourcemap` écrit dans le scratchpad, pas dans le dépôt.

## 5. Limites, points fragiles, à valider en Studio

- Rien n'est testé en Studio. Le comportement réel de `Player:Kick`, `Model:PivotTo` et `Humanoid.Health` reste à vérifier.
- Le builder `Admin.lua` est évalué au démarrage (`RemoteService.start`). Il lit `ServerConfig.features.admin` : si le drapeau est ajouté après ce point, il faut redémarrer le serveur.
- Si `features.admin` est vrai mais que le remote n'est pas branché dans `RemoteDefinitionsExtra`, `AdminService` n'enregistre aucun remote visible : aucune commande n'arrive (pas de faille, mais pas de console non plus).
- Un joueur qui tape `/heal` pendant un combat est soigné sans contrôle de combat : décision de design à confirmer avant activation.
- `/give ecus` ne vérifie que la présence du profil : le montant est borné à 999 par l'analyse, mais il n'y a pas de plafond cumulé.
- Les commandes `ban`, `mute`, `announce`, `setlevel` et `spawn` restent à brancher ; leur analyse est testée, pas leur effet.
