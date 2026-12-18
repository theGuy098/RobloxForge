# Audit sécurité et robustesse des nouveaux services (W14_T1)

Périmètre : PartyService, ChatService, BossPhaseService, QuestService, TutorialService, RewardService,
CinematicService, DialogueService, PurchaseService, DataService.flush, GameEvents, et les remotes des
modules `src/shared/data/remotes/*.lua` branchés par `RemoteDefinitionsExtra.lua`.
Méthode : `docs/audit_remotes.md` (W1_T3). Aucun fichier source existant n'a été modifié. Audit par lecture :
rien n'est exécuté en Studio ni en production.

Légende :
- **CRITIQUE** : exploitable par un joueur ordinaire pour gagner des ressources ou contourner une règle économique. Bloquant avant d'activer le drapeau concerné.
- **MOYEN** : défaut de robustesse ou de cohérence, perte de récompense, ou risque conditionné à une autre couche.
- **FAIBLE** : hygiène, journalisation, fuite lente, point à surveiller.

Tous les drapeaux concernés sont coupés dans `ServerConfig.features` (`social`, `bossTelegraph`, `quests`,
`rewards`, `cinematics`, `dialogue`, `monetisation`) : les constats CRITIQUE ne touchent donc pas la production
actuelle, mais ils doivent être corrigés avant toute activation.

## 1. Synthèse

| Gravité | Nombre | Constats |
|---|---|---|
| CRITIQUE | 1 | C1 (XP de dialogue répétable) |
| MOYEN | 6 | M1 à M6 |
| FAIBLE | 8 | F1 à F8 |

## 2. Constats CRITIQUES

### C1. XP de dialogue répétable sans limite (farm) — CORRIGÉ (W15_T1)

- `src/server/services/DialogueService.lua:127-153` (`onOpen`) : chaque `DialogueOpen` relance l'arbre avec
  `DialogueFlow.open`, puis applique `result.effects` (l.149-151).
- `src/server/services/DialogueService.lua:155-179` (`onChoose`) : chaque réponse terminale applique ses effets.
- `src/shared/data/DialogueTrees.lua` : les choix qui donnent de l'XP (`giveXp`, par exemple l.165, 367, 527,
  587, 770, 860) n'ont aucune condition ni marque « déjà accordé ».
- Les drapeaux ne peuvent pas bloquer la répétition : l'effet `setFlag` est seulement journalisé
  (`DialogueService.lua:101-107`, « non branché »), donc aucune condition `flag:` ne devient vraie.
- Cadence : `DialogueOpen` 4 en rafale puis 1 par seconde, `DialogueChoose` 8 puis 4 par seconde
  (`src/shared/data/remotes/Dialogue.lua`). Une conversation complète se rejoue donc en quelques secondes,
  indéfiniment.

Correctif proposé : avant d'appliquer un effet `giveXp`, écrire dans le profil une marque persistante
`dialogueRewarded[npcId .. ":" .. nodeId]` (ou un compteur par PNJ) et n'accorder que la première fois. Ajouter
un champ `once = true` aux effets de `DialogueTrees.lua` et le contrôler dans `DialogueTree.lua`. Ne pas
activer le drapeau `dialogue` avant cette correction.

## 3. Constats MOYENS

### M1. Consommables de quête jamais accordés (récompense perdue) — CORRIGÉ (W15_T1)

- `src/server/services/QuestService.lua:76-82` (`grantReward`) : les consommables ne font que
  `AuditLog.record("reward_pending", ...)`. La quête est pourtant marquée terminée (`commit`, l.125).
- Effet : le joueur termine l'étape et ne reçoit jamais le consommable. Ce n'est pas une duplication, mais
  c'est une perte silencieuse côté joueur.

Correctif : stocker les récompenses en attente dans le profil (`data.pendingRewards`) et les rejouer à
l'arrivée d'une API d'attribution, ou ne pas proposer les quêtes à consommables tant que l'attribution n'existe pas.

