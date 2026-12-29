# Fiche lot 31 : social

Date : 29 décembre 2026. Périmètre : 35 fichiers du lot 31 (`docs/analyse/REGISTRE.csv`, lignes 834 à 868). 15 modules `src/shared/logic/` lus en entier. 20 tests `tests/*.spec.lua` lus par leurs titres (grep `describe|it`), pas par leur corps. Aucune commande, aucun test lancé.

Légende : **vu** = ligne lue (fichier:ligne). **supposé** = non prouvé.

## 1. Une ligne par fichier (sources)

| Fichier | Ce qu'il fait vraiment | Appelé par | État |
|---|---|---|---|
| `Factions.lua` | Trois factions : adhésion `join` l.155, départ avec délai `leave` l.180, mérite et rangs 1 à 5 `work` l.204 / `rankFor` l.43, missions de semaine tirées par `Seeded` l.90, remises et avis `discount` l.270 / `shift` l.262, vue `view` l.278. | Personne dans `src/` (grep : seulement lui, `FactionsData.lua`, `SystemLinks.lua:20`) | INCOMPLET (aucun service ni remote) |
| `Guild.lua` | Guildes : nom `validateName` l.191 (mots interdits l.169), permissions `can` l.337, invitations l.373-431, départ, exclusion, promotion, transmission l.435-537, message du jour l.541, coffre `deposit` l.568 / `withdraw` l.595 (plafonds jour), XP `addXp` l.645, succession l.675. | Personne dans `src/` (grep : seulement lui) | INCOMPLET (logique seule) |
| `HouseFlow.lua` | Actions maison : `place` l.132, `remove` l.154 (sans remboursement, voulu l.8), `move` l.163, coffre `deposit` l.203 / `withdraw` l.208 via `transfer` l.173. | `HouseService.lua:11` | DORMANT (flag `house`, voir §4) |
| `HousePlan.lua` | Plan de maison : `place` l.192, `remove` l.263, `move` l.277, règles `checkPath` l.121, `validate` l.288, sauvegarde `encode` l.312 / `decode` l.325. | `HouseService.lua:12`, `HouseFlow` | DORMANT (flag `house`) |
| `Leaderboard.lua` | Entrées `entry` l.41, fusion `merge` l.70, tri `before` l.57, `top` l.105, `rankOf` l.116, semaine ISO `weekKey` l.163, `shouldRefresh` l.185, plafond horaire `applyGain` l.203. | `LeaderboardService.lua:19` | DORMANT (flag `leaderboards`, voir §4) |
| `LeaderboardFlow.lua` | Trois classements `BOARDS` l.22, file par paire `record` l.103, `due` l.167, `markWritten` l.195, `markFailed` l.216, reprise `backoffSeconds` l.141 (max 900 s), cache du top 120 s l.264-290, magasin `storeName` l.251, nom affiché `displayName` l.309. | `LeaderboardService.lua:20` | DORMANT (flag `leaderboards`) |
| `LiveOpsFlow.lua` | Versions à montrer `pending` l.75 (max 5), `acceptSeen` l.93 (ne recule jamais), retours joueurs `prepareFeedback` l.115 (300 car., 4 catégories). Dépend de `Feedback` (hors lot) l.17. | `LiveOpsService.lua:17` | DORMANT (flag `liveOps`) |
| `MapAdmin.lua` | Droit admin de la carte : liste de noms en dur l.10 (un seul nom, non reproduit ici), ou créateur de la place l.25. | Personne dans `src/` (grep : seulement lui) | INCOMPLET (non branché ; le commentaire l.3 dit que le serveur décide) |
| `Party.lua` | Groupe : chef, membres par ordre d'arrivée, invitations valables 60 s (`pruned` l.84), `invite` l.129, `accept` l.174, `leave` l.204 (direction au plus ancien), `kick` l.223, `xpShare` l.303 (bonus par éligible, plafond, rayon), butin `nextLooter` l.350. Règles dans `SocialConfig.party` l.7-9. | `SocialFlow.lua:9`, `PartyService` (`init.server.lua:80`) | DORMANT (flag `social`) |
| `PatchNotes.lua` | Versions `M.m.p` comparées par nombre `parseVersion` l.36, `compare` l.48, `unseen` l.81, `validate` l.98 (dates, doublons, 160 car.), `format` l.156 (8 lignes par section). Données injectées. | `LiveOpsFlow.lua:18`, `LiveOpsService.lua:18` | DORMANT (flag `liveOps`) |
| `Rangs.lua` | Carnet de la Tour, rangé dans `storyFlags` (l.3-8) : inscription l.164, `monter` l.199, `auJour` l.152, entraide `parraine` l.233, `lire` l.57 / `ecrire` l.100. | Personne dans `src/` (grep : seulement lui et `RangsData.lua`) | INCOMPLET (aucun service) |
| `Reputation.lua` | Avis par ville = points moins rancune `opinion` l.176, `gain` l.220, `loss` l.250, acte unique `act` l.315, `rank` l.49, `standing` l.391, `terms` l.452 (prix, accès, salut), `price` l.540, `fromEvent` l.551. | `RewardFlow.lua:16` seul (grep) | DORMANT (via `RewardFlow`, flag `rewards`) |
| `RewardFlow.lua` | Quotidienne via `DailyReward` l.66 / `snapshot` l.85, succès `achievementGrant` l.99, réputation `reputationGain` l.115, consommables `creditConsumables` l.144. | `RewardService.lua:14`, `QuestService.lua:17` | DORMANT (flag `rewards`) ; `QuestService` le charge peut-être hors flag (supposé, non vérifié) |
| `SocialFlow.lua` | Index des groupes `parties` / `partyOf`, anti-spam 5 invitations par 30 s l.35-36 (valeurs en dur), `invite` l.127 (crée le groupe), `respond` l.180, `leave` l.228, `kick` l.253, `promote` l.278, `setLootMode` l.302. | `PartyService.lua:11` | DORMANT (flag `social`) |
| `Spectate.lua` | Candidats du groupe puis alliés à 150 studs `candidates` l.59, `next` / `prev` l.112 / l.124, options « repos » 5 s, « ville » 15 s, « sur_place » 20 s contre un boss `respawnOptions` l.148. | `SpectateService` (`init.server.lua:160`) | DORMANT (flag `training`) |

