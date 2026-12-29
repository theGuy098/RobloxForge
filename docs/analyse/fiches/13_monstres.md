# Fiche lot 13 : monstres et boss (en cours)

Lecteur : lecteur-13. Date : 29 décembre 2026. Périmètre : 23 fichiers du lot 13 (`docs/analyse/REGISTRE.csv`, lignes 317 à 339). Aucun test lancé, aucune commande. Liste lue dans REGISTRE.csv (`registre.py` non lancé). Tous les fichiers sources listés ci-dessous ont été lus en entier. Les tests ont été lus en `structure` seulement (titres et en-têtes), selon la méthode.

## 1. Une ligne par fichier

### Modules logiques (src/shared/logic/monstres)
| Fichier | Ce qu'il fait vraiment | Appelé par / appelle | État |
|---|---|---|---|
| `src/shared/logic/monstres/SlimeIntroModel.lua` | Construit « Gélatin », le slime de la cinématique d'arrivée, en Parts ancrées sans collision (`build`, l.305). `pose(root, scale, lift, fade)` (l.361) rejoue la déformation. Une PointLight sur le noyau (l.331). | Appelé par la cinématique (non lue, hors lot). N'appelle aucun module du lot. | PRÊT À BRANCHER (cinématique) : aucun appelant dans le lot |
| `src/shared/logic/monstres/Styles.lua` | Table de styles par zone (`require` de `../../data/monstres/styles`, l.6). Fournit `pour` (l.94), `geste` (l.103), `animParams` (l.113), `appliquer` (l.130). Listes `GESTES`, `ALLURES`, `VARIANTES_CONE`, `VARIANTES_CHARGE`, `EFFETS` (l.28-64). | Appelé par les modules de monstres (non lus). Appelle `data/monstres/styles`. | EN LIGNE (logique pure) |
| `src/shared/logic/monstres/Teinte.lua` | Ajuste la teinte d'affichage (`ajuster`, l.22) : valeurs sombres gardées, saturation minimum 0,45 pour les couleurs franches. Constantes l.11-19. | Client (non lu). Pas d'appel dans le lot. | EN LIGNE (logique pure) |
| `src/shared/logic/monstres/VieStatique.lua` | Vie procédurale d'un modèle statique : respiration, balancement, roulis de marche, trot des morphotypes Crustace/Hexapode/Octopode, recul au coup (`ajouter`, l.70). Ne s'applique pas à Amorphe ni Flottant (`DEJA_VIVANTS`, l.64). Ne touche pas un monstre `mort` (l.72). | Client, « à distance proche (MonsterVisuals) » (l.5, MonsterVisuals non lu). Appelle `data/monstres/types` (l.8). | EN LIGNE (logique pure) |

### Poses par morphotype (src/shared/logic/monstres/poses)
| Fichier | Ce qu'il fait vraiment | Appelé par / appelle | État |
|---|---|---|---|
| `poses/Amorphe.lua` | Poses des gelées : bonds `ETAT_BOND`/`SAUT_BOND` (l.57-73), geste du M1 (`m1`, l.554, avec `GESTES_M1` l.172 par style), allures (`ALLURES`, l.282-305), charge par variante (l.442), cône par variante (`CONES`, l.400). `Amorphe.sample` (l.660) et `foulee` (l.669). | Appelé par le module de dispatch des poses (non lu). Appelle les fonctions internes seulement. | EN LIGNE (logique pure, sans API Roblox) |

| `poses/Arthropode.lua` | Pattes des Crustace, Hexapode, Octopode (`PATTES` l.50). Le corps vient de `Generique.sample` (l.170). Ajoute pattes, pinces, mandibules, queue et dard (`pattesDe` l.104). Marche en trépied (l.75-83), pinces au M1 (l.85). `sampleDe` (l.164), `pattesMort` (l.178), `pattesDe` (l.189). | Appelé par le dispatch des poses (non lu). Appelle `Generique` (l.14) et `data/monstres/types` (l.15). | EN LIGNE (logique pure) |
| `poses/Bipede.lua` | Pose des morphotypes à deux jambes. Ajoute foulée (`foulee` l.111), repos, réaction, étourdi, mort, M1 par style (`m1` l.217, `GESTES` implicites par `style`), charge, cône (l.325-385). Allure `lourd` (l.197-215). `Bipede.sample` (l.387). | Appelé par le dispatch. Appelle `Generique` (l.12). Redéfinit ses propres types (l.14-26). | EN LIGNE (logique pure) |
| `poses/Serpentiforme.lua` | Corps en chaîne `Tete, S1..S7` (l.31). Onde qui descend la queue (`onde` l.95). Repos, marche, course, réaction (annonce en S `RECUL` l.59, fente `FENTE` l.61), M1, charge, cône. `Serpentiforme.sample` (l.263) renvoie une pose sans échelle. | Appelé par le dispatch. N'appelle aucun autre module. | EN LIGNE (logique pure) |
| `poses/Generique.lua` | Pose de base de tous les morphotypes sans modèle articulé : marche/course (`marcheCorps` l.166, `courseCorps` l.188), repos, étourdi, réaction, mort, 12 gestes du M1 par style (`GESTES_M1` l.451), charge, cône. `Generique.sample` (l.634) et `foulee` (l.638). Table d'allures `ALLURES` l.122. | Appelé par `Arthropode` (l.170), `Bipede` (l.388). Aucun appel externe. | EN LIGNE. C'est le socle de `Bipede` et `Arthropode` |

