# Histoire, quêtes, dialogues, PNJ, combat, monstres, donjons, interface : analyse

**Constats datés du 2026-12-29, vers 00 h 45 à 01 h 00 UTC.** Le dépôt était en cours de modification (fichiers non commités :
`ReperesMonstresService`, `MonsterModelService`, `CombatService`, `CombatActionService`, `ServerConfig.lua`, `init.client.lua`,
`init.server.lua`). Un constat peut donc être dépassé. Les branchements « en cours » sont marqués.

Méthode : lecture de `src/` et `tests/`. « Jamais appelé » = aucune référence par nom entier dans `src/` ni `tests/`.
Specs relancées une à une (`lune run tools/lune/run_tests --seulement`). Rien n'a été modifié. Pas de suite ni de drapeau secret ici.

## 1. Résumé

1. `val_daube` lance l'histoire, les quêtes, les dialogues, la mort et les gestes. Mais **aucun monstre n'apparaît** :
   aucun profil ne lance `ReperesMonstresService` ni `WorldService`.
2. L'histoire **se bloque au chapitre c0_02** (tuer cinq petites bêtes). Les remplaçants prévus (`lien` / `standIn`)
   ne s'activent jamais, parce que `StoryService` ne transmet pas `ready`.
3. Le tutoriel ne peut pas finir en `val_daube` : ses étapes « récolte » et « butin » demandent des services absents.
4. La logique pure est bien testée (§7). Le défaut est dans le câblage. Ouverture, cinématiques, habitants, Fêlure, PvP et duels :
   code présent, rien ne le lance.

## 2. Qui démarre quoi

Source : `src/shared/data/ServerConfig.lua` (profils l.208 à 280) ; `src/server/init.server.lua` ; `src/client/init.client.lua`.

