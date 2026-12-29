# Fiche lot 26 : histoire et quêtes, habitants

Périmètre : 20 fichiers du lot 26 (source : `docs/analyse/REGISTRE.csv`, lignes 686 à 705, préfixe `26 histoire et quetes`). Rédigée en lecture seule : aucune commande, aucun test, aucun fichier modifié hors de cette fiche.

Légende : **vu** = ligne lue dans le fichier, cité fichier:ligne ; **supposé** = non prouvé ici.

## 0. Avancement de la fiche

Fichiers lus en entier à ce stade : `NpcValDAubeService.lua`, `OuvertureService.lua`, `RiftService.lua`, `TutorialService.lua`, `StoryService.lua`, `QuestService.lua`. Hors lot, lus pour vérifier un appel ou un drapeau : `src/shared/data/ServerConfig.lua` (l.80-115 et l.236-253), `src/server/init.server.lua` (l.120-155), `src/server/services/GameEvents.lua` (grep). Restent à lire : voir §7.

## 1. Une ligne par fichier (partie lue)

### Serveur (6 lus sur 10)
| Fichier | Ce qu'il fait vraiment | Appelé par | État |
|---|---|---|---|
| `src/server/services/NpcValDAubeService.lua` | Pose les 43 habitants du Val d'Aube dans `Workspace.Carte.ValDAube` (l.85-107 `open`), en passant par `NpcService.addPeople` (l.101) et `NpcService.openValDAube` (l.105). Une voix par habitant, première réplique seulement (l.60). En-tête l.6 : « NON VÉRIFIÉ EN STUDIO ». | personne : aucun `require` hors du fichier (grep `NpcValDAubeService` dans `src`) | DORMANT, jamais ouvert |
| `src/server/services/OuvertureService.lua` | Ouverture côté serveur : choisit la session (`open` l.227), protège le joueur (`ForceField` `OuvertureGarde` l.130-138), le déplace (`bring` l.149), écrit le ruban et la fin (`finish` l.174, champ `storyFlags.lanterne` l.180), relaie les gestes `OuvertureGeste` (l.315). Démarrage : `start` l.312. | personne : aucun appel `OuvertureService` dans `init.server.lua` ni ailleurs (grep) | DORMANT, drapeau absent |
| `src/server/services/RiftService.lua` | La Fêlure : boucle toutes les 2 s (l.95-103) qui pousse `WorldNews` avec la phase, récolte d'éclat `RiftHarvest` (l.90, `harvest` l.27-54), contrôle de portée `RiftData.REACH` (l.38). `start(injected)` ne fait rien sans dépendances (l.86-87). | personne : `ServerConfig.lua:88-89` dit « pas encore branché », drapeau `rifts = false` (l.89) et non lu par ce fichier | DORMANT, drapeau `rifts` éteint |
| `src/server/services/TutorialService.lua` | Garde une machine `TutorialPlan` par joueur (`planOf` l.23-31, `peek` l.34, `forget` l.43-45) et recopie l'état dans `data.tutorial` (`commit` l.39-41). Ne décide ni récompense ni remote. | `QuestService.lua:25` (importé), appelé par `QuestService` l.103, 299, 639, 645, 744, 834 | EN LIGNE (via QuestService, drapeau `quests` actif dans le profil `val_daube`) |
| `src/server/services/StoryService.lua` | L'histoire côté serveur : `start` l.447-500 vérifie les drapeaux (`missing` l.432-445), place les personnages (`people` l.406-429), branche `NpcService.setOpener` (l.466), `DialogueService.setStoryContext` (l.467), `QuestService.useStory` (l.472), écoute `StoryInteract` (l.482). `progress` l.198-221 applique un fait, verse la récompense (`QuestService.reward` l.211), pousse l'affichage. Points de geste validés côté serveur : `onInteract` l.290-322, distance `radius + TOLERANCE` (l.304), hauteur (l.305). | `init.server.lua:145-146` (`startFeature("story", ...)`), appelé aussi par `GameEvents.lua:33` | EN LIGNE (profil `val_daube` lu l.248 contient `story`) |
| `src/server/services/QuestService.lua` | Entrée unique des faits d'avancement : `notify` l.568-599 (passe par `QuestFlow.apply`, écrit `commit`, verse `grantReward` l.314-342, pousse `pushState` l.502-524). `receive` l.602, `useStory` l.608, `reward` l.613, `refresh` l.626. Tutoriel : `onTutorialSkip` l.634, `onTutorialSignal` l.657 (trois gestes client seulement, l.652-656). Surveillance : `watchPlayer` l.764-803 (niveau, déplacement de 6 studs l.57). Prologue désactivé si l'histoire est allumée : `storyOn` l.43, gardes l.530, 573, 674. | `init.server.lua:133-135` (`startFeature("quests", ...)`) ; `GameEvents.lua:32, 173` ; `StoryService.lua:33, 211, 217, 351, 472` ; `NpcService` (`setStoryProvider` l.825, `setGuidedRule` l.823) | EN LIGNE |

