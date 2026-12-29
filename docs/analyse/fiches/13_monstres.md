# Fiche lot 13 : monstres et boss

Lecteur : lecteur-13. Date : 29 décembre 2026. Périmètre : 23 fichiers (`docs/analyse/REGISTRE.csv`, lignes 317 à 339) : 12 sources et 11 tests. Aucun test lancé, aucune commande. La liste vient du Grep de REGISTRE.csv sur `^13 ` (le motif `^"?13"?,` demandé ne renvoie rien : la colonne 1 vaut `13 monstres et boss`). `registre.py` non lancé.

Lecture : les 12 sources sont lues **en entier**. Les 11 tests sont lus **par leurs titres** (`lecture = structure`), pas dans leur corps. Les données `src/shared/data/monstres/styles/*.lua` (10 fichiers) et `types.lua` ne sont pas lues : seulement cités.

Convention : « vu » = lu dans le code (fichier:ligne). « supposé » = non vérifié, dit comme tel.

## 1. Une ligne par fichier

### Modules logiques (src/shared/logic/monstres, 4 fichiers)
| Fichier | Ce qu'il fait vraiment (vu) | Appelé par (vu) | État |
|---|---|---|---|
| `SlimeIntroModel.lua` | Construit « Gélatin », le slime d'accueil : Parts ancrées sans collision (`build` l.305), déformation `pose` (l.361), `reset` (l.392). Une PointLight sur le noyau (l.331). | `client/ui/Cinematic.lua:21,55,83,123` ; `server/services/GreyboxService.lua:13,120` ; `server/services/WorldService.lua:21,1066-1068` | DORMANT dans `balade` et `val_daube` (voir §3) |
| `Styles.lua` | Style par espèce (`pour` l.94, `geste` l.103, `animParams` l.113, `appliquer` l.130). Charge les tables `data/monstres/styles` (l.6). | `client/controllers/MonsterVisuals.lua:21,214-215` ; `server/services/MonsterService.lua:27,189-191` | EN LIGNE (`val_daube`) |
| `Teinte.lua` | Éclaircit les couleurs ternes sans changer la teinte (`ajuster` l.22). | `client/controllers/MonsterVisuals.lua:22,146` | EN LIGNE (`val_daube`) |
| `VieStatique.lua` | Vie procédurale d'un modèle sans articulations : respiration, marche, recul au coup (`ajouter` l.70). Ne touche ni `Amorphe` ni `Flottant` (`DEJA_VIVANTS` l.64). | `client/controllers/MonsterVisuals.lua:23,404` (commentaire l.70 : « vie procédurale ») | EN LIGNE (`val_daube`), côté client |

### Poses par morphotype (src/shared/logic/monstres/poses, 8 fichiers)
Le dispatcher qui choisit le module (`Poses`, appelé par `client/controllers/monstres/Lecteur.lua:14`) n'est **pas** dans ce lot : non lu.

| Fichier | Ce qu'il fait vraiment (vu) | Appelé par / appelle | État |
|---|---|---|---|
| `poses/Generique.lua` | Socle : marche et course (`marcheCorps` l.166, `courseCorps` l.188), repos, réaction, mort, 12 gestes de M1 (`GESTES_M1` l.451), charge et cône. `sample` l.634, `foulee` l.638. | Appelé par `Arthropode.lua:170` et `Bipede.lua:388`. | EN LIGNE (logique pure) |
| `poses/Amorphe.lua` | Gelées : bonds (`ETAT_BOND` l.57, `SAUT_BOND` l.66), allures (`ALLURES` l.282), M1 par style (`GESTES_M1` l.172), charge et cône par variante (l.400, 442). `sample` l.660, `foulee` l.669. | Dispatcher (hors lot). Pas d'appel externe. | EN LIGNE (logique pure) |
| `poses/Arthropode.lua` | Pattes des Crustace, Hexapode, Octopode (`PATTES` l.50) ajoutées sur le corps de `Generique` : trépied (l.75), pinces (l.85), mandibules, queue, dard. `sampleDe` l.164, `pattesMort` l.178. | `Generique` (l.14). | EN LIGNE (logique pure) |
| `poses/Bipede.lua` | Deux jambes : foulée (`foulee` l.111), repos, réaction, mort, M1 par style (`m1` l.217), charge, cône, allure `lourd` (l.197-215). `sample` l.387. | `Generique` (l.12). | EN LIGNE (logique pure) |
| `poses/Serpentiforme.lua` | Chaîne `Tete, S1..S7` (l.31). Onde descendante (`onde` l.95). Annonce en S (`RECUL` l.59), fente (`FENTE` l.61), M1, charge, cône. `sample` l.263, sans échelle. | Pas d'appel externe. | EN LIGNE (logique pure) |
| `poses/Flottant.lua` | Esprits et yeux : `Corps, Tete, BrasG, BrasD` (l.92). Repos (l.97), allures (`ALLURES` l.138), M1 : 12 gestes (l.365-675) avec élan du corps (`elan` l.701, `avecElan` l.724), charge et cône en variantes (l.810-1047). `sample` l.1109 : erreur explicite si animation inconnue. | Pas d'appel externe. | EN LIGNE (logique pure) |
| `poses/Volant.lua` | Ailes : `battement` l.137, `portance` l.145, `vol` l.181, `volAllure` l.192, `volPlane` l.222. M1 : 12 gestes (`M1_STYLES` l.328). Variantes cône et charge (l.478-579). `sample` l.646. | Pas d'appel externe. | EN LIGNE (logique pure) |
| `poses/Quadrupede.lua` | Le plus gros (1 288 lignes). Foulées (`MARCHE`, `TROT`, `GALOP` l.49-67), `pas` à courbe d'Hermite (l.132), marche (l.160), trot (l.198), galop (l.222), repos nerveux `furtif` (l.442), M1 : 12 gestes (l.613-782) plus coup de tête et morsure (l.560, 589), charge et cône (l.885-1143), allures (`ALLURES` l.278), aplomb des pattes (`appliquePattes` l.1188). `sample` l.1246, `foulee` l.1282. | Lit `membre`, `angle` en plus de `PoseParams` (l.5-7). | EN LIGNE (logique pure) |

