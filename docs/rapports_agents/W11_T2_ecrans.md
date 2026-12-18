# Rapport W11_T2_ecrans : réglages, écran de chargement

## 1. Fichiers créés (aucun fichier existant modifié)

- `src/shared/logic/SettingsModel.lua` (pur)
- `tests/SettingsModel.spec.lua` (29 tests)
- `src/client/ui/SettingsScreen.lua`
- `src/client/ui/LoadingScreenView.lua`
- `docs/ecrans_integration.md`
- `docs/rapports_agents/W11_T2_ecrans.md` (ce fichier)

## 2. Comportement

**SettingsModel (pur)**
- Modèle à quatre parties : `accessibility` (daltonisme, taille du texte, mouvement réduit), `volumes` (six groupes
  d'AudioMix), `quality` (`auto`, `bas`, `moyen`, `haut`), `language` (`fr`, `en`).
- `defaults()`, `deserialize(raw)` : toute valeur invalide revient au défaut, sans jamais renvoyer nil.
- `setAccessibility`, `setVolume`, `setQuality`, `setLanguage` : renvoient une nouvelle table. Une valeur ou une option
  invalide laisse la copie inchangée. Le modèle d'origine n'est jamais modifié.
- `serialize(model)` : table de nombres, booléens et chaînes, avec `version = 1`. Validée avant sortie.
- Le préréglage `tres_bas` n'est pas proposé au joueur (réservé à la détection automatique).

**SettingsScreen (client)**
- `SettingsScreen.toggle()`, `open()`, `close()`, `isOpen()`. Le panneau est un ScreenGui en parchemin, avec un fond
  qui absorbe les clics et un bouton de fermeture de 44 px.
- Rangées : taille du texte (cycle), daltonisme (cycle), mouvement réduit (oui/non), six volumes (« - » et « + » par
  pas de 10 %, arrondi à 5 %), qualité (quatre boutons), langue (deux boutons).
- Chaque changement passe par SettingsModel, puis est appliqué : `Acces_*` (et `PageManager.animationsEnabled` pour le
  mouvement réduit), `AudioMixController.setVolume`, `QualityController.setUserChoice` avec l'attribut `QualiteChoix`,
  `LanguageController.setLanguage` avec l'attribut `Language`.
- Chaque appel à un contrôleur est protégé par pcall.
- Le panneau relit son état au moment de l'ouverture (attributs et contrôleurs).

**LoadingScreenView (client)**
- `start()` lance `task.spawn` et rend la main tout de suite. Le module `LoadingScreen` existant est chargé et affiché en
  protégé.
- Fermeture : attribut `MondePret` à `true`, ou `markWorldReady()`, ou délai de **20 s** (`task.delay`), quoi qu'il arrive.
- L'attribut `ChargementProgression` (0 à 1) est transmis à `LoadingScreen.setProgress`.
- Si `LoadingScreen` ne se charge pas, un avertissement est émis et le jeu continue.

## 3. Lignes de branchement à faire par l'orchestrateur

Aucune de ces lignes n'a été écrite. Le détail est dans `docs/ecrans_integration.md`.

1. `src/shared/data/ServerConfig.lua`, dans `features`, après la ligne `social = false, -- ...` :
```lua
		settingsScreen = false, -- panneau réglages (accessibilité, volumes, qualité, langue) : à valider en Studio
		loadingScreen = false, -- écran de chargement avec astuces, fermé au plus tard après 20 s : à valider en Studio
```
2. `src/client/init.client.lua`, dans le `task.spawn`, après le bloc `startOptional("social", ...)` :
```lua
	startOptional("loadingScreen", "LoadingScreenView", function()
		return require(script.ui.LoadingScreenView)
	end)
```
3. Ouverture du panneau : choisir un point d'entrée (bouton du HUD gardé par `features.settingsScreen`, ou raccourci).
   Appel : `require(script.ui.SettingsScreen).toggle()`.
   **À décider avant** : la page W2_T5 `SettingsPage` (raccourci `O`) couvre déjà une partie des mêmes réglages.
4. Signal « monde prêt » : poser `LocalPlayer:SetAttribute("MondePret", true)` à la fin du chargement initial. Sans cela,
   l'écran reste jusqu'au délai de 20 s.

## 4. Résultats des commandes

- `lune run tools/lune/run_tests SettingsModel` : **29 passés, 0 échoué**.
- `stylua` sur les 4 fichiers : formaté.
- `selene` sur les 4 fichiers : **0 erreur, 0 avertissement**.
- `luau-lsp analyze` : aucune erreur dans mes fichiers. Les seuls avertissements sont des `UnknownGlobal` sur `describe`,
  `it` et `expect` dans la spec, comme dans les autres specs.
- `rojo sourcemap` régénéré (fichier ignoré par git).

## 5. Limites, points fragiles, à valider en Studio

- **Rien n'a été exécuté dans Studio.** `SettingsScreen` et `LoadingScreenView` ne sont testés que par lecture et
  analyse de types. Vérifier surtout : la mise en page du panneau sur petit écran (largeur 360 px), `UITextSizeConstraint`
  sur les boutons, la fermeture au délai de 20 s, et la fermeture pendant le `show()` (géré par un drapeau `closed`).
- **Dépendance à `Accessibility.lua`** : ce module charge `AccessibilityData` par `require("../data/AccessibilityData")`,
  chemin qui ne se résout pas forcément dans Studio. `SettingsModel` et `SettingsScreen` en dépendent. Le même point
  est signalé dans W2_T5. Une correction (`script.Parent.Parent.data.AccessibilityData` avec le motif `if game ~= nil`)
  est à faire dans `Accessibility.lua`, fichier que je ne possède pas.
- **Textes en dur** : le panneau écrit en français, comme `SettingsPage`. Il n'utilise pas `Strings` (aucune clé ajoutée).
  Quand la langue passe à `en`, les textes du panneau restent en français.
- **Taille du texte sans effet visible** : `Theme.label` ne lit pas `Acces_textScale`. L'option est enregistrée mais
  n'agit sur rien (même limite que W2_T5).
- **Sauvegarde non branchée** : les réglages sont perdus à la fin de la session. Le format `SettingsModel.serialize` est prêt ;
  il manque le remote et l'étape `settings` du profil (voir `docs/ecrans_integration.md`, section 5).
- **Doublon possible avec W2_T5** : les volumes et l'accessibilité existent déjà dans `SettingsPage`. Il faut garder un seul
  panneau, ou répartir les rôles.
- **Qualité « haut » sur mobile** : le choix manuel est accepté sans garde-fou ; `QualityProfile` ne l'annule pas tant que le
  choix n'est pas `auto`.
