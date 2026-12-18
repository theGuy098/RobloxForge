# Rapport W6_T1_pnj_vie : dialogues à embranchements, emplois du temps des PNJ, journal de lore

Suggestions #54, #56, #58. Branche `phase-0/setup`.

## 1. Fichiers créés (aucun fichier existant modifié)

- `src/shared/logic/DialogueTree.lua` : arbres de dialogue (module pur).
- `src/shared/data/DialogueTrees.lua` : dix arbres pour des PNJ réels de `NpcData`.
- `tests/DialogueTree.spec.lua` : 53 tests, dont la validation de tous les arbres livrés.
- `src/shared/logic/NpcSchedule.lua` : emplois du temps, transitions, boutiques (module pur).
- `src/shared/data/NpcScheduleData.lua` : six rôles, quatre phases chacun.
- `tests/NpcSchedule.spec.lua` : 24 tests.
- `src/shared/logic/LoreJournal.lua` : journal de lore, bestiaire généré, sérialisation (module pur).
- `tests/LoreJournal.spec.lua` : 35 tests.
- `docs/pnj_vie_dialogues.md` : format, API, arbres livrés, intégration, limites.
- `docs/rapports_agents/W6_T1_pnj_vie.md` : ce rapport.

## 2. Comportement

- **DialogueTree** : conditions textuelles (`level>=`, `quest:<id>=état`, `reputation:<ville>>=rang`,
  `hasItem`, `flag`), effets déclaratifs renvoyés sans être exécutés (`giveXp`, `giveItem`, `setFlag`,
  `reputation`, `startQuest`, `openShop`). `validate` détecte les nœuds inaccessibles, cibles absentes,
  cycles sans sortie, textes de plus de 160 caractères, plus de 5 réponses, effets et conditions mal formés.
  Une sortie est toujours proposée (« Au revoir. », index 0) si aucune réponse de sortie n'est accessible.
- **Arbres livrés** (dix PNJ réels) : Maître Halvard, Forgeron Dagur, Marchand Lisk, Sergent Ulric,
  Colporteur Brenn, Chasseuse Rédan, Haut Enclumier Garrick Sol, Maître des Halles Paolo Reis,
  Batelière Isaure, Maréchale Thessa. Tests : entre 6 et 14 nœuds, au moins deux embranchements aux
  conséquences distinctes, identifiants de quêtes, villes, objets, PNJ et noms de locuteurs vérifiés contre les données.
- **NpcSchedule** : six rôles (forgeron, marchand, garde, aubergiste, villageois, fermier), quatre phases
  (bornes de `DayNight.phase`), lieux `home`/`work`/`market`/`tavern`/`patrol`/`sleep`. Décalage ±15 min
  tiré de l'identifiant (`Seeded`). Transition de 10 minutes (`blendFrom`, `blendT` de 0 à 1 par courbe de
  Hermite). `shopOpen` : fermé la nuit, sauf aubergiste et garde.
- **LoreJournal** : bestiaire généré depuis `Bestiary` (`name`, `habitat` = nom de zone, `note` construite
  uniquement avec des champs existants). Déblocage, progression par catégorie, recherche sans fuite
  (seules les entrées débloquées sont cherchées), tri, normalisation des accents. Sérialisation en bitset
  (`L1:` + six entrées par caractère), relecture avec contrôle des erreurs.

Écarts avec la spécification, volontaires :

- `DialogueTree.start(tree)` ne prend pas de contexte : il n'en a pas besoin.
- `LoreJournal.unlock`, `entriesFor` et `serialize` reçoivent le `catalog` en paramètre, pour rester purs
  (pas d'état global caché).
- Le bestiaire ne définit pas de « rôle » : `habitat` est le nom de la zone (`Bestiary.zones[i].name`).

## 3. Lignes de branchement à faire par l'orchestrateur

Rien de ce qui précède n'est appelé par le jeu. Les fichiers suivants ne sont pas les miens ; je n'y ai rien écrit.

**a) `src/server/services/NpcService.lua`**, après la ligne `local Dialogue = require(Shared.logic.Dialogue)` :
```lua
local DayNight = require(Shared.logic.DayNight)
local DialogueTree = require(Shared.logic.DialogueTree)
local DialogueTrees = require(Shared.data.DialogueTrees)
local NpcSchedule = require(Shared.logic.NpcSchedule)
```
Puis, dans la fonction `onTalk` (ligne ~342), remplacer la lecture de `nodeId` par l'index de réponse
(l'état de conversation par joueur reste à créer : `DialogueTree.start` puis `DialogueTree.choose`).

**b) `src/shared/data/RemoteDefinitions.lua`**, juste après le bloc `name = "NpcTalk"` (lignes ~189-194) :
```lua
		{
			name = "NpcChoose",
			kind = "function",
			args = { npcValidator, validators.integer(0, 5) },
			rate = { capacity = 10, refill = 5 },
		},
```
(`validators.integer(min, max)` existe dans `Validators.lua`. 5 = `DialogueTree.MAX_CHOICES`, 0 = sortie de secours.)

