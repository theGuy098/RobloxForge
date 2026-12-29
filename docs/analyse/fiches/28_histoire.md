# Fiche lot 28 : histoire et quêtes

Date : 29 décembre 2026. Périmètre : 26 fichiers du lot 28 (source : `docs/analyse/REGISTRE.csv`, lignes 737 à 762). 20 fichiers `src/shared/logic` et 6 fichiers `tests`. **Lus en entier : les 26.** Aucune commande lancée. Les appelants ont été cherchés par Grep dans des dossiers précis ; la recherche sur `src` entier a été interrompue par le délai, donc une partie des appelants client reste non vérifiée.

Légende : **vu** = ligne lue dans le code ou trouvée par Grep ; **supposé** = non prouvé, à vérifier.

## 1. Une ligne par fichier

### Logique PNJ
| Fichier | Ce qu'il fait vraiment | Appelé par (vu) | État |
|---|---|---|---|
| `NpcDetail.lua` | Garde en détail complet les PNJ proches : `plan` (l.18-45), `DEFAULT` (l.13), `MOBILE` 12 PNJ (l.15). | `NpcDetailController.lua:12,48-49`, lancé par `init.client.lua:166` | EN LIGNE |
| `NpcGrid.lua` | Découpe le monde en cases et choisit les PNJ à créer : `new` (l.21), `select` (l.34-81). | `NpcService.lua:35,966-979,1014-1015` | EN LIGNE (si `NpcService` démarre) |
| `NpcLook.lua` | Apparence détaillée d'un PNJ : `describe` (l.939-1300), métiers (`addTool` l.598-859), palettes de ville (l.150-195), `maxParts` 35 (l.67). | `NpcOutfit.lua:10,133`, `NpcService.lua:36,651,872` | EN LIGNE |
| `NpcPresence.lua` | Présence dans la rue selon l'heure : `isOut` (l.36-45), `canSwap` (l.49), `swapRadius` 70 (l.24), `countOut` (l.54). Lit `NpcSchedule` (l.14). | `NpcService.lua:37,877,1001,1006` | EN LIGNE |
| `NpcRoster.lua` | Peuplement : `footprints` (l.65), `walkArea` (l.126), `spotsOf` (l.176), `apportion` (l.258), `look` (l.334), `dialogueFor` (l.347), `npcs` (l.404), `quests` (l.548). | `NpcService.lua:38,178` | EN LIGNE |
| `NpcSchedule.lua` | Emploi du temps : `at` (l.116-141) avec décalage `offset` (l.108), transition `blendT`, `shopOpen` (l.145-160), `validate` (l.174-229). | `NpcPresence.lua:14,40` (chaîne vue) | EN LIGNE (par la chaîne NpcService) |
| `NpcVoice.lua` | Voix : `archetype` (l.20-45), `roleCategory` (l.48), `voiceOf` (l.61), `pick` (l.70). | `NpcVoiceController.lua:11,70-80`, lancé par `init.client.lua:169` | EN LIGNE |
| `npc/Conversations.lua` | Ordonnanceur des scènes à deux PNJ : `step` (l.63-124), silences `exchangePause` et `globalPause`. | `NpcBubbles.lua:14,103`, lancé par `NpcMarcheController.lua:20` | EN LIGNE (supposé : `controller()` sans drapeau) |