| `poses/Flottant.lua` | Poses des esprits et yeux flottants. Pas de pattes : `Corps`, `Tete`, `BrasG`, `BrasD` (l.92). Repos (l.97), allures (`ALLURES` l.138, `allure` l.150), réaction, étourdi, mort, M1 par style (12 `m1*`, l.365-675) avec élan du corps (`elan` l.701, `avecElan` l.724), charge et cône en variantes (l.810-1047). `Flottant.sample` (l.1109) : erreur explicite si animation inconnue. | Appelé par le dispatch. Aucun appel externe. | EN LIGNE (logique pure) |
| `poses/Volant.lua` | Poses des volants : battement d'ailes (`battement` l.137, `portance` l.145), vol (`vol` l.181), vol par allure (`volAllure` l.192), vol plané (`volPlane` l.222), M1 par style (`M1_STYLES` l.328, 12 gestes), variantes cône et charge (l.478-579). `Volant.sample` (l.646) renvoie une échelle seulement pour cône et morsure. | Appelé par le dispatch. Aucun appel externe. | EN LIGNE (logique pure) |
| `poses/Quadrupede.lua` | Le plus gros module du lot (1 288 lignes). Foulées MARCHE/TROT/GALOP (l.49-67), `pas` avec courbe d'Hermite (l.132), marche (l.160), trot (l.198), galop (l.222), repos nerveux `furtif` (l.442), 12 gestes du M1 (l.613-782), 3 variantes de m1 par membre `coupDeTete`/`morsure` (l.560, 589), charge, cône et charge par variante (l.885-1143), allures `ALLURES` (l.278-397), `appliquePattes` pour l'aplomb (l.1188). `Quadrupede.sample` (l.1246), `foulee` (l.1282). | Appelé par le dispatch. Appelle `data/monstres/types` (l.11). | EN LIGNE (logique pure) |

Au total : les 23 fichiers du lot ne sont pas encore tous lus. Lus en entier à ce stade : les 5 premiers, les 4 poses Arthropode, Bipede, Serpentiforme, Generique, puis Flottant, Volant, Quadrupede (= 16 sources). Restent à lire : les 11 tests, en structure seulement.

## 2. Pièges et bugs vus (partiels, à compléter)
1. **`Styles.lua:121`** : `Styles.geste(nil, def.m1.membre)` lit `def.m1.membre` sans garde. Si une fiche d'espèce n'a pas de champ `m1`, l'appel lève une erreur. Vu dans le code, non exécuté. La garde à `:118` ne couvre que le style, pas `def.m1`.
2. **`Styles.lua:117`** : `table.clone(def.animParams)` lève une erreur si `def.animParams` est `nil`. Aucune garde. Vu dans le code, non exécuté.
3. **`Amorphe.lua:554-584`** : le M1 sans style reprend `prep` et `DUREE_M1_PREP` comme `VieStatique`. Pas de bug, mais la préparation est écrite à deux endroits (`GESTES_M1` et le repli l.559-583). Doublon de logique à surveiller.
4. **`Generique.lua:634-635`** : `SAMPLERS[anim](t, params)` sans garde. Une animation inconnue lève une erreur brute, alors que `Amorphe.lua:662-664` et `Serpentiforme.lua:264-266` donnent un message clair. Vu dans le code. Asymétrie, pas un bug prouvé (le type `AnimName` l'empêche en Luau strict).
5. **Doublon de types** : `Bipede.lua:14-26` et `Generique.lua:11-22` redéfinissent `Transform`, `Pose`, `PoseParams`. `Arthropode.lua:17-20` et `VieStatique.lua:10-11` utilisent `data/monstres/types`. Deux sources de vérité pour le contrat de pose.
6. **Noms en double** : `Arthropode.lua:104` (fonction locale `pattesDe`) et `Arthropode.lua:189` (champ `Arthropode.pattesDe`). Pas un bug (espaces de noms différents), mais source de confusion.
7. **Foulée incohérente** : `Generique.lua:69-73` donne `charge = 1.3` alors que `Amorphe.lua:669-676` renvoie `0` pour toute animation autre que `marche` et `course`. Un monstre amorphe qui charge ne se déplace pas par cycles : à vérifier si voulu.
8. **Dépassement de la mort** : `Serpentiforme.lua:168` et `Generique.lua:252-255` (mort) : la fin de mort n'est pas ramenée à 0 par défaut ; c'est voulu (commentaire l.251).
9. **`SlimeIntroModel.lua:61`** : `z = -A * math.sqrt(math.max(inside, 0.02))` : une coordonnée au bord de l'ellipse est recollée à 0,02. Choix assumé, pas un bug.

Fichiers lus en entier jusqu'ici : `SlimeIntroModel.lua`, `Styles.lua`, `Teinte.lua`, `VieStatique.lua`, `poses/Amorphe.lua`.
