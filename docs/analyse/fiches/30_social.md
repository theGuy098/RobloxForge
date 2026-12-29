# Fiche lot 30 : social

Date : 29 décembre 2026. Périmètre : 41 fichiers du lot 30 (source : `docs/analyse/REGISTRE.csv`, lignes 793 à 833). Aucune commande lancée (PC faible) : Read, Grep, Write uniquement.

Légende : **vu** = lu dans le fichier (fichier:ligne). **supposé** = non prouvé. **structure** = lecture partielle, forme vérifiée par grep.

## 1. Une ligne par fichier

### Client (controllers)
| Fichier | Ce qu'il fait (vu) | Appelé par (vu) | État |
|---|---|---|---|
| `src/client/controllers/EmoteController.lua` | Roue des gestes (touche O, l.317-322), phrases en bulle (l.160), relais `GesturePlayed` (l.327), arrêt au pas (l.302-306). | `init.client.lua:266` (`startOptional "emotes"`) | EN LIGNE si le drapeau `emotes` est vrai |
| `src/client/controllers/HouseController.lua` | Reçoit `HouseState` (l.78), envoie `HousePlace`, `HouseRemove`, `StorageDeposit`, `StorageWithdraw` (l.95-110). Pas d'interface. | `init.client.lua:251` (`house`) | EN LIGNE si `house` vrai ; `house = false` (`ServerConfig.lua:74`) |
| `src/client/controllers/LeaderboardController.lua` | Écoute `LeaderboardData` (l.59), demande `LeaderboardRequest` (l.84), une fois par minute côté client (l.79). | `init.client.lua:257` (`leaderboards`) | EN LIGNE si `leaderboards` vrai ; `false` (`ServerConfig.lua:78`) |
| `src/client/controllers/LiveOpsController.lua` | `PatchNotesPending` (l.82), `PatchNotesRequest` (l.91), ouvre `PatchNotesPopup` (l.61), envoie `PatchNotesSeen` (l.62). `sendFeedback` (l.99) sans appelant (son commentaire l.98). | `init.client.lua:297` (`liveOps`) | EN LIGNE si `liveOps` vrai ; `false` (`ServerConfig.lua:105`) |
| `src/client/controllers/RewardController.lua` | `DailyRewardState` (l.108), `AchievementUnlocked` (l.115), `AchievementProgress` (l.127), `DailyRewardClaim` (l.146). | `init.client.lua:285` (`rewards`) | EN LIGNE si `rewards` vrai |
| `src/client/controllers/SocialController.lua` | `PartyState` (l.128), `ChatMessage` (l.129), journal borné à 100 (l.30, l.108). API `invite`, `respond`, `leave`, `kick`, `sendChat` (l.170-192). | `init.client.lua:294` (`social`) | EN LIGNE si `social` vrai |

### Interface (ui)
| Fichier | Ce qu'il fait (vu) | Appelé par | État |
|---|---|---|---|
| `src/client/ui/DailyRewardPopup.lua` | Carte de récompense ouverte une fois par état réclamable (clé l.227). Le bouton appelle `RewardController.claimDaily` (l.197). `start` l.241 lit l'état courant (l.256). Aucun montant inventé côté client. | `start` non vu (grep à faire) | supposé : PRÊT, appelant non trouvé |
| `src/client/ui/PatchNotesPopup.lua` | Liste « Nouveautés », bouton « Compris » qui rappelle le callback (l.93-98). `show` l.158. | `LiveOpsController.lua:61` | EN LIGNE si LiveOps actif |
| `src/client/ui/pages/AchievementsPage.lua` | Page Succès (l.66-109), lit `RewardController.getAchievementProgress` (l.115), `start` l.183. | `Hud.lua:112` (vu par grep) | EN LIGNE (page appelée par Hud) |

