# Intégration audio : pas, préchargement et atténuation de la musique

Ce document décrit trois modules côté client, livrés sans branchement. Aucun n'est démarré par défaut :
les drapeaux de `ServerConfig.features` restent à `false`. Rien n'a été testé dans Studio ; la logique pure
est couverte par les tests Lune (`DuckLogic`, `FootstepPlan`).

## 1. Modules

| Fichier | Rôle | Dépendances |
|---|---|---|
| `src/shared/logic/DuckLogic.lua` | Cible d'atténuation, lissage attaque et relâchement, gain plancher | aucune (pur) |
| `src/shared/logic/FootstepPlan.lua` | Cadence des pas : premier pas immédiat, pas en l'air ignoré, pas de rafale | `Footsteps` (pur) |
| `src/client/controllers/MusicDuck.lua` | Lit l'attribut `MusicDuck` du joueur, lisse la cible, expose `gain()` | `DuckLogic` |
| `src/client/controllers/FootstepController.lua` | Joue les pas du personnage local selon le sol et la vitesse | `FootstepPlan`, `Footsteps`, `SfxCustom`, `SfxData`, `AudioMixController` (facultatif) |
| `src/client/controllers/PreloadController.lua` | Précharge les assets par lots avec `ContentProvider:PreloadAsync`, budget de 10 s | `AssetPreload`, `SfxCustom` |

Tests : `tests/DuckLogic.spec.lua` (19 tests), `tests/FootstepPlan.spec.lua` (15 tests).

## 2. Drapeaux

| Drapeau | Valeur initiale | Effet |
|---|---|---|
| `footsteps` | `false` | Démarre `FootstepController`. Sans identifiant `step_<famille>_<n>` dans `SfxCustom.sounds`, il ne fait rien. |
| `preload` | `false` | Démarre `PreloadController` sans manifeste : il ne fait rien tant qu'aucune liste n'est passée à `start`. |

`MusicDuck` n'a pas de drapeau propre : il est démarré sous le drapeau `music`. Sans attribut posé, son gain vaut 1.

## 3. Contrat

- **Atténuation** : l'attribut `MusicDuck` du joueur local (nombre entre 0 et 1) est posé par le contrôle
  de dialogue ou de cinématique. 1 = musique au plus bas. Le retour à 0 se fait en 1,5 s, la baisse en 0,4 s.
  Le gain plancher est 0,3 (la musique reste audible).
- **Pas** : un pas par intervalle `Footsteps.interval` (2,4 studs par pas à la marche, 3,2 à la course, bornés
  entre 0,22 et 0,9 s). Le son est choisi par la famille du matériau (`Humanoid.FloorMaterial`). Au plus
  `Footsteps.maxConcurrent` sons simultanés (8 sur ordinateur, 4 sur mobile).
- **Préchargement** : `PreloadController.start(manifest, context?, resolve?)`. `context` décrit la zone et les
  armes équipées, `resolve` donne l'URL `rbxassetid://` d'un identifiant logique. Sans URL, l'asset est compté
  comme traité sans être chargé. Le budget total est `PreloadController.BUDGET_SECONDS` (10 s).

## 4. Lignes de branchement

Voir le rapport `docs/rapports_agents/W13_T1_audio.md`, section 3, pour les lignes exactes à ajouter dans
`ServerConfig.lua`, `init.client.lua` et `MusicController.lua`.

## 5. À valider en Studio

- Le timing des pas (2,4 et 3,2 studs) par rapport au déplacement réel du personnage.
- Le volume des pas (`STEP_VOLUME` dans `FootstepController.lua`) à l'oreille, sur téléphone.
- Le gain de la musique pendant une réplique : la courbe linéaire de `DuckLogic.gain` est à juger.
- Le comportement de `ContentProvider:PreloadAsync` sur des instances non parentées (`Sound`, `ImageLabel`,
  `MeshPart`) : vérifier qu'elles chargent bien sans être placées dans le monde.
- `Humanoid.FloorMaterial` sur le terrain et les matériaux mixtes.