### Données (9 lues en entier, 1 partielle)
| Fichier | Ce qu'il fait vraiment | Appelé par | État |
|---|---|---|---|
| `src/shared/data/CielFenduData.lua` | Réglages de la fêlure d'or du ciel : rayon 2500 (l.31), paliers `tres_bas`→`haut` (l.34-39), tracé `trace` (l.41-51), couleurs et heures (l.72-88). Commentaire l.5-11 : choix « Beams » retenu après comparaison. | `CielFenduService` (`OuvertureService.lua:20`), `CielFenduController` (dit l.3) | DORMANT (le ciel fendu dépend de la scène d'ouverture, non branchée) |
| `src/shared/data/CielFenduTrace.lua` | GÉNÉRÉ (l.2) : tracé en « x,z » à 9000 studs d'altitude, un tronc (l.7) et 8 branches (l.9-16). | `CielFenduData` (commentaire l.2) | DORMANT, comme ci-dessus |
| `src/shared/data/CinematicData.lua` | 4 survols de villes (`town`, l.66-84, `aureval`, `cruxmont`, `vigile_sur_neige`, `cantelame`) et 12 présentations de boss (`boss`, l.88-105, l.114-129). Règles communes l.46-54. | `CinematicPlan` et `CinematicPlayer` (dits l.3-5, hors lot) | INCOMPLET : déclencheurs non branchés (`enterTown:<id>`, `bossAggro:<id>`, l.10-11, « non branchés pour l'instant ») |
| `src/shared/data/IntroScript.lua` | Accueil de Gélatin : 9 répliques (l.13-51), prises de vue pour 4 d'entre elles, durée calculée (l.60-67). | hors lot (`intro_line_*` cités dans les clés, non cherché ici) | supposé : à brancher, non vérifié |
| `src/shared/data/MainQuestData.lua` | Prologue : 8 quêtes du continent (l.40-228, `prologue_port` à `prologue_aureval`). Variantes du monde local (l.237-314). Quêtes propres à la place insérées après `prologue_sylve` et `prologue_aureval` (l.324-457, `rives_marcheurs`, `rives_cloche`, `rives_commande`, `rives_conseil`, `rives_crabe_roi`). `forWorld` l.470-517 recâble le chaînage. | `QuestService.lua:88-91` (`mainData`), `QuestService.lua:276, 440, 534` ; `ServerConfig` non concerné | EN LIGNE sur la place (le prologue reste la chaîne utilisée quand `storyOn` est faux) ; **doublon** avec l'histoire (`RecitComplet`) |
| `src/shared/data/NpcConversations.lua` | Scènes à deux : 3 villes, 3 scènes chacune (l.29-45), rythme et portée (l.13-19), clés `conv_<préfixe>_<scène>_<échange>_<réplique>` (l.48-55). | hors lot (`shared/logic/npc/Conversations.lua`, dit l.6) | supposé : à vérifier côté logique |
| `src/shared/data/NpcScheduleData.lua` | Emplois du temps : 6 rôles (`forgeron`, `marchand`, `garde`, `aubergiste`, `villageois`, `fermier`) découpés en 4 phases, chaque phase en tronçons (l.23-162). Variation ±15 min (l.16). | `NpcService` / `NpcSchedule` (hors lot) ; rôles référencés par `NpcHabitantsLocaux` (`schedule =`) | EN LIGNE (données) ; `aubergiste` n'est référencé par aucun habitant listé (`NpcHabitantsLocaux`, grep) |
| `src/shared/data/NpcHabitantsLocaux.lua` | Habitants du monde local : Anse-aux-Mouettes (l.41-228), Port-de-Mareval (l.229-403), Brèchemoulin (l.404-565). Scènes et rôles par habitant. `indoors` (l.570). | `NpcData.lua:18, 727-760` | EN LIGNE via `NpcData` |
| `src/shared/data/NpcData.lua` | PNJ écrits à la main : un par rôle et par lieu (`places`, l.70-311 ; boucle l.642-666), 3 lieux de départ avec marchand (l.316-359), PNJ de départ avec service ou forge (l.379-544), habitants du monde local (l.727-760). Réglages : invites (l.593-598), streaming (l.601-607), voyage (l.614-618). | `NpcService`, `QuestService`, `StoryService`, `NpcValDAubeService` (hors lot ou vu §1) | EN LIGNE |
| `src/shared/data/NpcModules.lua` | GÉNÉRÉ-remplacé (l.2 : « remplacé par art/blender/npc_modules.py ») : gabarits de corps (l.14-23), teints, tenues. Lu jusqu'à l.40 seulement. | non vérifié | DÉPASSÉ (à confirmer : le commentaire dit « remplacé », le fichier est toujours chargé ? non vérifié) |

## 2. Comment ça marche ensemble (vu)

**Geste du joueur jusqu'au progrès, avec l'histoire allumée (profil `val_daube`, `ServerConfig.lua:238-249`, drapeaux `quests`, `dialogue`, `story`, `guide`) :**
1. Le client envoie `StoryInteract` avec un identifiant de point (`StoryService.lua:482`), ou ouvre un dialogue avec un PNJ (`onNpcOpened` l.274, branché par `NpcService.setOpener` l.466).
2. `onInteract` (l.290) vérifie que le point est celui de l'objectif courant (`gesturePoint` l.107), la distance et la hauteur (l.304-305), puis émet un fait `GameEvents.emit` (`GESTURE_FACT` l.52-56) ou joue une scène (`playScene` l.224).
3. `GameEvents` relaie vers `StoryService.receive` (l.262) et `QuestService.notify` (`GameEvents.lua:170-173`).
4. `StoryService.progress` (l.198) appelle `StoryFlow.apply` (module hors lot), crédite les quêtes finies (`QuestService.reward`, l.211), et `QuestService.refresh` (l.217) pousse `QuestState`.
5. La sauvegarde : `data.mainQuest` est écrit par `StoryFlow` (la place de l'histoire) ; `QuestService.commit` (l.298-304) ne l'écrit pas quand `storyOn` est vrai (l.301). `data.tutorial` est écrit par `TutorialService.commit`.

**Tutoriel et quête principale du prologue (profil sans histoire)** : `QuestService.notify` (l.568) est le seul écrivain de `tutorial` et `mainQuest` (commentaire l.297-298).

**Ouverture (non branchée)** : `OuvertureService.start` ne serait jamais lancé ; la scène ne tourne pas dans Orrevane.

**Habitants du Val d'Aube (non branchés)** : `NpcValDAubeService.open` n'est appelé par personne ; si branché, il appelle `NpcService.openValDAube` (l.105), absent de cette lecture (voir §6).

## 3. État, un seul mot par système (partie lue)
- Histoire (`StoryService`) : **EN LIGNE** avec le profil `val_daube`. Drapeau `story` présent dans la liste du profil (`ServerConfig.lua:248`) ; le défaut `story = false` (l.85) est remplacé par le profil.
- Quête principale et tutoriel (`QuestService`, `TutorialService`) : **EN LIGNE**, mais en partie remplacés par l'histoire (`storyOn`, `QuestService.lua:43`) : le prologue reste **DOUBLON de l'histoire**, à trancher.
- Ouverture (`OuvertureService`) : **DORMANT**. Son commentaire dit « drapeau `features.ouverture` » (`OuvertureService.lua:7`), mais ce drapeau **n'existe pas** dans `ServerConfig.lua` (grep sans résultat). Pour le brancher, il faut créer le drapeau.
- La Fêlure (`RiftService`) : **DORMANT**. Le drapeau `rifts` existe (`ServerConfig.lua:89`, valeur `false`), mais aucun fichier ne l'utilise, et `init.server.lua` ne lance pas le service. Le commentaire de `ServerConfig.lua:88` dit « pas encore branché ».
- Habitants du Val d'Aube (`NpcValDAubeService`) : **DORMANT**. Pas de drapeau, pas de lancement. L'en-tête l.6 dit que son résultat n'est pas vérifié en Studio.

## 4. Pour brancher (sans rien faire ici)
- **Ouverture** : créer `ServerConfig.features.ouverture` (absent), l'ajouter au profil si voulu, et ajouter `startFeature("ouverture", "OuvertureService", ...)` dans `init.server.lua` **avant** `PlayerService` (la consigne `OuvertureService.lua:7`). Remote `OuvertureGeste` (l.315) et `OuvertureEtat` (l.208) à vérifier dans `src/shared/data/remotes` (hors lot, non lu). Champs de sauvegarde touchés : `storyFlags.lanterne`, `introSeen`, et le compteur de serveur `WorldStateService` (`Data.serveur.domaine`, l.186-191) qui exige le drapeau `worldState` (`ServerConfig.lua:82`, valeur `false`).
- **Rift** : passer `rifts = true`, appeler `RiftService.start({ shardPosition = ..., grant = ... })` depuis `init.server.lua` (la fonction ne démarre rien sans ces deux fonctions, l.85-87). Remote `RiftHarvest` (l.90) et message `WorldNews` (l.74) à déclarer. Dépend de `worldState`, à confirmer.
- **Habitants du Val d'Aube** : un appel `NpcValDAubeService.open()` après `NpcService` ; dépend de `Workspace.Carte.ValDAube` (`NpcValDAubeService.lua:89-90`, attente de 60 s), donc de la place (hors lot).
- **Histoire** : déjà branchée (profil `val_daube`). Attention à la dépendance d'ordre : `StoryService` doit démarrer après `QuestService` et `DialogueService`, et avant `NpcService.spawnWorld` (`StoryService.lua:8-9`). Vérifier l'ordre dans `init.server.lua` (hors lot ici, non lu en entier).

## 5. Pièges et bugs vus (fichier:ligne)
1. **Drapeau fantôme** : `OuvertureService.lua:7` cite `ServerConfig.features.ouverture`, mais la clé n'existe pas dans `ServerConfig.lua` (grep). Si on l'active par une ligne du profil, ça ne fait rien d'autre qu'un nil.
2. **`RiftService.start` silencieux** : `RiftService.lua:86-87` rend la main sans erreur si `injected` est nil ou si `start` a déjà tourné. Un oubli d'appel passe inaperçu (aucun `warn`).
3. **Identifiant d'éclat non validé dans `harvest`** : `RiftService.lua:27-35`, `shard` vient du client (`RiftHarvest`) et n'est pas vérifié comme entier ici. La validation peut être dans `Rift.claim` (hors lot, non lu).
4. **Appel de la scène sans garde** : `OuvertureService.lua:98-100` `ValDAube.setPoints(if ok then named else {})` : correct. Mais `NpcValDAubeService.lua:60` lit `voix.fr.dit[1]` sans garde : si `dit` est vide, `text` est nil (le texte n'est pas vérifié ici).
5. **Accès à un indice possiblement nul** : `StoryService.lua:337-339` (`escort`) lit `story.points[step]` puis `Lieux.position(...)`, sans test de nil, alors que `gesturePoint` (l.122-127) teste `point == nil`. Un chemin d'escorte mal écrit donnerait une erreur dans la boucle `watch`. Mitigé par `StoryFlow.validate` au démarrage (l.440-443), non lu.
6. **Nom de quête non gardé** : `StoryService.lua:166-168` lit `story.byId[change.questId].title` sans garde. Même remarque pour `StoryService.lua:179` (`now.quest.title`).
7. **Prologue et histoire en même temps** : `QuestService.lua:43` fige `storyOn` à la lecture du module. Si `story` change de valeur, les gardes `:530, :573, :674` et `commit` (l.301) ne suivent pas. Pas de bug visible tant que le profil est fixe.
8. **Double écriture de remise** : `StoryService.lua:237-259` (`deliver`) et `QuestService.lua:528-564` (`followUp`) font la même remise (retirer les matériaux, émettre `deliveryDone`). Doublon de logique, des deux côtés gardés par `storyOn` (l.530 et StoryService l'utilise seul). À trancher.
9. **Anti-triche du tutoriel** : `QuestService.lua:652-667` n'accepte que trois gestes client. Bien.
10. **Ordre de récompense** : `QuestService.lua:588-589` écrit le profil (`commit`) avant `grantReward`. Un échec de `grantReward` est journalisé (l.329-331) et ne recrédite pas : voulu, comme le dit le commentaire de `StoryService.lua:207`.
11. **Mineur** : `QuestService.lua:566-568` renvoie vers `docs/quetes_integration.md`, non lu ici.

## 6. Écarts avec le plan et le guide
- Non vérifiés : `PLAN_DIRECTEUR.md`, `GUIDE_INTERFACES_ET_JEU.md`, `08_PLAN.md` ne sont pas dans ce lot et n'ont pas été lus pour cette fiche. Écart non prouvé.
- Le commentaire `StoryService.lua:8` dit « désactivé par défaut », et le profil `val_daube` l'active : cohérent avec le choix de jalon 2 (`ServerConfig.lua:237`).
- Les habitants (`NpcValDAubeService`, 43 habitants) et l'ouverture (`OuvertureService`) sont décrits comme prêts dans leurs en-têtes (`OuvertureService.lua:2-7`, `NpcValDAubeService.lua:2-6`), mais aucun n'est lancé. Écart réel entre la documentation de code et le jeu.
- Le prologue (`MainQuestData`, `QuestFlow`) et l'histoire (`RecitComplet`, `StoryFlow`) sont deux intrigues principales. Une seule est en jeu à la fois (`storyOn`). À trancher, c'est un doublon.

## 7. Non lu ou non vérifié
- Lus en entier à ce stade : les 6 services ci-dessus.
- **Restent à lire dans le lot** : `NpcService.lua` (1393 lignes, appelé par 4 fichiers du lot), `CielFenduData.lua`, `CielFenduTrace.lua` (généré), `CinematicData.lua`, `DialogueTrees.lua` (886 lignes), `IntroScript.lua`, `MainQuestData.lua` (520), `NpcConversations.lua`, `NpcData.lua` (777), `NpcHabitantsLocaux.lua` (572), `NpcLines.lua` (1598, grande table à lire en `structure`), `NpcModules.lua` (généré, remplacé par `art/blender/npc_modules.py`), `NpcScheduleData.lua`, `NpcValDAube.lua` (1436, `structure`).
- Hors lot, cités et non lus : `StoryFlow`, `RecitComplet`, `QuestFlow`, `TutorialPlan`, `Rift`, `Ouverture`, `OuvertureSession`, `OuvertureData`, `ValDAube`, `GameClock`, `DialogueService`, `GameEvents` (lu par grep seul), `WorldStateService`, `SafeTeleport`, `init.server.lua` (lu l.120-155 seulement), `ServerConfig.lua` (lu l.80-115 et l.236-253 seulement).
- Non prouvé : l'ordre de démarrage exact dans `init.server.lua` ; que `NpcService.openValDAube`, `NpcService.placesOf` et `positionOfId` existent (signatures non lues ici).
