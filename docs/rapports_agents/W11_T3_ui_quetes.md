# Rapport W11_T3_ui_quetes (panneaux client : journal de quêtes, succès, récompense quotidienne)

Documentation d'intégration : `docs/ui_quetes_integration.md`.

## 1. Fichiers créés (aucun fichier existant modifié)

- `src/shared/logic/QuestViewModel.lua` (pur, NOUVEAU)
- `tests/QuestViewModel.spec.lua` (NOUVEAU, 49 tests)
- `src/client/ui/pages/QuestJournalPage.lua` (NOUVEAU)
- `src/client/ui/pages/AchievementsPage.lua` (NOUVEAU)
- `src/client/ui/DailyRewardPopup.lua` (NOUVEAU)
- `docs/ui_quetes_integration.md` (NOUVEAU)
- `docs/rapports_agents/W11_T3_ui_quetes.md` (ce fichier)

`sourcemap.json` a été régénéré par `rojo sourcemap` (commande prévue par la consigne commune). Non modifiés, comme demandé : `Hud.lua`, `PageManager.lua`, `init.client.lua`, `RemoteDefinitions.lua`, `Strings`, `QuestService`.

## 2. Comportement

- **Logique pure (`QuestViewModel`)** : `journal` groupe les quêtes par statut (En cours, Disponibles, Verrouillées, Terminées), en gardant l'ordre de `QuestJournal` (quête suivie d'abord). Il calcule l'avancement en pourcentage (borné 0 à 100, absent si non mesurable), la ligne d'objectif et si la quête est suivable. Une entrée incohérente donne une vue marquée `invalid`, sans erreur. `achievements` groupe les succès par catégorie, masque les succès cachés non commencés (seul leur nombre est donné) et déduit le palier depuis le dernier palier reçu ou la progression exacte si elle est connue. `daily` formate l'aperçu serveur (écus, matériaux, série, délai) et ne propose la réclamation que si le serveur a envoyé une récompense. `tutorial`, `formatDuration` et `entriesFromState` complètent le modèle.
- **Page Quêtes (`QuestJournalPage`)** : tutoriel (« Passer l'étape » si autorisé, « Passer le tutoriel »), ligne suivie, quêtes par statut avec barre et « Suivre » / « Ne plus suivre » (`QuestController.track`, chaîne vide pour arrêter). État vide : « Aucune quête active ». Relit `QuestController.getState()` et se redessine via `onChanged` quand la page est ouverte.
- **Page Succès (`AchievementsPage`)** : bilan, succès par catégorie avec palier, progression et prochain palier. Alimentée par `RewardController.onAchievementUnlocked`, en gardant le palier le plus élevé par succès.
- **Popup (`DailyRewardPopup`)** : s'ouvre une fois par état réclamable reçu (`DailyRewardState`), n'affiche que l'aperçu serveur, et « Réclamer » appelle `RewardController.claimDaily()` sans argument. Après réclamation, la fenêtre passe à la confirmation avec le délai. « Plus tard » ferme.
- Toute construction de page passe par `pcall` ; une erreur affiche un message neutre. Les contrôleurs absents donnent l'état vide, jamais une donnée inventée.

## 3. Lignes de branchement à faire par l'orchestrateur

Détail complet avec blocs de code : `docs/ui_quetes_integration.md`, section 2 et 3.

1. `src/client/ui/Hud.lua`, en haut avec les `require` : `QuestJournalPage` (`script.Parent.pages.QuestJournalPage`), `AchievementsPage` (`script.Parent.pages.AchievementsPage`), `DailyRewardPopup` (`script.Parent.DailyRewardPopup`).
2. `src/client/ui/Hud.lua`, table `MENU`, après l'entrée `classes` : une entrée `{ id = QuestJournalPage.id, key = "menu_quests", shortcut = Enum.KeyCode.L, build = QuestJournalPage.build }` et une entrée `{ id = AchievementsPage.id, key = "menu_achievements", shortcut = Enum.KeyCode.U, build = AchievementsPage.build }`. La boucle existante enregistre les pages (`PageManager.register`) : rien d'autre à écrire.
3. `src/client/ui/Hud.lua`, après `MarketPage.start()` : `QuestJournalPage.start()`, `AchievementsPage.start()`, `DailyRewardPopup.start()`.
4. `src/shared/data/Strings.lua` : `menu_quests = "Quêtes",` et `menu_achievements = "Succès",`. Même ajout dans `src/shared/data/StringsEn.lua` : `"Quests"` et `"Achievements"`. Sans ces clés, le titre et le bouton du menu affichent la clé brute.

Raccourcis L et U vérifiés libres (Q est pris par l'esquive du combat).

## 4. Résultats des commandes

- `lune run tools/lune/run_tests QuestViewModel` : **49 passés, 0 échoué**.
- `stylua` sur les 5 fichiers Lua : rc 0.
- `selene` sur les 5 fichiers Lua : 0 erreur, 0 avertissement.
- `luau-lsp analyze` : aucune erreur dans mes fichiers source. Les seuls messages restants sont `UnknownGlobal` (describe, it, expect) dans `tests/QuestViewModel.spec.lua`, identiques à ceux de `tests/DailyReward.spec.lua` (73 sur ce spec existant) : les specs sont en `--!nocheck` et utilisent les globales de TestEZ.

## 5. Limites, points fragiles, à valider en Studio

- **Journal complet non transmis** : `QuestState` n'envoie que la quête principale en cours. Le journal de toutes les quêtes et l'identifiant suivi ne sont pas envoyés. Pour les afficher, `QuestService.pushState` doit ajouter `journal = journal:entries()` et `trackedId = journal:tracked()?.id`. La page et le modèle les utilisent déjà s'ils existent, sinon ils retombent sur la quête principale. `QuestService` n'est pas dans ma liste : décision à prendre.
- **Progression des succès non transmise** : le client ne reçoit que les déblocages depuis la connexion. Un palier acquis avant la session n'apparaît pas, et aucune barre n'est affichée sans progression exacte. Pour corriger : un remote serveur vers client (par exemple `AchievementsState`) envoyant `Achievements:progress` par succès ; le modèle accepte déjà `current`.
- **Popup** : ouvert sans tenir compte de la page ouverte (les deux peuvent se superposer). Une décision d'ordre d'affichage est à prendre si c'est gênant.
- **Non validé en Studio** : rendu réel, taille des textes en 1,3, tailles des cartes (`UISizeConstraint` + `AutomaticSize`), recouvrement des boutons, comportement de `Theme.bar` dans une colonne à hauteur automatique, et le bouton « Réclamer » sur un vrai serveur (délai de réponse du remote).
- **Contraste** : le bouton « Réclamer » utilise `Theme.colors.good` avec texte crème (ratio 4,02 selon la bible, insuffisant pour du texte normal). Il est en 17 px gras via `Theme.button`, mais la bible le signale : à revoir avec la correction des contrastes (`docs/bible_ui.md`, section 9).