### Serveur (services, factions)
| Fichier | Ce qu'il fait (vu) | Appelé par (vu) | État |
|---|---|---|---|
| `src/server/factions/FactionsOmbre.lua` | Trois factions cachées : `join` (l.315), `task` (l.336), soupçon qui mène à un procès à 100 (l.283-296), mission double (l.402-432), procès (l.436-482), `daylight` (l.363). Aucun `require` dans `src`. | aucun (grep `Ombre`/`FactionsOmbre`) | DORMANT |
| `src/server/services/AdminService.lua` | Console d'admin. Inactive sans UserId (l.139). Exécuteurs `give`, `tp`, `kick`, `heal` (l.52-107). `ban`, `mute`, `announce`, `setlevel`, `spawn` sans exécuteur (l.48-49). | `init.server.lua:154` (`admin`) | INCOMPLET ; `admin = false` (`ServerConfig.lua:92`) |
| `src/server/services/ChatService.lua` | `ChatSend` (l.155), routage `ChatChannels.route` (l.114), filtre `TextService:FilterStringAsync` (l.79-88), diffusion filtrée par destinataire (l.92-100, l.141). Un texte non filtré n'est jamais diffusé. | `init.server.lua:83` (`social`) | EN LIGNE si `social` vrai |
| `src/server/services/GestureService.lua` | Relais des gestes à moins de 120 studs (l.17, l.30-41), écoute `PlayGesture` (l.69), émet `GesturePlayed` (l.38). Vérifie l'identifiant et la cadence (l.43-53). | `init.server.lua:178` (`emotes`) | EN LIGNE si `emotes` vrai |
| `src/server/services/HouseService.lua` | Maison et coffre : 4 remotes (l.99-133), écrit seulement si `HouseFlow` réussit (l.70-73). | `init.server.lua:130` (`house`) | EN LIGNE si `house` vrai ; `false` |
| `src/server/services/LeaderboardService.lua` | OrderedDataStore par semaine (l.44-62), `UpdateAsync` (l.116-122), file et boucle 5 s (l.32, l.247-258), studio exclu (l.145, l.226). | `init.server.lua:151` (`leaderboards`) | EN LIGNE si vrai ; `false` |
| `src/server/services/LiveOpsService.lua` | Notes de patch et retours. Notes validées au chargement (l.47), push à la connexion (l.153-155), remotes (l.159-172), filtre TextService (l.63-74). | `init.server.lua:86` (`liveOps`) | EN LIGNE si vrai ; `false` |
| `src/server/services/PartyService.lua` | Groupes en mémoire (l.18), remotes `PartyInvite/Respond/Leave/Kick` (l.161-164), diffusion `PartyState` (l.37-56, l.85-92), départ à la déconnexion (l.168-183). `groupIdOf` (l.153). | `init.server.lua:80` (`social`) ; `ChatService.lua:15` ; `SpectateService.lua:14` | EN LIGNE si `social` vrai |
| `src/server/services/RewardService.lua` | Récompense quotidienne `claimDaily` (l.122-145, état enregistré avant octroi l.136), succès `notifyStat` (l.150-196), progression à cadence (l.65-98), réputation (l.200-230). | `init.server.lua:89` (`rewards`) | EN LIGNE si `rewards` vrai |
| `src/server/services/SpectateService.lua` | Spectateur d'un membre vivant du groupe. Remotes `SpectateRequest/Stop` (l.116-117), contrôle chaque seconde (l.119-124). Attribut `InPrivateDungeon` (l.21), posé par aucun service selon son commentaire (l.19-20). | `init.server.lua:160` (`training`) | INCOMPLET (attribut jamais posé) ; `training = false` (`ServerConfig.lua:93`) |

