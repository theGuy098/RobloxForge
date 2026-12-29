# Fiche lot 25 : histoire et quêtes

Date : 29 décembre 2026. Périmètre : 25 fichiers du lot 25 (source : `docs/analyse/REGISTRE.csv`, lignes 661 à 685). Les 25 fichiers ont été lus en entier, sans commande. Les fichiers hors lot ne sont lus que par grep ciblé. Secret d'auteur (`src/server/histoire/RecitComplet.lua:4-5`, `Suite.lua:4-5`) : cette fiche ne reproduit ni le contenu de la suite, ni les valeurs des drapeaux, ni la fin.

Légende : **vu** = ligne lue ou résultat de grep ; **supposé** = non prouvé.

## 1. Une ligne par fichier

### Client : contrôleurs (10)
| Fichier | Ce qu'il fait vraiment | Appelé par (vu) | État |
|---|---|---|---|
| `controllers/CielFenduController.lua` | Rubans `Beam` du ciel fendu, suivent la caméra. `start` l.247, `setGrowth` l.238. Lit `CielFendu` (l.70) et `CielBranches` (l.128). | personne : aucun `CielFendu` dans `init.client.lua` | DORMANT |
| `controllers/CinematicController.lua` | Reçoit `CinematicPlay` (l.83), vérifie l'identifiant (l.61), joue (l.70), renvoie `CinematicSeen` (l.51). `start` l.78. | `init.client.lua:288` (`startOptional("cinematics")`). Drapeau éteint (`ServerConfig.lua:98`), absent de `val_daube` (l.239-254) | DORMANT |
| `controllers/CinematicPlayer.lua` | Lecteur à caméra scriptée, 13 s au plus (l.5). `play` l.342, `skip` l.369, `getSeen` l.380, `setSeen` l.385. | `CinematicController.lua:70` seulement. `getSeen`/`setSeen` : aucun appelant | DORMANT |
| `controllers/DialogueController.lua` | Reçoit `DialogueNode` (l.191) et `StoryState` (l.194). Vérifie la forme (l.47-54, 105-110) et la cadence 0,25 s (l.33, 255). `open` l.226, `choose` l.236. | `init.client.lua:239` (`dialogue`, ON dans `val_daube`, `ServerConfig.lua:247`) | EN LIGNE |
| `controllers/NpcBubbles.lua` | Bulles de répliques des scènes à deux PNJ. `update` l.83, `stop` l.130. Rien n'est envoyé au serveur. | `NpcMarcheController.lua:327, 369` | EN LIGNE |
| `controllers/NpcDetailController.lua` | Masque yeux et accessoires des PNJ lointains (en-tête l.2). Lit l'attribut `Lod`. `start` l.58, `stop` l.81. | `init.client.lua:166`, profil `val_daube` (`ServerConfig.lua:186`) | EN LIGNE |
| `controllers/NpcIdleController.lua` | Respiration et regard des PNJ. Son en-tête (l.5-8) dit qu'il est **non démarré** : il écrit les mêmes articulations que `NpcMarcheController`. | aucune ligne dans `init.client.lua` | DOUBLON dormant de `NpcMarcheController` |
| `controllers/NpcMarcheController.lua` | Ronde, marche, regard, réactions, métiers des PNJ. `start` l.378, `update` l.147, `refresh` l.316 (appelle `NpcBubbles` l.369). Dépend de `CombatController.onChange` l.382 (hors lot). | `init.client.lua:163`, profil `val_daube` (`ServerConfig.lua:185`) | EN LIGNE |
| `controllers/NpcVoiceController.lua` | Réplique parlée à l'ouverture d'une conversation. `start` l.61, écoute `NpcOpen` (l.62). | `init.client.lua:169`, profil `val_daube` (`ServerConfig.lua:187`) | EN LIGNE |
| `controllers/QuestController.lua` | Écoute `QuestState` (l.132), garde l'état (l.43), `onChanged` l.154. Envoie `QuestTrack` (l.188), `TutorialSkip` (l.182), `TutorialSignal` (l.62, délai 20 s l.50). | `init.client.lua:275` (`quests`, ON dans `val_daube`, l.245) | EN LIGNE |