## 2. Tests (20 fichiers, 800 lignes describe/it, grep)

| Fichier | Lignes | Teste | Remarque |
|---|---|---|---|
| Guild.spec | 87 | `Guild.lua` | couvre noms, coffre, succession |
| Party.spec | 68 | `Party.lua` | couvre partage d'XP et butin |
| LeaderboardFlow.spec | 63 | `LeaderboardFlow.lua` | |
| Leaderboard.spec | 48 | `Leaderboard.lua` | |
| RewardFlow.spec | 47 | `RewardFlow.lua` | |
| PatchNotes.spec | 44 | `PatchNotes.lua` | |
| HousePlan.spec | 41 | `HousePlan.lua` | |
| Reputation.spec | 37 | `Reputation.lua` | |
| Spectate.spec | 35 | `Spectate.lua` | |
| LiveOpsFlow.spec | 32 | `LiveOpsFlow.lua` | |
| IntegrationSocial.spec | 30 | groupes, guildes, chat | doublon possible avec SocialIntegration |
| SocialIntegration.spec | 15 | groupes (faux serveur) | doublon possible avec IntegrationSocial |
| HouseFlow.spec | 24 | `HouseFlow.lua` | |
| MapAdmin.spec | 11 | `MapAdmin.lua` | répète le nom en dur (l.9, l.43) |
| Achievements.spec 42, AdminCommands.spec 49, AdminFlow.spec 24, AdminPolicy.spec 28, ChatChannels.spec 51, DailyReward.spec 24 | 218 | modules du lot 30 (registre l.827-833) | placés dans le lot 31 par le registre ; sources hors lot 31 |

## 3. Comment ça marche ensemble (vu, sauf mention)

