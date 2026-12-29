# Fiche lot 06 : combat (données et effets)

Lecteur : lecteur-06. Périmètre : 24 fichiers du lot 06, liste tirée de `docs/analyse/REGISTRE.csv` (lignes 127 à 150). Le motif `^"?0?6"?,` demandé ne trouve rien : la colonne lot vaut `06 combat`, donc le motif utilisé est `^06 `. Aucune commande lancée, aucun test lancé. Lecture `entier` pour tous les fichiers. Fiche écrite en plusieurs passes.

## 1. Une ligne par fichier

### Données de catalogue (4)
| Fichier | Ce qu'il fait (vu dans le code) | Appelé par / lu par | État (registre) |
|---|---|---|---|
| `src/shared/data/SkillVfx.lua` | Génère les effets des 136 compétences : une couche de base par compétence (`add`, l.135-160), plus des accents par effet (`accents`, l.48-76). Couleur de classe via `classes` (l.88-131), poids de coup via `weights` (l.79-85). | Non vérifié : aucun `require` lu dans ce lot | charge par aucun profil, 2 tests |
| `src/shared/data/StatusData.lua` | Catalogue de 9 altérations (brûlure, gel, poison, saignement, étourdissement, ralentissement, silence, protection, régénération) : durée, cumul, tick, modificateurs, phases, règle boss. Données seules. | Non vérifié hors lot (`StatusEffects` cité en l.19) | prêt (val_daube), 3 tests |
| `src/shared/data/VfxTextures.lua` | Catalogue de 31 entrées de texture (l.66-96, en-tête l.2 dit 31 images). Toutes ont `id = ""` (l.9 : aucune texture envoyée à Roblox). Les usages sont dans `uses` (l.118-163). | `logic/VfxTexture.resolve` (cité l.6-9, hors lot) | en ligne, 1 test |
| `src/shared/data/combat/Balance.lua` | Équilibrage : combo (l.141-145), esquive (l.146), garde (l.147), arrêt sur impact (l.150), fondus (l.152), catégories d'armes (l.18-138, 12 catégories), formes des briques (l.173-194), vitesses de projectiles (l.164). | Non vérifié hors lot | prêt (val_daube), 2 tests |

### Briques et catégories (2)
| Fichier | Ce qu'il fait | Appelé par / lu par | État |
|---|---|---|---|
| `src/shared/data/combat/Bricks.lua` | Bibliothèque de chorégraphies : `melee` (8 briques, l.115-304), `bow` et `crossbow` (partagent `ranged`, l.322-494), `staff` (8 briques, l.496-670). Paramètres bornés (`bounds`, l.22-47), `defaults` (l.679), `validate` (l.688), `build` (l.709). | `Bricks.build(family, name, params)` (l.709) | prêt (val_daube), 3 tests |

### Registre des catégories et des mises en scène (5)
| Fichier | Ce qu'il fait (vu dans le code) | Appelé par / lu par | État (registre) |
|---|---|---|---|
| `src/shared/data/combat/Categories.lua` | Douze catégories d'armes (`order`, l.33-46). Chaque catégorie pointe vers un `moveset` (`require("./moves/...")`, l.5-13) et des compétences (`steps` avec `brick` et `params`). Les 4 bâtons partagent `batons` et ont chacun 2 compétences (l.57-126). Repli `epees` (l.129). | `Categories.get` (l.131) | prêt (val_daube), 3 tests |
| `src/shared/data/combat/FxData.lua` | Registre des mises en scène : une table par catégorie plus `classes` (l.8-23). Fusionne les `slots` (touches R, F, G) dans chaque table (l.42-46). | `FxData.get` (l.52) | prêt (val_daube), 1 test |
| `src/shared/data/combat/FxDsl.lua` | Deux raccourcis `L` (couche) et `P` (phase). Aucune logique. Commentaire l.2-4 renvoie à `tests/FxSpec.spec.lua` (non lu). | écrit à la main dans `fx/*.lua` | prêt (val_daube), 0 test |
| `src/shared/data/combat/FxSpec.lua` | Vocabulaire des mises en scène : ancrages (l.18-25), couleurs (l.26), arcs (l.27), max 14 couches par phase et 1,5 s (l.28-29), bornes de 40 paramètres d'effets (l.32-110). Validation `check` (l.125) et `checkPhase` (l.164). | `FxDsl`, `FxData`, tests | prêt (val_daube), 1 test |
| `src/shared/data/combat/Keys.lua` | Un seul gabarit : `swing` (l.9-26), anticipation, frappe, dépassement, retour. | écrit dans les briques et les mouvements (non lu) | prêt (val_daube), 0 test |