### Histoire et quêtes (chaîne serveur)
| Fichier | Ce qu'il fait vraiment | Appelé par (vu) | État |
|---|---|---|---|
| `QuestFlow.lua` | Pont des événements vers le tutoriel et l'intrigue : `apply` (l.258-292), `validPayload` (l.134), `takeMaterial` (l.348), `skip` (l.378), `mainFromSaved` (l.399), `compactJournal` (l.621, borne 50), `forEachIsolated` (l.713). | `QuestService.lua:15`, `RewardService.lua:13`, `StoryService.lua:24` | DORMANT (flag `quests` éteint dans le profil `balade`) |
| `QuestGuide.lua` | Fil conducteur : `trainingCamp` (l.34), `lairOf` (l.69), `sideTarget` (l.79), `mainTarget` (l.103), `openTraining` (l.217). | `QuestService.lua:35` | DORMANT (même raison) |
| `QuestJournal.lua` | Journal unique : `resetDue` (l.65), `nextReset` (l.80) en UTC, `new` (l.124). | `QuestService.lua:16`, `QuestFlow.lua` (commentaire l.450) | DORMANT (même raison) |
| `QuestViewModel.lua` | Textes du journal, des succès et de la récompense : `journal` (l.206), `menu` (l.298), `achievements` (l.500), `daily` (l.579). | `DailyRewardPopup.lua:14,71,222`, `AchievementsPage.lua:17,122`, `QuestJournalPage.lua:12,211` | À CONFIRMER (côté client, `Hud.lua:109` non lu) |
| `SideQuests.lua` | Quêtes secondaires : `new` (l.41) index par PNJ, `accept` (l.92), `recordKill` (l.149), `turnIn` (l.170), `forNpc` (l.198). | `NpcService.lua:39,55` | EN LIGNE (si `NpcService` démarre) |
| `StoryFlow.lua` | Moteur de l'histoire (data `server/histoire/RecitComplet`) : `settle` (l.188), `load` (l.237), `advance` (l.355), `eventFrom` (l.409), `apply` (l.431, seul point d'écriture de `mainQuest`), `validate` (l.544). | `StoryService.lua:25` | DORMANT (flag `story` éteint) ; DOUBLON probable, voir §5 |
| `StoryProgress.lua` | Autre moteur par chapitres (data `data/StoryChapters`) : `new` (l.214), `restore` (l.171), `advance` (l.290), `validate` (l.458). | aucun `require` trouvé dans `src/server` | DOUBLON probable de `StoryFlow` ; non utilisé |
| `TutorialPlan.lua` | Machine d'état du tutoriel : `onEvent` (l.171), `status` (l.206) indice puis « passer », `skipStep` (l.226), `validate` (l.276). | `TutorialService.lua:13` ; `TutorialService` est appelé par `QuestService.lua:25,103,299,639,744` | DORMANT (même raison que `quests`) |
| `TutorialHintModel.lua` | Bandeau d'indice : `decide` (l.142) plafonné à 2 par étape, 10 au total, 30 s entre deux. | `TutorialHint.lua:12,154`, lancé par `init.client.lua:279` sous le drapeau `tutorialHints` | DORMANT (flag éteint dans `balade`) |
| `Ouverture.lua` | Déroulé de l'ouverture, pur : `avancer` (l.159), `reussi` (l.133), `entrer` (l.110), `lieux` (l.223), `trajectoire` (l.252), `compte` (l.301), `problemes` (l.323). | aucun appelant trouvé dans le lot ni dans `src/server` ; client non vérifié | À CONFIRMER |
| `OuvertureSession.lua` | Suivi serveur de l'ouverture : `recevoir` (l.52-108), `surveiller` (l.111-127). | `OuvertureService.lua:16` ; `OuvertureService` absent de `init.server.lua` | DORMANT |
| `Rift.lua` | La Fêlure : `ofWeek` (l.30), `current` (l.47), `phase` (l.60), `claim` (l.74), `isHot` (l.99). | `RiftService.lua:10` ; drapeau `rifts` éteint (`ServerConfig.lua:89`) | DORMANT |
| `Rift`, `RiftData` | voir ci-dessus ; `RiftService` attend encore la place des éclats (`ServerConfig.lua:88`) | | |

