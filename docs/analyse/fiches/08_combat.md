# Fiche lot 08 : combat (logique pure, données, remotes)

Lecteur : lecteur-08. Date : 29 décembre 2026. Périmètre : 40 fichiers listés dans `docs/analyse/REGISTRE.csv` (lignes 180 à 219, lot « 08 combat »). La consigne donnait le motif `^"?0?8"?,`, qui ne correspond à aucune ligne : la colonne lot vaut « 08 combat ». La liste a été tirée avec `^08 `.

Méthode et limites :
- **Lu en entier (26 sources)** : `shared/data/remotes/Training.lua`, `shared/logic/` (BalanceSim, BalanceTuningApply, CombatLogout, DamageNumbers, Finisher, HitFeel, LightingRig, LockOn, SkillTargeting, Skills, StatusEffects, Vfx, VfxRules, VfxTexture, VfxZone, TrainingDummy, TrainingFlow), `shared/logic/combat/` (ComboMachine, Hitbox, Moveset, Profiles, Choreo, Vec, AnimDef, Ik).
- **Non lu, seulement compté (14 tests)** : `tests/` BalanceSim, BalanceTuning, BalanceTuningApply, CombatAnim, CombatLogout, CombatProfiles, DamageNumbers, Finisher, HitFeel, IntegrationCombat, LightingRig, LockOn, SkillTargeting, Skills. Nombre de `it(` par fichier relevé par Grep (35, 4, 17, 17, 5, 11, 36, 9, 37, 22, 18, 48, 7, 26). Corps non lus.
- **Vérifié par Grep sur `src/`** (pas dans le corps des fichiers) : qui `require` chaque module. Les états « DORMANT » et « EN LIGNE » ci-dessous viennent de ces `require`, pas de la lecture des profils de `ServerConfig.lua`. Les profils (`val_daube`, `balade`) du registre n'ont pas été rouverts.
- Aucune commande, aucun test lancé.

## 1. Une ligne par fichier (état : preuve = `fichier:ligne`)

### Données et remotes
| Fichier | Ce qu'il fait | Appelé par (vu par Grep) | État |
|---|---|---|---|
| `shared/data/remotes/Training.lua` | Déclare `TrainingStats`, `SpectateRequest`, `SpectateStop`, `SpectateState` (`:20-46`). | `shared/data/RemoteDefinitionsExtra.lua:26` | EN LIGNE |