### Tests (11 fichiers, lus par titres)
| Fichier | Ce qu'il couvre (titres vus) | Remarque |
|---|---|---|
| `tests/Bestiary.spec.lua` | 4 zones, 30 espèces par zone, tirages, stats, position | Teste un module hors lot. Le titre l.141 dit « aucune espèce normale n'a de butin » : à confronter aux tests de butin |
| `tests/BossPhases.spec.lua` | machine à phases : seuils 100/66/33 %, enrage, adds, reset, sérialisation, données réelles des boss | Teste un module hors lot. Données réelles l.311-390 |
| `tests/BossScaling.spec.lua` | ×PV selon le nombre de joueurs, partage du butin à 5 % | Teste un module hors lot |
| `tests/BossTelegraphPlan.spec.lua` | préavis de 0,9 s minimum, niveau de danger, plan de formes | Teste un module hors lot |
| `tests/BudgetCreatures.spec.lua` | plafonds de triangles et de pièces, faune et monstres (l.40, 66) | l.3 : « le plafond PNJ est posé mais pas vérifié » (aveu dans le fichier) |
| `tests/CreaturesRares.spec.lua` | les 38 modèles une fois chacun, noms, niveaux 2 à 44, butin | Vérifie le « groupe des 38 » (`docs/analyse/MONSTRES.csv`, non lu) |
| `tests/Faune.spec.lua` | apparition, comportement, 37 espèces de faune | Faune : hors monstres, teste `Faune.lua` (src/shared/logic, non lu) |
| `tests/FauneAmbiance.spec.lua` | faune d'ambiance du Val d'Aube, « espèces au modèle déjà refait » (l.42-43) | Lié aux 38 par son titre |
| `tests/FauneButin.spec.lua` | butin de la faune, identifiants uniques | Hors monstres |
| `tests/Loot.spec.lua` | niveau d'objet 1 à 26, équipements, coffres | Teste un module hors lot |
| `tests/LootAudit.spec.lua` | audit statistique du butin (essais attendus, anomalies, gravité) | Teste un module hors lot |

Tous les tests commencent par `--!nocheck` (vu l.1 de chaque fichier) et chargent `support.Loader` (vu dans REGISTRE.csv, colonne `role`, pour chaque test). Aucune affirmation de test n'a été vérifiée par exécution.

