# Rapport W11_T4_dialogue : conversations à embranchements, service serveur et client

Branche `phase-0/setup`. Aucun démarrage automatique : la fonctionnalité reste désactivée tant que les lignes
de la section 3 ne sont pas posées et que `ServerConfig.features.dialogue` reste à `false`.

## 1. Fichiers créés (aucun fichier existant modifié)

- `src/shared/logic/DialogueFlow.lua` : sessions par joueur (module pur).
- `tests/DialogueFlow.spec.lua` : 26 tests.
- `src/shared/data/remotes/Dialogue.lua` : remotes `DialogueOpen`, `DialogueChoose`, `DialogueNode`.
- `src/server/services/DialogueService.lua` : service serveur.
- `src/client/controllers/DialogueController.lua` : contrôleur client.
- `docs/dialogues_integration.md` : protocole, règles, effets, lignes de branchement, limites.
- `docs/rapports_agents/W11_T4_dialogue.md` : ce rapport.

Modules réutilisés sans modification : `shared/logic/DialogueTree.lua`, `shared/data/DialogueTrees.lua`
(dix PNJ), `server/remotes/RemoteService.lua`, `client/controllers/RemoteClient.lua`.

## 2. Comportement

- **DialogueFlow** : une session par joueur, avec le PNJ, le nœud courant et l'instant de dernière activité.
  - `open` : refuse un arbre invalide, une horloge invalide, ou un joueur hors de portée (22 studs, distance
    3D, comparaison des carrés). Une conversation précédente du joueur est remplacée.
  - `choose` : refuse un index non entier ou hors de 0 à 5, un choix non proposé (session intacte, délai non
    renouvelé), une session absente ou expirée (120 s), un joueur qui s'est éloigné. Une réponse sans suite
    termine la conversation et renvoie ses effets.
  - `close`, `npcOf`, `sweep` (retrait des sessions expirées), `isExpired`, `inRange`.
  - Les effets sont renvoyés comme données ; le module n'en déclenche aucun.
- **DialogueService** : `DialogueOpen` et `DialogueChoose` (événements client), `DialogueNode` (événement serveur)
  portant uniquement le nœud courant et ses réponses accessibles (`index`, `text`, `exit`). Position du PNJ
  et contexte joueur injectés par `start(options)`. Sans position de PNJ, l'ouverture est refusée (refus fermé).
  Effet `giveXp` appliqué via `ProgressionService.grant` sous `pcall` ; les autres effets sont journalisés
  (`dialogue_effect_deferred`) sans être appliqués. Session retirée à la déconnexion, et nettoyage toutes
  les 30 secondes.
- **DialogueController** : `start` écoute `DialogueNode`. `open(npcId)` n'accepte que les PNJ de
  `DialogueTrees`. `choose(index)` vérifie le type, les bornes, la présence de l'index dans le nœud affiché, et
  une cadence minimale de 0,25 s. `getNode`, `lastReason`, `onNode` (retourne la fonction de désabonnement),
  `forget`. Une erreur dans un écouteur est isolée.
- **Remotes** : `DialogueOpen` (`oneOf` sur les PNJ livrés, 4 en rafale, 1 par seconde), `DialogueChoose`
  (`integer(0, 5)`, 8 en rafale, 4 par seconde), `DialogueNode` (serveur vers client).

## 3. Lignes de branchement à faire par l'orchestrateur

Détail complet avec contexte dans `docs/dialogues_integration.md`, section 6.

a) `src/shared/data/ServerConfig.lua`, dans `features`, après `social = false, ...` :
```lua
		dialogue = false, -- conversations à embranchements : à valider en Studio
```

b) `src/shared/data/RemoteDefinitionsExtra.lua`, dans `builders`, après `require("./remotes/Cinematics") :: any,` :
```lua
	require("./remotes/Dialogue") :: any,
```

c) `src/server/services/NpcService.lua`, juste avant `return NpcService` (ligne ~844) :
```lua
NpcService.positionOf = positionOf
```

d) `src/server/init.server.lua`, après le bloc `startFeature("cinematics", "CinematicService", ...)` :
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

e) `src/client/init.client.lua`, dans les `startOptional`, après le bloc `startOptional("quests", ...)` :
```lua
	startOptional("dialogue", "DialogueController", function()
		return require(script.controllers.DialogueController)
	end)
```

f) `src/client/ui/DialoguePanel.lua`, à faire seulement une fois le drapeau activé en Studio : ligne ~235,
remplacer `request("NpcTalk", view.npcId, choice.next)` par `DialogueController.choose(choice.index)` pour les
PNJ de `DialogueTrees`, lire `view.options` au lieu de `view.choices`, appeler `DialogueController.open(npcId)`
à l'ouverture et `DialogueController.forget()` à la fermeture. Les autres PNJ restent sur `NpcTalk`.

Ordre conseillé : (b), (c) avant (d), (a), (d) et (e) ensemble ; (f) en dernier.

## 4. Résultats des commandes

- `lune run tools/lune/run_tests DialogueFlow` : **26 passés, 0 échoué**.
- `stylua --check` sur mes cinq fichiers Luau et le spec : OK.
- `selene` sur les mêmes fichiers : 0 erreur, 0 avertissement.
- `luau-lsp analyze` sur mes quatre modules : 0 erreur de type. Dans le spec, seuls des `UnknownGlobal` pour
  `describe`, `it` et `expect`, comme dans les autres specs du dépôt.
- `rojo sourcemap` régénéré à la racine pour l'analyse (fichier non suivi, non commité).

## 5. Limites, points fragiles, à valider en Studio

- Aucun test en Studio : remotes, cadence, distance réelle et panneau restent à vérifier.
- **Contexte partiel** : par défaut, seuls `level` et `items` (matériaux) sont fournis. Les conditions
  `quest:`, `reputation:` et `flag:` des dix arbres restent fausses sans `contextOf`. Il faut lire la quête
  principale, la réputation et les drapeaux depuis le profil : ni `DataService` ni `MainQuest` ne l'exposent
  encore de façon directe dans ce service.
- **Effets non appliqués** : `giveItem`, `setFlag`, `reputation`, `startQuest`, `openShop`. Points d'accroche
  décrits dans `docs/dialogues_integration.md`, section 4.
- **Position du PNJ** : `positionOf` doit être exposé par `NpcService` (ligne c). Sans cela, aucune conversation
  ne s'ouvre. Le décalage de la ronde est pris en compte puisque la fonction est la même.
- **Portée** : 22 studs, égal à `CLOSE_DISTANCE` du panneau. À aligner sur `NpcData.promptDistance` si le jeu
  retient une autre portée.
- **Deux systèmes coexistent** pour les dix PNJ (`NpcTalk` et `DialogueOpen`). Le panneau doit choisir l'un
  ou l'autre par PNJ.
- `hasItem` ne consomme rien (limite déjà signalée dans `docs/pnj_vie_dialogues.md`).
- Le test de distance utilise la position du personnage (`HumanoidRootPart`) et la position du PNJ, toutes
  deux en 3D : une pente ou une marche de plus de 22 studs de différence de hauteur coupe la conversation.

## Réponse à l'orchestrateur

Rapport : `/home/user/RobloxForge/docs/rapports_agents/W11_T4_dialogue.md`. Statut : OK (fonctionnalité
non branchée, drapeau à `false`). Tests : 26 (DialogueFlow), aucun échec.
