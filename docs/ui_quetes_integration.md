# Intégration des panneaux de quêtes, de succès et de récompense (W11_T3)

Ce document décrit l'interface client ajoutée par W11_T3 : journal de quêtes, succès et fenêtre de la
récompense quotidienne. Rien n'est encore branché dans `Hud.lua`, `init.client.lua` ni `Strings`. L'orchestrateur
applique les lignes ci-dessous.

## 1. Fichiers

| Fichier | Rôle |
|---|---|
| `src/shared/logic/QuestViewModel.lua` | Pur : transforme les états reçus en listes groupées, triées et formatées |
| `tests/QuestViewModel.spec.lua` | 49 tests (journal, tutoriel, succès, durée, récompense quotidienne) |
| `src/client/ui/pages/QuestJournalPage.lua` | Page « Quêtes » : tutoriel, ligne suivie, quêtes par statut, bouton « Suivre » |
| `src/client/ui/pages/AchievementsPage.lua` | Page « Succès » : bilan, succès par catégorie, paliers et progression |
| `src/client/ui/DailyRewardPopup.lua` | Fenêtre « Récompense quotidienne » ; s'ouvre sur un état réclamable |

Aucun de ces modules ne modifie `PageManager`, `Hud`, `Strings` ni les remotes. Ils utilisent
`QuestController` (`getState`, `onChanged`, `track`, `skipTutorial`), `RewardController`
(`getDailyState`, `onDailyState`, `claimDaily`, `onAchievementUnlocked`), `AchievementData` et `ItemIcon.materialName`.

## 2. Enregistrement des pages (à faire par l'orchestrateur)

### 2.1 `src/client/ui/Hud.lua`, en haut, avec les autres `require` de pages

```lua
local QuestJournalPage = require(script.Parent.pages.QuestJournalPage)
local AchievementsPage = require(script.Parent.pages.AchievementsPage)
local DailyRewardPopup = require(script.Parent.DailyRewardPopup)
```

### 2.2 `src/client/ui/Hud.lua`, dans la table `MENU`

Ajouter après l'entrée `classes` (raccourcis L et U, libres dans le projet) :

```lua
	{
		id = QuestJournalPage.id,
		key = "menu_quests",
		shortcut = Enum.KeyCode.L,
		build = QuestJournalPage.build,
	},
	{
		id = AchievementsPage.id,
		key = "menu_achievements",
		shortcut = Enum.KeyCode.U,
		build = AchievementsPage.build,
	},
```

La boucle existante appelle déjà `PageManager.register(gui, entry.id, entry.key, entry.build)` pour chaque entrée :
il n'y a donc rien d'autre à écrire pour l'enregistrement.

### 2.3 `src/client/ui/Hud.lua`, après `MarketPage.start()`

```lua
	QuestJournalPage.start()
	AchievementsPage.start()
	DailyRewardPopup.start()
```

`QuestJournalPage.start` et `AchievementsPage.start` sont idempotents. Elles ne démarrent pas les contrôleurs :
`QuestController` et `RewardController` le sont déjà par `startOptional` dans `init.client.lua`.

### 2.4 `src/shared/data/Strings.lua` et `src/shared/data/StringsEn.lua`

Les titres de fenêtre passent par `Strings.get(titleKey)`. Une clé absente affiche la clé brute. Ajouter :

```lua
	menu_quests = "Quêtes",        -- StringsEn : menu_quests = "Quests",
	menu_achievements = "Succès",  -- StringsEn : menu_achievements = "Achievements",
```

## 3. Déclenchement du popup

`DailyRewardPopup.start()` s'abonne à `RewardController.onDailyState`. La fenêtre s'ouvre quand le serveur envoie
un état `claimable = true` avec un aperçu (`reward`). Elle ne se rouvre pas pour le même état : la clé est
`lastClaimDay:streak`. Après « Réclamer », le nouvel état (non réclamable) met la fenêtre à jour avec le délai avant la
prochaine récompense. Un état déjà reçu avant `start()` est pris en compte.

## 4. Ce que le client affiche, et d'où vient chaque donnée

| Écran | Donnée | Source actuelle | Limite |
|---|---|---|---|
| Journal | Quête principale en cours, ligne suivie | `QuestState` : `quest`, `tracked` | Voir 5.1 |
| Journal | Étape du tutoriel, « Passer » | `QuestState` : `tutorial` | Aucune |
| Journal | Suivre / ne plus suivre | `QuestTrack` (chaîne vide = arrêter) | Aucune |
| Succès | Déblocages reçus pendant la session | `AchievementUnlocked` | Voir 5.2 |
| Récompense | Aperçu, série, délai, « Réclamer » | `DailyRewardState`, `DailyRewardClaim` (sans argument) | Aucune |

Le client n'invente aucun montant : l'aperçu de récompense vient du serveur, et le bouton « Réclamer » n'envoie
que l'intention.

## 5. Ce qui manque côté serveur (à décider, non implémenté ici)

### 5.1 Journal complet

`QuestService.pushState` n'envoie que la quête principale en cours. Pour afficher toutes les quêtes du journal,
le serveur doit ajouter deux champs à la charge utile de `QuestState` :

- `journal` : la liste `journal:entries()` (enregistrements `QuestJournal`, déjà sérialisables) ;
- `trackedId` : `journal:tracked()` → son `id`, ou `nil`.

`QuestViewModel.entriesFromState` et `QuestJournalPage` utilisent déjà ces champs s'ils existent ; sinon ils
retombent sur la seule quête principale. Les champs ne sont pas ajoutés ici car `QuestService.lua` n'appartient pas à
cette tâche.

### 5.2 Progression des succès

Le serveur ne transmet que les déblocages. Un palier obtenu avant la connexion n'apparaît donc pas, et la barre de
progression n'est pas affichée (aucune valeur n'est devinée). Pour corriger : un remote serveur vers client
(par exemple `AchievementsState`) qui envoie la progression de chaque succès (`Achievements:progress`), à brancher
dans `RewardService`. Le module `QuestViewModel.achievements` accepte déjà `current` (progression exacte par
identifiant) : il suffit de le renseigner.

## 6. Accessibilité et bible UI

- Toutes les cibles tactiles font au moins `Theme.touchSize` (44 px) ; une carte de quête fait au moins 56 px.
- Les couleurs viennent de `Theme.colors` ; aucun `Color3.fromRGB` dans ces écrans.
- Une information n'est jamais portée par la couleur seule : la quête suivie porte le mot « suivie », le palier porte
  son nom, l'état d'un succès est écrit (« Terminé »).
- Les états vides sont explicites : « Aucune quête active » ; « Journal indisponible pour le moment. » si
  l'état reçu est incohérent.
- Chaque construction de page est protégée par `pcall` : une erreur affiche un message neutre, sans fermer le jeu.
- Les pages n'ont pas d'animation propre : elles héritent de `PageManager`, qui respecte le mouvement réduit.

## 7. Non validé en Studio

Les pages, le popup et l'ordre d'affichage (`UISizeConstraint`, `AutomaticSize` des cartes) ne sont vérifiés que par
analyse statique (stylua, selene, luau-lsp) et par les tests Lune de la logique pure. Le rendu réel sur téléphone,
la taille des textes en 1,3 et le recouvrement des boutons restent à contrôler dans Studio.
