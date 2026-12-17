# W2_T2_game_feel : retours de frappe (« game feel »), suggestion #31

## 1. Fichiers créés (aucun fichier existant modifié)

- `src/shared/data/HitFeelData.lua` : profils par catégorie (léger, moyen, lourd, critique, tué, bloqué, subi), variantes par matière, seuils de classement.
- `src/shared/logic/HitFeel.lua` : logique pure (classement, profil, tremblement, recul, fusion des coups).
- `tests/HitFeel.spec.lua` : 37 tests.
- `src/shared/logic/DamageNumbers.lua` : logique pure des chiffres de dégâts (formatage, couleur, taille, trajectoire, regroupement, plafond).
- `tests/DamageNumbers.spec.lua` : 36 tests.
- `src/client/controllers/HitFeelController.lua` : contrôleur client, expose `start()` et `onHit(info)`. Ne s'abonne à aucun remote.
- `docs/rapports_agents/W2_T2_game_feel.md` : ce rapport.

Régénéré au passage : `sourcemap.json` (commande `rojo sourcemap`, demandée par les règles communes).

## 2. Comportement

- **Classement** (`HitFeel.classify`) : ordre de priorité `killed` > `hurt` (le joueur local est touché) > `blocked` > `critical` > taille du coup (`heavy` si dégâts/PV max >= 0,20, `medium` si >= 0,05, sinon `light`). Dégâts négatifs, NaN ou PV max inconnus donnent `light`, sans erreur.
- **Profil** (`HitFeel.profile(category, material, reducedMotion?)`) : renvoie une copie. Arrêt sur image entre 0 et 0,12 s. Tremblement, roulis, flash, recul, son. Matière inconnue ou catégorie inconnue : valeurs par défaut. `reducedMotion = true` coupe tremblement, roulis, arrêt et recul, mais garde le flash et le son.
- **Tremblement** (`HitFeel.shake(profile, t)`) : bruit sinusoïdal déterministe, enveloppe quadratique, nul avant 0 et à partir de la durée, jamais NaN.
- **Fusion** (`HitFeel.stack(active, profile, now)`) : renvoie la nouvelle liste et l'arrêt réellement accordé. Total d'arrêt sur 0,5 s glissante plafonné à 0,15 s. `HitFeel.combine` plafonne le tremblement à 0,6 stud et le roulis à 3°.
- **Chiffres** (`DamageNumbers`) : `1234` devient `1.2k`, `1200000` devient `1.2M`, et `999950` devient `1.0M` (pas de `1000.0k`). Couleur par type (physical, magic, critical, heal, taken). Taille selon la part de PV infligée. Trajectoire montée plus dérive déterministe (graine). Regroupement des petits nombres du même type dans 0,25 s. Plafond de 12 nombres en gardant les plus gros.
- **Contrôleur** (`HitFeelController.onHit(info)`, `info` = `{ damage, maxHp?, isCrit?, killed?, blocked?, material?, position?, isPlayerHurt?, own?, target? }`) :
  - Tremblement : multiplication du `CFrame` de la caméra dans `BindToRenderStep("HitFeelShake", Camera + 1)`. Même approche que `VfxPlayer.shake`, sans toucher à `Humanoid.CameraOffset` (utilisé par `MouseLockController`). Respecte l'attribut `VfxShake = false` et ne secoue pas pour un coup d'un autre joueur au-delà de 30 studs.
  - Recul : uniquement pour le joueur local (`isPlayerHurt`).
  - Arrêt sur image : `AnimationTrack:AdjustSpeed` des pistes jouées par l'`Animator` du joueur local, uniquement si `own` ou `isPlayerHurt`. Restauration des vitesses par `Heartbeat`.
  - Halo : `Highlight` poolé, 8 au plus, sur `target` (Model ou BasePart).
  - Son : `SfxController.combat(profile.sound, position, own)`, avec `profile.sound` clé de `SfxData.combat`.
  - Chiffres : `BillboardGui` poolés, 12 au plus, dans le dossier `Workspace.HitFeelPool`. Pool plein : le plus petit chiffre est remplacé, seulement si le nouveau est plus gros.
  - Réduction de mouvement : attribut `Players.LocalPlayer:GetAttribute("ReducedMotion") == true` ou `GuiService.ReducedMotionEnabled`.

## 3. Choix de matières (identifiants réels vérifiés dans `SfxData.combat`)

| Matière | Son (`SfxData.combat`) | Remarque |
|---|---|---|
| chair | `hit` | |
| os | `hitHeavy` | |
| metal | `metal` | clé existante |
| roche | `pierre` | clé existante |
| bois | `bois` | clé existante |
| magie | nil, son générique | pas de cue de magie générique ; `sacre` ou `foudre` seraient des choix de thème, non inventés |
| spectre | `sombre` | |
| eau | nil, son générique | `SfxData.sounds.water` existe mais aucun cue de combat ne le porte |

Un test vérifie que chaque son de catégorie et de matière existe dans `SfxData.combat`.

## 4. LIGNES DE BRANCHEMENT (à faire par l'orchestrateur, aucune n'a été écrite)