**c) `src/server/services/NpcService.lua`**, handler à déclarer avec les autres (vers la ligne 786) :
```lua
	RemoteService.on("NpcChoose", onChoose)
```

**d) `src/client/ui/DialoguePanel.lua`**, ligne 235 (`request("NpcTalk", view.npcId, choice.next)`) : envoyer
`request("NpcChoose", view.npcId, choice.index)` au lieu de l'identifiant de nœud, et lire `view.options`
(champs `index`, `text`, `exit`) à la place de `view.choices`. Cette bascule doit se faire avec (c) et (b).

**e) Correspondance des rôles** : `NpcData` utilise `habitant`, `donneur`, `marchand`, `passeur`, alors que
`NpcSchedule` attend `forgeron`, `marchand`, `garde`, `aubergiste`, `villageois`, `fermier`. Une table de
correspondance est à décider dans `NpcService` (par exemple `habitant` vers `villageois`, `donneur` vers
`garde`, `marchand` vers `marchand`, `passeur` vers `fermier`, et le forgeron et l'habitant-forge vers `forgeron`).
Je ne l'ai pas inventée : c'est une décision de conception.

## 4. Résultats des commandes

- `lune run tools/lune/run_tests DialogueTree` : **53 passés, 0 échoué**.
- `lune run tools/lune/run_tests NpcSchedule` : **24 passés, 0 échoué**.
- `lune run tools/lune/run_tests LoreJournal` : **35 passés, 0 échoué**.
- `stylua` : formatage appliqué, `--check` OK sur mes huit fichiers.
- `selene` : 0 erreur, 0 avertissement sur mes huit fichiers.
- `luau-lsp analyze` : 0 erreur de type dans mes fichiers de logique et de données. Il reste des
  `UnknownGlobal` pour `describe`, `it` et `expect` dans mes trois specs. C'est exactement le même message
  que dans les specs existantes (`tests/Npc.spec.lua`) : ces globales de test ne sont pas déclarées dans
  `tools/luau/globalTypes.d.luau`, fichier que je ne possède pas.

Remarque sur le typage des données : `DialogueTrees.lua` déclare `Choice.effects` et `Node.onEnter`
comme `{ any }?`. Luau unifie sinon les éléments d'une même liste d'effets, de formes différentes, et
signale une erreur. La forme des effets est vérifiée à l'exécution par `DialogueTree.validate` (test
« valide chaque arbre livré »), comme les autres tables de données du dépôt.

Pour la même raison, trois réponses qui avaient deux effets de formes différentes ne gardent qu'un effet
chacune. Les branches restent distinctes (réputation, drapeau, objet, expérience) sur l'ensemble de chaque arbre.

## 5. Limites, points fragiles, à valider en Studio

- Aucun test en Studio : le panneau, les transitions visibles et l'ouverture des boutiques restent à vérifier.
- `hasItem` ne consomme rien : une réponse qui « rend » un objet (par exemple les lingots de la forge
  d'Auréval) ne retire pas l'objet. Le serveur doit gérer ce retrait s'il est voulu.
- `startQuest` ne vérifie pas l'ordre du prologue : `MainQuest` reste l'arbitre côté serveur.
- Les emplois du temps sont par rôle : seul le décalage de ±15 minutes distingue deux PNJ du même rôle.
- `NpcSchedule` ne doit pas être branché tel quel avant la table de correspondance des rôles (point 3e).
- Les textes des arbres sont en français, à relire pour le ton du jeu avant publication.
- Le fichier `sourcemap.json` a été régénéré à la racine pour l'analyse de types ; il n'est pas suivi
  dans ma liste de fichiers et n'est pas commité.

## Réponse à l'orchestrateur

Chemin du rapport : `/home/user/RobloxForge/docs/rapports_agents/W6_T1_pnj_vie.md`. Statut : OK.
Tests : 53 (DialogueTree), 24 (NpcSchedule), 35 (LoreJournal), soit 112 au total, aucun échec.
