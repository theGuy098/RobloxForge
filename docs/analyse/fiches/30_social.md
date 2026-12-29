# Fiche lot 30 : social

Date : 29 décembre 2026. Périmètre : 41 fichiers du lot 30 (source : `docs/analyse/REGISTRE.csv`, lignes 793 à 833, préfixe « 30 social »). Lecture en cours par passes de cinq fichiers, fiche écrite au fil de la lecture. Aucune commande lancée (PC faible) : seulement Read, Grep, Glob, Write, Edit.

Légende : **vu** = ligne lue dans le fichier ; **supposé** = non prouvé, à vérifier.

## 1. Une ligne par fichier

### Client (controllers)
| Fichier | Ce qu'il fait vraiment (vu) | Appelé par | État |
|---|---|---|---|
| `src/client/controllers/EmoteController.lua` | Roue des gestes (touche O, `MarkMenu.addWheel` l.317-322), phrases (bulles `TextChatService:DisplayBubble` l.160), relais `GesturePlayed` écouté l.327, arrêt au pas l.302-306. `start` l.311. | non vu (grep à faire) | supposé : à brancher ou déjà démarré |
| `src/client/controllers/HouseController.lua` | Reçoit `HouseState` (l.78), envoie `HousePlace`, `HouseRemove`, `StorageDeposit`, `StorageWithdraw` (l.95-110). Pas d'interface. `start` l.71. | non vu | supposé |
| `src/client/controllers/LeaderboardController.lua` | Écoute `LeaderboardData` (l.59), demande `LeaderboardRequest` (l.84), limite une demande par minute côté client (l.79). `latest()` l.95. | non vu | supposé |
| `src/client/controllers/LiveOpsController.lua` | Notes de patch : écoute `PatchNotesPending` (l.82), demande `PatchNotesRequest` au démarrage (l.91), ouvre `PatchNotesPopup` (l.61), envoie `PatchNotesSeen` (l.62). `sendFeedback` l.99 (aucun appelant selon son propre commentaire l.98). | non vu | supposé |
| `src/client/controllers/RewardController.lua` | Récompense quotidienne (`DailyRewardState` l.108), succès (`AchievementUnlocked` l.115, `AchievementProgress` l.127), envoi `DailyRewardClaim` l.146. | non vu | supposé |
| `src/client/controllers/SocialController.lua` | Écoute `PartyState` (l.128) et `ChatMessage` (l.129), journal borné à 100 (l.30, l.108). API : `invite`, `respond`, `leave`, `kick`, `sendChat` (l.170-192). `start` l.121. | non vu | supposé |

### Interface (ui)
| Fichier | Ce qu'il fait vraiment (vu) | Appelé par | État |
|---|---|---|---|
| `src/client/ui/DailyRewardPopup.lua` | Carte de récompense quotidienne, ouverte une fois par état réclamable (clé `lastClaimDay:streak` l.227). Bouton envoie `RewardController.claimDaily` (l.197). `start` l.241 lit l'état courant (l.256). Aucun montant inventé côté client. | `start` non vu (grep) | supposé |
| `src/client/ui/PatchNotesPopup.lua` | Liste « Nouveautés », bouton « Compris » qui appelle le callback (l.93-98). `show` l.158, attend un écran libre (l.167). | `LiveOpsController.lua:61` | supposé (appelé) |
| `src/client/ui/pages/AchievementsPage.lua` | Page Succès : bilan, sections, cartes, barre de progression (l.66-109). Lit `RewardController.getAchievementProgress` (l.115). `start` l.183. En-tête l.10 demande `PageManager.register` : à vérifier. | grep à faire | supposé |