### Données et logique partagées
| Fichier | Ce qu'il fait (vu) | Appelé par | État |
|---|---|---|---|
| `src/shared/data/AchievementData.lua` | Catalogue de **294 succès** (grep `^\t\tid =`), 7 catégories (l.27), paliers bronze/argent/or (l.30). Structure seulement : trois exemples lus (l.33-59, l.3741-3793). Ordre à ne jamais changer (l.7-9). | `RewardService.lua:10` ; `AchievementsPage.lua:15` | EN LIGNE (données) |
| `src/shared/data/AdminConfig.lua` | Liste d'administrateurs VIDE (l.13). Aucune donnée personnelle. | `AdminService.lua:16`, remote `Admin.lua` | EN LIGNE, inactif par construction |
| `src/shared/data/EmoteData.lua` | Gestes et phrases. Lu l.1-120 (`salut`, `reverence`, `assis`). Reste en structure. | `EmoteController.lua:12`, `GestureService.lua:9` | EN LIGNE (données) |
| `src/shared/data/FactionsData.lua` | Trois factions publiques (l.39-118), seuils `{0,120,360,900,1800}` (l.28), `opensAfter = "c1_01"` (l.25). Lu en entier. | non trouvé (grep à faire) | supposé : PRÊT, appelant hors lot |
| `src/shared/data/HouseData.lua` | Maison : 3 niveaux (l.17-50), `MAX_ITEMS = 60` (l.13), 7 catégories dont les limites font 60 (l.55-63, vérifié à la main). Catalogue l.71 et suite, lu l.1-140 seulement. | `HouseService.lua:12` | EN LIGNE (données) |
| `src/shared/data/PatchNotesData.lua` | Une version `0.1.0` (l.10-56). | `PatchNotesPopup.lua:15`, `LiveOpsService.lua:15` | EN LIGNE (données) |
| `src/shared/data/RangsData.lua` | Rangs de la Tour de la Guilde (l.27-98), entraide (l.101-110). Homonyme « rang » de `ReputationData`, notion différente. | non trouvé (grep à faire) | supposé : PRÊT, appelant inconnu |
| `src/shared/data/ReputationData.lua` | Rangs (l.24-30), rancune (l.33-45), gains et pertes (l.51-67), actes (l.70-103), événements (l.106-112), villes (l.115+). Lu l.1-120 seulement. | `RewardService.lua` via `RewardFlow` (supposé) | supposé |
| `src/shared/data/SocialConfig.lua` | Invitation 60 s (l.66), groupe 5 max, rayon 150 (l.70-76), guilde : rangs et XP (l.78-137), chat : portée 120, rafale 4, 1,5 s, mute 30 s (l.139-154). | `ChatChannels.lua:10`, `ChatService`, remotes `Social.lua:8` | EN LIGNE (données) ; **guilde sans service** |
| `src/shared/data/remotes/Admin.lua` | `AdminCommand` (fonction, texte 200 car., l.32-46). Déclaré seulement si `features.admin` ET un UserId admin (l.35-38). | `RemoteDefinitionsExtra` (hors lot) | déclaré seulement si actif |
| `src/shared/data/remotes/House.lua` | `HousePlace`, `HouseRemove`, `StorageDeposit`, `StorageWithdraw`, `HouseState` (l.34-68). Bornes l.19-32. | idem | déclaré |
| `src/shared/data/remotes/Leaderboards.lua` | `LeaderboardRequest` (fonction, classement limité, l.27-32), `LeaderboardData` (l.35-40). Cadence 1 par 10 s (l.31). | idem | déclaré |
| `src/shared/data/remotes/LiveOps.lua` | `PatchNotesRequest`, `PatchNotesPending`, `PatchNotesSeen`, `FeedbackSend` (l.29-59). | idem | déclaré |
| `src/shared/data/remotes/Rewards.lua` | `DailyRewardClaim` sans argument (l.21-26), `DailyRewardState`, `AchievementUnlocked`, `AchievementProgress` (l.27-48). | idem | déclaré |
| `src/shared/data/remotes/Social.lua` | `PartyInvite/Respond/Leave/Kick/State` (l.27-61), `ChatSend` (l.66), `ChatMessage` (l.63-75). | idem | déclaré |
| `src/shared/logic/Achievements.lua` | `new` (l.68), `record` (l.114, palier une seule fois l.146-156), `progress` (l.163), `serialize` (l.219), `validate` (l.235-310). | `RewardService.lua:12` | EN LIGNE ; `validate` sans appelant trouvé (grep) |
| `src/shared/logic/AdminCommands.lua` | Analyse stricte `parse` (l.321-364), 9 commandes (l.51-61), droits `authorize` (l.368-390), journal `auditLine` (l.405-446). | `AdminFlow.lua:17` | EN LIGNE (logique) |
| `src/shared/logic/AdminFlow.lua` | Console inactive sans UserId (l.101-103), refus silencieux (l.104-106), rejeu 2 s (l.126), 5 actions / 10 s (l.55-56, l.135), `pcall` (l.140). | `AdminService.lua` | EN LIGNE |
| `src/shared/logic/AdminPolicy.lua` | Droits par UserId (l.31-41), `adminIdsFrom` (l.84-97), `commandsEnabled` (l.101-103). `fromLegacy` (l.58-79), `canUseDebug` et `debugRemotesCreated` (l.44-54) : **aucun appelant trouvé** (grep). | `AdminService.lua:15` | EN LIGNE ; trois fonctions sans appelant |
| `src/shared/logic/Amitie.lua` | Amitié avec les habitants : `talk` (l.162), `gift` (l.204), `witness` (l.262), `view` (l.306). Personnes injectées depuis `src/server/amitie/` (hors lot). Charge `./Reputation`. | **aucun `require` dans `src`** (grep `Amitie`) | DORMANT |
| `src/shared/logic/ChatChannels.lua` | `normalize` (l.72), `parse` `/l /p /g /t` (l.80-94), seau de jetons (l.107-121), anti-spam puis mute (l.171-186), `route` (l.127-200), `reaches` (l.203-217). Ne filtre jamais (l.96-99). | `ChatService.lua:14` | EN LIGNE |
| `src/shared/logic/DailyReward.lua` | `claim` (l.102-166), `status` (l.169-184), série à -1 cran si jours manqués (l.145-153). | `RewardFlow.lua:15,67,86` | EN LIGNE (via `RewardFlow`) |