### Client : interface (7)
| Fichier | Ce qu'il fait vraiment | Appelé par (vu) | État |
|---|---|---|---|
| `ui/Cinematic.lua` | Cinématique d'arrivée : le slime `IntroSlime` accueille le joueur, plans de caméra, texte lettre par lettre, adieu. `play` l.194, `dismissSlime` l.91. | `init.client.lua:75` et `:81`, mais ces lignes ne tournent que si `profile.slimeIntro` (l.60-62, vrai dans aucun profil lu : `val_daube` l.258 = `false`). Aussi `QuestJournalPage.lua:257` (rejouer) et `pages/TestPage.lua:210` | DORMANT pour Orrevane ; « rejouer » actif |
| `ui/DialoguePanel.lua` | Panneau de conversation en parchemin, deux pages, onglet du nom. `start` l.438, `showNode` l.175, `close` l.100. Écoute `NpcOpen` (l.549). | `init.client.lua:142`, profil `val_daube` (`ServerConfig.lua:178`). Aussi `MouseLockController.lua:12`, `CombatController.lua:28` | EN LIGNE |
| `ui/GuideHud.lua` | Repère doré, flèche de bord, bandeau du haut sur téléphone. `start` l.428, `renderFrame` l.216 (chaque image, l.463), abonnement `onChanged` l.452. | `init.client.lua:282` (`guide`, ON, `ServerConfig.lua:249`) | EN LIGNE |
| `ui/OuvertureEcran.lua` | Écran d'ouverture : voile, phrases, rubans de choix, bouton de coin. `ouvrir` l.88, `texte` l.230, `geste` l.288, `rubans` l.403. | aucun `require` hors du fichier (grep) | DORMANT ; DOUBLON probable de `ui/Cinematic.lua` |
| `ui/QuestMarker.lua` | Losange doré de la quête liée. `target` l.14, `icon` l.25, `placeRound` l.47. | `Minimap.lua:525, 841, 1244, 1247` ; `GuideHud.lua:159` | EN LIGNE |
| `ui/TutorialHint.lua` | Bandeau d'indice du tutoriel. `start` l.133, `refresh` l.195 (chaque seconde). | `init.client.lua:279` (`tutorialHints`). Absent de `val_daube` (l.239-254) ; présent de `ancien` (l.269), refusé à Orrevane | DORMANT pour Orrevane |
| `ui/pages/QuestJournalPage.lua` | Menu des quêtes : deux onglets, suivre une quête, passer l'étape ou le tutoriel, rejouer l'intro (l.241-259). `build` l.264, `start` l.277. | `Hud.lua:109` | EN LIGNE |

### Serveur (8)
| Fichier | Ce qu'il fait vraiment | Appelé par (vu) | État |
|---|---|---|---|
| `histoire/Drapeaux.lua` | Catalogue de 11 drapeaux (table l.7-39) : valeurs, quête qui écrit, quêtes qui lisent. Contenu non reproduit. | aucun appelant dans `src` (grep) ; l'en-tête (l.3) dit que des tests le vérifient (non lus) | DORMANT (tests seulement) |
| `histoire/RecitComplet.lua` | Assemble le récit écrit (`shared/data/histoire/Recit`) et la suite (`Suite.lua`, l.14). `EN_ATTENTE` l.32. `complete` l.34, exporté l.73. Écrit dans `Lieux.entrees` au chargement (l.26-28). | `StoryService.lua:20` (hors lot, `start` l.447) | EN LIGNE si `StoryService` démarre (supposé) |
| `histoire/Suite.lua` | Chapitres 2 à 8 (l.19-27) et 62 quêtes (l.30-638), chacune avec niveau, titre, étapes et conditions de drapeaux. Rien n'est jouable : `RecitComplet` marque tout `coming` (l.43-49, 66-68). | `RecitComplet.lua:14` | INCOMPLET (voulu) |
| `services/CielFenduService.lua` | `setSeen` l.21 écrit `CielFendu` ; `setChapters` l.28 écrit `CielBranches` (table `BRANCHES` l.10-18). | `setSeen` : `OuvertureService.lua:194, 221, 246, 260` (hors lot). `setChapters` : **aucun appelant** | INCOMPLET (branches jamais posées) |
| `services/CinematicService.lua` | Décide qui voit quoi, envoie `CinematicPlay` (l.65), reçoit `CinematicSeen` (l.79), écrit `cinematicSeen` (l.89-91). `play` l.46, `start` l.76. | `init.server.lua:163` (`cinematics`, éteint) | DORMANT |
| `services/DialogueService.lua` | `onOpen` l.244, `onChoose` l.255, `push` l.164 (`DialogueNode`), `followUp` l.135 (xp, inventaire, livre, quête, drapeau). `play` l.283, `setStoryContext` l.291, `start` l.298. | `init.server.lua:136` (`dialogue`, ON). `play` : `StoryService.lua:225`. `setStoryContext` : `StoryService.lua:467` | EN LIGNE (voir §5.1) |
| `services/NpcAssembler.lua` | Assemble un PNJ depuis `ServerStorage.Assets.Pnj.<catégorie>.<id>` (l.75-78). Pose `Lod` (l.276-280). `assemble` l.211. | `NpcService.lua:882` | EN LIGNE si les maillages sont dans la place (non vérifié) |
| `services/NpcOutfit.lua` | Squelette R15 `rig` (l.15-31), `solveRig` l.76, `shape` l.100, `prepare` l.117, `dress` l.132 (pièces en blocs). | `NpcService.lua:700, 701, 905` | EN LIGNE (secours) |