### Serveur (services)
| Fichier | Ce qu'il fait vraiment (vu) | Appelé par | État |
|---|---|---|---|
| `src/server/factions/FactionsOmbre.lua` | Trois factions cachées : adhésion `Ombre.join` (l.315), tâches `Ombre.task` (l.336), soupçon qui mène à un procès à 100 (l.283-296), mission double `Ombre.double`/`answerDouble` (l.402-432), procès `answerTrial` (l.436-482), remise de soupçon `daylight` (l.363). Module sans `require` ici : appelant à trouver. | non vu (grep) | supposé : branchement à vérifier |
| `src/server/services/AdminService.lua` | Console d'admin. Inactive sans admin configuré (l.139), remote `AdminCommand` (l.144). Seuls `give`, `tp`, `kick`, `heal` ont un exécuteur (l.52-107) ; ban, mute, annonce, niveau, apparition répondent « unavailable » (l.48-49). | `init.server.lua` non vu (grep) | supposé : `features.admin` |
| `src/server/services/ChatService.lua` | Chat serveur : `ChatSend` (l.155), routage `ChatChannels.route` (l.114), filtre `TextService:FilterStringAsync` (l.79-88), diffusion filtrée par destinataire (l.92-100, l.141). Un texte non filtré n'est jamais diffusé. | non vu (grep) | supposé |
| `src/server/services/GestureService.lua` | Relais des gestes à moins de 120 studs (l.17, l.30-41), remote `PlayGesture` (l.69), émet `GesturePlayed` (l.38). Vérifie l'identifiant et la cadence (l.43-53). | non vu | supposé |
| `src/server/services/HouseService.lua` | Maison et coffre : 4 remotes (l.99-133), passe par `HouseFlow` (hors lot) et n'écrit que si l'action réussit (l.70-73). Drapeau `features.house` (l.6). Arguments des remotes non typés côté service (l.101-130). | non vu | supposé |
| `src/server/services/LeaderboardService.lua` | Classements : OrderedDataStore par semaine (l.44-62), écriture par `UpdateAsync` (l.116-122), file et boucle toutes les 5 s (l.32, l.247-258), studio exclu (l.145, l.226). `start` l.236. | non vu | supposé : `features.leaderboards` |
| `src/server/services/LiveOpsService.lua` | Notes de patch et retours joueurs. Validation des notes au chargement (l.47), push à la connexion (l.153-155), `PatchNotesRequest` (l.159), `PatchNotesSeen` (l.167), `FeedbackSend` (l.172), filtre TextService (l.63-74). Drapeau `features.liveOps` (l.5). | non vu (grep) | supposé |
| `src/server/services/PartyService.lua` | Groupes en mémoire (l.18), 4 remotes `PartyInvite/Respond/Leave/Kick` (l.161-164), diffusion `PartyState` aux membres avant et après (l.37-56, l.85-92), départ auto à la déconnexion (l.168-183). Expose `groupIdOf` pour le chat (l.153). | `ChatService.lua:15` ; `SpectateService.lua:14` | EN LIGNE côté serveur (à confirmer au démarrage) |
| `src/server/services/RewardService.lua` | Récompense quotidienne (`claimDaily` l.122-145, état enregistré avant octroi l.136), succès (`notifyStat` l.150-196), progression envoyée avec cadence (l.65-98), réputation (`addReputation` l.200-230). Remote `DailyRewardClaim` (l.250). | non vu (grep) | supposé |
| `src/server/services/SpectateService.lua` | Mode spectateur d'un membre vivant du groupe. Remotes `SpectateRequest` et `SpectateStop` (l.116-117), contrôle chaque seconde (l.119-124). Attribut `InPrivateDungeon` (l.21) posé par aucun service selon son propre commentaire (l.19-20). Drapeau `features.training` (l.6). | non vu | supposé : drapeau à vérifier |