### M2. Boucle de contrôle du tutoriel sans protection d'erreur — CORRIGÉ (W15_T1)

- `src/server/services/QuestService.lua:189-202` (`heartbeat`) : `while true` sans `pcall`, lancée par
  `task.spawn(heartbeat)` (l.223). Une erreur dans `TutorialService.peek`, `plan:status()` ou `pushState` pour
  un seul joueur arrête la boucle pour tous les joueurs, sans trace.

Correctif : envelopper le corps de la boucle (ou le traitement de chaque joueur) dans `pcall`, journaliser
l'erreur avec `AuditLog.record` et continuer la boucle.

### M3. Cinématique marquée « vue » sans lecture préalable — CORRIGÉ (W15_T1)

- `src/server/services/CinematicService.lua:62-72` : `CinematicSeen` accepte tout identifiant livré
  (validateur `oneOf(knownIds)` dans `src/shared/data/remotes/Cinematics.lua`) et l'inscrit dans
  `data.cinematicSeen` via `CinematicFlow.markSeenText`.
- `src/shared/logic/CinematicFlow.lua:60-71` ne vérifie que `isKnown(id)`, pas qu'une lecture a été envoyée
  à ce joueur (`CinematicService.play`, l.30-57).
- Effet actuel : un client peut marquer toutes les cinématiques comme vues. Sans effet économique aujourd'hui,
  mais toute récompense liée à « vue » serait contournable.

Correctif : `CinematicService.play` enregistre `pendingPlay[userId][id] = now` ; `CinematicSeen` n'accepte
l'identifiant que s'il est en attente, puis le retire.

### M4. Position client utilisée pour les portées — NON CORRIGÉ (W15_T1, dépend d'AntiCheatService)

- `src/server/services/ChatService.lua:46-65` (portée « local »), `src/server/services/DialogueService.lua:43-54`
  (`playerPoint`), `src/server/services/BossPhaseService.lua:59-77` (`playersNear`) : toutes les distances
  partent de `HumanoidRootPart`, dont la position est en propriété réseau du client.
- Effet : un client à la vitesse modifiée peut ouvrir une conversation à distance (et donc, combiné à C1,
  farmer plus vite), ou capter le chat « local » depuis plus loin.
- Dépend de la couche anti-triche (`AntiCheatService`, W1_T3) qui n'est pas encore branchée.

Correctif : brancher `AntiCheatService` avant d'activer `dialogue` et `social` ; pour le dialogue, borner la
distance par une vérification de cohérence (dernière position serveur connue) en plus de la portée.

### M5. Annulation du profil après une sauvegarde non confirmée (à valider) — NON CORRIGÉ (W15_T1, hors périmètre)

- `src/server/init.server.lua` (`PurchaseService.start`, `save`) : si `DataService.flush` ne confirme pas
  (l.119-121), `data.monetisation` est remis à son ancienne valeur (l.123) et le reçu reçoit `NotProcessedYet`.
- `src/server/persistence/DataService.lua:37-39` : une écriture non confirmée peut en réalité avoir abouti.
  Le retour arrière en mémoire peut alors diverger du magasin jusqu'à l'auto-sauvegarde suivante.
- Le rejeu reste idempotent tant que `PurchaseId` est retenu (`Receipt.lua`), donc ce n'est pas une double
  attribution prouvée. Le risque est une incohérence entre magasin et mémoire.

Correctif : ne pas annuler `data.monetisation` ; marquer le reçu « en attente de confirmation » et, au rejeu,
relire l'état confirmé du magasin avant toute décision. À valider avec la documentation ProfileStore et en Studio.

### M6. Remotes de montures déclarés nulle part (handlers orphelins) — CORRIGÉ en amont (branchement déjà présent, vérifié par test)

