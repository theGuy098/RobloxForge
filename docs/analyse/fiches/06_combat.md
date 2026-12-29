# Fiche lot 06 : combat (données et effets)

Lecteur : lecteur-06. Périmètre : 24 fichiers du lot 06, liste tirée de `docs/analyse/REGISTRE.csv` (lignes 127 à 150). Le motif `^"?0?6"?,` demandé ne trouve rien : la colonne lot vaut `06 combat`, donc le motif utilisé est `^06 `. Aucune commande lancée, aucun test lancé. Lecture `entier` pour tous les fichiers. Fiche écrite en plusieurs passes.

## 1. Une ligne par fichier

### Données de catalogue (4)
| Fichier | Ce qu'il fait (vu dans le code) | Appelé par / lu par | État (registre) |
|---|---|---|---|
| `src/shared/data/SkillVfx.lua` | Génère les effets des 136 compétences : une couche de base par compétence (`add`, l.135-160), plus des accents par effet (`accents`, l.48-76). Couleur de classe via `classes` (l.88-131), poids de coup via `weights` (l.79-85). | Non vérifié : aucun `require` lu dans ce lot | charge par aucun profil, 2 tests |
| `src/shared/data/StatusData.lua` | Catalogue de 9 altérations (brûlure, gel, poison, saignement, étourdissement, ralentissement, silence, protection, régénération) : durée, cumul, tick, modificateurs, phases, règle boss. Données seules. | Non vérifié hors lot (`StatusEffects` cité en l.19) | prêt (val_daube), 3 tests |
| `src/shared/data/VfxTextures.lua` | Catalogue de 35 entrées de texture. Toutes ont `id = ""` (l.9 : aucune texture envoyée à Roblox). Les usages sont dans `uses` (l.118-163). | `logic/VfxTexture.resolve` (cité l.6-9, hors lot) | en ligne, 1 test |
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

Les autres fichiers du lot sont décrits en section 2 (passe 2).