### Tests (6)
| Fichier | Ce qu'il vérifie (vu) | État |
|---|---|---|
| `tests/CielFendu.spec.lua` | Le ciel fendu : tracé, rubans, halo, luminosité (l.1-3, 33-195). **Ce n'est pas de l'histoire** : c'est un effet de ciel, à rattacher au lot lumière. | Teste un système hors lot |
| `tests/CinematicFlow.spec.lua` | Décision de lecture des cinématiques, marquage des vues, durées, file de fin (l.13-224). | Teste `CinematicFlow` (hors lot) |
| `tests/CinematicPlan.spec.lua` | Données des cinématiques : 12 boss, 4 villes, durées, file d'attente (l.45-366). | Teste `CinematicPlan` (hors lot) |
| `tests/DialogueEffets.spec.lua` | Effets appliqués à un vrai profil : tout ou rien, une seule fois, arbres livrés (l.92-378). | Teste `DialogueFlow` (lot 25-27) |
| `tests/DialogueFlow.spec.lua` | Sessions de dialogue, distance, expiration, récompenses une seule fois (l.104-581). | Teste `DialogueFlow` (hors lot) |
| `tests/DialogueTree.spec.lua` | Arbres : conditions, choix, validation, 8 à 12 PNJ livrés (l.13-744). | Teste `DialogueTree` (hors lot) |

<!-- fin des 26 lignes -->

## 2. Comment ça marche ensemble

**Activité des PNJ (en ligne)** : `init.server.lua:282` lance `NpcService`. Il crée le peuplement (`NpcRoster.npcs`, l.178 et `walkArea`), la grille de voisinage (`makeGrid` l.966-979, `NpcGrid.select` l.1014), la présence selon l'heure (`NpcPresence.isOut` l.1001, `canSwap` l.1006, `NpcSchedule.at` via `NpcPresence.lua:40`), l'apparence (`NpcLook.describe`, habillage par `NpcOutfit.dress`, `NpcOutfit.lua:132-133`) et les quêtes secondaires (`SideQuests.new(SideQuestData)`, `NpcService.lua:55`).
Côté joueur : `NpcDetailController` règle le détail (`NpcDetail.plan`, l.48-49) ; `NpcVoiceController` choisit la voix et la réplique (l.70-80) ; `NpcMarcheController` fait parler les couples (`NpcBubbles` → `Conversations.step`, `NpcBubbles.lua:103`).

**Histoire et quêtes (endormies)** : `init.server.lua:133` (`startFeature("quests")`) lance `QuestService` ; il applique `QuestFlow.apply`, tient `QuestJournal`, et délègue le tutoriel à `TutorialService` → `TutorialPlan.onEvent`. `init.server.lua:145` (`startFeature("story")`) lance `StoryService` → `StoryFlow.apply`. `startFeature` ne lance rien si `ServerConfig.features[flag]` est faux (`init.server.lua:31-32`). Dans le profil actif `balade` (`ServerConfig.lua:61`), ces drapeaux sont éteints : `story` (l.85), `dialogue` (l.94), `quests` (l.96), `tutorialHints` (l.107), `rifts` (l.89). Ils sont allumés seulement dans `val_daube` (l.246-248, 268-269 pour `ancien`).

**Ouverture et Fêlure (endormies)** : `OuvertureService` (→ `OuvertureSession`) et `RiftService` (→ `Rift`) n'apparaissent pas dans `init.server.lua` (grep sans résultat).

## 3. État, un seul mot par système
- Peuplement, présence, emploi du temps, apparence, voix, bulles : **EN LIGNE** (chaîne `NpcService`, `NpcVoiceController`, `NpcMarcheController`).
- Quêtes secondaires : **EN LIGNE** par `NpcService` (`SideQuests`) ; la chaîne principale des quêtes : **DORMANT** (`quests` éteint).
- Tutoriel et bandeau d'indice : **DORMANT** (`quests` et `tutorialHints` éteints).
- Histoire principale : **DORMANT** (`story` éteint). Deux moteurs écrits pour le même rôle : **DOUBLON** (`StoryFlow` et `StoryProgress`).
- Dialogues serveur : **DORMANT** (`dialogue` éteint) ; les arbres et leurs tests existent.
- Ouverture : **INCOMPLET** (aucun appelant trouvé pour `Ouverture.lua`) et **DORMANT** côté serveur.
- Fêlure : **INCOMPLET** (`RiftService` attend la place des éclats, `ServerConfig.lua:88`) et **DORMANT**.