- `src/shared/data/RemoteDefinitionsExtra.lua` (l.15-22, liste `builders`) ne contient pas `./remotes/Mounts`. Les remotes
  `MountSummon`, `MountDismiss`, `GliderToggle` et `MountChanged` de `src/shared/data/remotes/Mounts.lua`
  ne sont donc jamais créés, et n'ont aucun validateur.
- `src/server/services/MountService.lua:273-294` enregistre pourtant des gestionnaires pour ces trois noms via
  `RemoteService.on` : ce sont des handlers sans remote, jamais appelés.
- `init.server.lua` ne démarre pas `MountService` aujourd'hui. Le constat devient bloquant dès qu'il le sera.
- Fichiers `Mounts.lua` et `MountService.lua` non suivis par git au moment de l'audit (travail W13 en cours) :
  coordonner avec ce lot avant de brancher.

Ligne de branchement à faire par l'orchestrateur (une fois W13 stabilisé) : dans `RemoteDefinitionsExtra.lua`,
ajouter `require("./remotes/Mounts") :: any,` après la ligne 21 (`require("./remotes/Dialogue")`). Le test
`tests/RemotesAudit.spec.lua` vérifiera alors automatiquement ses validateurs et ses bornes.

## 4. Constats FAIBLES

- **F1. Erreurs d'envoi avalées** — CORRIGÉ (W15_T1) : `src/server/services/BossPhaseService.lua:230` et `:251`,
  `pcall(RemoteService.push, ...)` sans journal. Correctif : `local ok, err = pcall(...)` puis `warn` si `not ok`.
- **F2. Cache de propriété des passes jamais purgé** : `src/server/services/PurchaseService.lua:50`, `:116`,
  `:133`. Les clés `userId:passId` restent après le départ du joueur. Correctif : purger à la déconnexion ou
  borner la taille.
