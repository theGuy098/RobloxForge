# Fiche lot 22 : interface (lecteur-22)

Périmètre réel de `registre.py lot 22` : 21 fichiers. Un seul est un outil à lire en entier (`tools/interface/scenes.luau`). Les 20 autres sont des specs de test, lus en structure (compte des `describe` et `it`, titres par grep). Les modules `src/client/ui/*` et les contrôleurs appelés par les scènes ne sont PAS dans ce lot : ils ne sont vérifiés ici que par leur existence.

## 1. Une ligne par fichier

| Fichier | Lecture | Rôle observé |
|---|---|---|
| tools/interface/scenes.luau | entier, 841 lignes | Catalogue de scènes d'interface (écrans, combat, dialogue, pages, menu, titre) lancées sur un faux Roblox. Données d'exemple dans `donnees()` (l.91-387). Aucun dessin. |
| tests/Accessibility.spec.lua | structure | 4 describe, 34 it : modes daltoniens, tailles de texte, simulation et écart de couleur. |
| tests/GestureTimeline.spec.lua | structure | 7 describe, 27 it : timelines de geste, articulations, présence de chaque entrée dans la roue. |
| tests/HudLayout.spec.lua | structure | 14 it. Mise en page HUD, marges (`HudLayout.TOP_BAR`). |
| tests/HudMenuEntries.spec.lua | structure | 25 it. Entrées de la roue et du menu. |
| tests/HudVisibility.spec.lua | structure | 10 it. Règles de visibilité du HUD. |
| tests/InterfaceMobile.spec.lua | structure | 6 it. Règles mobile (44 px, texte). |
| tests/KeyBindings.spec.lua | structure | 38 it. Raccourcis clavier. |
| tests/LoadingTips.spec.lua | structure | 16 it. Conseils de chargement. |
| tests/Locale.spec.lua | structure | 48 it. Choix de langue, replis, formats. Lit des fichiers source (l.12-17). |
| tests/MapMath.spec.lua | structure | 25 it. Calcul de carte. |
| tests/MapZonesConsistency.spec.lua | structure | 27 it. Cohérence des zones de carte. |
| tests/PagesStrings.spec.lua | structure | 5 it. Textes des pages. |
| tests/Palette.spec.lua | structure | 11 it. Palette. |
| tests/QuetesLocales.spec.lua | structure | 35 it. Textes de quêtes par langue. |
| tests/RadialMenu.spec.lua | structure | 20 it. Roue radiale. |
| tests/SettingsModel.spec.lua | structure | 29 it. Modèle des réglages. |
| tests/StringsExtra.spec.lua | structure | 3 it. Textes complémentaires. |
| tests/StringsRouting.spec.lua | structure | 16 it. Routage des textes. |
| tests/TouchLayout.spec.lua | structure | 33 it. Disposition tactile. |
| tests/UiStringsCoverage.spec.lua | structure | 9 it. Couverture des textes d'interface. |

Non lus en détail : les corps de tests des 20 specs (seuls les compteurs et quelques titres sont vérifiés). Pour `Hud*`, `Locale`, `MapMath`, `Palette`, `RadialMenu`, `SettingsModel`, `StringsRouting`, `TouchLayout`, `UiStringsCoverage`, `QuetesLocales`, `KeyBindings`, `LoadingTips` : seul le nombre de `it` est relevé. Le nombre de `describe` manque pour ces fichiers (le comptage a dépassé le temps imparti).

## 2. Comment ça marche ensemble

- `scenes.luau` charge `./faux_roblox` (l.4, présent : `tools/interface/faux_roblox.luau`). Il construit un monde factice pour chaque écran de `Scenes.ecrans` (l.32-46 : 11 téléphones, 2 ordinateurs).
- `Scenes.ouvre(ecran, langue)` (l.389) active tous les drapeaux `FEATURES` (l.48-61) dans `ServerConfig.lua` par retouche, fixe la langue, puis démarre les 24 modules de `STARTS` (l.63-88). Les 24 chemins existent sous `src/client/` (vérifié par Glob ; `controllers/combat/CombatController.lua` inclus).
- Les données viennent de `donnees(w)` (l.91) : elles lisent les vrais modules `src/shared/data/*` et `src/shared/logic/ItemStats.lua`, `Shop.lua`. Elles envoient ensuite des événements factices : `StateChanged`, `QuestState`, `WorldEventState`, `LootReceived`, `NpcOpen`, `DialogueNode`, `DeathState`, `DailyRewardState` (l.492-833).
- Une scène = une fonction `run(w)` enregistrée par `scene(name, run, options)` (l.466). `Scenes.liste` (l.465) est la liste à faire tourner. Les contrôles passent par `Scenes.trouve` (l.440) et `Scenes.clique` (l.454), qui cherchent un GuiButton par nom ou par texte.
- Les tests `tests/*.spec.lua` vérifient les modules purs (`src/shared/logic/...`, `src/shared/data/...`) et la cohérence des textes, des zones et des réglages.

## 3. État

