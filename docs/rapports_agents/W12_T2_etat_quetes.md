# Rapport W12_T2_etat_quetes (état serveur vers client des quêtes et des succès)

Suite de la limite signalée dans `docs/rapports_agents/W11_T3_ui_quetes.md` : `QuestState` n'envoyait que la
quête principale, et les succès ne transmettaient que les déblocages de la session.

## 1. Fichiers créés ou modifiés

Modifiés (tous dans la liste des fichiers possédés) :

- `src/shared/logic/QuestFlow.lua` : ajout des fonctions pures `compactJournal`, `compactAchievements`, `mayPush`,
  `pushDelay` et des constantes `MAX_JOURNAL_ENTRIES`, `MAX_ACHIEVEMENT_ENTRIES`, `MAX_TEXT_CHARS`,
  `ACHIEVEMENT_PUSH_INTERVAL`. Aucune fonction existante modifiée.
- `src/server/services/QuestService.lua` : `pushState` ajoute `journal` et `trackedId` au payload `QuestState`.
- `src/server/services/RewardService.lua` : envoi de `AchievementProgress` (connexion, puis après chaque statistique
  acceptée), cadence de 2 s par joueur avec envoi différé, nettoyage dans `forget`.
- `src/shared/data/remotes/Rewards.lua` : déclaration du remote `AchievementProgress` (serverEvent).
- `src/client/controllers/QuestController.lua` : `getJournal()` et `getTrackedId()`.
- `src/client/controllers/RewardController.lua` : écoute de `AchievementProgress` (écoute séparée, pour ne pas
  bloquer les déblocages), `getAchievementProgress()`, `onAchievementProgress(callback)`.
- `tests/QuestFlow.spec.lua` : 18 tests ajoutés (les 31 existants sont inchangés).
- `docs/quetes_integration.md` : contenu de `QuestState` documenté.
- `docs/recompenses_integration.md` : section « Progression des succès ».
- `docs/rapports_agents/W12_T2_etat_quetes.md` : ce rapport.

Non modifiés : `RemoteDefinitionsExtra.lua` (les remotes passent par `Rewards.lua` et `Quests.lua`, déjà branchés),
`init.server.lua`, `init.client.lua`, `default.project.json`, `RemoteDefinitions.lua`, `journal.md`.

## 2. Comportement

- **Journal** : `QuestState` contient `journal` (au plus 50 quêtes, triées comme `QuestJournal`, quête suivie
  d'abord) et `trackedId`. Chaque entrée ne garde que `id, source, title, level, status` et, si présents et valides,
  `label, count, required, period`. Titres et libellés sont tronqués à 80 caractères (et non à 80 octets, pour ne
  pas couper un accent). Une quête sans identifiant ou sans titre, au statut ou à la source inconnus, ou à la chaîne
  UTF-8 invalide, est écartée. `trackedId` n'est envoyé que s'il figure dans la liste.
- **Progression des succès** : `AchievementProgress` envoie `{ entries = { { id, current, target, obtained }, … } }`.
  `target` vaut le prochain palier, ou le dernier si tout est acquis ; `obtained` signifie qu'au moins un palier est
  franchi. Liste bornée à 300 entrées, lignes mal formées écartées.
- **Cadence** : au plus un envoi toutes les 2 s par joueur. Un changement pendant ce délai programme un envoi unique
  à l'échéance, qui lit l'état à ce moment-là. Un joueur qui quitte n'est plus servi (contrôle sur le suivi).
- **Client** : sans `journal`, `trackedId` ou `AchievementProgress` (ancien serveur), les accesseurs renvoient des
  listes vides ou nil. Un callback en erreur ne bloque pas les autres.

## 3. Lignes de branchement à faire par l'orchestrateur

Aucune. Les remotes sont déjà branchés. `RewardService.pushInitial` est déjà appelé dans `PlayerService.onReady`
(voir `docs/recompenses_integration.md`) : l'envoi initial de la progression se fait donc sans ligne nouvelle.

## 4. Résultats des commandes

- `lune run tools/lune/run_tests QuestFlow` : **49 passés, 0 échoué** (31 existants + 18 nouveaux).
- `stylua` sur les 8 fichiers : rc 0.
- `selene` sur les 8 fichiers : 0 erreur, 0 avertissement.
- `luau-lsp analyze` sur les 7 sources : 0 erreur, 0 avertissement (`Catalog.lua` ignoré comme demandé).
- Non lancés : `QuestViewModel` et `RewardFlow` (fichiers non modifiés, pas de changement de leurs entrées).

## 5. Limites, points fragiles, à valider en Studio

- **Interface W11 à relier** : `QuestViewModel.achievements` attend `input.current` (table id vers progression). Les
  pages `AchievementsPage` et `QuestJournalPage` ne sont pas dans ma liste. Elles doivent lire
  `RewardController.getAchievementProgress()` et `QuestController.getJournal()`/`getTrackedId()` pour en profiter.
  Sans cela, rien n'est affiché de plus.
- **Horloge de cadence** : `RewardService.progressClock` vaut `os.clock`. En Roblox, `os.clock` est une mesure de
  temps de processus haute précision : à valider en Studio que l'intervalle de 2 s est bien mesuré en temps réel.
  L'injection de `progressClock` permet de le remplacer par `time` si besoin.
- **Services non testés** : `QuestService` et `RewardService` ne sont vérifiés que par analyse statique. La cadence
  (`task.delay`) et l'envoi différé ne sont pas exécutés sous Lune ; seule la logique pure (`mayPush`, `pushDelay`)
  l'est.
- **Hidden succès** : le serveur envoie aussi la progression des succès cachés. Le client les masque (inchangé par
  rapport à W11), mais leur progression est donc visible côté réseau. À trancher si c'est un problème.
- **Consommables** : inchangé, toujours journalisés et non accordés (voir `docs/quetes_integration.md` §5).
- **Journal limité au prologue** : inchangé, les quêtes secondaires et périodiques ne sont pas encore reliées.