- **Groupe** : `PartyService` (`init.server.lua:80`, flag `social`) appelle `SocialFlow.invite` l.127, qui appelle `Party.invite` l.129. L'acceptation passe par `SocialFlow.respond` l.180 puis `Party.accept` l.174.
- **Classements** : `LeaderboardService` (`init.server.lua:151`, flag `leaderboards`) appelle `LeaderboardFlow.record` l.103, puis `due` l.167 et `applyWrite` l.240, qui appelle `Leaderboard.applyGain` l.203. Lecture : `storeName` l.251, cache, `toRows` l.317. Vu : `LeaderboardService.lua:148-166`.
- **Maison** : `HouseService` (`init.server.lua:130`, flag `house`) lit `HousePlan.decode` (`HouseService.lua:33`) et écrit `HousePlan.encode` (`HouseService.lua:48`). Les actions passent par `HouseFlow` (`HouseService.lua:11`).
- **Notes de patch** : `LiveOpsService` (`init.server.lua:86`, flag `liveOps`) valide `PatchNotes.validate` (`LiveOpsService.lua:39`), puis `LiveOpsFlow.pending` (l.54), `acceptSeen` (l.131), `prepareFeedback` (l.93).
- **Récompenses** : `RewardService` (`init.server.lua:89`, flag `rewards`) utilise `RewardFlow` (`RewardService.lua:14`). Le menu se cache aussi derrière `rewards` (`Hud.lua:263`).
- **Spectateur** : `SpectateService` (`init.server.lua:160`, flag `training`).

## 4. État (un mot par système, avec les drapeaux)

Tous les drapeaux de ce lot sont à `false` dans `src/shared/data/ServerConfig.lua` : `house` l.74, `leaderboards` l.78, `training` l.93, `rewards` l.97, `social` l.99, `liveOps` l.105 (vu). Le registre dit « EN LIGNE » pour `Leaderboard`, `LeaderboardFlow`, `LiveOpsFlow`, `PatchNotes`, `Reputation` : c'est faux pour le jeu, ces systèmes sont éteints.

- Groupes (`Party`, `SocialFlow`, `PartyService`) : DORMANT, flag `social`.
- Guildes (`Guild`) : INCOMPLET, aucun appelant.
- Maison (`HousePlan`, `HouseFlow`, `HouseService`) : DORMANT, flag `house`.
- Classements : DORMANT, flag `leaderboards`, « à valider en Studio » (`ServerConfig.lua:78`).
- Notes de patch et retours : DORMANT, flag `liveOps`.
- Factions, Tour (`Rangs`), `MapAdmin` : INCOMPLET, aucun service ni remote.
- Réputation, récompenses : DORMANT, flag `rewards`.
- Spectateur : DORMANT, flag `training`.

## 5. Pour brancher (sans rien faire ici)

- Drapeaux à décider par le créateur : `social`, `house`, `leaderboards`, `training`, `rewards`, `liveOps` (`ServerConfig.lua:74-105`).
- Remotes : `LeaderboardRequest`, `LeaderboardData`, `PatchNotesRequest`, `PatchNotesSeen`, `PatchNotesPending` (déclarés hors lot : `data/remotes/Leaderboards.lua`, `LiveOps.lua`).
- Champs de sauvegarde : `data.house` (`HouseService.lua:33`, `:48`), `patchNotesSeen` (`LiveOpsService.lua:131`), `storyFlags` `tour_*` (`Rangs.lua:4-8`), `data.factions` (`Factions.lua:54`). Pas de champ de classement dans le profil : le classement est un magasin ordonné.
- Objets dans la place : aucun, logique seule.

## 6. Pièges et bugs vus (fichier:ligne)