Lot 30 : 41 fichiers, tous vus au moins en partie. Lecture **partielle** : `AchievementData` (structure), `EmoteData` (l.1-120), `ReputationData` (l.1-120), `HouseData` (l.1-140).

## 2. Comment ça marche ensemble
- **Chat** : `ChatSend` → `ChatService.onChatSend` (`ChatService.lua:102`) → `ChatChannels.route` (cadence, mute, canal, `reaches`) → `TextService` filtre l'émetteur (l.126) → `ChatMessage` poussé à chaque destinataire avec sa version filtrée (l.137-148).
- **Groupes** : `PartyInvite` etc. → `PartyService` applique `SocialFlow` (hors lot) → `PartyState` aux membres avant et après l'opération (`PartyService.lua:102-105`). Le chat lit `groupIdOf`.
- **Gestes** : client `InterfaceGestures` envoie `PlayGesture` (`InterfaceGestures.lua:60`) → `GestureService.relay` (cadence + connu) → `GesturePlayed` aux joueurs à moins de 120 studs → `EmoteController.onRelay` (l.207).
- **Récompense** : `DailyRewardClaim` → `RewardService.claimDaily` → `RewardFlow` → `DailyReward.claim` ; état enregistré avant l'octroi (`RewardService.lua:136`) → `DailyRewardState` → `DailyRewardPopup`.
- **Succès** : `RewardService.notifyStat` → `Achievements.record` → `AchievementUnlocked` et `AchievementProgress` (cadence 2 s).
- **Notes de patch** : connexion → `PatchNotesPending` → `PatchNotesPopup` → `PatchNotesSeen` (version la plus récente).