## 2. Comment ça marche ensemble
1. **Côté client, un monstre apparaît.** `MonsterVisuals` prend le style de l'espèce : `Styles.pour(species, source)` (`MonsterVisuals.lua:214`), puis les réglages `Styles.animParams(def, style)` (l.215). Côté serveur, `MonsterService.lua:189-191` fait la même chose (`Styles.pour`, `Styles.appliquer`).
2. **La teinte est éclaircie.** `Teinte.ajuster(color:ToHSV())` (`MonsterVisuals.lua:146`). Commentaire l.137 : la teinte de colère des boss est gardée.
3. **Le mouvement est calculé.** La pose vient du module de morphotype choisi par le dispatcher `Poses` (non lu, appelé par `Lecteur.lua:14`). Si le modèle n'a pas d'articulations, `VieStatique.ajouter` ajoute respiration et balancement (`MonsterVisuals.lua:404`).
4. **Le M1 suit un style.** Chaque module de pose lit `params.style` (un des 12 gestes : griffes, morsure, ecrasement, coup_poing, coup_queue, corne, piqure, bec, lame, pince, tentacule, crachat, listés dans `Styles.lua:29-41`). Un style inconnu retombe sur le geste de base de chaque module.
5. **Le slime d'accueil.** `SlimeIntroModel.build` est appelé par `WorldService.lua:1068` et `GreyboxService.lua:120` ; `Cinematic.lua` le déforme (`pose` l.123) et le remet au repos (`reset` l.55, 83). Le drapeau `slimeIntro` est éteint dans `balade` et `val_daube` (voir §3).

## 3. État de chaque système (un mot)
- **Styles** : EN LIGNE. Branché côté serveur et client (`MonsterService.lua:189`, `MonsterVisuals.lua:214`).
- **Teinte** : EN LIGNE. Branché côté client (`MonsterVisuals.lua:146`).
- **VieStatique** : EN LIGNE côté client (`MonsterVisuals.lua:404`).
- **Poses (8 morphotypes)** : EN LIGNE via le dispatcher hors lot. Les 8 familles sont celles que le seuil de qualité appelle « huit familles de poses partagées » (`10_SEUIL_DE_QUALITE.md` §5). Généralement « Generique » est le socle de deux autres (Arthropode, Bipede).
- **SlimeIntroModel (Gélatin)** : **DORMANT** dans les profils courants. `ServerConfig.lua:234` (`balade`) et `:258` (`val_daube`) mettent `slimeIntro = false`. Seul le profil `ancien` l'active (`ServerConfig.lua:284`). Le drapeau est décrit « ancienne scène d'accueil du slime » (l.13). Les appelants sont lus, mais leur garde exacte n'a pas été vérifiée (supposé : `WorldService` et `GreyboxService` sont derrière `slimeIntro`).
- **Monstres 3D (`monsterModels`)** : éteint dans les fonctions de base (`ServerConfig.lua:77`), allumé dans la liste de `val_daube` (`ServerConfig.lua:251`). C'est la condition du modèle 3D des monstres.