1. **`Rangs.lua:11-12`** : `require("./DataSchema")` et `require("../data/RangsData")` sans la garde `game ~= nil` que suivent `Factions.lua:6` et `Guild.lua:8`. Cassé à l'exécution dans Roblox si le module est chargé. Dormant aujourd'hui.
2. **`SocialFlow.lua:137-138` contre `:172-174`** : le commentaire dit que l'anti-spam freine les invitations même vers des cibles invalides. En réalité seules les invitations réussies sont comptées (`:172-174`). Un envoi refusé ne compte pas : sondage possible sans limite. Le refus `déjà dans un autre groupe` (`Party.lua`, relayé `SocialFlow.lua:163-164`) peut révéler l'appartenance d'un joueur à un groupe : à vérifier côté `PartyService` (non lu).
3. **`SocialFlow.lua:34-36`** : constantes d'anti-spam en dur, au lieu de `SocialConfig` (le commentaire l.34 le reconnaît). `Party.lua:87` utilise bien `SocialConfig.invite`. Incohérence.
4. **`SocialFlow.lua:77-81`** : recopie de la règle d'expiration de `Party.lua:84-92`. Risque de dérive.
5. **`Rangs.lua:33`** : `rendusMax = 10` est déclaré, jamais appliqué dans `lire` (l.57) ni `ecrire` (l.100). La seule borne est la taille du drapeau (`DataSchema.LIMITS.flagValue`, `Rangs.lua:133`).
6. **`Reputation.lua:132`** : un jour abîmé dans le futur met `gained = dailyGainCap`. Effet réel : plus aucun gain ce jour-là. Le commentaire l.106 dit « ramené à aujourd'hui », ce qui n'est pas la même chose.
7. **`Reputation.lua:289` et `:462`** : `data.towns[cityId]` sans garde, alors que `:92` et `:268` gardent `data.towns ~= nil`. Supposé : `towns` toujours présent (`ReputationData` non lu).
8. **`Reputation.lua:359-365` et `:383`** : un acte compte (`counted = true`) même quand le plafond de gain du jour lui retire tout (`moved = 0`). Les missions s'y fient (l.304). Décision à prendre.
9. **`HousePlan.lua:317`** : `catalogIndex[item.id] or 0` encode un meuble inconnu en index 0. À la lecture (`:340-342`), tout le plan est refusé. Pire : la sauvegarde référence la **position** dans `HouseData.items` (`:310-311`, `:340`). Insérer ou réordonner le catalogue change la maison de chaque joueur. Risque sur la sauvegarde.
10. **`HousePlan.lua:161` et `:38`** : `cellKey` a un pas de 64. `x = -1` tombe sur la cellule `(63, z-1)`. Sûr seulement si les pièces font moins de 64 cases de large (`HouseData` non lu, supposé).
11. **`HousePlan.lua:219-221`** : `HouseData.categories[def.category].limit` sans garde : catégorie inconnue donne une erreur d'exécution. Couvert par le test `HousePlan.spec` « ne référence que des catégories existantes ».
12. **`Factions.lua:155-199`, `:253`** : `join`, `leave`, `work` écrivent directement dans `data.factions`, alors que l'en-tête dit « logique pure » et que `Guild`, `Party` copient. Incohérence de style.
13. **`Guild.lua:645-657`** : `addXp` ne contrôle pas l'appelant. Toute route qui l'appelle ajoute de l'XP de guilde. À vérifier.
14. **`MapAdmin.lua:10`** : nom de compte en dur dans un dépôt public, répété dans `MapAdmin.spec` l.9 et l.43. Donnée personnelle probable : décision du créateur. Le nom n'est pas reproduit ici.
15. **`LiveOpsFlow.lua:159`** : `Feedback.attachContext(submission, context)` reçoit un contexte. Vérifier qu'il ne vient pas du client (`LiveOpsService.lua:93`, non lu en entier).
16. **Tests** : `IntegrationSocial.spec` (30) et `SocialIntegration.spec` (15) sont deux suites « intégration social ». Doublon possible à trancher.

## 7. Écarts avec le plan et le guide

- Le registre « EN LIGNE » ne correspond pas à `ServerConfig.lua` (voir §4).
- Guildes, factions, Tour, carte admin : code sans service. `PLAN_DIRECTEUR.md` et `GUIDE_INTERFACES_ET_JEU.md` non lus ici : écart non vérifié.

## 8. Non lu ou non vérifié

- Lu en entier : 15 sources du lot. Tests : titres seulement (grep), pas le corps.
- Hors lot, cités seulement : `Seeded` et `Feedback` (lot 57), `Transaction` (lot 02), `SocialConfig` et les modules du lot 30 (`Achievements`, `AdminCommands`, `AdminFlow`, `AdminPolicy`, `ChatChannels`, `DailyReward`), `HouseData`, `RangsData`, `ReputationData`, `FactionsData`, `PatchNotesData`, `data/remotes/*`.
- Services lus seulement par grep de leurs `require` : `PartyService`, `HouseService`, `LeaderboardService`, `LiveOpsService`, `RewardService`, `QuestService`, `SpectateService`. `init.server.lua` et `ServerConfig.lua` lus par grep, pas en entier.
- Non prouvé : que `QuestService` charge `RewardFlow` hors du drapeau `rewards`.