- **F3. Rejeu d'un très vieux reçu** : `src/shared/logic/Receipt.lua` (l.7) ne retient que les 200 derniers
  `PurchaseId`. Un reçu non acquitté, rejoué après 200 achats ultérieurs, serait accordé une seconde fois. Rare
  (Roblox rejoue dans l'ordre), mais à traiter avant l'activation de `monetisation`.
- **F4. Balayage des dialogues sans protection** — CORRIGÉ (W15_T1) : `src/server/services/DialogueService.lua:190-195`. Une erreur
  arrête le balayage, les sessions expirées ne sont plus retirées (`choose` les refuse déjà). Correctif : `pcall`
  dans la boucle.
- **F5. Journal saturé par QuestTrack** : `src/server/services/QuestService.lua:159-163`. Un identifiant de quête
  refusé est journalisé à chaque appel (cadence 1 par seconde et par joueur). Correctif : journaliser une fois
  par joueur et par raison dans une fenêtre donnée.
- **F6. Bornes hautes absentes sur les identifiants de groupe** : `src/shared/data/remotes/Social.lua`,
  `PartyInvite` et `PartyKick` utilisent `validators.integer(1)`. Sans effet : l'identifiant est recherché dans
  `Players`, `SocialFlow` refuse les cas invalides. À borner par `integer(1, 2^53)` par cohérence.
- **F7. Horodatages de sauvegarde jamais purgés** : `src/server/persistence/DataService.lua`, `lastFlushAt`
  (l.43). Clé par identifiant utilisateur, très petite. Purger au départ du joueur.
- **F8. Coût réseau du chat** : `src/server/services/ChatService.lua:137-147`. Chaque message fait un
  `GetChatForUserAsync` par destinataire, en plus du `FilterStringAsync`. Cadence limitée à 6 messages puis 1 par
  seconde, mais le coût croît avec le nombre de joueurs. À mesurer en Studio avant d'activer `social`.

## 4 bis. Corrections W15_T1

Tableau constat -> correction -> test (les tests sont dans les suites citées, toutes passent).

| Constat | Correction | Test de non-régression |
|---|---|---|
| C1 | `DialogueFlow.claimRewards` : chaque effet de gain (`giveXp`, `giveItem`, `reputation`) ne s'applique qu'une fois par joueur, mémorisé par identité de l'effet déclaré dans l'arbre. `DialogueService` applique ce filtre à l'ouverture et au choix, purge à la déconnexion (`DialogueFlow.forget`). Limite : mémoire du serveur, perdue à une reconnexion, tant que le profil n'a pas de champ dédié (`docs/profil_joueur.md` ne le prévoit pas). Le drapeau `dialogue` doit rester coupé jusqu'à cette persistance. | `tests/DialogueFlow.spec.lua` : « récompenses de dialogue accordées une seule fois » (8 tests, dont une conversation rejouée trois fois) |
| M1 | `RewardFlow.creditConsumables` : les consommables d'une quête entrent dans `data.consumables` (champ existant du profil, sauvegardé avec le reste). Seuls les identifiants de `ConsumableData` sont acceptés ; les refus sont journalisés (`reward_consumable_refused`) sans bloquer le reste de la récompense. | `tests/RewardFlow.spec.lua` : « consommables accordés par une quête » (7 tests) |
| M2 | `QuestFlow.forEachIsolated` : le contrôle du tutoriel est fait joueur par joueur sous `pcall` ; une erreur est journalisée (`heartbeat_failed`) sans arrêter les autres. | `tests/QuestFlow.spec.lua` : « isolation des erreurs par élément » (4 tests) |
| M3 | `CinematicFlow.markPending` / `consumePending` : `CinematicService.play` enregistre la lecture envoyée ; `CinematicSeen` n'est accepté que pour une lecture en attente, puis la retire. Table purgée à la déconnexion. | `tests/CinematicFlow.spec.lua` : « lecture envoyée avant la fin signalée » (5 tests) |
| M4 | Non corrigé ici : les portées partent de `HumanoidRootPart`. Correction réelle = brancher `AntiCheatService` (hors périmètre W15_T1). | Aucun |
| M5 | Non corrigé ici : la correction se situe dans `src/server/init.server.lua` (annulation de `data.monetisation` après flush non confirmé) et `PurchaseService`, hors périmètre. Décision à prendre après lecture de ProfileStore. | Aucun |
| M6 | Déjà branché dans `RemoteDefinitionsExtra.lua` (`./remotes/Mounts` et `./remotes/House`) : le constat décrit un état antérieur. Test de garde ajouté. | `tests/RemotesAudit.spec.lua` : « déclare les remotes des montures et de la maison » |
| F1 | `pcall` des envois de `BossPhaseService` remplacé par une vérification et un `warn`. | Pas de test pur (service Roblox). |
| F4 | Balayage des dialogues sous `pcall`, erreur journalisée (`dialogue_sweep_failed`). | Pas de test pur (service Roblox). |

Non traités dans W15_T1 : F2, F3, F7 (`PurchaseService`, `Receipt`, `DataService` hors périmètre) ; F5 (`QuestService`, journal saturé : non traité) et F6 (`Social.lua`, hors périmètre) ; F8 (à mesurer en Studio).

## 5. Vérifications par service (points OK)

| Service | Validation client | Autorité serveur | Nettoyage à la déconnexion | Erreurs isolées | Double dépense ou récompense |
|---|---|---|---|---|---|
| PartyService | `integer(1)`, `boolean` | OK : `SocialFlow` refuse l'auto-invitation (`Party.lua:142`), le non-chef, les doublons | OK : `PlayerRemoving` retire du groupe (l.168) | OK via `RemoteService.process` | Sans objet |
| ChatService | `string(1, 800)` octets | OK : texte brut jamais diffusé, filtre obligatoire, expéditeur exclu des destinataires (`ChatChannels.lua:188-196`) | OK : `senders` purgé (l.157) | OK | Sans objet |
| BossPhaseService | Aucune entrée client | OK : annonces calculées par le serveur, `attackSpeed > 0` garanti (`BossPhases.lua:115`) | OK : `tracked` purgé quand la pièce disparaît (l.310) | Partiel (F1) | Sans objet |
| QuestService | `oneOf`, `string(0, 64)` | OK : `notify` n'est appelé que par les services serveur (`GameEvents`) | OK : `lastStage` purgé (l.220) | Heartbeat non protégé (M2) | M1 (récompense perdue) |
| TutorialService | Aucune remote | OK : `TutorialSkip` contrôlé par `QuestFlow.skip` (délais) | OK : `plans` purgé (l.44) | Sans objet | Sans objet |
| RewardService | Aucun argument (`DailyRewardClaim`) | OK : état sauvegardé avant octroi (l.134-137), `os.time` serveur | OK : `forget` appelé à la sortie (`init.server.lua` l.198-200) | Sans objet | Pas de double réclamation (appel synchrone) |
| CinematicService | `oneOf(knownIds)` | OK pour l'ancre et le yaw ; contexte nettoyé | Sans état | Sans objet | Marque « vue » sans lecture (M3) |
| DialogueService | `oneOf(npcs)`, `integer(0, 5)` | Position serveur, NPC validé | OK : `DialogueFlow.close` (l.186-188) | Balayage non protégé (F4) | **C1** |
| PurchaseService | Reçu : `PlayerId` numérique | OK : verrou par joueur, `PurchaseId` idempotent (`Receipt.lua`), réponse seulement après flush confirmé | Cache non purgé (F2) | OK (`pcall` global) | Risque de divergence (M5), rejeu borné (F3) |
| DataService.flush | Sans objet | OK : retourne `true` seulement si confirmé | `lastFlushAt` (F7) | OK | Sans objet |
| GameEvents | Sans objet (appelé par les services) | OK : chaque destinataire sous `pcall` | Sans état | OK | Dépend des services appelants |

## 6. Remotes client vers serveur : bornes et cadences

Toutes les entrées client ont un validateur et une cadence (vérifié par `tests/RemotesAudit.spec.lua`). Aucune
chaîne n'est non bornée. Les cadences sont adaptées aux usages, sauf :

- `QuestTrack` (5 / 1) : journal saturé (F5).
- `DialogueOpen` (4 / 1) et `DialogueChoose` (8 / 4) : répétition des effets (C1).
- `PartyInvite` et `PartyKick` : bornes hautes absentes (F6).
- `Mounts.lua` : remotes non déclarés (M6).

## 7. Tests ajoutés

`tests/RemotesAudit.spec.lua` : 15 tests purs, chargés via `Loader`. Ils vérifient, sur la liste complète
construite par `RemoteDefinitions.build` : unicité des noms, présence des remotes des nouveaux services, types et
cadences valides, absence d'argument sur les remotes serveur vers client, validateur fonctionnel pour chaque
argument, refus d'une chaîne de 10 000 caractères et d'une table par tout validateur client vers serveur, bornes
de `ChatSend` (en octets), `QuestTrack`, `TutorialSkip`, `DialogueChoose` (via `DialogueTree.MAX_CHOICES`),
`CinematicSeen`, `PartyRespond`, `PartyInvite` et `PartyKick`, et l'absence d'argument de `DailyRewardClaim`.

Limites de ces tests : ils ne peuvent pas vérifier la logique des services, le nombre réel d'arguments attendus
(un validateur manquant en fin de liste n'est pas détecté), ni les cadences sous charge. Les constats C1, M1 à M5
et F1 à F8 restent dans ce document.

## 8. À valider en Studio avant activation

- Comportement réel de `GetChatForUserAsync` pour chaque destinataire, et coût par message (F8).
- Persistance de `dialogueRewarded` (C1) une fois le correctif écrit.
- Relecture de `ProfileStore` pour l'écriture non confirmée (M5).
- Seuils de portée (dialogue, chat « local », boss) selon l'anti-triche réelle (M4).
