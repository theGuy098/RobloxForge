# Intégration du tutoriel et de la quête principale (W10_T1)

Complète `docs/tutoriel_et_quete_principale.md` (logique pure) : ce document décrit la couche serveur, le
client et ce qui reste à brancher. Rien n'est encore branché dans `init.server.lua` ni `init.client.lua`.

## 1. Fichiers

| Fichier | Rôle |
|---|---|
| `src/shared/logic/QuestFlow.lua` | Pur : route un événement vers le tutoriel ou l'intrigue, calcule récompenses et messages, sauvegarde, journal, vue client |
| `src/shared/data/remotes/Quests.lua` | Remotes `QuestState`, `TutorialSkip`, `QuestTrack` (builder pour `RemoteDefinitionsExtra`) |
| `src/server/services/TutorialService.lua` | Cache des machines `TutorialPlan` par joueur, écriture de `data.tutorial` |
| `src/server/services/QuestService.lua` | Entrée unique `notify`, récompenses, journal, remotes, heartbeat des indices |
| `src/client/controllers/QuestController.lua` | Écoute `QuestState`, dernier état, abonnés ; envoie `TutorialSkip` et `QuestTrack` ; sans UI |
| `tests/QuestFlow.spec.lua` | 31 tests |

## 2. Remotes

| Nom | Type | Arguments validés | Rôle |
|---|---|---|---|
| `QuestState` | serverEvent | aucun | État compact : tutoriel, quête principale, ligne suivie, messages, **journal** (`journal`, ≤ 50 quêtes) et **quête suivie** (`trackedId`) |
| `TutorialSkip` | event | `oneOf {"step","tutorial"}` | Passe l'étape (refusée avant le délai) ou tout le tutoriel |
| `QuestTrack` | event | chaîne 0 à 64 caractères | Suit une quête du journal ; chaîne vide = ne plus suivre |

Le client ne peut jamais valider une étape : aucun remote ne le permet.

### Contenu de `QuestState` (W12_T2)