- `tools/interface/scenes.luau` : **EN LIGNE** comme outil de contrôle (sert à voir les écrans sans Studio). Il ne fait pas partie du jeu.
- Modules HUD appelés par `scenes.luau` : présents (`src/client/ui/Hud.lua`, `LootToast`, `StatusBar`, `ZoneTitle`, `BossBar`, `Minimap`, `DialoguePanel`, `CombatHud`, `SkillBar`, `ArmorSkillBar`, `TutorialHint`, `GuideHud`, `WorldEventBanner`, `MarkMenu`, `PageManager`, `SettingsScreen`, `MainMenu`, `GoldWindow`, `PatchNotesPopup`, `pages/ShopPage`, `controllers/*`). Leur contenu n'a pas été lu : état de fonctionnement **non vérifié**.
- Contrôleurs `ChestController`, `RewardController`, `SocialController`, `LiveOpsController`, `WorldEventController`, `QuestController`, `DialogueController`, `DeathController`, `EmoteController` : présents sous `src/client/controllers/` (Glob).
- Drapeau `interfaceGestures` : défini à `false` dans `src/shared/data/ServerConfig.lua:86`, cité dans une liste à la l.252. Le guide dit qu'il n'a jamais été vu en Studio.
- Pas encore écrit (confirmé par Glob, absent de `src/`) : `BarresVivantes.lua`, `BarresVivantesController.lua`, `ArbreMarque.lua`, `ArbrePage.lua`, `ArbreService.lua`, `PageListeFiche.lua`, `CameraGeste.lua`. **À CRÉER** selon le guide.
- `src/client/controllers/InterfaceGestures.lua` : présent (existe, non lu).

## 4. Pour brancher

- Drapeaux : `settingsScreen`, `characterSheet`, `rewards`, `quests`, `guide`, `tutorialHints`, `dialogue`, `worldEvents`, `liveOps`, `emotes`, `death`, `social` (scenes.luau l.48-61). `ServerConfig.lua` les met tous à `false` par défaut (l.71, 105, 107, 109).
- Pour les scènes : `ArsenalAccess`, `EnergyRatio`, `WeaponId`, `WeaponCategory`, `Sheathed` sur le personnage (l.413-428).
- Remotes : `GetPlayerState`, `GetClassState`, `GetForgeState`, `GetCraftingState`, `GetDestinyState`, `GetMarketState`, `ShopOpen`, `UseSkill`, `UseArmorSkill` (l.406-513).
- Objets attendus dans la place : aucun, les scènes n'ont pas besoin de la carte réelle (`w.env.workspace` est factice). Pour la scène `combat_boss_et_butin`, un `Greybox` avec `Boss`, `Health`, `MaxHealth`, `Level`, `DisplayName` (l.547-570).

## 5. Pièges et bugs vus

- `tools/interface/scenes.luau:1` : `--!nocheck` désactive le contrôle de types du fichier entier. Une faute de nom dans `w.module(...)` ne se voit qu'à l'exécution.
- `tools/interface/scenes.luau:8` : `BAR = 58` est recopié de `HudLayout.TOP_BAR` (`src/shared/logic/HudLayout.lua:52`). Si la valeur change, l'outil ment sans erreur. Il faudrait lire la constante.
- `tools/interface/scenes.luau:521-528` : `w.playerGui:FindFirstChild(name):GetDescendants()` n'a pas de garde : si `SkillBar` ou `ArmorSkillBar` n'est pas créé, la scène `recharges` tombe en erreur (le chemin n'a pas été vérifié).
- `tools/interface/scenes.luau:344-359` : `quests[index]` pour index 1 à 12. `SideQuestData.lua` contient 50 entrées (compté, l.50 `id = "`), donc pas de bug aujourd'hui. Piège si la liste rétrécit.
- `tools/interface/scenes.luau:307` : `data.shop == nil` ne peut être vrai qu'à la première passe, car `data.shop` n'est pas défini avant la boucle. Ce test ne sert donc à rien : il ne coupe rien. Sans gravité.
- `tools/interface/scenes.luau:318-320` : `materialValue` renvoie toujours 10 : les prix du marchand ne reflètent pas les données. Pour un outil de contrôle visuel, sans gravité.
- Doublons de nom dans `tools/interface/` (hors lot 22, non lus) : `controle.luau`, `controler.luau`, `controler_carte.luau`, `controler_cuisine.luau`, `mise_en_page.luau`, `audit.luau`. Pas de jugement ici : à vérifier par le lot qui les contient.

## 6. Écarts avec le plan et avec le guide

- Guide §2.2 à §3.2 : barres vivantes, carte du sac, marque sur l'avant-bras et `CameraGeste.lua` : rien de cela n'existe encore. Cohérent avec « à construire ».
- Guide §3.2 : le module `InterfaceGestures` est écrit, son drapeau est éteint, jamais vu en Studio : confirmé par `ServerConfig.lua:86`. Le guide dit de le regarder en premier, c'est encore vrai.
- Guide §4.2 : la roue en huit places existe déjà (`MarkMenu` et `HudMenuEntries.spec.lua`, 25 it). Le plan à huit places n'est donc pas vérifié contre le code.
- Guide §4.3 : `PageListeFiche.lua` absent, pages actuelles à reprendre.
- Guide §2.4 : `BossBar.lua` existe (`src/client/ui/BossBar.lua`). Son contenu n'a pas été lu, donc non vérifié qu'il sert de base aux arcs.
- Guide §2.4 : `StatusBar.lua` a bien les jauges, mais leur extinction par drapeau n'est pas vérifiée.

## 7. Preuves et limites

- Prouvé : les chemins de `STARTS`, les drapeaux, les constantes `TOP_BAR`, le nombre de quêtes (50), les absences de modules du guide.
- Non prouvé : le fonctionnement réel des modules `src/client/ui/*`, le contenu des 20 specs, les `describe` de 18 fichiers.