### Données et logique partagées
| Fichier | Ce qu'il fait vraiment (vu) | Appelé par | État |
|---|---|---|---|
| `src/shared/data/AchievementData.lua` | Catalogue : 294 succès (grep `^\t\tid =`, l.33 à l.3790), 7 catégories (l.27), trois paliers bronze/argent/or (l.30). Lecture en structure : trois exemples lus (l.33-59, l.3741-3793 fin). Ordre à ne jamais changer (l.7-9). Les boss et zones se répètent par gabarit. | `RewardService.lua:10` ; `AchievementsPage.lua:15` | EN LIGNE (données) |
| `src/shared/data/AdminConfig.lua` | Liste d'administrateurs VIDE (l.13) : aucune commande admin active tant qu'un UserId n'y est pas ajouté. Aucune donnée personnelle dans le fichier. | `AdminService.lua:16` | EN LIGNE (inactif par construction) |
| `src/shared/data/EmoteData.lua` | Gestes et phrases. Lu l.1-120 : `salut`, `reverence`, `assis` (boucle `loopFrom` l.118). Reste en structure. Requiert `GestureData`. | `EmoteController.lua:12`, `GestureService.lua:9` | EN LIGNE (données) |
| `src/shared/data/FactionsData.lua` | Trois factions publiques (`byId` l.39-118), seuils `{0,120,360,900,1800}` (l.28), `opensAfter = "c1_01"` (l.25). Lecture complète. | non vu (grep) | supposé : module `Factions.lua` hors lot |
| `src/shared/data/HouseData.lua` | Maison : 3 niveaux (`tiers` l.17-50), `MAX_ITEMS = 60` (l.13), 7 catégories dont les limites font 60 (l.55-63, somme vérifiée à la main), catalogue `items` l.71 à la fin (lu l.1-140, reste en structure). Coûts en matériaux cités : `planche_cendre`, `fer_brut`, `lingot_fer`, etc. (existence non vérifiée, `MaterialData` hors lot). | `HouseService.lua:12` ; `HouseController.lua` (indirect) | EN LIGNE (données) ; service à drapeau |
| `src/shared/data/PatchNotesData.lua` | Une seule version (`0.1.0`, l.10-56), sections ajouts, corrections, équilibrage. Contenu écrit d'après un journal (l.4). | `PatchNotesPopup.lua:15`, `LiveOpsService.lua:15` | EN LIGNE (données) |
| `src/shared/data/RangsData.lua` | Rangs de la Tour de la Guilde (7 rangs, l.27-98), entraide (l.101-110). Le même mot « rang » existe dans `ReputationData` : deux notions distinctes. | non vu (grep) | supposé : module de logique hors lot |
| `src/shared/data/ReputationData.lua` | Réputation par ville. Rangs (l.24-30), rancune (l.33-45), gains et pertes (l.51-67), actes (l.70-103), événements (l.106-112), villes (l.115+). Lu l.1-120 ; reste en structure. | `RewardService.lua` (via `RewardFlow`, hors lot) | supposé |
| `src/shared/data/SocialConfig.lua` | Réglages : invitation 60 s (l.66), groupe 5 max, rayon 150 (l.70-76), guilde : rangs et XP (l.78-137), chat : portée 120, rafale 4, 1,5 s, mute 30 s (l.139-154). Aucune logique. | `ChatChannels` et `SocialFlow` (hors lot) | supposé |
| `src/shared/data/remotes/Admin.lua` | Remote `AdminCommand` (fonction, 1 texte de 200 car. l.32-46). Déclaré seulement si `features.admin` ET un UserId admin (l.35-38). | `RemoteDefinitionsExtra` (hors lot) | EN LIGNE (déclaré seulement si actif) |
| `src/shared/data/remotes/House.lua` | 4 intentions (`HousePlace`, `HouseRemove`, `StorageDeposit`, `StorageWithdraw`) et `HouseState` (l.34-68). Bornes des arguments l.19-32. | `RemoteDefinitionsExtra` (hors lot) | EN LIGNE (déclarés ; service à drapeau) |
| `src/shared/data/remotes/Leaderboards.lua` | `LeaderboardRequest` (fonction, classement limité à `LeaderboardFlow.BOARDS`, l.27-32) et `LeaderboardData` (l.35-40). Cadence 1 par 10 s (l.31). | idem | EN LIGNE (déclarés) |
| `src/shared/data/remotes/LiveOps.lua` | `PatchNotesRequest`, `PatchNotesPending`, `PatchNotesSeen`, `FeedbackSend` (l.29-59). Catégorie limitée à `LiveOpsFlow.CATEGORIES`. | idem | EN LIGNE (déclarés) |
| `src/shared/data/remotes/Rewards.lua` | `DailyRewardClaim` sans argument (l.21-26), `DailyRewardState`, `AchievementUnlocked`, `AchievementProgress` (l.27-48). Commentaire l.42 : « 300 entrées » (le catalogue en compte 294). | idem | EN LIGNE (déclarés) |
| `src/shared/data/remotes/Social.lua` | Groupes : `PartyInvite`, `PartyRespond`, `PartyLeave`, `PartyKick`, `PartyState` (l.27-61). Chat : `ChatSend` (borne 800 octets, l.23 et l.66), `ChatMessage` (l.63-75). | `PartyService`, `ChatService` | EN LIGNE (déclarés) |
| `src/shared/logic/Achievements.lua` | Suivi des succès : `new` (l.68), `record` (l.114, palier franchi une seule fois l.146-156), `progress` (l.163), `serialize` (l.219, tableau d'entiers), `validate` (l.235-310, vérifie boss et zones contre un catalogue passé en paramètre). Plafond par événement 10 000 (l.43). | `RewardService.lua:33,40` ; `AchievementsPage` (indirect) | EN LIGNE |
| `src/shared/logic/AdminCommands.lua` | Analyse stricte `parse` (l.321-364), 9 commandes (`USAGE` l.51-61), droits `authorize` (l.368-390) : modérateurs seulement `kick` et `mute` (l.64-67). Journal `auditLine` (l.405-446). | `AdminFlow.lua:17` | EN LIGNE (logique) ; 4 commandes sans exécuteur, voir AdminService |
| `src/shared/logic/AdminFlow.lua` | Déroulé : console inactive si aucun UserId (l.101-103), refus silencieux non-admin (l.104-106), rejeu 2 s (l.126), cadence 5 par 10 s (l.55-56, l.135), pcall sur l'exécuteur (l.140). | `AdminService.lua` (via `AdminFlow.handle`) | EN LIGNE |
| `src/shared/logic/AdminPolicy.lua` | Droits par UserId (l.31-41), `adminIdsFrom` filtre les entrées invalides (l.84-97), `commandsEnabled` (l.101-103). `fromLegacy` (l.58-79) migre des noms, à vérifier s'il est appelé. `canUseDebug` et `debugRemotesCreated` (l.44-54) : appelants non vérifiés. | `AdminService.lua:15`, `AdminCommands.lua:13`, remotes `Admin.lua` (indirect) | EN LIGNE |
| `src/shared/logic/Amitie.lua` | Non lu. | | |
| `src/shared/logic/ChatChannels.lua` | Logique pure du chat : `normalize` (l.72), `parse` des commandes `/l /p /g /t` (l.80-94), seau de jetons (l.107-121), anti-spam répétitions puis mute (l.171-186), `route` (l.127-200), `reaches` (l.203-217). Ne filtre jamais (l.96-99). | `ChatService.lua:14` | EN LIGNE |
| `src/shared/logic/DailyReward.lua` | Récompense quotidienne : `claim` (l.102-166), `status` (l.169-184), `initialState` (l.187). Série : +1 si jour suivant, sinon -1 cran (min 1). Cycle de 7 `DEFAULT_REWARDS` (l.40-48). | `RewardFlow.lua:15` le charge et appelle `DailyReward.claim` (l.67) et `status` (l.86). Pas un doublon. | EN LIGNE (via `RewardFlow`, relayé par `RewardService.lua:101,128`) |

## 2. Comment ça marche ensemble
Partie à compléter après lecture complète (voir §6).

## 3. État
À compléter.

## 4. Pour brancher
À compléter.

## 5. Pièges et bugs vus (fichier:ligne)
A. `src/server/services/AdminService.lua:58` : `ProgressionService.grant(player, 0, args.count)` : la quantité vient de `AdminFlow` (hors lot) ; non vérifiée ici.
B. `src/server/services/LeaderboardService.lua:118-122` : dans `UpdateAsync`, un refus met `refusedReason` mais renvoie tout de même `score` ; le commentaire l.120 dit que renvoyer nil annule. Si `applyWrite` renvoie un score en cas de refus, la valeur illisible serait écrite. À vérifier dans `LeaderboardFlow` (hors lot).
C. `src/server/services/HouseService.lua:99-130` : les remotes ne vérifient ni le type ni la borne de `itemId`, `index`, `amount`, `key` ; la protection repose entièrement sur `HouseFlow` (hors lot).
D. `src/server/services/HouseService.lua:88` : `table.clone(data.storage)` suppose que `data.storage` existe ; pas de garde.
1. `src/client/controllers/RewardController.lua:112` : `dailyState = payload` garde la table reçue sans passer par une lecture bornée, contrairement à `HouseController.toState` (l.30-45) et `LeaderboardController.readPayload` (l.25-51). Supposé sans gravité : `RewardController.lua:113` la diffuse telle quelle aux écrans.
2. `src/client/controllers/RewardController.lua:119` : `AchievementUnlocked` est transmis sans contrôle de forme (seul `type(payload) ~= "table"` est testé l.116).

## 6. Écarts avec le plan et le guide
Non vérifiés : `PLAN_DIRECTEUR.md` et `GUIDE_INTERFACES_ET_JEU.md` ne sont pas dans le lot et ne sont pas lus ici.

## 7. Non lu ou non vérifié
- À la date de cette ligne : fichiers du lot 30 en cours de lecture (voir §1 : « Non lu » = pas encore ouvert).
- Non vérifié : qui démarre `EmoteController`, `HouseController`, `LeaderboardController`, `LiveOpsController`, `RewardController` (grep `init.client.lua` et `ServerConfig.lua` à faire).