### Logique pure, `shared/logic/`
| Fichier | Ce qu'il fait | Appelé par (vu par Grep, src) | État |
|---|---|---|---|
| `BalanceSim.lua` | Simulation d'équilibrage : TTK, temps avant mort, anomalies (`:343`, `:402`, `:453`). Requiert 12 modules (`:9-20`). | aucun dans `src/` (tests seuls) | OUTIL HORS JEU |
| `BalanceTuningApply.lua` | Multiplicateurs bornés 1 à 1,25 (`:28-29`), application PV et dégâts (`:52-86`). | `WorldService.lua:12`, `ReperesMonstresService.lua:13`, `DungeonLocalHost.lua:20` | EN LIGNE côté serveur. Le registre dit « ancien jeu seulement » : **à vérifier**, non lu |
| `CombatLogout.lua` | Corps de 20 s après déconnexion en combat, mort comptée une fois (`hit` `:78-89`). | aucun | DORMANT |
| `DamageNumbers.lua` | Formatage `1.2k` (`:45-67`), couleurs (`:27-33`), regroupement (`:114-153`), plafond (`:157-195`). | `HitFeelController.lua:18` seulement | DORMANT (le contrôleur n'est chargé par aucun profil, registre) |
| `Finisher.lua` | Règles pures des finitions : déclenchement (`:44-52`), portée (`:54-56`). | `FinisherEffects.lua:9`, `FinisherPlayer.lua:13`, `FinisherService.lua:11` | PRÊT À BRANCHER (le registre dit profil `val_daube`) |
| `HitFeel.lua` | Game feel : classement (`:75-106`), profil (`:111-143`), arrêt sur image plafonné (`:179-200`). | `HitFeelController.lua:19` seulement | DORMANT |
| `LightingRig.lua` | Applique `LightingData` au monde (`:91-107` tier, `:145-203` cibles, `:360-371` apply). | `AtmosphereController.lua:33`, `LightQualityController.lua:18`, `SceneryStyle.lua:12` | EN LIGNE |
| `LockOn.lua` | Verrouillage de cible, bascule, relâchement, assistance mobile (`:189`, `:234`, `:299`, `:326`). | aucun | DORMANT |
| `SkillTargeting.lua` | Choix de cible d'une compétence, le serveur vise (`:48-136`). | `CombatService.lua:15`, `SkillService.lua:12` | PRÊT À BRANCHER (registre : `val_daube`) |
| `Skills.lua` | Compétences : déblocage, recharge, énergie, zones (`inArea` `:295-336`), effets (`:384-447`). | `CombatService.lua:16`, `SkillService.lua:13`, `SkillBar.lua:12`, `MonsterService.lua:28` | PRÊT À BRANCHER (registre : `val_daube`) |
| `StatusEffects.lua` | Altérations d'état avec rendements décroissants (`DIMINISHING` `:80`, `apply` `:209-307`). Son en-tête dit : « non branché à Skills.Effects » (`:6`). | `CharacterSheet.lua:12` seulement (fiche désactivée, lot 03) | DORMANT. **DOUBLON partiel de `Skills.lua` (voir §4)** |
| `TrainingDummy.lua` | Mannequin : DPS glissant 5 s et 15 s (`:105-116`), réinitialisation (`:119-129`). | `TrainingDummyService.lua:15` | DORMANT (registre : aucun profil) |
| `TrainingFlow.lua` | Règles spectateur et mannequin (`canSpectate` `:108-131`, `endReason` `:136-153`, `readPayload` `:172-204`). | `SpectateService.lua:12`, `TrainingDummyService.lua:16`, `TrainingController.lua:10` | DORMANT (registre : aucun profil) |
| `Vfx.lua` | Format commun des effets (données). Liste de `kinds`, `anchors`, `textures`, `motifs` (`:37-73`), validation (`:110-152`). | aucun `require` trouvé dans `src/` | DORMANT (format seul, à confirmer) |
| `VfxRules.lua` | Qualité (`:28-47`), plafond de particules (`:89-103`), signature d'arme (`:127-146`), contraste des télégraphes (`:157-205`), choix d'arme (`:239-275`). | `GreyboxService.lua:14`, `LoadoutService.lua:17`, `CombatService.lua:17`, `MonsterService.lua:29`, plusieurs contrôleurs | EN LIGNE |
| `VfxTexture.lua` | Texture d'un effet, repli si identifiant mal formé (`:18-23`). | `FinisherEffects.lua:11`, `LightShaftsController.lua:38`, `CombatFx.lua:18` | EN LIGNE |
| `VfxZone.lua` | Géométrie au sol d'une compétence, budget de pièces (`:152-180`). | `VfxController.lua:16`, `VfxIndicator.lua:9`, `MonsterService.lua:30`, `shared/logic/monstres/Attaques.lua:8` | EN LIGNE |

### Sous-dossier `shared/logic/combat/`
| Fichier | Ce qu'il fait | Appelé par (vu par Grep) | État |
|---|---|---|---|
| `combat/ComboMachine.lua` | Enchaînement du combo, fenêtre d'annulation (`peek` `:20-34`, `commit` `:36-49`). | `CombatController.lua:16`, `CombatActionService.lua:15` | PRÊT À BRANCHER (chaîne combat) |
| `combat/Hitbox.lua` | Test d'une cible contre une forme (`Cone`, `Box`, `Sphere`, `Area`, `:16-51`). | `CombatController.lua:17`, `CombatActionService.lua:16` | PRÊT À BRANCHER (chaîne combat) |
| `combat/Moveset.lua` | Compile les animations d'une arme (combo, communes, briques, `:262-306`). | `AnimPlayer.lua:13`, `CombatController.lua:18`, `Performer.lua:12`, `SequenceGenerator.lua:16` | PRÊT À BRANCHER (chaîne combat) |
| `combat/Profiles.lua` | Profil visuel par arme (`:87-148`) et ultime (`:250-335`), déterministe. | `CombatHud.lua:14`, `CombatFx.lua:16`, `CombatActionService.lua:17`, `Performer.lua:13` | PRÊT À BRANCHER |
| `combat/Choreo.lua` | Compile une chorégraphie en `AnimDef` par résolution inverse (`compile` `:79-343`). | `Moveset.lua:5` | PRÊT À BRANCHER |
| `combat/Ik.lua` | Résolution inverse bras et jambes, minimisation Levenberg-Marquardt (`minimise` `:60-163`, `arm` `:185-266`, `leg` `:276-347`). | `InterfaceGestures.lua:17`, `CombatFx.lua:14`, `GestureTimeline.lua:8`, `Choreo.lua:12` | EN LIGNE |
| `combat/AnimDef.lua` | Types, easing, échantillonnage, miroir, validation (`sample` `:94-133`, `mirror` `:151-174`, `validate` `:187-226`). | `AnimPlayer.lua:12`, `CombatFx.lua:13`, `GestureTimeline.lua:7`, `ArmorPoses.lua:6` | EN LIGNE |
| `combat/Vec.lua` | Maths 3D, `vector` natif, angles YXZ (`euler` `:28-38`, `continuous` `:101-117`). | `Choreo.lua`, `Ik.lua`, `Moveset.lua`, `AnimDef` (via `Ik`) | EN LIGNE |

### Tests
Voir §2 : 14 fichiers listés, comptés seulement. Des tests hors lot 08 couvrent des modules de ce lot : `StatusEffects.spec.lua` (44 `it`), `TrainingDummy.spec.lua` (28), `TrainingFlow.spec.lua` (40), `VfxRules.spec.lua` (22), `VfxTexture.spec.lua` (18), `VfxZone.spec.lua` (8), `Vfx.spec.lua` (10). Ils ne sont pas dans la liste du lot 08 ; à rattacher au bon lot.

## 2. Tests (titres non lus)
| Fichier | `it` (Grep) | Lit quoi (en-tête ou titre, vu) |
|---|---|---|
| `BalanceSim.spec.lua` | 35 | profil joueur, entrées invalides, monstres, TTK |
| `BalanceTuning.spec.lua` | 4 | table de correction |
| `BalanceTuningApply.spec.lua` | 17 | bornes 1 à 1,25 |
| `CombatAnim.spec.lua` | 17 | animations |
| `CombatLogout.spec.lua` | 5 | « corps reste 20 s, mort comptée une fois » (titre lu) |
| `CombatProfiles.spec.lua` | 11 | profils d'arme |
| `DamageNumbers.spec.lua` | 36 | chiffres |
| `Finisher.spec.lua` | 9 | finitions |
| `HitFeel.spec.lua` | 37 | game feel |
| `IntegrationCombat.spec.lua` | 22 | TTK sur les vraies données (en-tête lu) |
| `LightingRig.spec.lua` | 18 | lumière |
| `LockOn.spec.lua` | 48 | verrouillage |
| `SkillTargeting.spec.lua` | 7 | cibles |
| `Skills.spec.lua` | 26 | compétences |

## 3. Comment ça marche ensemble (preuve : `require` de Grep)
- **Coup de base** : `CombatController` (client) et `CombatActionService` (serveur) utilisent `ComboMachine`, `Hitbox`, `Profiles`. Les animations viennent de `Moveset` → `Choreo` → `Ik` / `AnimDef`. Le client joue, le serveur valide la zone par `Hitbox`.
- **Compétence** : `SkillService` / `CombatService` → `SkillTargeting` (cible) → `Skills.use` (recharge, énergie) → `Skills.inArea` (zone) → effets. Effets visuels : `VfxRules`, `VfxZone`, `VfxTexture`.
- **Finition** : `FinisherService` (serveur) → `Finisher.triggers` (`:44`). Client : `FinisherEffects` / `FinisherPlayer`.
- **Mannequin et spectateur** : `TrainingDummyService` → `TrainingDummy` (coups, DPS) ; `SpectateService` → `TrainingFlow` (qui regarde qui). Remotes : `RemoteDefinitionsExtra` → `remotes/Training.lua`. Chaîne **dormante** (registre : aucun profil).
- **Lumière** : `SceneryStyle` (serveur) et `AtmosphereController` (client) → `LightingRig`.

## 4. État, un mot par système
- **EN LIGNE** : Ik, AnimDef, Vec, VfxRules, VfxTexture, VfxZone, LightingRig, Training remotes.
- **PRÊT À BRANCHER** (chaîne combat dans `val_daube` selon le registre) : Finisher, SkillTargeting, Skills, ComboMachine, Hitbox, Moveset, Choreo, Profiles.
- **DORMANT** : CombatLogout, DamageNumbers, HitFeel, LockOn, StatusEffects, TrainingDummy, TrainingFlow, Vfx.
- **OUTIL HORS JEU** : BalanceSim (tests seuls).
- **ANCIEN JEU** (registre, non confirmé) : BalanceTuningApply.
- **DOUBLON** :
  - *Effets d'état* : `Skills.lua` (`EFFECT_FIELDS` `:76-86` : stun, slow, bleed, burn, shield, regen, power, guard, lifesteal) et `StatusEffects.lua` (catalogue `StatusData`, stun, burn, bleed, dissipation). Deux systèmes pour les mêmes idées. `StatusEffects` est branché seulement à la fiche désactivée (`CharacterSheet.lua:12`). À trancher avant de brancher l'un ou l'autre.
  - *Zone de coup* : trois tests de zone. `Hitbox.test` (`Hitbox.lua:16`, formes `Cone/Box/Sphere/Area`), `Skills.inArea` (`Skills.lua:295`, formes `self/single/cone/line/circle`), `VfxZone.contains` (`VfxZone.lua:90`, formes issues de `Skills`). Vocabulaires de formes différents (`Cone` vs `cone`).
  - *Miroirs volontaires* : `BalanceSim.referenceDamage` (`BalanceSim.lua:152-156`) et `monsterHealth` (`:158-163`) recopient `ProgressionService` et `WorldService` / `GreyboxService` (dit dans les commentaires). Risque de dérive : si l'original change, la simulation ment.

## 5. Pour brancher
- Drapeaux : aucun trouvé dans ce lot (non vérifié : `ServerConfig.lua` non lu, hors lot).
- Remotes : `TrainingStats`, `SpectateRequest`, `SpectateStop`, `SpectateState` (déjà déclarées, `Training.lua:20-46`). Pour que le mannequin marche : il faut en plus le service serveur et le contrôleur (`TrainingDummyService`, `SpectateService`, `TrainingController`), qui ne sont dans aucun profil selon le registre.
- Objets attendus dans la place : non vu dans ce lot (à chercher dans les services).
- Données attendues : `data/combat/*` (Themes, Categories, Bricks, Balance, Rig, moves/common), `data/StatusData.lua`, `data/VfxTextures.lua`, `data/HitFeelData.lua`, `data/PvpData.lua`, `data/CombatConfig.lua`, `data/monstres/equilibrage.lua`. Tous existent (Glob). Non lus : `MonsterAIData.lua`, `ProgressionData.lua`, `ItemCompare.lua`, `LightingMoods.lua` (existence confirmée pour ces deux derniers, corps non lu).

## 6. Pièges et bugs vus (fichier:ligne)
1. **Fenêtre d'annulation codée en dur** : `Moveset.lua:201` `duration * 0.85` pour les briques, alors que les combos utilisent `Balance.combo.cancelAt` (`:149`). Si la valeur de `Balance` n'est pas 0,85, les briques et les combos n'annulent pas au même instant. Valeur de `Balance` non lue.
2. **Liste vide sans garde** : `Moveset.lua:114` (`hits[#hits].t` si finisher sans coup), `:128` (`step.channel[1]` pour un bâton sans `channel`), `:142` (`hits[1].t` si `advance ≠ 0` sans coup). Plantage si les données sont incomplètes.
3. **Animation de repos peut manquer** : `Moveset.lua:295` `settle(combo[#combo].anim, animations.idle)`. Si `moves/common` ne contient pas `idle`, plantage. Non vérifié (`data/combat/moves/common.lua` non lu).
4. **Unicité des ultimes promise, non garantie** : `Profiles.lua:307` dit « qu'aucun n'est le double d'un autre ». Après 41 essais (`:313`), le dernier calcul est gardé même s'il est déjà vu (`:321`). Sous-entendu : doublon possible.
5. **Catégorie sans liste** : `Profiles.lua:262`-`:296`, `OPENERS[family]` et `FINISHERS[family]` (`:151-162`) : une famille hors `melee/bow/crossbow/staff` plante.
6. **Thème absent** : `Profiles.lua:100` `theme.primary` (`:122`) si `Themes.list[themeName]` est nil.
7. **Soin non borné dans `resolve`** : `Skills.lua:434` `outcome.healing = stat * def.multiplier`, alors que `healing()` (`:380`) borne par les PV manquants. Il faut que l'appelant borne. Appelant non vérifié.
8. **Direction non normalisée** : `SkillTargeting.lua:38` suppose `facing` unitaire (commentaire `:47`). Pas de contrôle.
9. **Table de texture** : `VfxTexture.lua:70` `(Data.uses).bolt` : si la clé manque, `for` plante (pas de garde).
10. **Cadence vide** : `ComboMachine.lua:33` `% #steps` (division par zéro si pas d'étape). `:44` `/ speed` si `speed = 0`.
11. **Doc `Vfx.lua` incomplète** : en-tête `:5-16` ne cite pas le type `sweep` présent dans `kinds` (`:48`).
12. **Require relatif sans garde** : `VfxRules.lua:5`, `VfxTexture.lua:7`, `Moveset.lua:5-11`, `Profiles.lua:4-8`, `Choreo.lua:11-14`, `Ik.lua:7-8`, `LightingRig.lua:18`, `BalanceSim.lua:9-20`, `BalanceTuningApply.lua:8`, `TrainingDummy.lua:7`, `Finisher`(aucun). `CombatLogout.lua:6-8`, `HitFeel.lua:9-11`, `StatusEffects.lua:8-15`, `LightingRig.lua:9-16` ont une garde `if game ~= nil`. La même question que le lot 03 §5.10 : la forme `require("./X")` et `"../data/..."` se résout-elle dans Studio ? **Non vérifié**, à tester une fois dans Studio.
13. **Affichage des grands nombres** : `DamageNumbers.lua:66` affiche au-delà de 1000 M sous forme `1000000000M`. Cosmétique.
14. **Tests utilisant un module dormant** : `BalanceSim` est testé mais jamais joué ; `IntegrationCombat.spec.lua` valide l'outil et non le jeu (en-tête lu).

## 7. Écarts avec le plan et le guide
- Non lus : `docs/refonte/PLAN_DIRECTEUR.md`, `GUIDE_INTERFACES_ET_JEU.md` (hors lot). Pas de comparaison faite.
- Constat : les commentaires citent `docs/gameplay_divers.md` (`LockOn.lua:53`), `docs/equilibrage_correction.md` (`BalanceTuningApply.lua:6`), PD §14.1 et §14.2 (`CombatLogout.lua:2`). Non ouverts.
- `DamageNumbers`, `HitFeel`, `LockOn`, `CombatLogout` existent en code complet mais ne sont branchés à aucun profil. Si le guide demande ces effets, ils sont **prêts à brancher** sous réserve de les lire en jeu.

## 8. Non lu ou non vérifié
- Corps des 14 tests (titres en partie seulement).
- `data/combat/*`, `data/StatusData.lua`, `data/VfxTextures.lua`, `data/HitFeelData.lua`, `data/PvpData.lua`, `data/CombatConfig.lua`, `data/monstres/equilibrage.lua`, `data/BalanceTuning.lua`, `data/MonsterAIData.lua`, `data/ProgressionData.lua`.
- `ServerConfig.lua` (profils), `CombatService`, `CombatActionService`, `SkillService`, `FinisherService`, `WorldService`, `SpectateService`, `TrainingDummyService`, et les contrôleurs cités (lots 04 et autres).
- Profils `val_daube` et `balade` : non rouverts ; les états « PRÊT » et « EN LIGNE » viennent du registre pour les systèmes sans `require` vérifiable.
