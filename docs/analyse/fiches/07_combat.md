# Fiche lot 07 : combat

Lecteur : lecteur-07. Date : 29 décembre 2026. Périmètre : 29 fichiers, lignes 151 à 179 de `docs/analyse/REGISTRE.csv` (préfixe `07 combat,`). Le motif de la consigne (`^"?0?7"?,`) ne trouve rien : la première colonne du registre est `07 combat`. Liste obtenue avec `^07 combat,`.

**Lecture : les 29 fichiers ont été lus en entier** (Read sans limite), sauf mention. Aucun test, aucune commande, aucun fichier modifié hors cette fiche.

Légende : **vu dans le code** = constat avec fichier:ligne. **supposé** = hypothèse non prouvée, dit comme tel.

## 1. Une ligne par fichier (29)

### A. Effets de coups, six armes (`src/shared/data/combat/fx/`)
| Fichier | Contenu vu | État |
|---|---|---|
| `fx/dagues.lua` (929 l.) | `m1_1`..`m1_5` (5 coups), puis `dash_slash`, `leap_slam`, `whirlwind`, `flurry`, `wave`, `charged_strike`, `rising`, `pierce` | PRÊT (registre : val_daube) |
| `fx/epees.lua` (786 l.) | `m1_1`..`m1_4`, puis les 8 mêmes compétences | PRÊT |
| `fx/fleaux.lua` (916 l.) | `m1_1`..`m1_4`, puis les 8 mêmes compétences | PRÊT |
| `fx/haches.lua` (783 l.) | `m1_1`..`m1_3`, puis les 8 mêmes compétences | PRÊT |
| `fx/lances.lua` (946 l.) | `m1_1`..`m1_4`, puis les 8 mêmes compétences | PRÊT |
| `fx/masses.lua` (800 l.) | `m1_1`..`m1_3`, puis les 8 mêmes compétences | PRÊT |

Forme vue : chaque coup = `{ swing = P(famille, {L...}), hit = P(nil, {L...}) }` ; chaque compétence = `{ cast, release, impact }` (sauf `dash_slash` etc. qui ont aussi `release`). Construit avec `FxDsl.L` / `FxDsl.P` (`require("../FxDsl")`, ligne 5 de chaque fichier). `FxDsl.lua` est dans le lot 06 : non lu ici.

### B. Signatures des touches R, F, G (`fx/slots/`, 12 fichiers, tous lus)
`arbaletes`, `arcs`, `batons_damnes`, `batons_feu`, `batons_givre`, `batons_lumiere`, `dagues`, `epees`, `fleaux`, `haches`, `lances`, `masses` (`.lua`). Chacun retourne `slot_r`, `slot_f`, `slot_g`, chacun avec `cast` et `impact` (pas de `release`). En-tête vu : « Généré par tools/vfx/slots.py » (outil hors lot). État : PRÊT (registre : val_daube).

### C. Mouvements, dix armes (`src/shared/data/combat/moves/`, tous lus)
| Fichier | Lignes | Combo vu | Compétences (skills) vu |
|---|---|---|---|
| `moves/arbaletes.lua` | 176 | 3 entrées (tir, tir décalé, recharge, finisher) | `backflip_shot`, `fan_shot` |
| `moves/arcs.lua` | 185 | 4 entrées | `rain`, `charged_shot` |
| `moves/batons.lua` | 255 | 4 entrées (`Keys.swing` + `r1..r4`, `channel`) | aucune |
| `moves/common.lua` | 365 | fonction `(moveset) -> specs` : `idle`, `walk`, `run`, `draw`, `sheath`, `block`, `roll`, `dodge_front/back/right/left`, `hit_light`, `hit_heavy`, `knockback` | n/a |
| `moves/dagues.lua` | 302 | 5 entrées (1+1+2+1+2 = 7 coups) | `dash_slash`, `flurry` |
| `moves/epees.lua` | 304 | 4 entrées | `dash_slash`, `wave` |
| `moves/fleaux.lua` | 315 | 4 entrées | `whirlwind`, `wave` |
| `moves/haches.lua` | 228 | 3 entrées | `whirlwind`, `leap_slam` |
| `moves/lances.lua` | 271 | 4 entrées | `dash_slash`, `whirlwind` |
| `moves/masses.lua` | 240 | 3 entrées | `leap_slam`, `charged_strike` |