### Rig et thèmes (2)
| Fichier | Ce qu'il fait (vu dans le code) | Appelé par / lu par | État (registre) |
|---|---|---|---|
| `src/shared/data/combat/Rig.lua` | Rig R15 : 15 joints (`joints`, l.8-99) avec parent, pièce et Attachment0 / Attachment1 relevés le 2026-12-13 (l.2-3). Ordre parent avant enfant (l.104-120). Sol `floorY = -3.733` et cheville `ankleHeight = 0.561` (l.132-133). | cinématique directe et inverse (dit l'en-tête, l.3). Appelant non lu dans ce lot | en ligne, 0 test |
| `src/shared/data/combat/Themes.lua` | 10 thèmes (`list`, l.18-119) : palettes, traînée, arc, impact, sons, passif. Mots-clés de nom (`keywords`, l.122-293). Thème par catégorie (`byCategory`, l.296-309), signature par catégorie (`signatures`, l.319-393), réglages manuels de 3 armes `epe_11`, `epe_14`, `epe_15` (l.396-400). | `Themes.list`, `keywords`, `byCategory` : lecteur hors lot | en ligne, 3 tests |

### Mises en scène des arcs et arbalètes, bâtons damnés (3)
| Fichier | Ce qu'il fait (vu dans le code) | Appelé par / lu par | État (registre) |
|---|---|---|---|
| `src/shared/data/combat/fx/arcs.lua` | Mises en scène de l'arc : coups 1 à 4 (`m1_1`..`m1_4`, l.10-256), 8 briques (`volley`, `charged_shot`, `backflip_shot`, `rain`, `fan_shot`, `kneel_shot`, `spin_shot`, `ground_shot`, l.257-844). Chaque entrée est `P(arc, couches)` avec `swing`/`hit` ou `cast`/`release`/`impact`. Requiert `../FxDsl` (l.6). | `FxData` (`modules.arcs`, `FxData.lua:15`) | prêt (val_daube), 7 tests |
| `src/shared/data/combat/fx/arbaletes.lua` | Même structure que `arcs.lua` pour l'arbalète (l.8-822) : mêmes 4 coups et mêmes 8 briques, avec `recoil` et `fov` négatifs. Requiert `../FxDsl` (l.5). | `FxData` (`FxData.lua:16`) | prêt (val_daube), 2 tests |
| `src/shared/data/combat/fx/batons_damnes.lua` | Bâtons damnés : 4 coups (l.9-175) et 8 briques `bolt`, `channel`, `nova`, `meteor`, `beam`, `whirl`, `leap_cast`, `summon` (l.176-585). Commentaire l.3 : « Forme de référence : epees.lua » (non lu, hors lot). | `FxData` (`FxData.lua:20`) | prêt (val_daube), 1 test |

Les deux fichiers d'arc et d'arbalète ont la même ossature (mêmes clés, mêmes briques, mêmes tailles de couches). Ce n'est pas un bug, c'est une copie à deux mains : une correction de l'un doit être reportée sur l'autre.

### Mises en scène des bâtons (3) et des classes (2 sur 6)
| Fichier | Ce qu'il fait (vu dans le code) | Appelé par / lu par | État (registre) |
|---|---|---|---|
| `src/shared/data/combat/fx/batons_feu.lua` | Bâtons de feu : 4 coups (l.9-80), 8 briques `bolt`, `channel`, `nova`, `meteor`, `beam`, `whirl`, `leap_cast`, `summon` (l.81-275). Plus sobre que les arcs : peu de paramètres, couleurs `primary`/`glow`. | `FxData.lua:17` | prêt (val_daube), 3 tests |
| `src/shared/data/combat/fx/batons_givre.lua` | Bâtons de givre : 4 coups (l.9-285), bloc `bolt` hors coups (l.287-366), 8 briques au total (l.368-826). Anneaux au sol, éclats, `tint` et `shake`. | `FxData.lua:18` | prêt (val_daube), 1 test |
| `src/shared/data/combat/fx/batons_lumiere.lua` | Bâtons de lumière : 4 coups (l.9-245), 8 briques (l.246-747). Le plus chargé des bâtons (`light` jusqu'à `brightness = 7`, `slash` jusqu'à `lift = 5`). | `FxData.lua:19` | prêt (val_daube), 1 test |
| `src/shared/data/combat/fx/classes/init.lua` | Fusionne les 5 groupes en une seule table (l.5-19). Aucun contrôle de doublon : une clé écrite deux fois est écrasée sans message (l.14-18). | `FxData.lua:22` (`classes = require("./fx/classes")`) | prêt (val_daube), 1 test |
| `src/shared/data/combat/fx/classes/groupe1.lua` | Familles `taille`, `taille_big`, `seisme`, `seisme_big`, `foudre`, `foudre_big` (l.9-497). Chaque famille a `cast` et `impact`. Généré « par tools/vfx/classes_fx.py puis retravaillé » (l.4, outil non lu : hors lot). | `classes/init.lua` | prêt (val_daube), 0 test |

**Piège probable (à vérifier en Studio)** : `classes/init.lua:6-10` écrit `require("./classes/groupe1")`. Le fichier est déjà dans le dossier `fx/classes/`. Le dossier `fx/classes/classes/` n'existe pas (Glob sur `combat/**`). Si Luau résout les chemins relatifs d'un `init.lua` depuis son propre dossier, la forme attendue est `require("./groupe1")`. Non prouvé ici : pas de Studio. Si c'est le cas, la table `classes` est vide ou le chargement échoue. Le registre dit « prêt (val_daube) » : ce n'est donc pas encore testé dans la place.

### Classes, suite (4 sur 6 : groupe2 à groupe5)
| Fichier | Ce qu'il fait (vu dans le code) | Appelé par / lu par | État (registre) |
|---|---|---|---|
| `src/shared/data/combat/fx/classes/groupe2.lua` | Familles `pluie`, `colonne`, `givre` (+ `_big`), l.9-494. Même forme que groupe1. | `classes/init.lua` | prêt (val_daube), 0 test |
| `src/shared/data/combat/fx/classes/groupe3.lua` | Familles `flammes`, `vide`, `vent` (+ `_big`), l.9-534. `flammes_big` et `vide_big` ont 14 couches au plus par phase, la limite (`FxSpec.lua:28`). | `classes/init.lua` | prêt (val_daube), 0 test |
| `src/shared/data/combat/fx/classes/groupe4.lua` | Familles `soin`, `trait`, `egide` (+ `_big`), l.9-570. | `classes/init.lua` | prêt (val_daube), 0 test |
| `src/shared/data/combat/fx/classes/groupe5.lua` | Familles `chaines`, `estoc`, `runes` (+ `_big`), l.9-536. `runes_big` impact a 14 couches (limite). | `classes/init.lua` | prêt (val_daube), 0 test |

Contrôle croisé fait à la main : les 15 familles des 5 groupes couvrent les 15 familles utilisées par `SkillVfx.lua` (taille, vent, egide, seisme, estoc, trait, chaines, pluie, vide, runes, colonne, soin, foudre, flammes, givre). Aucune clé n'est écrite deux fois entre les groupes. Aucun paramètre hors bornes de `FxSpec.lua:32-110` n'a été repéré par lecture (vérification visuelle, pas un test).

## 2. Comment ça marche ensemble
1. Le joueur frappe : `Moveset.lua:8-10` et `Profiles.lua:4-7` (hors lot) lisent `Categories` (12 catégories, `Categories.lua:33-46`), `Bricks` (`Bricks.build`, l.709) et `Balance` (dégâts, portées, combo, `Balance.lua:141-145`).
2. Une brique produit des poses (`keys`), des impacts (`hits`) et des effets (`effects`, `Bricks.lua:6-15`). Le déplacement vient de `move`.
3. Les mises en scène : `FxData.get(catégorie)` (`FxData.lua:52`) renvoie la table de `fx/<catégorie>.lua`, ou de `fx/classes` pour une compétence de classe. Chaque entrée est `P(arc, couches)` (`FxDsl.lua:21`). `FxSpec.check` valide les couches, mais aucun appelant de `check` n'est lu dans ce lot. Le lecteur est `FxDirector.lua` (hors lot, vu par Grep, `FxDirector.lua:12-13`).
4. Les couleurs viennent de `Themes.list` (`Themes.lua:18`), la texture de `VfxTextures.uses` (`VfxTextures.lua:118`). Aucune texture n'est envoyée : `id = ""` partout (`VfxTextures.lua:5-9`), le rendu reste celui du moteur.
5. Les effets de compétence de classe viennent de `SkillVfx.lua` : couleur de classe, accent par altération (`accents`, l.48-76, et `StatusData`).
6. Les altérations (`StatusData.list`, `StatusData.lua:57-181`) sont lues par `StatusEffects.lua:94` (hors lot, vu par Grep). Ce lot ne contient pas la logique d'application.
7. Pas de sauvegarde dans ce lot. Le combat ne persiste rien.

Consommateurs trouvés par Grep (fichiers listés, non lus) : `Balance` dans `CombatController`, `Performer`, `CombatActionService`, `AnimPlayer`. `Bricks` dans `Performer`, `CombatActionService`. `Categories` dans `CombatController`, `Performer`, `CombatHud`, `ItemDetail`, `CombatActionService`, `SequenceGenerator`. `Rig` dans `AnimPlayer`, `HeldObjects`, `SequenceGenerator`, `GestureTimeline`, `AnimDef`, `Choreo`, `Ik`. `Themes` dans `VfxRules`, `Profiles`. `VfxTextures` dans `logic/VfxTexture.lua:7`. `SkillVfx` dans `VfxController.lua:47` (`load("SkillVfx")`). `StatusData` dans `StatusEffects.lua:8-14, 94`.

## 3. État de chaque système (un mot)
- Catégories d'armes, briques, équilibrage, mises en scène d'armes et de classes : **EN LIGNE** d'après le registre (val_daube), tests présents sauf les groupes de classes (0 test).
- Altérations (`StatusData`) : **EN LIGNE** (consommée par `StatusEffects`).
- Textures (`VfxTextures`) : **DORMANT, volontaire** : 31 entrées sans identifiant, rien n'est envoyé (`VfxTextures.lua:5-9`).
- Rig R15 : **EN LIGNE** (consommé par 7 fichiers hors lot).
- Thèmes : **EN LIGNE**, avec une réserve sur la recherche par mots-clés (voir §5).
- Compétences de classe (`SkillVfx`, `fx/classes`) : **EN LIGNE** pour les 42 classes de `SkillVfx.lua:88-131`. Le registre donne « charge par aucun profil » pour `SkillVfx.lua`, donc **PRÊT À BRANCHER**, pas branché.

## 4. Pour brancher
- Aucun drapeau trouvé dans ce lot. Les profils (`ServerConfig`) ne sont pas lus.
- Les textures attendent un accord du créateur avant envoi (`VfxTextures.lua:5`). Pour activer : coller l'identifiant dans `id` (`VfxTextures.lua:8`).
- `SkillVfx` : à brancher dans `VfxController.lua:47`, hors lot. Vérifier le chargement avant.
- Objets attendus dans la place : aucun dans ce lot.

## 5. Pièges et bugs vus
1. **Import probable cassé** : `fx/classes/init.lua:6-10` écrit `require("./classes/groupe1")`. Le dossier `fx/classes/classes/` n'existe pas (Glob). Si les chemins relatifs d'un `init.lua` partent de son dossier, la forme juste est `./groupe1`. Non prouvé sans Studio.
2. **Paramètres morts dans les catégories** : `Categories.lua` donne `radius`, `range`, `width`, `count` à plusieurs briques (l.64, 70, 83, 88, 100, 105, 117). Dans `Bricks.lua`, les builders `nova` (l.540), `summon` (l.650), `beam` (l.580), `channel` (lit `duration` et `ticks` seulement, l.515-517), `meteor` (lit `count` seulement, l.561) n'en lisent aucun. Les formes réelles viennent de `Balance.bricks` (`Balance.lua:173-194`). Un `radius` écrit dans `Categories` n'a pas d'effet, sauf si un appelant hors lot s'en sert.
3. **Bornes déclarées et non lues** : `Bricks.bounds` (l.22-47) déclare par exemple `arcs` (l.23), `fissures` (l.24), `speed` (l.27), `angle` (l.35), `radius` et `range` de plusieurs briques. Grep sur `Bricks.lua` ne trouve aucune lecture de ces noms. Ce sont des paramètres acceptés mais ignorés.
4. **Mots-clés de thème trop courts** : `Themes.lua:122-293` contient `Or`, `If`, `Col`, `Fil`, `Fer`, `Chat`, `Os `. Si la recherche est une sous-chaîne sans bornes de mot (fonction hors lot), `Ordre` peut donner le thème lumière. À vérifier dans la fonction de recherche.
5. **Commentaire faux** : `arcs.lua:3` dit « peu de secousses (≤ 0,12) sauf tirs lourds ». Or `arcs.lua:253` (finisher, 0,28) et `arcs.lua:338` (salve, 0,2) dépassent. Le commentaire ne suit pas le code.
6. **Incohérence de pose** (à vérifier, vocabulaire hors lot) : `Bricks.lua:323` définit `recoil = "follow"` pour l'arc, mais `kneel_shot` écrit `"recoil"` en dur pour l'arc (l.433).
7. **Ordre des clés** : `Keys.lua:23` prend `math.min(duration - 0.05, hit + 0.075)`. Si l'impact tombe après `duration - 0.05`, la pose « dépassement » passe avant l'impact. Dépend des appelants.
8. **Commentaire de `Balance.lua:3`** : « un coup de base = ProgressionService.damageOf ». Non vérifié (hors lot).
9. **Copie à deux mains** : `arcs.lua` et `arbaletes.lua` ont la même ossature. Une correction doit être reportée sur les deux.
10. **Rig** : écarts de 0,001 stud entre `RightElbow.a0` (`Rig.lua:36`) et `LeftElbow.a0` (l.54). Négligeable.

Aucune phase ne dépasse 14 couches (`FxSpec.lua:28`) d'après un comptage visuel des phases les plus chargées.

## 6. Écarts avec le plan et avec `GUIDE_INTERFACES_ET_JEU.md`
Non lus dans ce passage (hors lot). Pas d'écart démontré dans ce lot.

## 7. Non lu ou non vérifié
- Lus en entier : les 24 fichiers du lot 06 (`REGISTRE.csv` lignes 127 à 150).
- Non lus, cités : `moves/*.lua` (lot 05 probable), `fx/slots/*.lua`, `fx/epees.lua` et autres fx d'armes, `FxDirector.lua`, `StatusEffects.lua`, `VfxRules.lua`, `Profiles.lua`, `Moveset.lua`, `Performer.lua`, `CombatController.lua`, `Vfx.lua`, `ServerConfig.lua`, `tools/vfx/classes_fx.py`, `docs/vfx_sfx/fx_directions.md`, tests.
- Non vérifié : tout ce qui se joue dans Studio, y compris l'import de `classes/init.lua`.
- Motif demandé `^"?0?6"?,` : aucun résultat (colonne lot = `06 combat`). Lecture avec `^06 `.
