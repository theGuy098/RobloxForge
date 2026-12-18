# Rapport W9_T3_social : groupes et chat filtré (serveur, remotes, contrôleur client)

## 1. Fichiers créés (aucun fichier existant modifié)
- `src/shared/logic/SocialFlow.lua`
- `src/shared/data/remotes/Social.lua`
- `src/server/services/PartyService.lua`
- `src/server/services/ChatService.lua`
- `src/client/controllers/SocialController.lua`
- `tests/SocialIntegration.spec.lua`
- `docs/social_integration.md`
- `docs/rapports_agents/W9_T3_social.md`

Aucun autre fichier n'a été touché. `sourcemap.json` a été régénéré par `rojo sourcemap` (fichier généré).

## 2. Comportement
- **SocialFlow** (pur) : état unique `{ parties, partyOf, nextId, invitesSent }`. Chaque opération renvoie
  `(true, nouvel état)` ou `(false, raison)` ; un échec ne modifie pas l'état reçu. Le groupe de l'invitant est
  créé à la première invitation. Anti-spam : 5 invitations par joueur sur 30 s. Acceptation : une seule
  invitation, les autres du joueur sont retirées. Expiration à 60 s (règle de `Party`).
- **PartyService** : handlers `PartyInvite`, `PartyRespond`, `PartyLeave`, `PartyKick`. Après chaque opération
  réussie, `PartyState` est poussé aux joueurs concernés (membres avant et après, cible). Un refus renvoie
  l'état du demandeur avec `reason`. Sortie de partie à la déconnexion. `groupIdOf(userId)` est exposé pour le chat.
- **ChatService** : handler `ChatSend`. Ordre : routage `ChatChannels.route` (portée, cadence, anti-spam, mute),
  puis `TextService:FilterStringAsync` sur le corps normalisé, puis diffusion par destinataire via
  `GetChatForUserAsync`. Filtre en échec : message refusé, jamais diffusé en brut. L'émetteur reçoit aussi son message.
- **SocialController** (client) : écoute `PartyState` et `ChatMessage` dans une tâche séparée ; abonnements
  `onPartyChanged` / `onChatMessage` (retournent une fonction d'annulation) ; envois `invite`, `respond`, `leave`,
  `kick`, `sendChat` ; journal de chat borné à 100 lignes. Tout passe par pcall.
- **Remotes** : `PartyInvite`, `PartyRespond`, `PartyLeave`, `PartyKick`, `ChatSend` (event) ; `PartyState`,
  `ChatMessage` (serverEvent). `ChatSend` accepte 1 à 800 octets, soit 200 caractères UTF-8 au plus
  (`SocialConfig.chat.maxLength` × 4).

## 3. Lignes de branchement pour l'orchestrateur

**a) `src/shared/data/RemoteDefinitionsExtra.lua`**, dans la table `builders` (remplacer la ligne de commentaire
d'exemple ou l'ajouter à côté) :
```lua
	(require :: any)(if game ~= nil then script.remotes.Social else "./remotes/Social"),
```
Attention : le style `require("./remotes/...")` présent dans ce fichier et dans `RemoteDefinitions.lua` n'est pas
un chemin Roblox valide. La forme ci-dessus suit le motif à double environnement du dépôt (Roblox / Lune).

**b) `src/server/init.server.lua`**, avec les autres `optional(...)` (après la ligne `local ErrorTelemetryService = ...`) :
```lua
local PartyService = optional("PartyService", function()
	return require(script.services.PartyService)
end)
local ChatService = optional("ChatService", function()
	return require(script.services.ChatService)
end)
```
Puis, juste après le bloc `if AntiCheatService then ... end` (donc après `RemoteService.start(...)`) :
```lua
if PartyService then
	local ok, err = pcall(PartyService.start)
	if not ok then
		warn("[RobloxForge] PartyService : " .. tostring(err))
	end
end
if ChatService then
	local ok, err = pcall(ChatService.start)
	if not ok then
		warn("[RobloxForge] ChatService : " .. tostring(err))
	end
end
```
`ChatService` dépend de `PartyService` : si `PartyService` échoue à charger, `ChatService` échoue aussi et reste désactivé.

**c) `src/client/init.client.lua`**, dans le bloc `task.spawn`, à côté des autres `startOptional(...)` :
```lua
startOptional("social", "SocialController", function()
	return require(script.controllers.SocialController)
end)
```
Ce `startOptional` lit `ServerConfig.features.social`. Il faut donc ajouter, dans `src/shared/data/ServerConfig.lua`
(fichier non possédé par cette tâche), dans la table `features` :
```lua
		social = false, -- groupes et chat filtré : à activer après essai en Studio
```
`false` tant que les appels TextService n'ont pas été vérifiés. Les services serveur (b) démarrent dans tous les cas,
mais n'envoient rien aux clients tant que les remotes (a) ne sont pas déclarés.

## 4. Résultats des vérifications
- `lune run tools/lune/run_tests SocialIntegration` : 14 passés, 0 échoué.
- `stylua` appliqué aux 6 fichiers Lua créés.
- `selene` sur les 5 fichiers source et le spec : 0 erreur, 0 avertissement.
- `luau-lsp analyze` sur les 5 fichiers source : aucune erreur. Les seules erreurs restantes concernent
  `src/shared/data/CraftRecipeCatalog.lua`, hors périmètre. Dans le spec, les globales TestEZ (`describe`, `it`,
  `expect`) sont signalées comme dans les autres specs du dépôt.

## 5. Choix d'interprétation à valider
1. **Anti-spam d'invitations** : 5 invitations par 30 s et par joueur, constantes dans `SocialFlow.lua`. Elles ne sont
   pas dans `SocialConfig` (fichier non possédé). À déplacer dans `SocialConfig.invite` lors d'une prochaine tâche.
2. **Invitations multiples** : un joueur peut avoir des invitations de plusieurs groupes. Il accepte la plus récente,
   et les autres sont retirées.
3. **Remote `PartyRespond`** : nommé ainsi comme demandé (`docs/systeme_social.md` disait `PartyRespondInvite`).
4. **Kind des remotes client vers serveur** : `event` (pas de retour). Le résultat arrive via `PartyState` (champ `reason`)
   et via `ChatMessage` (canal `system`).
5. **Cadence** : `PartyInvite`/`PartyRespond`/`PartyKick` 5 / 0,5 ; `PartyLeave` 2 / 0,2 ; `ChatSend` 6 / 1. Ce sont des
   propositions, à comparer à la garde `RemoteGuard`.

## 6. Limites, points fragiles et reste à valider en Studio
- **Non testé en Studio.** Les noms d'API `TextService:FilterStringAsync`, `TextFilterResult:GetChatForUserAsync` et
  `Players:GetPlayerByUserId` sont utilisés tels quels et sont à confirmer. Les appels de filtrage sont protégés par pcall.
  Un échec refuse le message au lieu de le diffuser.
- **Horloge** : `os.clock()` comme instant serveur (comme `RemoteService`). À comparer avec `workspace:GetServerTimeNow()`.
- **Distances** : calculées par le serveur à partir de `HumanoidRootPart`. Un personnage absent donne une distance nulle,
  donc le joueur n'est pas joint par le canal « local ».
- **Liste de blocage** : non implémentée (`ChatBlock` / `ChatUnblock` hors périmètre). `blockList` est passé à `nil`.
- **Guildes** : aucune. Le canal guilde est donc toujours refusé (« pas de guilde »).
- **Persistance** : aucune. Les groupes disparaissent au redémarrage du serveur, comme prévu.
- **Interface** : aucune. Le contrôleur expose des données et des callbacks seulement.