## 2. Comment ça marche ensemble

**Conversation (en ligne).** Le joueur touche un PNJ. `DialogueController.open` (l.226) vérifie l'identifiant dans `DialogueTrees` et envoie `DialogueOpen`. `DialogueService.onOpen` (l.244) ouvre la session (`open` l.222) : position du joueur et du PNJ, `DialogueFlow.open` (hors lot), puis `push` envoie `DialogueNode`. Le client le garde (`onNode` l.67) et `DialoguePanel.showNode` (l.175) l'affiche. Le choix suit le chemin inverse (`DialogueChoose`, `onChoose` l.255). `followUp` applique ce que le profil ne fait pas seul.

**Histoire (en ligne).** `StoryService` (hors lot) lance une scène avec `DialogueService.play`. Le client reçoit `StoryState` et pose une invite `ProximityPrompt` (`DialogueController.lua:139-182`), qui renvoie `StoryInteract`.

**Quête (en ligne).** `QuestState` arrive, `QuestController.onState` (l.39) le garde et prévient : `GuideHud` (l.452), `QuestJournalPage` (l.282), `PlayerMomentsController` (hors lot, l.283). `TutorialHint.refresh` relit l'état chaque seconde. Les actions du joueur partent par `QuestTrack`, `TutorialSkip`, `TutorialSignal`.

**Intro (dormante pour Orrevane).** `init.client.lua:60-62` quitte si `slimeIntro` est faux. Dans ce cas, ni `Cinematic.play` (l.75) ni `dismissSlime` (l.81) ne tournent.

**Cinématique scriptée (dormante).** `CinematicService.play` (l.46) → `CinematicPlay` → `CinematicController` (l.70) → `CinematicPlayer.play` (l.342) → `CinematicSeen` (l.51) → `CinematicService` (l.79) valide la lecture en attente et écrit `cinematicSeen`.

**Ciel fendu (dormant).** `OuvertureService` (hors lot) pose `CielFendu`. `CielBranches` ne part jamais : `setChapters` n'a pas d'appelant. Le contrôleur n'est pas démarré.

**PNJ (en ligne).** `NpcService` appelle `NpcAssembler.assemble` (l.882), ou `NpcOutfit.dress` (l.905). `Lod` est lu par `NpcDetailController`. La marche lit `Round`, `Speed`, `HaltAt`, `ResumeAt`, `Trade`, `Reacts`, `SceneKey`, `SceneSlot` (`NpcMarcheController.lua:82-109, 337-346`).

