# Conversations à embranchements : intégration (W11_T4)

Rien de ce qui suit n'est branché au démarrage. Le service serveur et le contrôleur client existent, testés
sous Lune pour la logique, mais le jeu ne les appelle pas tant que les lignes ci-dessous ne sont pas posées.
Le drapeau `ServerConfig.features.dialogue` reste à `false`.

## 1. Modules

| Fichier | Rôle |
| --- | --- |
| `src/shared/logic/DialogueFlow.lua` | Sessions par joueur : ouverture, choix, expiration, distance, nettoyage. Pur. |
| `tests/DialogueFlow.spec.lua` | 41 tests (choix invalide, hors de portée, nœud final, boucle, conversations concurrentes, état expiré). |
| `src/shared/data/remotes/Dialogue.lua` | Trois remotes : `DialogueOpen`, `DialogueChoose`, `DialogueNode`. |
| `src/server/services/DialogueService.lua` | Remotes serveur, contrôle de distance, effets, nettoyage à la déconnexion. |
| `src/client/controllers/DialogueController.lua` | Réception du nœud, `open`, `choose`, `getNode`, `onNode`, `forget`. |

Modules existants utilisés sans modification : `shared/logic/DialogueTree.lua` (arbres, conditions, effets
déclaratifs) et `shared/data/DialogueTrees.lua` (dix PNJ).

## 2. Protocole

- `DialogueOpen` (client vers serveur, événement) : `npcId`, validé contre les clés de `DialogueTrees.trees`.
- `DialogueChoose` (client vers serveur, événement) : `index`, entier de 0 à `DialogueTree.MAX_CHOICES` (5).
  L'index 0 désigne la sortie de secours.
- `DialogueNode` (serveur vers client) :
  - en cas de succès : `{ ok = true, npcId, speaker, text, options, ended }` ;
  - en cas de refus : `{ ok = false, reason, npcId?, ended = true }`.
  - `options` ne contient que les réponses accessibles, avec `index`, `text`, `exit`. Aucun `next`, aucune
    condition, aucun autre nœud n'est envoyé.

Motifs de refus : `no_player`, `unknown_npc`, `bad_clock`, `too_far`, `expired`, `bad_index`, `no_session`,
`choice_unavailable`, `no_character`, `npc_unknown_position`, `node_missing`, `ended`.

## 3. Règles serveur

- Une session par joueur. Ouvrir une nouvelle conversation remplace l'ancienne.
- Distance joueur-PNJ : `DialogueFlow.MAX_DISTANCE` = 22 studs, à la fois à l'ouverture et à chaque choix.
  Égale à `CLOSE_DISTANCE` de `DialoguePanel` : le serveur n'est jamais plus strict que le panneau.
  À aligner sur `NpcData.promptDistance + rangeTolerance` si le jeu veut une portée commune.
- Inactivité : 120 secondes (`DialogueFlow.IDLE_SECONDS`). Un choix accepté renouvelle le délai ; un choix refusé
  ne le renouvelle pas.
- Un choix non proposé est refusé sans rien modifier.
- Déconnexion : la session est retirée (`Players.PlayerRemoving`). Un nettoyage périodique (30 s) retire les
  sessions expirées.
- Position du PNJ : fournie par `options.positionOf`. Sans elle, aucune conversation ne s'ouvre (refus fermé).

## 4. Effets

Les effets sont renvoyés par `DialogueTree` sous forme de données. Le service ne sait appliquer que :

| Effet | Traitement actuel |
| --- | --- |
| `giveXp` | `ProgressionService.grant(player, amount, 0)` sous `pcall`. |
| `giveItem`, `setFlag`, `reputation`, `startQuest`, `openShop` | Non appliqués. Chacun est journalisé (`dialogue_effect_deferred`) dans `AuditLog`. |

Branchements à faire pour les autres effets, à ajouter dans `applyEffects` de `DialogueService.lua` :

- `giveItem` : API d'inventaire du serveur (à identifier : `ForgeService`, `CraftingService` ou `LootService`).
- `setFlag` : drapeaux du profil (champ à créer dans `DataService.PlayerData`, puis lecture dans `contextOf`).
- `reputation` : `Reputation.gain` ou `Reputation.loss` (signatures dans `shared/logic/Reputation.lua`).
- `startQuest` : `MainQuest`, via `QuestService`.
- `openShop` : côté client, à l'ouverture de la boutique du PNJ.