## 4. Pour brancher (sans rien faire ici)
- Drapeaux à allumer, avec leurs dépendances (`ServerConfig.lua:85-111`) : `quests` (puis `tutorialHints`, qui dépend de `quests`), `story` (dépend de `quests` et `dialogue`), `dialogue`, `rifts`. Ces drapeaux sont en commentaire « à valider en Studio ».
- Services à ajouter pour l'ouverture : `OuvertureService` dans `init.server.lua` ; aucun drapeau trouvé.
- Textes : clés `ui_quetes_vm_*` et `quests_ready` (`Strings`, hors lot) ; `NpcConversations` (hors lot) ; `data/OuvertureData` (hors lot).
- Champ de sauvegarde : `mainQuest` (`StoryFlow.lua:442`, `QuestFlow.lua:399`), `dialogueRewarded` (`tests/DialogueEffets.spec.lua:109`), `storyFlags`, `reputation`, `classId`, `quests`.
- Objets dans la place : non vérifiés dans ce lot (les PNJ et leurs repères sont posés par `NpcService` et `NpcRoster.walkArea`).

## 5. Pièges et bugs vus (fichier:ligne)
1. **Champs morts dans `NpcRoster.look`** (vu) : `NpcRoster.lua:339-344` calcule `skin`, `hair`, `body`, `hat`. `NpcLook.lua:952` et `973` ne lisent que `look.cloth` et `look.legs`.
2. **Garde morte** (vu) : `NpcRoster.lua:614` teste `npc.authored`, mais `npcs()` (l.477-490) ne pose jamais ce champ.
3. **Palette en double** (vu) : `NpcLook.lua:159-162` et `163-166` ont les mêmes valeurs (`brechemoulin_depart` et `brechemoulin`).
4. **Ville sans voisin** (vu, supposé non atteint) : `NpcRoster.lua:580-581` ; si aucune autre ville n'a de résidents, `destination` est nil.
5. **Assert au peuplement** (vu) : `NpcRoster.lua:475`, une ville sans place fait échouer le chargement de `NpcService`.
6. **Grille à trois cases** (vu, supposé) : `NpcGrid.lua:39-41` ne regarde que 3x3 cases de taille `despawnRadius` ; si `spawnRadius` dépasse cette taille, des PNJ sont oubliés. Valeurs réelles hors lot.
7. **Valeur `armure`** (vu) : `NpcLook.lua:1002-1003` renvoie `garment = "armure"` pour les gardes ; `NpcOutfit.lua:133` consomme `describe` ; usage de `garment` non lu.
8. **Protection d'ouverture renouvelable** (vu) : `OuvertureSession.lua:61-65` accepte `pret` à tout moment hors « finie », remet `debut`, `protege = true` et `ruban = nil` ; `surveiller` (l.116-125) peut donc être contournée. Ce module est dormant ; à corriger avant de le brancher.
9. **Commentaire mal placé** (vu) : `QuestGuide.lua:67-68` décrit `sideTarget` (l.79) mais est au-dessus de `lairOf`.
10. **Succès sans palier** (vu, risque) : `QuestViewModel.lua:467` lit `def.tiers[tierCount].target` ; une définition sans palier fait échouer `achievements`.
11. **Clé sans préfixe** (vu) : `QuestViewModel.lua:339` appelle `tr("quests_ready")` ; les autres clés ont le préfixe `ui_quetes_vm_`. Présence dans `Strings` non vérifiée.
12. **Chasse nommée sans espèce** (vu, supposé) : `SideQuests.lua:139-141` ne compte rien si `species` est nil.
13. **Récompense partagée** (vu, mineur) : `SideQuests.lua:194` renvoie la table de données `quest.reward` telle quelle.
14. **Récompenses non contrôlées** (vu, mineur) : `QuestFlow.lua:114-115` additionne `xp` et `ecus` sans vérifier type ni signe.
15. **Code mort** (vu, mineur) : `StoryFlow.lua:387` (`moved = moved or ...` ne change rien).
16. **Deux moteurs d'histoire** (vu) : `StoryFlow.lua:3-5` (`RecitComplet`) et `StoryProgress.lua:2-3` (`StoryChapters`) ont le même rôle ; `StoryProgress` n'a aucun appelant trouvé dans `src/server`.
17. **Événement « scène » impossible** (vu) : `StoryFlow.lua:319` teste `event.type == "scene"`, mais `eventFrom` (l.409-411) n'accepte que les noms de `TYPES` (l.91-106), où `scene` n'existe pas. Supposé : aucun autre chemin n'émet ce type.
18. **Messages dupliqués** (vu, mineur) : `StoryFlow.lua:562-568` répète le même contrôle pour chaque objectif.
19. **Test mal nommé** (vu) : `tests/CielFendu.spec.lua:34` dit « huit branches » mais l.35 calcule `9 + Data.trace.spurs.count`.
20. **Registre incorrect** (vu) : `docs/analyse/REGISTRE.csv` lignes 757-762 donnent comme rôle des tests une ligne de code (`if game ~= nil ...`) au lieu d'une description.
21. **Tests à chiffres figés** (vu, mineur) : `tests/CinematicPlan.spec.lua:66` exige exactement 4 villes ; `tests/DialogueEffets.spec.lua:109` exige 4 entrées dans `dialogueRewarded`.