| Champ | Contenu | Borne |
|---|---|---|
| `journal` | liste de quêtes `{ id, source, title, level, status, label?, count?, required?, period? }`, triée comme `QuestJournal` (quête suivie d'abord) | ≤ 50 quêtes, titres et libellés ≤ 80 caractères |
| `trackedId` | identifiant de la quête suivie ; absent si rien n'est suivi ou si la quête n'est pas dans `journal` | — |

Le nettoyage est fait par `QuestFlow.compactJournal` (logique pure) : une quête sans identifiant, sans titre
ou au statut inconnu est écartée, une chaîne UTF-8 invalide aussi. Un client qui reçoit un état sans `journal`
(ancien serveur) affiche une liste vide : `QuestController.getJournal()` et `getTrackedId()` ne lèvent jamais d'erreur.

Côté client, `QuestController.getJournal()` renvoie la liste reçue et `QuestController.getTrackedId()` l'identifiant
suivi. `QuestViewModel.entriesFromState` lit déjà `journal` et retombe sur la quête principale si le champ manque.

## 3. Événements à émettre (côté serveur)

`QuestService.notify(player, eventName, payload)` est la seule entrée. Elle renvoie `true` si l'événement
est accepté. La charge utile accepte `target` (identifiant, 64 caractères max), `item` (idem), `amount`
(entier 1 à 1000), `level` (entier 1 à 9999). Une charge mal formée est refusée et journalisée.

Les noms ne se chevauchent pas : un même geste qui compte pour le tutoriel et pour l'intrigue envoie
deux événements distincts.

| Nom | Quand | Charge utile | Émetteur suggéré |
|---|---|---|---|
| `moved` | le personnage se déplace | aucune | détection serveur (variation de position du `HumanoidRootPart`) |
| `attacked` | attaque de base déclenchée | aucune | `CombatActionService` |
| `dodged` | esquive exécutée | aucune | `CombatActionService` |
| `skillUsed` | compétence lancée | aucune | `SkillService` |
| `gathered` | récolte achevée | aucune | `GatherService` |
| `gather` | récolte achevée (intrigue) | `{ target = matériau, amount = quantité }` | `GatherService` |
| `lootPicked` | butin ramassé | aucune | `ChestService` / `LootService` |
| `npcTalked` | conversation ouverte | `{ target = id du PNJ }` | `NpcService` |
| `talk` | conversation ouverte (intrigue) | `{ target = id du PNJ }` | `NpcService` |
| `deliver` | remise de matériau | `{ target = id du PNJ, item = matériau, amount }` | `NpcService` (débit de l'inventaire) |
| `crafted` | fabrication achevée | aucune | `CraftingService` |
| `craft` | fabrication achevée (intrigue) | `{ target = id de l'objet, amount }` | `CraftingService` |
| `potionUsed` | potion consommée | aucune | service qui consomme les potions (à localiser) |
| `zoneEntered:<id>` | entrée dans un lieu | aucune | `NpcService` (`placeReached`), seul émetteur |
| `reach` | arrivée dans un lieu (intrigue) | `{ target = id du lieu }` | même émetteur que `zoneEntered` |
| `kill` | créature abattue (intrigue) | `{ target = id de zone ou de boss }` (1 par défaut) | `CombatService` à la mort d'un monstre |
| `level` | niveau atteint (intrigue) | `{ level = nouveau niveau }` | appelant de `ProgressionService.grant` (voir §6) |
| `itemEquipped` | objet équipé | aucune | service d'équipement (à localiser) |

Événements **client seulement**, à ne pas émettre depuis le serveur sans source fiable :
`cameraMoved`, `inventoryOpened`, `mapOpened`. Voir §6.

## 4. Branchement (à faire par l'orchestrateur)

1. `src/shared/data/RemoteDefinitionsExtra.lua`, dans la table `builders`, après la ligne de `Social` :
   `require("./remotes/Quests") :: any,`
2. `src/shared/data/ServerConfig.lua`, dans `features` : `quests = true,` (à valider en Studio avant activation).
3. `src/server/init.server.lua`, après `RemoteService.start(...)` et les `startFeature` existants :
   ```lua
   startFeature("quests", "QuestService", function()
   	return require(script.services.QuestService)
   end)
   ```
4. `src/client/init.client.lua`, avec les autres `startOptional` :
   ```lua
   startOptional("quests", "QuestController", function()
   	return require(script.controllers.QuestController)
   end)
   ```
5. Appels `QuestService.notify` à ajouter dans les services listés au §3 (une ligne par événement).

## 5. Récompenses

- XP et écus : `ProgressionService.grant`.
- Matériaux : `ForgeService.addMaterial`. Tous les identifiants utilisés existent dans `MaterialData`.
- Consommables (`potion_soin` x2 à l'étape « Parler à un habitant ») : **pas d'API d'attribution**.
  Ils sont journalisés (`reward_pending`) et ne sont pas accordés. Une API est à créer dans un service
  d'inventaire.

## 6. Points fragiles et limites

- **Cycle à éviter** : `QuestService` dépend de `ProgressionService`. Ne jamais appeler `notify` depuis
  `ProgressionService` : il faut émettre `level` depuis l'appelant de `grant`, sinon la requête se bouclerait.
- **Événements client non couverts** : `cameraMoved`, `inventoryOpened` et `mapOpened` ne sont relayés par
  aucun remote de la liste demandée. Une étape du tutoriel en dépend (« Regarder autour de soi »,
  « Ouvrir l'inventaire », « Ouvrir la carte »). Il faut un remote dédié, validé par liste fermée et
  cadencé, dont la plausibilité est contrôlée côté serveur. Sans lui, ces trois étapes restent en attente
  (la passerelle « passer » après 180 s les débloque).
- **Niveau de l'intrigue** : `mainQuest.level` n'est pas sauvegardé ; il est lu dans `data.level` à chaque
  événement. Le schéma n'a pas de champ dédié.
- **Journal** : seules les quêtes du prologue (`MainQuestData`) y figurent. Les quêtes secondaires et
  périodiques ne sont pas encore reliées. L'intrigue en chapitres (`StoryChapters`) n'est pas branchée.
- **Délais** : la machine de tutoriel est gardée en mémoire ; après une reprise de session, le délai
  d'indice repart de zéro (comportement voulu par `TutorialPlan`).
- **Heartbeat** : toutes les 5 s, le serveur pousse le client seulement quand le palier d'indice change.
- **Non testé en Studio** : les remotes, les services et le contrôleur ne sont vérifiés que par analyse
  statique (stylua, selene, luau-lsp). Seule la logique pure est exécutée sous Lune.