Les récompenses déjà données (`giveXp`, `giveItem`, `reputation`) sont inscrites dans le profil, champ
`dialogueRewarded` (profil v9, voir `docs/profil_joueur.md`). Une reconnexion ne peut donc pas les redonner.
Le serveur ne garde plus aucune mémoire de récompense par joueur. Si le profil n'est pas chargé, la récompense
est refusée (rien n'est donné ni inscrit).

Point à traiter avant d'activer le drapeau : `giveItem` et `reputation` sont inscrits comme accordés dès le
passage, alors que `applyEffects` ne les applique pas encore (ils sont seulement journalisés). Une fois inscrit,
un tel gain ne sera plus jamais redonné. Il faut donc brancher ces deux effets avant d'activer le drapeau.

## 5. Contexte des conditions

Par défaut, `DialogueService` ne fournit que `level` (`ProgressionService.levelOf`) et `items`
(`data.materials`). Les conditions `quest:`, `reputation:` et `flag:` des arbres livrés restent donc fausses,
et seule la sortie de secours est proposée pour les réponses qui les exigent.

Pour que ces conditions fonctionnent, passer `contextOf` au démarrage (voir section 6) :

- `quests` : état de la quête principale (`MainQuest`) pour chaque identifiant `prologue_*`, etc.
- `reputation` : points par ville, lus depuis le profil.
- `flags` : drapeaux posés (`indice_*`, `cherche_fer_brut`, etc.), à stocker dans le profil.

## 6. Lignes de branchement (à poser par l'orchestrateur)

**a) `src/shared/data/ServerConfig.lua`**, dans `features`, après la ligne `social = false, ...` :
```lua
		dialogue = false, -- conversations à embranchements : à valider en Studio
```

**b) `src/shared/data/RemoteDefinitionsExtra.lua`**, dans la table `builders`, après `require("./remotes/Cinematics") :: any,` :
```lua
	require("./remotes/Dialogue") :: any,
```

**c) `src/server/init.server.lua`**, après le bloc `startFeature("cinematics", "CinematicService", ...)` :
```lua
startFeature("dialogue", "DialogueService", function()
	local DialogueService = require(script.services.DialogueService)
	return {
		start = function()
			DialogueService.start({ positionOf = NpcService.positionOf })
		end,
	}
end)
```
`startFeature` appelle `loader().start()` sans argument ; le wrapper ci-dessus fournit donc les options.
`NpcService` est déjà requis en haut du fichier (ligne 46).

**d) `src/server/services/NpcService.lua`**, juste avant `return NpcService` (ligne ~844) :
```lua
NpcService.positionOf = positionOf
```
`positionOf` est la fonction locale existante (ligne ~81) : aucune logique n'est dupliquée. Ce changement
est un ajout ; aucune signature existante ne change.

**e) `src/client/init.client.lua`**, dans les `startOptional`, après le bloc `startOptional("quests", ...)` :
```lua
	startOptional("dialogue", "DialogueController", function()
		return require(script.controllers.DialogueController)
	end)
```

**f) `src/client/ui/DialoguePanel.lua`** (à faire avec la fonctionnalité activée, pas avant) :
- Ajouter `local DialogueController = require(script.Parent.Parent.controllers.DialogueController)`.
- Remplacer, ligne ~235, `request("NpcTalk", view.npcId, choice.next)` par `DialogueController.choose(choice.index)`
  pour les PNJ présents dans `DialogueTrees`, et lire `view.options` (champs `index`, `text`, `exit`) au lieu de
  `view.choices`.
- À l'ouverture, pour ces PNJ, appeler `DialogueController.open(npcId)` puis s'abonner à `onNode`. La réponse
  `DialogueNode` remplit la page 1 (`speaker`, `text`) et la page 2 (`options`).
- À la fermeture du panneau, appeler `DialogueController.forget()`.
- Les autres PNJ gardent `NpcTalk` (ils n'ont pas d'arbre dans `DialogueTrees`).

Ordre conseillé : (b), (a) et (c)-(e) ensemble ; (d) avant (c) ; (f) en dernier, une fois le drapeau activé en Studio.

## 7. Limites

- Aucun test en Studio : le panneau, la distance réelle, les remotes et la cadence restent à valider.
- Contexte partiel (section 5) : sans `contextOf`, la plupart des réponses conditionnées ne sont pas proposées.
- Effets non branchés (section 4) : une réponse qui donne un objet ou une réputation ne fait rien côté serveur
  tant que `applyEffects` n'est pas complété.
- Deux systèmes coexistent pour les dix PNJ : l'ancien `NpcTalk` (nœuds écrits dans `NpcData`) et le nouveau
  `DialogueOpen`. Le panneau doit choisir l'un ou l'autre par PNJ ; le mélange n'est pas prévu.
- `hasItem` ne consomme rien (limite déjà signalée dans `docs/pnj_vie_dialogues.md`).