## 6. Écarts avec le plan et le guide
Non vérifiés : `docs/reprise/08_PLAN.md`, `PLAN_DIRECTEUR.md` et `GUIDE_INTERFACES_ET_JEU.md` ne font pas partie de ce lot et n'ont pas été lus. Écart constaté : la chaîne des quêtes et l'histoire sont écrites et testées, mais éteintes dans le profil actif `balade` ; une fiche de plan qui les présenterait comme acquises serait en écart.

## 7. Non lu ou non vérifié
- Lus en entier : les 26 fichiers du lot.
- Lus seulement par Grep : `NpcService.lua`, `NpcOutfit.lua`, `NpcBubbles.lua`, `NpcMarcheController.lua`, `QuestService.lua`, `StoryService.lua`, `OuvertureService.lua`, `RiftService.lua`, `TutorialService.lua`, `TutorialHint.lua`, `QuestJournalPage.lua`, `DailyRewardPopup.lua`, `AchievementsPage.lua`, `Hud.lua`, `init.server.lua` (lignes 31-37, 133-146, 282), `init.client.lua` (lignes 163-170, 275-282).
- Hors lot, cités et non lus : `NpcHabitantsLocaux`, `NpcScheduleData`, `NpcValDAube`, `NpcMarcheData`, `NpcData`, `NpcConversations`, `NpcVoices`, `OuvertureData`, `CameraPath`, `RiftData`, `RegionMap`, `StoryChapters`, `RecitComplet`, `MainQuest`, `MainQuestData`, `TutorialData`, `ItemStats`, `Strings`, `DialogueFlow`, `DialogueTree`, `DialogueTrees`, `Books`, `Classes`, `DataSchema`, `Seeded`, `DayNight`, `CinematicFlow`, `CinematicPlan`, `CielFendu`, `SideQuestData`.
- Non prouvé : que `service()` (`init.server.lua:37`) ne dépend d'aucun drapeau ; que `controller()` côté client non plus ; que `Ouverture.lua` n'est appelé par aucun module client (recherche interrompue).