Forme vue : `return { id, prefix, family, weaponSide, weaponLength, poses, combo, skills }`. Les `poses` sont des tables de vecteurs. Les armes melee appellent `Keys.swing(durée, coup, "guard", w1, s1, f1, T1)` (`moves/dagues.lua:235`, ...) : `Keys.lua` est dans le lot 06, non lu ici.

### D. Équilibrage monstres (1)
`src/shared/data/monstres/equilibrage.lua` (74 l.) : table `Equilibrage` (tailles, cadences, `m1`, `charge`, `cone`, `controles`, `repli`). Lu en entier.

## 2. Comment ça marche ensemble
1. Le joueur attaque : le combo de l'arme (`moves/<arme>.lua`, `combo[i]`) donne la durée, les instants d'impact `hits` et les poses clés (`keys`).
2. Au coup, l'effet visuel vient de `fx/<arme>.lua` (`m1_N.swing` puis `.hit`) ou de `fx/slots/<arme>.lua` (touches R, F, G : `cast` puis `impact`).
3. Les compétences sont des briques (`skills[i].steps[j].brick`) : `dash_slash`, `flurry`, `wave`, `whirlwind`, `leap_slam`, `charged_strike`, `rain`, `charged_shot`, `backflip_shot`, `fan_shot`. Le nom de chaque brique doit exister dans `Bricks.lua` (lot 06, non lu) : **non vérifié**.
4. Côté monstres : `Equilibrage` sert à `MonsterService` (`MonsterService.lua:18`, `require(Shared.data.monstres.equilibrage)`).
5. Consommateurs réels (`CombatService`, `CombatActionService`, `VfxService`, `SkillService`) : hors lot, non lus. La chaîne complète du geste à l'écran n'est donc **pas prouvée** dans ce lot.

## 3. État, un mot
- `fx/*.lua` (6 armes) : **PRÊT À BRANCHER** (contenu complet, cohérent en forme).
- `fx/slots/*.lua` (12) : **PRÊT À BRANCHER**.
- `moves/*.lua` armes (10) : **PRÊT À BRANCHER**, sauf `moves/arbaletes.lua`, `arcs.lua`, `batons.lua` : **INCOMPLET** côté effets de coup (voir §5, piège 4).
- `moves/common.lua` : **PRÊT À BRANCHER** (ne dépend que de `moveset.poses`).
- `monstres/equilibrage.lua` : **CONTRADICTION**. Registre : « ancien jeu seulement ». Vu : `MonsterService.lua:18` le requiert. Son état dépend de si `MonsterService` tourne dans `val_daube` (`SYSTEMES.csv` ligne 212 : « à vérifier »). À trancher avant de dire qu'il dort.
- Aucun drapeau de jeu trouvé dans ce lot.

## 4. Pour brancher
- Rien à allumer dans ce lot : les données sont appelées par les services hors lot.
- Objets attendus : aucun dans la place, vu.
- Textes : aucun dans ce lot (les noms de compétences : « Percée fulgurante » `moves/epees.lua:290`, « Tempête de chaînes » `moves/fleaux.lua:305`, etc.).
- Ce qu'il faut vérifier avant de brancher : le consommateur de `P(...)`/`L(...)` (FxDsl, lot 06), le format de `poses` (Keys, Rig, lot 06), l'existence des briques (`Bricks.lua`, lot 06).

