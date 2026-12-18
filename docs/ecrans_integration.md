# Écrans client : intégration (réglages et chargement)

Ce document décrit ce qu'il reste à brancher pour activer les deux écrans produits par la tâche W11_T2 :
le panneau de réglages (`SettingsScreen`) et la vue de l'écran de chargement (`LoadingScreenView`).
Aucune ligne n'a été écrite dans les fichiers partagés : tout est à brancher par l'orchestrateur.

## 1. Fichiers

| Fichier | Rôle |
|---|---|
| `src/shared/logic/SettingsModel.lua` | Modèle pur des réglages (accessibilité, volumes, qualité, langue), validation, sérialisation |
| `tests/SettingsModel.spec.lua` | 29 tests du modèle |
| `src/client/ui/SettingsScreen.lua` | Panneau de réglages, ouvert par `SettingsScreen.toggle()` |
| `src/client/ui/LoadingScreenView.lua` | Affiche `LoadingScreen` au démarrage, le ferme à la fin du chargement |

## 2. Feature flags à ajouter (désactivés)

Dans `src/shared/data/ServerConfig.lua`, dans la table `features`, après la ligne `social = false, ...` :

```lua
		settingsScreen = false, -- panneau réglages (accessibilité, volumes, qualité, langue) : à valider en Studio
		loadingScreen = false, -- écran de chargement avec astuces, fermé au plus tard après 20 s : à valider en Studio
```

## 3. Démarrage de l'écran de chargement

Dans `src/client/init.client.lua`, dans le `task.spawn`, juste après la ligne
`startOptional("social", "SocialController", function() ... end)` (le bloc se termine par `end)`),
ajouter :

```lua
	startOptional("loadingScreen", "LoadingScreenView", function()
		return require(script.ui.LoadingScreenView)
	end)
```

Ce bloc est volontairement placé après `LanguageController` et `QualityController`, car l'écran s'appuie sur
les contrôleurs déjà démarrés. Pour afficher l'écran plus tôt, le déplacer avant `pcall(DiagnosticController.start)`
(le drapeau `features` n'y est pas encore lu : il faudrait alors déplacer aussi la lecture de `features`).

### Contrat avec le reste du jeu

- `LocalPlayer:SetAttribute("MondePret", true)` ferme l'écran dès que le monde est prêt.
- `LocalPlayer:SetAttribute("ChargementProgression", 0..1)` met à jour la barre.
- `require(script.ui.LoadingScreenView).markWorldReady()` ferme l'écran depuis du code (à utiliser de préférence
  à l'attribut quand le code du chargement est accessible).
- L'écran se ferme au plus tard **20 secondes** après `start()`, quoi qu'il arrive. Il ne bloque jamais le démarrage.

Le signal « monde prêt » n'existe pas encore dans le dépôt : il faut le poser à la fin du chargement initial
(par exemple après l'apparition du personnage), sans quoi l'écran reste affiché jusqu'au délai de 20 s.

## 4. Ouverture du panneau de réglages

`SettingsScreen` n'ajoute aucun bouton. Il faut choisir un point d'entrée :

- Un bouton « Réglages » dans le menu du HUD (`src/client/ui/Hud.lua`, table `MENU`), gardé par `features.settingsScreen`.
- Ou un raccourci clavier.

**Attention** : la tâche W2_T5 (`src/client/ui/pages/SettingsPage.lua`) propose déjà une page « Réglages » avec
volumes, accessibilité et touches, sur le raccourci `O`. Les deux panneaux se recouvrent en partie (volumes,
mouvement réduit, daltonisme). Il faut en garder un seul, ou décider de la répartition, avant de brancher l'un
ou l'autre. Le panneau W11 ajoute la qualité graphique et la langue, que la page W2_T5 n'a pas.

Code à brancher pour le bouton (exemple, à adapter au menu retenu) :

```lua
local SettingsScreen = require(script.ui.SettingsScreen)
-- dans le callback du bouton :
SettingsScreen.toggle()
```

## 5. Persistance (non branchée)

Pendant la session, les réglages sont gardés en attributs du LocalPlayer :

| Réglage | Attribut | Écrit par |
|---|---|---|
| Taille du texte | `Acces_textScale` | SettingsScreen |
| Daltonisme | `Acces_colorblind` | SettingsScreen |
| Mouvement réduit | `Acces_reduceMotion` | SettingsScreen |
| Volumes | `Mix_<groupe>` (et `VolumeMusique`, `VolumeEffets`) | AudioMixController |
| Qualité | `QualiteChoix` | SettingsScreen |
| Langue | `Language` | SettingsScreen |

Pour la sauvegarde serveur, il faudra :

1. Un remote de sauvegarde des réglages dans `src/shared/data/RemoteDefinitions.lua` (ou `RemoteDefinitionsExtra.lua`),
   qui reçoit la table produite par `SettingsModel.serialize(model)`.
2. Une étape `settings` dans le profil de `DataService`, qui stocke cette table.
3. À l'ouverture, `SettingsModel.deserialize(donnéesSauvegardées)` pour initialiser le panneau.

Ces étapes ne sont pas écrites : elles dépendent des choix de l'orchestrateur sur les remotes et le profil.

## 6. Points à valider en Studio

- Les textes du panneau sont en français, en dur (comme `SettingsPage`). Le choix de langue `en` change
  les textes de l'interface du jeu, pas ceux de ce panneau.
- La taille du texte (`textScale`) est enregistrée mais `Theme.label` ne la lit pas : aucun effet visible tant que
  le thème ne l'applique pas.
- `Accessibility.lua` charge `AccessibilityData` par `require("../data/AccessibilityData")`. Ce chemin doit se
  résoudre dans Studio, sinon `SettingsModel` et `SettingsScreen` échouent à l'import (même point que W2_T5).
- Le panneau et la vue de chargement n'ont pas été exécutés : ils dépendent de `PlayerGui`, de `TweenService`
  et de `Theme`. Les tests Lune ne couvrent que `SettingsModel`.
