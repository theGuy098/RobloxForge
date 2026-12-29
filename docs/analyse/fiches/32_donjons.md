# Fiche lot 32 : donjons et monde vivant

Date : 29 décembre 2026. Périmètre : 49 fichiers du lot 32 (registre `docs/analyse/REGISTRE.csv`, lignes 869 à 917). Les 49 ont été lus. Aucune commande, aucun test.

Légende : **vu** = ligne lue, citée `fichier:ligne` ; **supposé** = non prouvé, à vérifier.

## 1. Une ligne par fichier

### Serveur : donjons
| Fichier | Ce qu'il fait vraiment | Appelé par | État |
|---|---|---|---|
| `src/server/services/DungeonService.lua` (809 l.) | Entrées `enter` l.455, `request` l.551, `leave` l.559, battement 0,15 s `step` l.738, `start` l.774. Récompenses `pay` l.124, choix `settleChoice` l.170. Démarre seulement si `LocalHost.missing()` est vide (l.779-785). Remotes `DungeonEnter`, `DungeonLeave` l.795-797. | `init.server.lua:273` `startFeature("dungeons")` | DORMANT : `features.dungeons` éteint (`ServerConfig.lua:118`) |
| `src/server/services/DungeonLocalHost.lua` (1072 l.) | Hôte dans la même place : zone désertique `BASE` l.28, 8 emplacements l.29-30. Gabarit `build` l.434, ennemis `spawnMonster` l.130 et `host.foes` l.695, boss `spawnBoss` l.738, repères `prompt` l.215, entrée `entrance` l.946, liaisons `deps()` l.1012 (`MonsterService.register` ou `start` l.1023-1026). | `DungeonService.lua:779, 785` | DORMANT (même drapeau) |
| `src/server/donjons/DungeonChoix.lua` (20 l.) | Choix final de la Cave : flag `dormeur`, issues `tue` et `libre`, lingots pour `tue` l.14-17. | `DungeonService.lua:21, 171, 327, 449` | Données seules, DORMANT avec la Cave |
| `src/server/donjons/DungeonEntrees.lua` (13 l.) | Entrée de la Cave : `lieu` (-2864, 4992) sous le moulin de Brèchemoulin, `attente` (-600, 7055) l.7, l.10. | `DungeonLocalHost.lua:21, 947` | PRÊT À BRANCHER (données) |
| `src/server/donjons/DungeonFiches.lua` (238 l.) | Fiches de dix donjons non construits, index `byId` l.232-235. | Aucun lecteur dans `src` (grep : seul l'en-tête l.4 le cite) | DOUBLON / DORMANT (voir §5) |

### Serveur : monde vivant
| Fichier | Ce qu'il fait vraiment | Appelé par | État |
|---|---|---|---|
| `src/server/services/ChantierService.lua` (231 l.) | Dons aux chantiers `give` l.100, `work` l.150, `crate` l.158, `info` l.190, plaque en cache 5 min l.210-221. Vérifie lieu, sac, puis retire (`record` l.85). | `init.server.lua:188` (imbriqué sous `if features.worldState`) puis `:189` `startFeature("chantiers")` | DORMANT (`worldState` et `chantiers` éteints, `ServerConfig.lua:82-83`) |
| `src/server/services/ChestService.lua` (260 l.) | Coffres du monde : `stream` l.153 pose les coffres proches, `onTrigger` l.79 ouvre une fois par joueur, délai `respawnHours`. | `init.server.lua:239` `service("ChestService")`, actif seulement si listé dans le profil (`wanted`, l.23, 38) ; `ServerConfig.lua:275` le liste pour l'ancien profil | ANCIEN JEU seulement |
| `src/server/services/CityAttackService.lua` (204 l.) | Ville attaquée : `act` l.50, `step` l.92 chaque seconde, `isClosed` l.76 pour forge, coffre, marché, règlement via `CityAttack.verdict`. | `init.server.lua:215` (sous `worldState`) | DORMANT (`cityAttacks` éteint, `ServerConfig.lua:84`) |
| `src/server/services/HazardService.lua` (145 l.) | Règle des régions, `update` l.57 chaque seconde (`TICK` l.30), vitesse par attributs l.38-41, `HazardState` au changement. | `init.server.lua:181` `startFeature("hazards")` | DORMANT (`hazards` éteint, `ServerConfig.lua:81`) |
| `src/server/services/MountService.lua` (326 l.) | Montures et planeur : `tick` l.201 sur Heartbeat l.314, remotes `MountSummon` l.273, `MountDismiss` l.284, `GliderToggle` l.294. Possession lue dans `data.mounts` l.47-54, champ absent du profil (commentaire l.44-46). | `init.server.lua:127` `startFeature("mounts")` | DORMANT (`mounts` éteint, `ServerConfig.lua:73` : « champ de profil `mounts` à définir avant activation ») |
| `src/server/services/PoiService.lua` (224 l.) | Lieux à explorer : `stream` l.154, `spawnPoi` l.121, gardes `populate` l.67, coffres via `ChestService.place` l.140. Eau ou pente : jamais réessayé (l.185). | `init.server.lua:248` `service("PoiService")`, selon `wanted` ; `ServerConfig.lua:277` | ANCIEN JEU seulement |
| `src/server/services/WorldEventService.lua` (96 l.) | Annonce des évènements mondiaux : `tick` l.56, envoi `WorldEventState` à la connexion après 3 s (l.74-80). `recordKill` l.41. | `init.server.lua:169` `startFeature("worldEvents")` | DORMANT (`worldEvents` éteint, `ServerConfig.lua:109`) |
| `src/server/services/WorldStateService.lua` (170 l.) | État commun : DataStore `Monde_v1` l.26, MemoryStore pour `evenements` l.49-63, MessagingService l.65-85, `BindToClose` l.155, boucle 5 s l.158-166. | `init.server.lua:184` `startFeature("worldState")` ; aussi `OuvertureService.lua:105, 186` (hors lot) | DORMANT (`worldState` éteint, `ServerConfig.lua:82`) |

### Client
| Fichier | Ce qu'il fait vraiment | Appelé par | État |
|---|---|---|---|
| `src/client/controllers/ChestController.lua` (147 l.) | Coffres ouverts par CE joueur (`ChestState` l.97, `ChestOpened` l.101), couvercle animé 0,7 s l.64-73, relance toutes les 5 s l.124-133. | `init.client.lua` (non lu) | ANCIEN JEU (registre) |
| `src/client/controllers/DungeonController.lua` (134 l.) | Traduit les invites `DonjonRepere` l.93-104, affiche la salle `DungeonState` l.82-91 et les phrases `DungeonNotice` l.69-80. | `init.client.lua` (non lu) | DORMANT (registre : aucun profil) |
| `src/client/controllers/HazardController.lua` (118 l.) | Jauge `ScreenGui` `Hazard` l.46-72, écoute `HazardState` l.108, titre `monde_<kind>_nom` l.88. | `init.client.lua` (non lu) | DORMANT |
| `src/client/controllers/MountController.lua` (132 l.) | Touches M l.24, 100-106 et G l.25, 107-108 ; état `MountChanged` l.116 ; `request` l.65-71. | `init.client.lua` (non lu) | DORMANT |
| `src/client/controllers/WorldEventController.lua` (80 l.) | Reçoit `WorldEventState` l.44, garde le dernier état, diffuse via `onChanged` l.67. | `WorldEventBanner.lua:15, 94` | DORMANT (`worldEvents`) |
| `src/client/ui/WorldEventBanner.lua` (109 l.) | Bandeau : « dans X min », « est là », « vaincu », sinon nom de saison (`textOf` l.23-41, clés `ui_evenement_*`). | `init.client.lua` (non lu) | DORMANT (`worldEvents`) |

### Données
| Fichier | Ce qu'il fait vraiment | Consommé par | État |
|---|---|---|---|
| `src/shared/data/ChantierData.lua` (111 l.) | Quatre chantiers l.57-108, `cloche_du_val_d_aube` verrouillé par l'histoire l.101. | `ChantierService.lua:9`, `Chantier.lua:4` | PRÊT À BRANCHER |
| `src/shared/data/ChestData.lua` (82 l.) | Quatre raretés l.11-60, répartition l.64-69, densité l.71-78. | `ChestService.lua:14`, `PoiService.lua:11`, `ChestPlan` | ANCIEN JEU |
| `src/shared/data/CityAttackData.lua` (49 l.) | Semaine, 15 h à 21 h UTC l.10-11, vagues 0/300/600 s l.13, règlement l.15-17, seuil 60 % l.19. | `CityAttackService.lua:9`, `CityAttack.lua:10` | PRÊT À BRANCHER |
| `src/shared/data/CrimeData.lua` (57 l.) | Barème horaire l.9-17, prime, amende, chasseurs. | `Crime.lua:6` | PRÊT À BRANCHER (registre : `prepare`) |
| `src/shared/data/DungeonData.lua` (196 l.) | Cinq donjons l.62-193, difficultés l.33-36, énigmes l.39-56. | `DungeonGen.lua:31, 202, 206, 402, 464, 714` (hors lot) | DOUBLON partiel avec `DungeonFiches` (§5) |
| `src/shared/data/HazardData.lua` (143 l.) | Jauge 100 l.17, neuf régions `rules` l.42-132, abris l.135-140. | `HazardService.lua:10`, `Hazard` (hors lot) | PRÊT À BRANCHER |
| `src/shared/data/MountData.lua` (148 l.) | Neuf montures l.45-145, vitesse `16 × speedMultiplier` l.11, sources en français en dur. | `MountService.lua:15`, `remotes/Mounts.lua:9-25` | PRÊT À BRANCHER |
| `src/shared/data/PoiData.lua` (73 l.) | Quatre types l.15-61, palettes l.64-69. | `PoiService.lua:15`, `PoiPlan`, `PoiBuilder` | ANCIEN JEU |
| `src/shared/data/PoiExtraData.lua` (208 l.) | Vingt-deux points l.24-204, sept types l.13-21. | `PoiExtra.lua:8, 70, 95, 104` (hors lot) ; aucun appel dans `src/server` (grep) | DORMANT (aucun consommateur) |
| `src/shared/data/PrisonData.lua` (60 l.) | 34 cellules l.6-17, peine 180 à 900 s l.29-30, évasion l.42-54. | `Prison.lua:9` (hors lot) | DORMANT (cathédrale non posée, l.3-4) |
| `src/shared/data/PvpData.lua` (20 l.) | `safeRegions` l.6, `townOutskirts` 800 l.8, protection niveau 5 l.10. | `Pvp.lua:6`, `CombatLogout.lua:6` (hors lot) | PRÊT À BRANCHER |
| `src/shared/data/RelicData.lua` (222 l.) | Vingt-quatre reliques en quatre emplacements l.12, dix effets l.15-26, cycles 1 à 5 l.33-39. | `RelicFlow.lua` (hors lot) | DORMANT (`endgameEnabled = false` l.9) |
| `src/shared/data/SeasonEventData.lua` (91 l.) | Six événements l.15-86, bonus plafonné 0,25 l.12, total 0,40 l.13. | `SeasonEvents.lua:10` (hors lot) | PRÊT À BRANCHER |
| `src/shared/data/donjons/CaveQuiRespire.lua` (314 l.) | La Cave : salles l.81-159, vagues, énigme `lampes` l.100-107, boss `dormeur` l.161-285, issues l.289-312. | `DungeonService.lua:15`, `DungeonLocalHost.lua` | DORMANT (`dungeons`) |
| `src/shared/data/donjons/Reapparition.lua` (22 l.) | Délai de réapparition des boss, défaut 900 s l.6. | `ReperesMonstresService.lua:20, 196-197` (hors lot) | EN LIGNE si `ReperesMonstresService` tourne (hors lot) |
| `src/shared/data/donjons/Reglages.lua` (71 l.) | Groupe l.49, trois difficultés l.16-46, durées l.52-62, préparation `potion_soin_sup` l.68. | `DungeonService.lua:16`, `DungeonLocalHost.lua:19` | DORMANT (`dungeons`) |

### Remotes et textes
| Fichier | Ce qu'il fait vraiment | État |
|---|---|---|
| `src/shared/data/remotes/Chantier.lua` (45 l.) | `ChantierInfo`, `ChantierGive`, `ChantierWork`, `ChantierCrate`. | Enregistré `RemoteDefinitionsExtra.lua:34` |
| `src/shared/data/remotes/Crime.lua` (39 l.) | `CrimeFine`, `CrimeSurrender`, `CrimeRepair`, `CrimeDeposit`, `BountyBoard`, `BountyTake`, `PrisonWork`, `PrisonWorkDone`, `PrisonEscape` ; push `CrimeState`, `PrisonState`. | `RemoteDefinitionsExtra.lua:38` |
| `src/shared/data/remotes/Donjon.lua` (48 l.) | `DungeonEnter`, `DungeonLeave`, push `DungeonState`, `DungeonNotice`. | `RemoteDefinitionsExtra.lua:40` |
| `src/shared/data/remotes/Hazard.lua` (23 l.) | Push `HazardState`. | `RemoteDefinitionsExtra.lua:33` |
| `src/shared/data/remotes/Mounts.lua` (59 l.) | `MountSummon` (identifiants connus seulement), `MountDismiss`, `GliderToggle`, push `MountChanged`. | `RemoteDefinitionsExtra.lua:27` |
| `src/shared/data/remotes/Pvp.lua` (29 l.) | `PvpSetHostile` (event), push `PvpState`. | `RemoteDefinitionsExtra.lua:37` |
| `src/shared/data/remotes/WorldEvents.lua` (26 l.) | Push `WorldEventState`. | `RemoteDefinitionsExtra.lua:30` |
| `src/shared/data/textes/Crime.lua` (87 l.) | Textes fr et en du crime, prison, primes (l.3-85). | Clés complètes en fr et en. |
| `src/shared/data/textes/Donjon.lua` (137 l.) | Textes fr et en des donjons et de la Cave (l.3-135). | Clés en fr et en, complètes. |

### Logique pure (`src/shared/logic/`)
| Fichier | Ce qu'il fait vraiment | État |
|---|---|---|
| `Chantier.lua` (206 l.) | Avancement `progress` l.52, don `planGift` l.105 (appelle `Transaction.apply(bag, ops)` l.129), effort `planEffort` l.143, transport l.165, plaque l.181. | PRÊT À BRANCHER |
| `ChestBuilder.lua` (296 l.) | Modèle de coffre à quatre raretés l.22-58, couvercle `setLid` l.277. Environ quarante pièces pour un légendaire (supposé, non compté). | ANCIEN JEU |
| `ChestPlan.lua` (256 l.) | Placement déterministe par case `decideCell` l.185 ; routes, villes, cachettes. | ANCIEN JEU |
| `CityAttack.lua` (214 l.) | Calendrier `ofWeek` l.41, phases l.69, bataille `tick` l.148, `act` l.173, verdict l.104. | PRÊT À BRANCHER |
| `Crime.lua` (367 l.) | État innocent, suspect, criminel, prison ; `aggression` l.161, `murder` l.176, `tick` l.214, `payFine` l.267, `repair` l.288, `deposit` l.324. | PRÊT À BRANCHER (registre : `prepare`) |

## 2. Comment ça marche ensemble
- **Donjon (dormant)** : la porte d'entrée (`LocalHost.entrance`, `DungeonLocalHost.lua:946`) envoie `DungeonEnter` → `DungeonService.request` (`:551`) → `enter` (`:455`) vérifie la distance, la préparation héroïque, le groupe, puis `create` (`:399`) bâtit le gabarit via `host.open` (`DungeonLocalHost.lua:487`). Chaque battement (`step` `:738`) fait avancer `DungeonRun` ; les évènements sont appliqués par `dispatch` (`:273`) : ennemis (`host.foes`), boss (`host.boss`), récompenses (`pay`), choix (`settleChoice`). Les textes partent en `DungeonNotice` et l'état en `DungeonState`.
- **Monde ouvert** : `WorldStateService.start` (`:129`) crée le nœud partagé. Les chantiers, la ville attaquée, les évènements mondiaux et la règle de région lisent ou écrivent ce nœud. Tous sont éteints.
- **Montures** : le client envoie `MountSummon`, `GliderToggle` ; `MountService` (`:273-305`) répond `{ok, reason}` et pousse `MountChanged`. Il fixe la vitesse et le planeur, pas le client.
- **Coffres et lieux (ancien jeu)** : `PoiService.stream` pose les lieux, qui posent des coffres via `ChestService.place` ; le coffre est ouvert par `onTrigger` et la sauvegarde note le délai personnel (`chests[id]`).

## 3. État, un seul mot par système
- Donjon « La Cave qui respire » : **DORMANT**, drapeau éteint, jamais vu dans Studio (`ServerConfig.lua:118`).
- Chantiers : **DORMANT** (`worldState` et `chantiers`).
- Ville attaquée : **DORMANT** (`cityAttacks`).
- Règle des régions : **DORMANT** (`hazards`).
- Montures et planeur : **DORMANT** (`mounts`, champ `mounts` absent du profil).
- Évènements mondiaux : **DORMANT** (`worldEvents`).
- État commun : **DORMANT** (`worldState`).
- Coffres du monde et lieux à explorer : **ANCIEN JEU** (liste `services` de l'ancien profil, `ServerConfig.lua:275-277`).
- Prison, crime, reliques, saisons : **PRÊT À BRANCHER** côté données et logique. Leur service n'est pas dans ce lot.
- DOUBLON : `DungeonData` contre `DungeonFiches` (§5). `PoiExtraData` n'a aucun service qui l'appelle.

## 4. Pour brancher (sans rien faire ici)
- Donjons : allumer `features.dungeons` (`ServerConfig.lua:118`) ; le profil doit lister les services concernés. Remotes déjà déclarés (`RemoteDefinitionsExtra.lua:40`). Textes `donjon_*` complets en fr et en. Pièce `art/export/donjons/cave_*.glb` attendue (`CaveQuiRespire.lua:4`), sinon gabarit provisoire.
- Chantiers : `worldState` puis `chantiers` (`ServerConfig.lua:82-83`). Champ `chantiers` à ajouter au monde partagé.
- Montures : champ de profil `mounts` avant d'allumer (`ServerConfig.lua:73`) ; sinon aucune monture ne se débloque.
- Évènements mondiaux : `worldEvents` (`ServerConfig.lua:109`) ; `GameEvents.lua:67` vérifie ce drapeau avant d'appeler `recordKill`.
- Règle des régions : `hazards` (`ServerConfig.lua:81`) ; dépend de `Wind`, `DayNight` et `Region` (hors lot).

## 5. Pièges et bugs vus (fichier:ligne)
1. **Deux jeux de données pour les mêmes donjons, en désaccord.** `DungeonData.lua:65-73` (Galeries du Phare, niveaux 10-20) contre `DungeonFiches.lua:29-33` (niveaux 30-42). Idem Sylve : `DungeonData.lua:116-120` 45-60, `DungeonFiches.lua:27-33` 20-30. Marais : `DungeonData.lua:143-147` 62-80, `DungeonFiches.lua:69-75` 42-58. Col gelé : `DungeonData.lua:169-173` 130-150, `DungeonFiches.lua:129-135` 100-125. Vocabulaires d'énigme différents (`leviers`, `plaques`, `torches`, `runes` contre `ordre`, `rythme`, `maintien`). Cinq donjons contre dix. Un seul doit rester.
2. **`DungeonFiches.lua` n'a aucun lecteur** dans `src` (grep). Ses dix donjons ne peuvent pas être lancés.
3. **Durées divergentes** : `Reglages.lua:9` vise 15 à 25 min ; `DungeonData.lua:76, 102, 129` vise 20 à 35 min.
4. **Boss retirés cités par les données vivantes** : `Reapparition.lua:10-19` et `DungeonFiches.lua` citent `cerf_blanc_des_brumes`, `mere_des_noyes`, `gardien_du_col_glace`, `cendrier_premier`, `souvenir_du_premier_forgeron` (retirés selon `docs/analyse/MONSTRES.csv`). Pas de spawn ici (donnée seule), mais `DungeonData.lua:152, 178` les utilise aussi.
5. **Vagues de la Cave en monstres « intermédiaires »** (`CaveQuiRespire.lua:85-158` : `mulot_meunier`, `gelatin`, `loup_gris`, `rainette_perlee`, etc.). Le registre dit « provisoire, décision du créateur en attente ». Non retirés, mais à trancher avant d'allumer.
6. **Coût de pose** : `DungeonLocalHost.lua:95-99` et `:1023-1026`, et `ChestBuilder.lua:93-274` (environ quarante pièces par légendaire, supposé). Pas mesuré.
7. **Possible double débit du sac** : `Chantier.lua:129` appelle `Transaction.apply(bag, ops)` puis `ChantierService.lua:133` appelle `take`. Si `Transaction.apply` modifie `bag` (`Transaction.lua:77`, hors lot), le sac est débité deux fois. À vérifier, non prouvé.
8. **Ordre d'évaluation du boss mondial** : `WorldEventService.lua:41` `recordKill` est appelé depuis `GameEvents.lua:76` avec `os.time()`, sans contrôle que le boss existe. Mineur.
9. **Message en dur** : `ChestService.lua:41-46` et `:135-136` écrivent « Coffre », « Ouvrir », « épique », « légendaire » en français, sans `Strings`. Non traduit en anglais.
10. **Textes en français en dur dans les données** : `MountData.lua:54-131` (`source`), `PoiData.lua:24-59` (`title`), `DungeonData.lua:41-55` (`label`).
11. **Import dans ChestPlan** : `ChestPlan.lua:10` `require("./Seeded")` ne suit pas le motif `if game ~= nil` de `CityAttack.lua:10` et `Crime.lua:6`. Peut-être bien géré par la chaîne de build (le motif `require("./X")` est répandu dans `src/shared/data`). Pas de bug prouvé.
12. **Coût du tirage de routes** : `ChestPlan.lua:85-94` parcourt tous les segments pour chaque cellule. Côté serveur seulement, pas mesuré.
13. **Plaque** : `ChantierService.lua:211-221` met en cache la plaque par chantier pour 5 min. La plaque ne dépend pas du joueur (`Chantier.lua:181`), donc pas de fuite entre joueurs. Vu, pas un bug.

## 6. Écarts avec le plan et le guide
Le plan directeur et `GUIDE_INTERFACES_ET_JEU.md` ne sont pas dans ce lot : écart non vérifié ici. Les en-têtes parlent d'un donjon « Éteint par défaut » et d'une Cave « jamais vue dans Studio » (`DungeonService.lua:10`, `ServerConfig.lua:118`), ce qui confirme l'état dormant, sans plus.

## 7. Non lu ou non vérifié
- Tous les fichiers du lot sont lus en entier.
- Hors lot, cités et non lus : `DungeonRun`, `DungeonRooms`, `DungeonProgress`, `DungeonBreath`, `DungeonGen`, `Hazard`, `Wind`, `DayNight`, `Mounts`, `MountFlow`, `Prison`, `Pvp`, `CombatLogout`, `RelicFlow`, `SeasonEvents`, `PoiExtra`, `PoiPlan`, `PoiBuilder`, `Transaction` (sauf une ligne grep), `ReperesMonstresService`, `GameEvents` (lignes 63-76 par grep), `OuvertureService`.
- `init.client.lua` : non lu, donc l'appelant réel des contrôleurs client est supposé.
- `init.server.lua` : lu lignes 23-41 et les `startFeature` par grep.
- Non prouvé : que `ChestService` et `PoiService` ne sont listés que dans l'ancien profil (vu `ServerConfig.lua:275-277` seulement).
- Non prouvé : l'émission réelle d'un fait « boss mondial vaincu » qui appelle `recordKill`.