## 5. Pièges et bugs vus (fichier:ligne)
1. **Cinq coups d'effet, cinq entrées de combo, sept coups joués pour les dagues.** `fx/dagues.lua` a `m1_1` à `m1_5` (lignes 10, 60, 120, 177, 222). `moves/dagues.lua` a 5 entrées de combo (lignes 231-285), avec `hits` = `{0.09}`, `{0.09}`, `{0.07, 0.15}`, `{0.12}`, `{0.18, 0.26}`, soit 7 coups. Le compte d'effets (5) ne correspond donc pas aux coups joués (7). **Supposé** : le lien se fait par index, et les coups 6 et 7 n'ont pas d'effet propre. À vérifier dans le consommateur (lot 06). Pour les autres armes, le compte d'effets égale le nombre d'entrées de combo (épées 4/4, fléaux 4/4, haches 3/3, lances 4/4, masses 3/3).
2. **Paramètre `n = 0` sur `circle` / `ring`** (sens non prouvé, FxDsl hors lot) : `fx/slots/dagues.lua:31`, `fx/masses.lua:267` et `:594`. Même chose pour `flat`, mis à `0` (`fx/slots/batons_feu.lua:117`) ou `1` (`fx/slots/arbaletes.lua:248`) pour des anneaux similaires. À confirmer dans `FxDsl`.
3. **Type polymorphe dans les poses** : `off = "rest"` (`moves/common.lua:54`), `off = { grip = 0.9 }` (`moves/batons.lua:111`, `moves/lances.lua:17`), `head = "target"` / `"follow"` (`moves/arbaletes.lua:79`), à côté de tableaux `{x, y, z}` partout ailleurs. Acceptable seulement si le consommateur gère les deux formes. **Non vérifié** (Keys/Rig, lot 06).
4. **Trois armes sans effet de coup de base** : `fx/` n'a pas de fichier pour les arbalètes, les arcs et les bâtons. Seules les signatures R/F/G existent (`fx/slots/arbaletes.lua`, `arcs.lua`, `batons_*.lua`). Or `moves/arbaletes.lua`, `arcs.lua`, `batons.lua` ont des combos de 3 à 4 entrées. **Supposé** : les coups de base de ces armes ont leur effet ailleurs (peut-être `fx/classes/`, lot 06) ou n'en ont pas. À confirmer.
5. **Pose de pieds à 3 ou 4 valeurs** : `moves/masses.lua:36` `feet = { R = { 0.55, -0.15, 0 } }` (3 valeurs), là où `moves/arbaletes.lua:16` en a 4. `moves/batons.lua:35` (3 valeurs). Sans effet visible si la 4e est optionnelle. Non vérifié.
6. **Vocabulaire de briques copié six fois** : `windR`, `windL`, `front`, `throughL/R`, `thrust`, `low`, `slam`, `side`, `block` sont répétés dans `moves/dagues.lua:142`, `epees.lua:154`, `fleaux.lua:160`, `haches.lua:87`, `lances.lua:124`, `masses.lua:98`. **DOUBLON** de structure : une modification d'une pose doit être faite six fois. Pas un bug.
7. **Référence externe dans le code** : `fx/epees.lua:216` renvoie à une vidéo externe (« Phantom Rush »). Dépôt public : pas de donnée personnelle, mais lien externe dans le code à relire avant publication.
8. **`moves/common.lua:170`** lit `moveset.poses.block.hips.y`. Vérifié dans les neuf armes : chacune a `poses.block.hips`. Pas de bug, mais le contrat est implicite : une arme sans `block.hips` ferait tomber `common` à la première requête de `block`.
9. **`moves/common.lua:18` et `:20`** : `key()` met `pose = "guard"` par défaut. Chaque arme doit donc avoir une pose `guard` (vérifié : oui pour les neuf).
10. **Équilibrage et registre** : voir §3. Le registre dit « ancien jeu seulement », le code requiert le module. Un des deux est faux.

## 6. Écarts avec le plan directeur et `GUIDE_INTERFACES_ET_JEU.md`
Non vérifiés : ni `PLAN_DIRECTEUR.md` ni le guide ne sont lus dans ce lot. Les commentaires citent `docs/vfx_sfx/fx_directions.md` (`fx/epees.lua:4`, `fx/fleaux.lua:3`, `fx/masses.lua:4`) : non lu, existence non prouvée.

## 7. Non lu ou non vérifié
- Lus en entier : les 29 fichiers du lot.
- Hors lot, cités seulement : `FxDsl.lua`, `Keys.lua`, `Rig.lua`, `Bricks.lua`, `Balance.lua`, `Themes.lua`, `Categories.lua`, `FxData.lua`, `FxSpec.lua` (tous dans `src/shared/data/combat/`, lot 06), `fx/classes/*.lua` (lot 06), `tools/vfx/slots.py` (lot 56).
- `MonsterService.lua`, `CombatService.lua`, `CombatActionService.lua`, `VfxService.lua` : hors lot. Une seule ligne lue (`MonsterService.lua:18`) par grep.
- Aucun test du combat recensé dans ce lot.
