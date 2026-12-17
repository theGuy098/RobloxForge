# Rapport W2_T5_audio_ui : mixage audio, accessibilité, bible UI

Suggestions traitées : #17 (sons : coupure en arrière-plan, réglages séparés), #85 (accessibilité),
#82 (cohérence visuelle avec une bible UI).

## 1. Fichiers créés (aucun fichier existant modifié)

- `src/shared/logic/AudioMix.lua` (pur)
- `tests/AudioMix.spec.lua` (36 tests)
- `src/shared/logic/Accessibility.lua` (pur)
- `tests/Accessibility.spec.lua` (34 tests)
- `src/shared/data/AccessibilityData.lua` (données)
- `src/client/controllers/AudioMixController.lua`
- `src/client/ui/pages/SettingsPage.lua` (format de page confirmé : `build(content)` comme `ClassesPage`)
- `docs/bible_ui.md`
- `docs/rapports_agents/W2_T5_audio_ui.md` (ce fichier)

## 2. Comportement

**AudioMix (pur)**
- Groupes `master, music, effects, voices, ambience, ui`. Réglages 0 à 1, valeurs invalides ramenées au défaut.
- `gain(settings, group)` = (master × groupe)², plafonné à 1. Groupe inconnu : 0.
- Ducking : `newDuck`, `duck(state, {duration}, now)`, `duckFactor(state, now)`. Baisse de 8 dB
  (`DUCK_DB = -8`), attaque 0,15 s, relâchement 0,6 s, durée plafonnée à 30 s, durée invalide ignorée.
- Focus : `newFocus`, `focusLost`, `focusGained`, `focusLevel`. Coupure en 0,2 s, retour en 1,5 s.
- `effective(settings, group, duck, focus)` = gain × ducking (musique et ambiance seulement) × focus.
- `attributeName("music")` = `Mix_music`.

**Accessibility (pur)**
- Simulation daltonisme : matrices de Machado et al. (2009), gravité maximale, en RVB linéaire.
- ΔE CIE76 (D65). `minDistance`, `paletteSeparation`, `palette(mode)`.
- `sanitize(raw)` : options validées (mode daltonien, taille 0,9/1/1,15/1,3, mouvement réduit,
  sous-titres, contraste élevé). `nextMode`, `nextTextScale`, `attributeName` (préfixe `Acces_`).
- Remappage : `rebind(map, action, key)` renvoie `(nouvelle table, nil)`, `(nil, autreAction)` en cas de
  conflit, ou `(nil, nil)` si l'action ou la touche est invalide. `bindings(raw)`,
  `defaultBindings()`.