| Système | `balade` | `val_daube` | `ancien` |
|---|---|---|---|
| Services de base (`PLAYER_SERVICES`, l.154) | non | oui | oui |
| Histoire `story` (init.server l.145) | non | oui | non |
| Quêtes `quests` (l.133), dialogues `dialogue` (l.136) | non | oui | non |
| Guidage `guide`, mort `death` (l.172) | non | oui | non |
| Modèles de monstres `monsterModels` (l.148) | non | oui (charge, mais rien ne l'appelle) | non |
| Donjons `dungeons` (l.273), cinématiques `cinematics` (l.163) | non | non | non |
| Ouverture `ouverture` (en cours) | non | non | non |
| Monde ancien `WorldService`, `GreyboxService` | non | non | oui (`AncienMonde.lua`) |
| Fêlure `rifts` (ServerConfig l.89) | non | non | non |

- `PLAYER_SERVICES` ne contient ni `GatherService`, ni `LootService`, ni `RepasService`, ni `PoiService`, ni `RespawnService`.
  Ils ne tournent qu'en `ancien`, ou jamais.
- `balade` ne lance aucun service joueur : pas de sauvegarde lue ni écrite (init.server l.301 à 305).

## 3. Les systèmes

### 3.1 Histoire (intrigue du Val d'Aube)
- **Rôle** : chapitres, objectifs, scènes, trajets, drapeaux de l'histoire.
- **Fichiers** : `src/server/services/StoryService.lua` (relais serveur), `src/shared/logic/StoryFlow.lua` (moteur pur),
  `src/shared/data/histoire/` (`Prologue`, `Chapitre1`, `Gens`, `Lieux`, `Recit`, `Ecriture`), `src/server/histoire/`
  (`RecitComplet`, `Suite`, `Drapeaux`, côté serveur seulement).
- **Démarrage** : `story` (init.server l.145). Demande `quests`, `dialogue` et les textes `Histoire` (`StoryService.lua` l.437 à 441).
- **Remotes** : `StoryState` (serveur vers client), `StoryInteract` (client vers serveur, `remotes/Story.lua`).
- **Liens** : `QuestService` (journal, récompenses), `DialogueService` (scènes), `NpcService` (ouverture des PNJ), `GameEvents`.
- **Tests** : `StoryFlow` 21, `StoryProgress` 61, `HistoireRecit` 19, `HistoireSimulation`.
- **Dormant** : `StoryProgress.lua` n'a aucun appelant en `src` (le moteur réel est `StoryFlow`). La suite est squelettique :
  l'histoire s'arrête devant le chapitre 2.

### 3.2 Quêtes, tutoriel, journal
- **Rôle** : événements d'avancement (`QuestService.notify`), tutoriel en 14 étapes, prologue en 8 quêtes, journal.
- **Fichiers** : serveur `QuestService.lua`, `TutorialService.lua` ; logique `QuestFlow.lua`, `TutorialPlan.lua`, `MainQuest.lua`,
  `QuestJournal.lua`, `QuestGuide.lua`, `SideQuests.lua` ; données `TutorialData.lua`, `MainQuestData.lua`, `SideQuestData.lua` ;
  client `QuestController.lua`, `ui/pages/QuestJournalPage.lua`, `ui/GuideHud.lua`, `ui/TutorialHint.lua`.
- **Démarrage** : `quests` (init.server l.133). `guide` (client l.282) et `tutorialHints` (client l.285) sont séparés.
- **Remotes** : `QuestState`, `TutorialSkip`, `TutorialSignal` (seulement `cameraMoved`, `inventoryOpened`, `mapOpened`), `QuestTrack`.
- **Liens** : `GameEventMap.lua` relie les faits de jeu aux événements. Quand `story` est allumé, `QuestService` refuse les
  événements de l'intrigue (`storyOn`, `QuestService.lua` l.43 et l.573) : seul le tutoriel reste actif.
- **Tests** : `QuestFlow` 53, `QuestJournal` 29, `QuestGuide` 17, `MainQuest` 40, `MainQuestParcours` 8, `TutorialPlan` 32,
  `TutorielEtChapitre` 5, `TutorialHintModel` (logique seule).
- **Doublon** : le prologue en 8 quêtes (`MainQuestData.lua`) et celui de l'histoire (`histoire/Prologue.lua`) existent en parallèle.
  En `val_daube`, seul le second sert.

### 3.3 Dialogues
- **Rôle** : conversations, choix, effets (drapeaux, récompenses), scènes de l'histoire.
- **Fichiers** : serveur `DialogueService.lua` ; logique `DialogueFlow.lua`, `DialogueTree.lua` ; données `DialogueTrees.lua` ;
  client `DialogueController.lua`, `ui/DialoguePanel.lua`.
- **Démarrage** : `dialogue` (init.server l.136).
- **Remotes** : `DialogueOpen`, `DialogueChoose` (serveur), `DialogueNode` (serveur vers client), `NpcTalk`.
- **Liens** : `StoryService` (scènes), `NpcService` (parler à un PNJ), `GameEvents` (`choiceMade`).
- **Tests** : `DialogueFlow` 41, `DialogueTree` 53, `DialogueEffets` 16 (voir §7). Aucun spec ne charge `DialogueService`
  ni `DialogueController` par leur nom.

### 3.4 PNJ et habitants
- **Rôle** : PNJ posés dans le monde, réactions, horaires, bulles, guidage (`NpcService.lua`, 1 392 lignes).
- **Démarrage** : `NpcService` est dans `PLAYER_SERVICES` (init l.282). Il attend `Workspace.World` ; sinon il ne pose rien.
- **Habitants (43)** : `NpcValDAubeService` n'est lancé par aucun init et n'a aucune référence en `src`. Ses données
  (`NpcValDAube.lua`) et sa logique (`logic/npc/ValDAube.lua`) sont testées (`NpcValDAube` 44).
- **Doublon** : `NpcValDAube.lua` et `histoire/Gens.lua` définissent tous deux `val_daube_forgeron` et `val_daube_doyenne`.
  `NpcService.addPeople` garde le premier identifiant connu (`NpcService.lua` l.1358 à 1359).
- **Tests** : `Npc` 36, `NpcSchedule` 24, `NpcHabitants` 11.

### 3.5 Ouverture et Ciel fendu (en cours)
- **Rôle** : scène d'arrivée (4 minutes), puis fêlure du ciel (`CielFendu`).
- **Fichiers** : serveur `OuvertureService.lua`, `CielFenduService.lua` ; logique `Ouverture.lua`, `OuvertureSession.lua`,
  `CielFendu.lua` ; données `OuvertureData.lua`, `CielFenduData.lua` ; client `OuvertureController.lua`, `OuvertureDecor.lua`,
  `CielFenduController.lua`, `ui/OuvertureEcran.lua`.
- **État** : `OuvertureService` n'est lancé par aucun init. Le drapeau `ouverture` n'existait pas dans `ServerConfig` ; il est apparu
  pendant l'analyse (`ServerConfig.lua` l.125, `init.server.lua` l.345, `init.client.lua` l.317). La remote `Ouverture`
  n'est pas listée dans `RemoteDefinitionsExtra.lua` (l.20 à 38).
- **Tests** : `Ouverture` 17, `OuvertureSession` 6, `CielFendu` 10.
- **Dormant** : `CielFenduService` n'est appelé que par `OuvertureService` ; `OuvertureEcran` que par `tools/ouverture/`.

### 3.6 Cinématiques
- **Rôle** : caméra scriptée (plans, textes).
- **Fichiers** : `CinematicService.lua` ; client `CinematicController.lua`, `CinematicPlayer.lua`, `ui/Cinematic.lua` ;
  logique `CinematicFlow.lua`, `CinematicPlan.lua`, `CameraPath.lua` ; données `CinematicData.lua`.
- **Démarrage** : drapeau `cinematics` (init.server l.163 ; client l.294). **Aucun profil ne l'allume.**
- **Tests** : `CinematicFlow` 36, `CinematicPlan` 38, `CameraPath` (dans `Ouverture`, `CameraPath`).
- **Dormant** : le service et le contrôleur ne tournent jamais. `ui/Cinematic.lua` ne sert qu'au slime d'`ancien` (client l.65 à 81).

### 3.7 Combat (joueur contre monstre)
- **Rôle** : attaques de base, compétences R/F, esquive, garde, finisseurs, armure, coups reçus.
- **Serveur** : `CombatActionService.lua` (intentions `CombatIntent` l.705 ; envoie `attacked`, `skillUsed`, `dodged` l.653 à 659),
  `CombatService.lua` (point de rencontre : `registerFoes` l.78, `foesNear` l.114, `setPlayerFoes` l.83), `SkillService.lua`
  (`UseSkill`, `UseArmorSkill`), `FinisherService.lua`, `DestinyService.lua`, `LoadoutService.lua`.
- **Client** : `controllers/combat/` (`CombatController`, `CombatFx`, `Performer`, `AnimPlayer`, `FxDirector`),
  `controllers/HitFeelController.lua`, `ui/CombatHud.lua`, `ui/SkillBar.lua`, `ui/ArmorSkillBar.lua`.
- **Logique** : `shared/logic/combat/` (`Moveset`, `Hitbox`, `ComboMachine`, `Choreo`, `Profiles`, `Ik`), `Skills.lua`,
  `SkillTargeting.lua`, `ArmorDefense.lua`, `Finisher.lua`. Données : `shared/data/combat/`, `SkillData.lua`, `CombatConfig.lua`.
- **Démarrage** : `CombatActionService`, `SkillService`, `FinisherService` dans `PLAYER_SERVICES` (init l.263 à 276).
- **Problème** : `CombatService.foesNear` ne renvoie des cibles que si un `registerFoes` a été appelé. En `val_daube`, aucun
  appelant ne tourne (§4). Le joueur frappe dans le vide. Les coups entre joueurs (`setPlayerFoes`) n'ont aucun appelant.
- **Tests** : `Skills` 26, `SkillTargeting` 7, `CombatCibles` 3, `CombatStatuts` 5, `CombatVisee` 4, `CombatLogout` 5.
  Aucun spec ne charge `SkillService` par son nom.

### 3.8 Monstres
- **Rôle** : monstres du Val d'Aube (`ReperesMonstresService`), IA (`MonsterService`), modèles 3D (`MonsterModelService`).
- **Fichiers** : `MonsterService.lua` (1 216 lignes), `ReperesMonstresService.lua`, `WorldService.lua` (ancien), `MonsterModelService.lua` ;
  logique `MonsterAI*.lua`, `Faune.lua`, `Spawning.lua` ; données `monstres/`, `ReperesMonstresData.lua`.
- **Démarrage** : `MonsterService.start` n'est appelé que par `WorldService` (ancien, l.1082), `DungeonLocalHost` (donjons éteints)
  et `ReperesMonstresService` (non lancé). `MonsterModelService` tourne en `val_daube` (init l.148), mais son `cloneFor` n'a aucun
  appelant dans `src` (constat dans l'arbre de travail).
- **Tests** : `ReperesMonstresService` 7, `ReperesMonstres` 8, `MonstresValSimulation` 5, `MonsterAI` 13. Ces specs chargent
  la chaîne sous Lune, mais aucun init ne la lance. `docs/chantiers/INVENTAIRE_CREATURES_OBJETS.md` (l.29) le dit déjà.

### 3.9 Donjons
- **Rôle** : la Cave qui respire et les autres donjons (`DungeonService`, `DungeonLocalHost`, `DungeonRun`).
- **Démarrage** : drapeau `dungeons` (init l.273 ; client l.230). **Aucun profil ne l'allume.**
- **Tests** : `DungeonService` 11, `DungeonSimulation` 10, `DungeonRegles`, `DungeonGen`, `DungeonAbus`. Aucun spec ne charge
  `DungeonLocalHost` ni `DungeonController`.

### 3.10 Mort, crime, PvP
- **Mort** : `DeathService.lua` (drapeau `death`, dans `val_daube`), logique `DeathFlow`, `DeathDrops`, `DeathPenalty`.
  En `val_daube`, presque aucune cause de mort : pas de monstre, pas de PvP, zones de danger éteintes (`hazards`).
- **Crime** : `shared/logic/Crime.lua`, `Bounty.lua`, `Prison.lua`, `Reputation.lua` ; données `CrimeData.lua`. Logique pure, testée
  (`Crime` 14, `Bounty` 11, `Prison` 11, `CrimeSimulation` 3). `DeathService` utilise `DeathDrops`, qui lit `Crime`. Aucun service
  ne fait vivre les règles de crime ni de prison.
- **PvP** : `shared/logic/Pvp.lua` (`Pvp` 13), `DuelRules.lua` (`DuelRules` 49). Remotes `PvpSetHostile` et `PvpState`
  (`remotes/Pvp.lua` l.15, l.22) et `Crime` (`remotes/Crime.lua`) déclarés, **sans handler serveur**.

### 3.11 Interface
- **Rôle** : menu, HUD, journal, panneau de dialogue, bandeaux, touches tactiles.
- **Fichiers** : `ui/MainMenu.lua`, `ui/Hud.lua`, `ui/StatusBar.lua`, `ui/Minimap.lua`, `ui/DialoguePanel.lua`, `ui/GuideHud.lua`,
  `ui/QuestMarker.lua`, `ui/pages/QuestJournalPage.lua`, `ui/TouchButtons.lua`, `ui/SettingsScreen.lua`.
- **Démarrage** : `MainMenu` (profil `menu` : `val_daube` oui, `balade` non). Le reste part de `PLAYER_CONTROLLERS`.
- **Tests** : `HudLayout`, `HudVisibility`, `HudMenuEntries`, `UiStringsCoverage`, `QuestViewModel`. `InterfaceMobile` n'a pas été relancé.

## 4. Dormant ou jamais appelé

Vérifié par recherche de nom dans `src/` et `tests/` (2026-12-29, 00 h 56 UTC). « (test) » : seul un spec le charge.

| Module | Constat |
|---|---|
| `NpcValDAubeService` | Aucune référence en `src`. Habitants jamais posés. |
| `OuvertureService`, `CielFenduService`, `CielFenduController` | Non lancés (branchement en cours, §3.5). |
| `OuvertureEcran` | Seulement dans `tools/ouverture/`. |
| `CinematicService`, `CinematicController` | Drapeau `cinematics` éteint partout. |
| `RiftService` | Drapeau `rifts` éteint ; le code dit « pas encore branché » (`ServerConfig.lua` l.88). |
| `ReperesMonstresService` | Aucun init. (test) |
| `WorldService`, `GreyboxService`, `CaveService`, `PoiService` | Ancien monde seulement. |
| `GatherService`, `LootService`, `RepasService`, `PecheService`, `ChestService`, `MarketService` | Hors `val_daube` et `balade`. |
| `FauneAmbianceController`, `NpcIdleController`, `RecolteController`, `TradeController` | Aucun init. |
| `DungeonService`, `DungeonLocalHost`, `DungeonController` | Drapeau `dungeons` éteint partout. |
| `TrainingDummyService`, `SpectateService` | Drapeau `training` éteint partout. |
| `CombatLogout`, `DuelRules`, `Spectate` | Logique seule. (test) |
| `Mastery`, `DangerZones`, `ContextHelp`, `Funnel`, `StoryProgress` | Logique seule. (test) |
| `LockOn` | Logique seule. Un client `Verrouillage.lua` (non commité) s'en approche. |
| `setPlayerFoes`, `setContested`, remotes `PvpSetHostile`, `PvpState`, `Crime` | Aucun appelant ni handler. |
| `TutorialHint` | Drapeau `tutorialHints` éteint en `val_daube` et `balade`. |

## 5. Défauts constatés (fichier:ligne)

- **D1 — Aucun monstre en `val_daube`.** `init.server.lua` ne lance ni `ReperesMonstresService` ni `WorldService`.
  Aucune cible, aucun coup, aucune quête « abattre ».
- **D2 — Les remplaçants ne s'activent jamais.** `StoryService.lua` l.72 appelle `StoryFlow.contextOf(state, data, extra)` sans `ready`.
  `StoryFlow.lua` l.136 renvoie alors l'objectif écrit. Les remplaçants (`slime_1`, `herbe_1`, `enclume`, `porte_de_la_cave`) restent inutilisés.
- **D3 — Référence morte.** `StoryFlow.lua` l.41 et l.127, `Ecriture.lua` l.61, `Lieux.lua` l.145 renvoient à `server/histoire/Attentes`,
  qui n'existe pas (`src/server/histoire/` ne contient que `Drapeaux`, `RecitComplet`, `Suite`).
- **D4 — Chapitre c0_02 bloqué.** `shared/data/histoire/Prologue.lua` l.113 : « tuer 5 petites bêtes » (`lien = "monstres"`). Sans D1 et D2, impossible.
- **D5 — Chapitre c0_03 bloqué.** `Prologue.lua` l.161 : « récolter 6 herbes pâles » (`lien = "recolte"`). `GatherService` absent de `val_daube`.
  La cuisine (`lien = "cuisine"`, l.184 et 197) n'a pas non plus de service lancé.
- **D6 — Chapitre c0_06 bloqué.** `Prologue.lua` l.289 : objectif « donjon », drapeau `dungeons` éteint (`ServerConfig.lua` l.118).
- **D7 — Tutoriel impossible à finir.** `GameEventMap.lua` l.210 (`gathered`) vient de `GatherService` (`resourceGathered`) ;
  l.225 (`lootPicked`) vient de `LootService`. Ces étapes ne sont pas optionnelles (`TutorialData.lua`). Le journal permet de sauter
  (`QuestJournalPage.lua` l.190 et l.201), mais aucune étape n'est marquée faite.
- **D8 — Étape PNJ du tutoriel.** `TutorialData.lua` l.134 à 135 : `npcTalked` sur `anse_aux_mouettes_forgeron`, PNJ de l'ancien prologue.
  En `val_daube`, le forgeron est `val_daube_forgeron` (`histoire/Gens.lua` l.45). **À vérifier.**
- **D9 — Bandeau d'indice éteint.** `init.client.lua` l.285 : `TutorialHint` dépend de `tutorialHints`, éteint en `val_daube`
  (`ServerConfig.lua` l.107). Ni indice, ni bouton « passer » à l'écran.
- **D10 — Doc périmée.** `docs/tutoriel_et_quete_principale.md` l.4 dit « Rien n'est branché au jeu ». Faux :
  `QuestService.lua` l.25 charge `TutorialService`.
- **D11 — Ouverture sans drapeau ni remote.** `OuvertureService.lua` l.7 cite `features.ouverture`, absent de `ServerConfig` au moment de l'analyse.
  La remote `Ouverture` n'est pas enregistrée (`RemoteDefinitionsExtra.lua`). `OuvertureData.lua` l.3 cite `OuvertureController`, alors absent.
- **D12 — Habitants jamais posés.** `NpcValDAubeService.lua` l.1 à 5 : service non lancé. Doublon avec `histoire/Gens.lua` (§3.4).
- **D13 — Points d'entrée PvP sans appelant.** `CombatService.lua` l.83 (`setPlayerFoes`), `DeathService.lua` l.128 (`setContested`),
  `remotes/Pvp.lua` l.15 et l.22 (handlers absents).
- **D14 — Ordre de démarrage non garanti (à vérifier).** `StoryService.lua` l.9 demande de démarrer avant `NpcService.spawnWorld`,
  mais chaque service part dans son propre fil (`task.spawn`). Risque faible : `NpcService.start` attend `Workspace.World`.
- **D15 — Prologue en double (§3.2). D16 — Mort sans cause en `val_daube` (§3.10).**
- **D17 — Specs sans module nommé.** `SkillService`, `TutorialService`, `DialogueService`, `DialogueController`, `DungeonLocalHost`,
  `DungeonController`, `GuideHud`, `TutorialHint`, `OuvertureService` : aucun spec ne les charge par leur nom.

## 6. Dix points à corriger, classés

1. **Faire apparaître les monstres en `val_daube`** (D1) : lancer `ReperesMonstresService` (et ce qu'il faut de `MonsterService`),
   ou un chemin équivalent. Débloque D4 et les quêtes « tuer ». Pilote : `init.server.lua`.
2. **Transmettre `ready` dans `StoryService`** (D2) : domaines prêts (monstres, forge, récolte, cuisine, donjons) passés à
   `StoryFlow.contextOf` (`StoryService.lua` l.72). Sans cela, les remplaçants restent morts.
3. **Lancer `GatherService` en `val_daube`** (D5, D7) : débloque c0_03 et l'étape « récolte » du tutoriel.
4. **Trancher le donjon en `val_daube`** (D6) : allumer `dungeons`, ou écrire un remplaçant (`Prologue.lua` l.289).
5. **Lancer `LootService` ou changer l'étape « butin »** (D7) : sinon le tutoriel ne finit jamais.
6. **Corriger l'identifiant du PNJ de l'étape « pnj »** (D8) : viser `val_daube_forgeron`, après vérification (`TutorialData.lua` l.135).
7. **Allumer `tutorialHints` en `val_daube`** (D9), ou offrir un autre moyen de passer une étape.
8. **Lancer `NpcValDAubeService`** et supprimer le doublon `Gens.lua` / `NpcValDAube.lua` (D12, §3.4).
9. **Finir le branchement de l'ouverture** (D11) : drapeau, remote, `OuvertureService`, `CielFenduController`. Corriger `OuvertureData.lua` l.3.
10. **Nettoyer doublons et morts** : prologue en double (D15), remotes PvP et Crime sans handler (D13), doc tutoriel (D10).
    Décider pour `rifts` et `cinematics` : allumer ou retirer.

## 7. Tests ciblés (relancés le 2026-12-29, vers 00 h 50 UTC)

Un par un, sans modification de test.

- Tout passe, sauf `DialogueEffets` : **un échec observé une fois** dans une série, puis 16 passés à la relance
  (**à vérifier** : instable, ou modifié par un autre agent pendant la série).
- Passent maintenant (figuraient dans la liste de départ de `docs/reprise/PROGRES.md`) : `HistoireRecit`, `RemotesCroises`, `WiringStatic`.
  Non relancés : `NpcLocal`, `AmbientParticles`, `InterfaceMobile`.
- Totaux (passés, 0 échec sauf mention) : StoryFlow 21, StoryProgress 61, QuestFlow 53, QuestGuide 17, QuestJournal 29, MainQuest 40,
  MainQuestParcours 8, TutorialPlan 32, TutorielEtChapitre 5, DialogueFlow 41, DialogueTree 53, NpcValDAube 44, Ouverture 17,
  OuvertureSession 6, CielFendu 10, CinematicFlow 36, CinematicPlan 38, Fissure 5, Rift 4, Skills 26, SkillTargeting 7,
  CombatCibles 3, CombatStatuts 5, CombatVisee 4, CombatLogout 5, DuelRules 49, Pvp 13, Crime 14, CrimeSimulation 3, Prison 11,
  Bounty 11, DeathFlow 10, DeathPenalty 8, MortServeur 19, MonsterAI 13, ReperesMonstresService 7, ReperesMonstres 8,
  MonstresValSimulation 5, DungeonService 11, DungeonSimulation 10, Guide 16, Hazard 14, LockOn 48, Spectate 32, TrainingDummy 28,
  Npc 36, NpcHabitants 11, NpcSchedule 24, HistoireRecit 19, RemotesCroises 6, WiringStatic 17.

## 8. Parcours réel d'un joueur dans `val_daube`, minute par minute

Théorique : lu dans le code, **non testé en Studio**. Les minutes sont des ordres de grandeur.

- **0 min** : le serveur lance le profil. `StoryService` vérifie `quests`, `dialogue` et les textes `Histoire` (l.437). Le client
  affiche le menu d'arrivée (`menu = true`).
- **0 à 1 min** : le menu attend « Jouer » (modules démarrés en 12 s au plus). Pas de scène d'ouverture ni de slime.
- **1 min** : le joueur apparaît ; `PlayerService` charge le profil (refus si la sauvegarde est indisponible).
- **1 à 3 min** : tutoriel. Marcher, tourner la caméra, attaquer (`attacked` part même sans cible), esquiver, compétence R ou F,
  inventaire, équiper, carte. Aucun indice à l'écran (D9) ; restent la flèche du guidage et le journal.
- **3 min** : le tutoriel bute sur « récolte » et « butin » (D7) ; il ne finit que par le journal.
- **3 à 6 min** : c0_00, la fête (choix de la lanterne), puis toucher la lanterne. Le point n'apparaît qu'à proximité
  (`StoryService.lua` l.131 à 160). **À vérifier** que le point existe dans le monde.
- **6 à 10 min** : c0_01, parler à quatre habitants, toucher le four et le poulailler. **À vérifier** que ces PNJ apparaissent dans `Workspace.World`.
- **10 à 13 min** : c0_02, le forgeron (scène), puis trois éclats à ramasser dans l'ordre.
- **13 min, BLOCAGE 1** : « tuer 5 petites bêtes » (D4). Aucune bête n'existe (D1), aucun remplaçant ne s'active (D2).
  Aucune commande ne permet de sauter une étape d'histoire. Le joueur reste ici.
- **Si l'on passait** : c0_03 bloque sur « récolter 6 herbes pâles » (D5), puis c0_06 sur le donjon (D6).
- **En continu** : aucune mort possible (D16), aucun monstre à combattre. La progression ne vient que des quêtes et de l'XP du tutoriel.
  Le joueur peut rester longtemps sans rien d'utile à faire, hors de l'histoire.