## 3. État, un mot par système
- Chat, groupes : **EN LIGNE** (si `social`).
- Gestes et phrases : **EN LIGNE** (si `emotes`).
- Récompense quotidienne et succès : **EN LIGNE** (si `rewards`).
- Notes de patch : **EN LIGNE** (si `liveOps`, `false` aujourd'hui).
- Maison et coffre : **PRÊT À BRANCHER** (`house = false`).
- Classements : **PRÊT À BRANCHER** (`leaderboards = false`).
- Console admin : **INCOMPLET** (5 commandes sur 9 sans exécuteur) et **inactif** (`admin = false`, liste vide).
- Mode spectateur : **INCOMPLET** (`InPrivateDungeon` jamais posé selon son commentaire) ; `training = false`.
- Factions cachées (`FactionsOmbre`) : **DORMANT** (aucun appelant dans `src`).
- Amitié (`Amitie`) : **DORMANT** (aucun appelant dans `src`).
- Guildes (`SocialConfig` l.78-137) : **DONNÉES SANS SERVICE** (`ChatService.lua:59-60` : « pas de service de guilde »).
- Fonctions sans appelant : `Achievements.validate`, `AdminPolicy.fromLegacy`, `canUseDebug`, `debugRemotesCreated`, `DailyRewardPopup.start` (appelant non trouvé).

## 4. Pour brancher
- Drapeaux (`ServerConfig.lua`, vus) : `house`, `leaderboards`, `admin`, `training`, `liveOps` valent `false` ; `social`, `rewards`, `emotes` non vus dans les lignes lues.
- Démarrage : `init.server.lua:80-178` (services par drapeau) et `init.client.lua:251-298` (contrôleurs par drapeau, `startOptional`).
- Remotes : déclarés dans `src/shared/data/remotes/` (six fichiers du lot) ; `GesturePlayed` et `PlayGesture` ne sont pas dans le lot (`ForgeController.lua:595` écoute aussi `GesturePlayed`).
- Pour `DailyRewardPopup` : il faut un appel `start()` (non trouvé).
- Pour `FactionsOmbre` : un appelant à créer (non trouvé).
- Pour la guilde : un service absent du lot.
- Champs de sauvegarde (vus) : `dailyReward`, `achievements`, `reputation`, `friendship`, `patchNotesSeen`, `house`, `storage`, `factions`.

## 5. Pièges et bugs vus (fichier:ligne)
A. `src/server/factions/FactionsOmbre.lua:27` a `thresholds = {0,100,300,750,1500}`, alors que `src/shared/data/FactionsData.lua:28` a `{0,120,360,900,1800}`. Le rang caché et le rang public ne se calent pas. Peut être voulu ; à décider.
B. `src/server/services/AdminService.lua:58` : `ProgressionService.grant(player, 0, args.count)`, quantité non vérifiée ici (`AdminFlow` la passe sans borne propre).
C. `src/server/services/LeaderboardService.lua:118-122` : en cas de refus, `refusedReason` est posé mais `score` est tout de même renvoyé ; le commentaire l.120 dit que nil annule. À vérifier dans `LeaderboardFlow` (hors lot).
D. `src/server/services/HouseService.lua:99-130` : arguments des remotes bornés côté `shared/data/remotes/House.lua` seulement ; `HouseService` ne revalide pas le type. `HouseService.lua:88` suppose `data.storage` présent.
E. `src/client/controllers/RewardController.lua:112` et `:119` : `dailyState` et `AchievementUnlocked` transmis sans forme contrôlée (seul `type(payload)=="table"`).
F. `src/shared/logic/AdminCommands.lua:64-67` : deux modérateurs possibles (`kick`, `mute`), mais `AdminPolicy.fromAdminConfig` (l.107-109) ne donne jamais `moderatorIds`. Fonction inerte aujourd'hui.
G. `src/shared/logic/ChatChannels.lua:45` et `SocialConfig.lua:150-153` : alias `/t` pour `trade` et canal `system` non déclaré en commande ; le joueur ne peut pas l'atteindre (`parse` n'accepte qu'une lettre, l.80-94). OK.
H. `src/shared/data/HouseData.lua:15` commente « 40 x 40 studs » alors que `tiers[1]` vaut `width=20, depth=20` (l.19-22). Cohérent seulement si ces valeurs sont en cellules de 2 studs (`GRID = 2`, l.11). À préciser dans le commentaire.
I. `src/shared/data/AchievementData.lua` : nom « Vainqueur de Archiviste Desséché » (l.1495) et « Vainqueur de Cendrier Premier » : accords de texte à revoir (« d'Archiviste »). Mineur.

## 6. Écarts avec le plan et le guide
Non vérifié : `PLAN_DIRECTEUR.md` et `GUIDE_INTERFACES_ET_JEU.md` hors lot, non lus. `SocialConfig.lua:3` renvoie à `docs/systeme_social.md` (non lu).

## 7. Non lu ou non vérifié
- Lecture partielle : `EmoteData.lua` l.121 et suite ; `ReputationData.lua` l.121 et suite (villes) ; `HouseData.lua` l.141 et suite (catalogue) ; `AchievementData.lua` l.2814-3740 (répétitions de gabarit, structure seulement).
- Non vérifié : `startFeature("social")`, `("rewards")`, `("emotes")` : valeurs dans `ServerConfig.lua` (lignes non lues).
- Non vérifié : appelants de `DailyRewardPopup.start`, `FactionsData`, `RangsData`, `ReputationData` (grep à faire sur `src/client/ui` et `src/shared/logic`).
- Hors lot cités, non lus : `SocialFlow`, `RewardFlow` (lu seulement ses appels), `LeaderboardFlow`, `HouseFlow`, `LiveOpsFlow`, `RemoteDefinitionsExtra`, `Reputation`, `MaterialData`.
- Fichiers `src/server/amitie/` : non lus, hors lot.
