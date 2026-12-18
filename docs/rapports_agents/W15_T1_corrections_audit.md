# Rapport W15_T1_corrections_audit : corrections des constats de l'audit W14_T1

## 1. Fichiers modifiés (aucun fichier créé, aucun fichier supprimé)

- Logique pure : `src/shared/logic/DialogueFlow.lua`, `QuestFlow.lua`, `RewardFlow.lua`, `CinematicFlow.lua`.
- Services : `src/server/services/DialogueService.lua`, `QuestService.lua`, `CinematicService.lua`, `BossPhaseService.lua`.
- Tests : `tests/DialogueFlow.spec.lua`, `tests/QuestFlow.spec.lua`, `tests/RewardFlow.spec.lua`, `tests/CinematicFlow.spec.lua`, `tests/RemotesAudit.spec.lua`.
- Audit mis à jour : `docs/audit_nouveaux_services.md` (statut de chaque constat, section 4 bis « Corrections W15_T1 »).

Non modifiés : remotes (`src/shared/data/remotes/*.lua`), `ServerConfig`, `init.server.lua`, `RemoteDefinitionsExtra.lua`, `docs/profil_joueur.md`.

## 2. Corrections et tests

| Constat | Correction | Test de non-régression |
|---|---|---|
| C1 (XP de dialogue répétable) | `DialogueFlow.claimRewards` : chaque effet de gain (`giveXp`, `giveItem`, `reputation`) n'est appliqué qu'une fois par joueur. Mémoire par identité de l'effet déclaré. `DialogueService` filtre à l'ouverture et au choix, purge à la déconnexion (`DialogueFlow.forget`). | `DialogueFlow.spec` : « récompenses de dialogue accordées une seule fois » (8 tests, dont une conversation rejouée 3 fois) |
| M1 (consommables perdus) | `RewardFlow.creditConsumables` : les consommables entrent dans `data.consumables` (champ déjà présent dans le profil). Seuls les identifiants de `ConsumableData` sont acceptés ; refus journalisés (`reward_consumable_refused`). | `RewardFlow.spec` : « consommables accordés par une quête » (7 tests) |
| M2 (boucle du tutoriel sans pcall) | `QuestFlow.forEachIsolated` : contrôle joueur par joueur sous `pcall`, erreur journalisée (`heartbeat_failed`), boucle maintenue. | `QuestFlow.spec` : « isolation des erreurs par élément » (4 tests) |
| M3 (cinématique « vue » sans lecture) | `CinematicFlow.markPending` / `consumePending` ; `CinematicService.play` enregistre la lecture envoyée, `CinematicSeen` ne l'accepte qu'une fois. Purge à la déconnexion. | `CinematicFlow.spec` : « lecture envoyée avant la fin signalée » (5 tests) |
| M4 (position client pour les portées) | NON CORRIGÉ : dépend de `AntiCheatService`, hors périmètre. | Aucun |
| M5 (annulation de profil après flush non confirmé) | NON CORRIGÉ : se trouve dans `init.server.lua` et `PurchaseService`, hors périmètre. | Aucun |
| M6 (remotes de montures non déclarés) | Déjà corrigé en amont : `RemoteDefinitionsExtra.lua` déclare `./remotes/Mounts` et `./remotes/House`. | `RemotesAudit.spec` : « déclare les remotes des montures et de la maison » (1 test, passe) |
| F1 (erreurs d'envoi avalées, BossPhaseService) | `pcall` remplacé par une vérification et un `warn`. | Pas de test pur (service Roblox) |
| F4 (balayage des dialogues sans pcall) | Balayage sous `pcall`, erreur journalisée (`dialogue_sweep_failed`). | Pas de test pur (service Roblox) |

Faibles non traités : F2, F3, F7 (hors périmètre), F5 (QuestService, non traité), F6 (`Social.lua`, hors périmètre), F8 (à mesurer en Studio).

## 3. Lignes de branchement à faire par l'orchestrateur

Aucune ligne n'est à ajouter : toutes les corrections sont dans les fichiers possédés. Deux actions restent à arbitrer :

- M5 (hors périmètre) : `src/server/init.server.lua`, autour des lignes 119 à 123 (`PurchaseService`). Ne plus annuler `data.monetisation` après un flush non confirmé, puis valider avec la documentation ProfileStore.
- Persistance des récompenses de dialogue : ajouter un champ de profil (par exemple `dialogueRewarded`) dans `DataSchema`, puis remplacer la mémoire de `DialogueService` par ce champ. Tant que ce n'est pas fait, le drapeau `dialogue` doit rester coupé (une reconnexion réinitialise la protection).

## 4. Résultats des commandes

Tests (filtre par suite, sans la suite complète) :
- `DialogueFlow` : 34 passés, 0 échoué (26 avant, +8 tests de non-régression).
- `QuestFlow` : 53 passés, 0 échoué (49 avant, +4).
- `RewardFlow` : 41 passés, 0 échoué (34 avant, +7).
- `CinematicFlow` : 36 passés, 0 échoué (31 avant, +5).
- `RemotesAudit` : 16 passés, 0 échoué (15 avant, +1).
- `DialogueTree` : 53 passés ; `CinematicPlan` : 38 passés (suites liées, inchangées).
- `Integration` (6 fichiers : IntegrationCombat, IntegrationEconomie, IntegrationMonde, IntegrationProgression, IntegrationSocial, SocialIntegration) : 122 passés, 0 échoué.

Les tests de non-régression ont été vérifiés en échec avant correction (fonctions absentes) puis en réussite après.

Analyse statique :
- `stylua --check` : OK sur les 8 fichiers modifiés des services et de la logique, et sur les 5 specs.
- `selene` : 0 erreur, 0 avertissement sur les mêmes fichiers.
- `luau-lsp analyze` : aucune erreur dans les fichiers modifiés (les erreurs restantes concernent `CraftRecipeCatalog.lua`, qui n'est pas à moi). Le sourcemap a été généré dans le scratchpad, pas dans le dépôt.

## 5. Limites et points à valider en Studio

- Les services ne sont pas testés en Studio : le filtre de récompense, la purge à la déconnexion et le `pcall` sont vérifiés par lecture et par tests purs seulement.
- C1 : la protection est en mémoire du serveur. Un joueur qui se reconnecte peut rejouer une conversation. C'est la limite annoncée ; elle n'est levée qu'avec un champ de profil.
- M1 : les consommables sont crédités dans `data.consumables`. Vérifier en Studio que la sauvegarde l'écrit bien (aucune validation de profil ne doit échouer sur une quantité).
- M3 : une fin de lecture reçue sans envoi préalable (par exemple après un rechargement serveur) est refusée et journalisée (`cinematic_seen_refused`). À surveiller en Studio.
- M4 et M5 restent ouverts, comme indiqué au tableau.