## 4. Pour brancher
- Monstres 3D : rien à ajouter, `val_daube` le porte (`ServerConfig.lua:251`). Le profil `balade` ne le porte pas.
- Gélatin : allumer `slimeIntro` dans le profil voulu (`ServerConfig.lua:234` ou `:258`) **et** vérifier la garde des appelants (non lue). Attributs posés sur les Parts (`SlimeIntroModel.lua:39-43` : `SlimeOffset`, `SlimeSize`, `SlimeAlpha`, `SlimePivot`, `SlimeLight`). Pas de remote, pas de champ de sauvegarde.
- Données : `data/monstres/styles/*.lua` (10 zones, `styles/init.lua` d'après Glob), `data/monstres/types.lua` (non lus).
- Objets attendus dans la place : aucun pour ce lot (le slime est construit par code).

## 5. Pièges et bugs vus
1. **`Styles.lua:121`** : `Styles.geste(nil, def.m1.membre)` lit `def.m1.membre` sans garde. Si une espèce n'a pas de champ `m1`, l'appel lève une erreur. Vu dans le code, non exécuté.
2. **`Styles.lua:117`** : `table.clone(def.animParams)` lève si `animParams` est absent. Vu, non exécuté.
3. **`Styles.lua:136, 143`** : `table.clone(def.cone)` et `table.clone(def.charge)` lèvent si l'espèce n'a pas de cône ou de charge et que le style en donne un. Vu, non exécuté.
4. **Erreurs d'animation inégales** : `Amorphe.lua:662-664`, `Flottant.lua:1110-1113`, `Serpentiforme.lua:264-266` lèvent un message clair. `Generique.lua:634-635` appelle `SAMPLERS[anim]` sans garde. `Quadrupede.lua:1262` retombe en silence sur `repos`. Une animation inconnue échoue différemment selon le morphotype.
5. **Foulée des charges** : `Generique.lua:69-73` donne `charge = 1.3` alors que `Amorphe.lua:669-676` renvoie 0 pour toute animation autre que marche et course. `Quadrupede.lua:1282-1285` rend la foulée de TROT pour toute animation sauf `marche`, alors que la course peut être un GALOP (l.245). Écart à vérifier.
6. **Commentaire faux** : `Quadrupede.lua:1219` dit « Seule la préparation de charge renvoie une échelle ». Le code en renvoie aussi pour le cône « souffle » (l.925-935), « onde » (l.992-1006), les charges « bond » (l.1080-1090) et le M1 « crachat » (l.781). Le commentaire est inexact, le code est juste.
7. **Doublon de fonctions utilitaires** : `lisse` est réécrit dans 7 modules (`Amorphe.lua:88`, `Flottant.lua:69`, `Volant.lua:111`, `Quadrupede.lua:81`, `Bipede.lua:45`, `Generique.lua:81`, `Serpentiforme.lua:74`), chacun avec `clamp` et `lerp`. Même chose pour la courbe par points (`courbe` : `Amorphe.lua:94`, `Quadrupede.lua:91`).
8. **Doublon de tables d'allures** : `ALLURES` est recopiée dans 5 modules (`Generique.lua:122`, `Amorphe.lua:282`, `Flottant.lua:138`, `Volant.lua:95`, `Quadrupede.lua:278`). Les noms (trot, lourd, rampant, bondissant, glissant, furtif, boiteux, tremblant) se répètent, avec des valeurs qui diffèrent. Intentionnel par morphotype, mais aucune source commune.
9. **Doublon de contrat** : `Amorphe.lua:13-25`, `Bipede.lua:14-26`, `Generique.lua:11-22`, `Flottant.lua:11-22`, `Serpentiforme.lua:13-24`, `Volant.lua:14-25` redéfinissent `Transform`, `Pose`, `PoseParams` localement. `Arthropode.lua:15`, `Quadrupede.lua:11` et `VieStatique.lua:8` utilisent `data/monstres/types`. Deux sources pour le même contrat.
10. **Nom en double** : `Arthropode.lua:104` (fonction locale `pattesDe`) et `Arthropode.lua:189` (champ `Arthropode.pattesDe`). Pas un bug, mais confusion.
11. **Doublon potentiel du slime** : `WorldService.lua:1066-1068` et `GreyboxService.lua:120` construisent le même slime (`WorldService.lua:1066` : « Modèle partagé avec GreyboxService »). Si les deux tournent, deux slimes. Non vérifié : dépend des gardes des appelants.
12. **Coût par image (supposé)** : `SlimeIntroModel.lua:347` appelle `GetDescendants()` et `:384` `FindFirstChildOfClass` à chaque `pose` (appelé par `Cinematic.lua:123` par image). Pas mesuré.
13. **Fausse cohérence dans les tests** : `BudgetCreatures.spec.lua:3` avoue que le plafond PNJ n'est pas vérifié.

## 6. Écarts avec le plan et avec `GUIDE_INTERFACES_ET_JEU.md`
- **Première génération retirée** (`10_SEUIL_DE_QUALITE.md` §5) : aucun retrait n'est fait dans ce lot. Le retrait se joue dans `src/shared/data/monstres/remplacements.lua` et dans `prets`, hors lot (non lu). Le lot n'a pas de code de retrait à vérifier.
- **« Huit familles de poses partagées »** : les 8 modules existent (vu). Le seuil demande de commencer par la mort, la marche et l'attaque des quadrupèdes et des bipèdes : toutes trois présentes dans `Quadrupede.lua` (mort l.527, marche l.160, coup de tête l.589 et morsure l.560) et `Bipede.lua` (marche l.391-392, mort l.401-402, M1 l.403-404).
- **« Un test vérifie qu'aucune espèce retirée ne peut apparaître »** (`10_SEUIL...` §5) : ce test n'est pas dans le lot 13. Non trouvé dans les titres lus.
- **Le guide** n'est pas lu dans cette fiche (hors lot).

## 7. Non lu ou non vérifié
- Les 11 tests : titres seulement.
- Hors lot, cités seulement : `Poses.lua` (dispatcher), `Cadence.lua`, `ChoixGabarit.lua`, `Gestes.lua`, `Attaques.lua`, `Apparence.lua`, `Pivots.lua`, `InstallateurRigsFiches.lua`, `MonsterAIComportements.lua`, `ModelPoses.lua` (tous dans `src/shared/logic/`), `Faune.lua`, `Bestiary`, `BossPhases`, `Loot`, `LootAudit` (modules testés, emplacement non vérifié ici), `MonsterVisuals.lua`, `MonsterService.lua`, `GreyboxService.lua`, `WorldService.lua`, `Cinematic.lua`, `ServerConfig.lua` (lu seulement aux lignes 13, 61-77, 182, 208-284).
- Données non lues : `data/monstres/styles/*.lua` (10 fichiers), `data/monstres/types.lua`, `docs/analyse/MONSTRES.csv`.
- Aucune exécution : tous les bugs ci-dessus sont « vus dans le code », pas « reproduits ».