**AccessibilityData** : palettes de rareté et de statut pour `none`, `protanopia`, `deuteranopia`,
`tritanopia`. Seuil `minDeltaE = 20`. Les palettes de daltonisme ont été trouvées par recherche numérique
(écart minimal sous simulation maximisé, dérive limitée par rapport à l'original). Écart minimal sous
simulation, sans remplacement puis avec remplacement (rareté) : protanopie 12,1 puis 41,1 ; deutéranopie
0,5 puis 48,4 ; tritanopie 17,1 puis 32,7. Statuts après remplacement : protanopie 21,7 ; deutéranopie
83,5 ; tritanopie 73,2. Mode normal : rareté 39,4, statuts 35,5.

**AudioMixController (client)**
- `start()` : crée ou retrouve les `SoundGroup` Master, Music, Effects, Voices, Ambience, UI sous
  SoundService ; lit `Mix_*` (repli sur `VolumeMusique` et `VolumeEffets`) ; écoute
  `UserInputService.WindowFocused` et `WindowFocusReleased` (dans un pcall) ; boucle de rafraîchissement
  toutes les 0,1 s.
- `getVolume(group)`, `setVolume(group, value)` (écrit `Mix_<groupe>` et, pour la musique et les effets,
  `VolumeMusique` et `VolumeEffets`), `duckForVoice(duration)`, `routeSound(sound, group)`.

**SettingsPage** (`id = "settings"`) : six lignes de volume avec « - » et « + » (pas de 10 %, cibles de
44 px) ; daltonisme, taille du texte, mouvement réduit (règle aussi `PageManager.animationsEnabled`),
sous-titres, contraste élevé ; remappage des touches clavier (attribut `Touche_<action>`, Échap annule,
conflit signalé, bouton de rétablissement). La section touches n'apparaît que si le clavier est actif.

## 3. Lignes de branchement à faire par l'orchestrateur

Fichiers que je ne possède pas : rien n'a été écrit dedans.

1. `src/client/init.client.lua`
   - Après la ligne 30 (`local ChestController = ...`) : `local AudioMixController = require(script.controllers.AudioMixController)`
   - Avant la ligne 63 (`SfxController.start()`) : `AudioMixController.start()`
2. `src/shared/data/Strings.lua` : ajouter la clé `menu_settings = "Réglages"` (le bouton de Hud passe par `Strings.get(entry.key)`).
3. `src/client/ui/Hud.lua`
   - Ajouter `local SettingsPage = require(script.pages.SettingsPage)` avec les autres imports de pages.
   - Ajouter dans la table `MENU` : `{ id = SettingsPage.id, key = "menu_settings", shortcut = Enum.KeyCode.O, build = SettingsPage.build },`
   - `O` n'est utilisée par aucun autre raccourci (vérifié par recherche dans `src/client`).
4. `src/client/controllers/NpcVoiceController.lua` (voix PNJ)
   - `local AudioMixController = require(script.Parent.AudioMixController)`
   - Dans `say`, avant `sound:Play()` : `AudioMixController.routeSound(sound, "voices")`
   - Après `current = sound` : `AudioMixController.duckForVoice(line.length or 2)`
5. Ne pas router la musique ni les effets dans `SfxController` pour l'instant. Il applique déjà
   `VolumeMusique` et `VolumeEffets` à ses sons, donc un `routeSound` sur les mêmes sons appliquerait le
   réglage deux fois. Choisir une seule source avant de router musique, ambiance et effets.

## 4. Résultats des commandes

- `lune run tools/lune/run_tests AudioMix` : 36 passés, 0 échoué.
- `lune run tools/lune/run_tests Accessibility` : 34 passés, 0 échoué.
- `stylua` sur les 7 fichiers : formaté sans erreur.
- `selene` : 0 erreur, 0 avertissement sur les 7 fichiers.
- `luau-lsp analyze` : aucune erreur dans mes fichiers. Les seuls avertissements sont des `UnknownGlobal`
  sur `describe`, `it` et `expect` dans les specs, comme dans les specs existantes (`Sfx.spec.lua`
  en produit 58).
- `rojo sourcemap` régénéré (fichier ignoré par git).

## 5. Limites, points fragiles, à valider en Studio

- **Rien n'a été testé dans Studio.** Vérifier surtout `SoundGroup.Volume`, `Sound.SoundGroup`,
  `UserInputService.WindowFocused` et `WindowFocusReleased`, et le comportement de `Enum.KeyCode.O`.
- `Accessibility.lua` charge `AccessibilityData` par `require("../data/AccessibilityData")`, comme
  `ArmorBuilder`. Ce chemin relatif est testé sous Lune. Il faut vérifier qu'il se résout dans
  Studio ; sinon remplacer par `script.Parent.Parent.data.AccessibilityData` (comme `HitFeel`).
- **Effets non branchés** : aucun écran ne consomme encore la palette daltonienne (`RarityFrame`,
  `StatusBar`, `Theme`), la taille du texte, les sous-titres ni le contraste élevé. Ce sont des
  attributs gardés, sans effet visible.
- **Remappage sans effet en jeu** : `SkillBar`, `ArmorSkillBar`, `Hud` et `MovementController`
  utilisent encore des `Enum.KeyCode` en dur. Il faut les faire lire `Touche_<action>`.
- **Volumes** : la courbe (master × groupe)² donne 0,25 pour la musique à son réglage par défaut
  (0,5), alors que `SfxData` la prévoit à plein volume de son attribut. À recalibrer si la musique est
  routée.
- **Persistance** : `Mix_*`, `Acces_*` et `Touche_*` sont des attributs de session. La sauvegarde
  serveur n'est pas branchée.
- **Contrastes** (voir `docs/bible_ui.md`, section 2) : avertissement sur parchemin à 2,44 : 1 ;
  réussite sur parchemin à 3,36 : 1 ; crème sur réussite à 4,02 : 1. Ces couleurs de `Theme.lua` ne
  passent pas le seuil de 4,5 : 1 pour du texte normal. Je n'ai rien changé dans `Theme.lua` (hors
  périmètre).
- **Palettes** : trouvées par calcul, pas validées à l'œil. La palette deutéranope utilise un jaune vif
  (255, 249, 0) pour l'avertissement. À juger par le designer.
- **Touches** : la section n'existe que sur clavier. Un remappage tactile n'est pas prévu.
- **Sous-titres** : option seulement, aucun texte de PNJ n'est encore affiché à l'écran.