## 3. État, un mot par système
- Conversations (`DialogueController`, `DialoguePanel`, `DialogueService`) : **EN LIGNE**.
- Quêtes côté client (`QuestController`, `QuestJournalPage`, `GuideHud`, `QuestMarker`) : **EN LIGNE**.
- PNJ, marche, bulles, voix, détail (`NpcMarcheController`, `NpcBubbles`, `NpcVoiceController`, `NpcDetailController`) : **EN LIGNE** (profil `val_daube`).
- Indice du tutoriel (`TutorialHint`) : **DORMANT** pour Orrevane.
- Cinématiques scriptées (`CinematicController`, `CinematicPlayer`, `CinematicService`) : **DORMANT**.
- Intro du slime (`ui/Cinematic.lua`) : **DORMANT** pour Orrevane ; « rejouer » actif.
- Écran d'ouverture (`OuvertureEcran`) : **DORMANT**, **DOUBLON** de `ui/Cinematic.lua`.
- Ciel fendu (`CielFenduController`, `CielFenduService`) : **INCOMPLET**.
- Animation de repos (`NpcIdleController`) : **DOUBLON** dormant de `NpcMarcheController`.
- Catalogue `Drapeaux` : **DORMANT** (aucun appelant hors tests).
- Récit (`RecitComplet`, `Suite`) : **INCOMPLET** (voulu : rien n'est jouable).
- Habillage des PNJ : **DOUBLON partiel** (`NpcAssembler` et `NpcOutfit.dress`, choix dans `NpcService`).

## 4. Pour brancher (sans rien faire ici)
- **Cinématiques** : `cinematics = true` dans `ServerConfig.features` (`:98`) et dans le profil ; remotes `CinematicPlay`, `CinematicSeen` (déclarations hors lot) ; champ de profil `cinematicSeen` (lu `CinematicService.lua:57`). Sauvegarde côté client : `CinematicPlayer.getSeen` et `setSeen` (l.380, 385) à relier. Doc citée, non lue : `docs/cinematiques_integration.md`.
- **Intro du slime** : `slimeIntro = true` dans le profil (`ServerConfig.lua:258`) et le champ `introSeen` (`Cinematic.lua:2-3`, `init.client.lua:73`) ; remote `IntroSeen` (`init.client.lua:76`).
- **Indice du tutoriel** : `tutorialHints` dans le profil. Le modèle n'est pas sauvegardé (`TutorialHint.lua:152-154`).
- **Ciel fendu** : aucun drapeau dans `ServerConfig` (grep). Ajouter `CielFenduController` à `init.client.lua`. Appeler `CielFenduService.setChapters` à chaque fin de chapitre.
- **Objets dans la place** : `Workspace.Npcs` (`NpcDetailController.lua:37`, `NpcMarcheController.lua:317`) ; `ServerStorage.Assets.Pnj.<catégorie>.<id>` (`NpcAssembler.lua:75-78`) ; `Workspace.Greybox` et `IntroSlime` (`Cinematic.lua:94, 200, 204`) ; `Workspace.World` (`Cinematic.lua:447`).
- **Attributs de PNJ** : `Round`, `Speed`, `Stride`, `TimeShift`, `HaltAt`, `ResumeAt`, `HomeYaw`, `Listener`, `Trade`, `LongSkirt`, `Reacts`, `SceneKey`, `SceneSlot`, `Lod`.
- **Champs de sauvegarde** : `introSeen`, `cinematicSeen`, `dialogueRewarded` (`DialogueService.lua:6`). `CielFendu` et `CielBranches` ne sont pas sauvegardés.
- **Textes** : `hist_*`, `npc_*`, `npc_err_*`, `quest_*`, `quests_*`, `guide_*`, `ui_tuto_*`, `ui_quetes_*`, `intro_*`, `menu_quests`. Présence non vérifiée (`Strings` hors lot).

## 5. Pièges et bugs vus (fichier:ligne)
1. **Identifiant de conversation non vérifié côté serveur.** `DialogueService.lua:244-247` crée la scène avec `tree = DialogueTrees.trees[npcId]` sans vérifier qu'il existe. `push` (l.168) lit `scene.tree.npcId` : erreur si l'arbre est absent. Seul le client refuse (`DialogueController.lua:227`). Effet exact à confirmer dans `DialogueFlow.open` (hors lot).
2. **Secret possiblement côté client.** `RecitComplet.lua:4-5` et `Suite.lua:4-5` disent que rien de la suite ne doit être chargé dans `shared/` ou `client/`. `DialogueController.lua:13` charge `shared/data/DialogueTrees` côté client. **Non vérifié** : si ces arbres contiennent des scènes de l'histoire, un client modifié peut les lire.
3. **Intro qui reste dans la ville (supposé).** `init.client.lua:60-62` quitte avant `Cinematic.dismissSlime()` (l.81). Pour Orrevane (`slimeIntro` faux), le slime `IntroSlime` n'est jamais retiré. Son commentaire `Cinematic.lua:5-7` dit le contraire. **Supposé** : le modèle est présent dans la place (non lue).
4. **Échéance de cinématique absente.** `CinematicPlayer.lua:304` : `deadline = request.deadline or now`. La requête (l.352-358) n'a pas de `deadline`. Si `CinematicPlan.queue` (hors lot) ne la fixe pas, la lecture s'arrête à la première image (`step` l.192). **Supposé.**
5. **État bloqué possible à l'intro.** `ui/Cinematic.lua:215` pose `playing = true` et `:220` coupe les contrôles. Le déroulé (l.215-547) n'a aucun `pcall`. Une erreur laisse `playing` à vrai, les contrôles coupés et le HUD masqué (l.224).
6. **Double écoute de `NpcOpen`.** `NpcVoiceController.lua:62` et `DialoguePanel.lua:549`. Vérifier que `RemoteClient.listen` accepte plusieurs écouteurs (hors lot).
7. **Données de `NpcOpen` non gardées.** `NpcVoiceController.lua:63` lit `view.npcId`, l.70 `isFemale(view.name)` : `string.match` sur `nil` lève une erreur. **Supposé** : le serveur envoie toujours le nom.
8. **Son sans position.** `NpcVoiceController.lua:84` : `PrimaryPart` peut être `nil` ; `say` (l.44) pose alors le son dans `Workspace`.
9. **Clé de condition sans valeur (à vérifier).** `Suite.lua:604` : `{ "flag:lanterne" }` sans `=valeur`, alors que toutes les autres conditions de `Suite.lua` ont une valeur. Il faut vérifier dans `StoryFlow` (hors lot) que la forme « présence » est gérée.
10. **Drapeaux : cohérence vérifiée.** Croisement de `Drapeaux.lua` et `Suite.lua` : chaque drapeau lu et écrit dans les chapitres 2 à 8 existe dans le catalogue, et chaque valeur citée est dans la liste. Aucune incohérence trouvée. Valeurs non reproduites.
11. **Chemin de secours sans garde.** `NpcAssembler.lua:231` lit `chosen[1].pieces` ; `:238` lit `c.outfit.id`. Erreur si aucune catégorie ou pas de tenue. **Supposé** : `NpcComposer` donne toujours une tenue.
12. **Matière inconnue.** `NpcOutfit.lua:61` : `(Enum.Material)[material]` vaut `nil` si le nom n'existe pas. **Supposé** : `NpcLook` valide ses noms (hors lot).
13. **Branches du ciel jamais posées.** `CielFenduService.lua:28` (`setChapters`) : aucun appelant. `CielBranches` reste absent.
14. **Sauvegarde des cinématiques non branchée.** `CinematicPlayer.lua:380-385` : aucun appelant.
15. **Doublon d'habillage.** `NpcAssembler.lua:211` et `NpcOutfit.lua:132` font le même travail par deux chemins. Choix dans `NpcService.lua:882` et `:905` (non lu).
16. **Effet de bord sur table partagée.** `RecitComplet.lua:26-28` écrit dans `Lieux.entrees` au chargement.
17. **Repli silencieux.** `QuestController.lua:102-113` : `require` de `PageManager` sous `pcall` ; en cas d'échec, l'inventaire n'est pas suivi, sans trace.
18. **Repère au sol relancé à chaque image.** `GuideHud.lua:189-202` : sans sol trouvé, `beaconKey` reste vide et le lancer de rayon recommence chaque image. Coût mineur.

## 6. Écarts avec le plan directeur et le guide
- Non lus : `docs/refonte/PLAN_DIRECTEUR.md`, `GUIDE_INTERFACES_ET_JEU.md`. Écart non prouvé.
- Les en-têtes citent `docs/cinematiques_integration.md`, `docs/tuto_ui_integration.md`, `docs/ui_quetes_integration.md` : non lus.
- Le code cohérent avec sa propre documentation sur un point : la cinématique scriptée est « désactivée par défaut » (`CinematicService.lua:4-5`), et c'est vrai (`ServerConfig.lua:98`).

## 7. Non lu ou non vérifié
- Lu en entier : les 25 fichiers du lot.
- Hors lot, cités seulement : `StoryService`, `StoryFlow`, `DialogueFlow`, `DialogueTrees`, `CinematicFlow`, `CinematicPlan`, `CameraPath`, `CielFendu` (logic et data), `CielFenduTrace`, `IntroScript`, `OuvertureService`, `NpcService`, `Hud`, `Minimap`, `RemoteService`, `RemoteClient`, `DataService`, `PageManager`, `Strings`, `Lieux`, `DungeonEntrees`, `CombatController`.
- Non lus : `init.client.lua` hors des lignes 60-90 et 142-304 (lues par grep), `init.server.lua` (grep seul), `StoryService.lua` (grep seul), les tests qui citent `Drapeaux`.
- Non prouvé : que `StoryService` démarre au profil `val_daube` ; que `Suite` et `Drapeaux` soient cohérents avec les données `Recit` (non lues).