Ces fichiers ne sont pas à moi. Les lignes ci-dessous ont été relues dans le dépôt tel qu'il est maintenant.

**a. `src/client/init.client.lua`, après la ligne 29** (ajouter, en gardant l'ordre des `require` existants) :
```lua
local HitFeelController = require(script.controllers.HitFeelController)
```

**b. `src/client/init.client.lua`, après la ligne 53** (`CombatController.start()`) :
```lua
	HitFeelController.start()
```

**c. `src/client/controllers/combat/CombatController.lua`, après la ligne 27** (`local VfxPlayer = require(script.Parent.Parent.VfxPlayer)`) :
```lua
local HitFeelController = require(script.Parent.Parent.HitFeelController)
```

**d. Branchement recommandé dans `onHits` (`CombatController.lua`).** Dans la boucle `for index, hit in event.hits do` (ligne 635), remplacer seulement
`CombatFx.damage(hit.position, hit.amount, hit.critical)` (ligne 636) par :
```lua
		HitFeelController.onHit({
			damage = hit.amount,
			isCrit = hit.critical,
			position = hit.position,
			own = own,
		})
```
La ligne 636 doit être remplacée, pas conservée : sinon chaque nombre s'affiche deux fois (`CombatFx.damage` et le contrôleur).

### Points à arbitrer avant de brancher (doublons et données manquantes)

1. **Double secousse.** `CombatController` appelle encore `VfxPlayer.shake` (lignes 394-398 dans `predict`, 665 et 719). Ces appels multiplient aussi le `CFrame` de la caméra. Il faut soit retirer ces trois appels, soit ne pas garder le tremblement de `HitFeelController` (passer `shakeOff`).
2. **Double arrêt sur image.** `AnimPlayer.freeze` (lignes 393 et 670) fait déjà un arrêt sur image sur la posture personnalisée. Or `AdjustSpeed` ne touche que les `AnimationTrack` Roblox, pas la posture `AnimPlayer`. L'arrêt de `HitFeelController` peut donc être sans effet visible sur le combat, ou doubler l'existant. Recommandation : garder `AnimPlayer.freeze` et ne pas brancher le `hitStop` de `HitFeel`.
3. **Données manquantes dans l'événement `hits`** (`src/server/services/CombatActionService.lua`, lignes 205-206 et 209-217, hors de mon périmètre). L'événement ne transporte ni `maxHp` de la cible, ni `killed`, ni `material`, ni `target`. Sans `maxHp`, tout coup non critique est classé `light`. Sans `target`, le halo est ignoré. Pour un rendu complet, il faut ajouter `maxHp` et `killed` à chaque `hit` côté serveur, puis `material` et la cible au client.
4. **`isPlayerHurt`** : les coups subis par le joueur ne passent pas par `CombatEvent` / `hits` (`hits` ne décrit que les coups portés par les joueurs). Le branchement « subi » demande un événement distinct, à définir.
5. **Hauteur et volume** : `SfxController.combat(name, position, own)` n'accepte que le nom. `profile.pitch` et `profile.volume` ne sont donc pas appliqués. Ajouter ces paramètres à `SfxController` demanderait de modifier ce fichier, qui n'est pas à moi.

## 5. Résultats des commandes

- `lune run tools/lune/run_tests HitFeel` : **37 passés, 0 échoué**.
- `lune run tools/lune/run_tests DamageNumbers` : **36 passés, 0 échoué**.
- `stylua` sur les 6 fichiers Lua créés : OK (formatage appliqué).
- `selene` sur les 6 fichiers : **0 erreur, 0 avertissement**.
- `luau-lsp analyze` sur les 4 fichiers de code (data, logic x2, controller) : **0 erreur**. Sur les 2 specs, seuls les globaux TestEZ (`describe`, `it`, `expect`) sont signalés, comme pour les autres specs `--!nocheck`.

## 6. Limites, points fragiles, à valider en Studio

- **Rien n'est testé en Studio.** Les API suivantes sont utilisées sans vérification Studio : `BindToRenderStep`, `AnimationTrack.Speed` et `AdjustSpeed`, `Animator:GetPlayingAnimationTracks`, `Highlight` (Adornee, FillColor, FillTransparency), `BillboardGui` avec `AlwaysOnTop`, `GuiService.ReducedMotionEnabled` (déjà utilisé par `VfxPlayer`).
- `task.delay` est utilisé pour éteindre les halos. Vérifier qu'un halo réutilisé n'est pas éteint par l'ancienne tâche (le jeton `highlightEnd` empêche cela en principe).
- Le groupement de chiffres se fait en place : le chiffre absorbant prend un nouveau `startedAt`, donc il reste affiché plus longtemps.
- Trois ajustements sont des choix d'équilibrage à valider au jeu : les seuils 0,05 et 0,20 de classement, les durées (0,75 s pour un chiffre), et `HITSTOP_SPEED = 0,1`.
- Aucune interaction avec `CombatController` n'a été vérifiée à l'exécution. Le contrôleur est inerte tant que les lignes de branchement ne sont pas écrites.
