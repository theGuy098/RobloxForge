# Le plan de la nouvelle session

**Tous les fronts avancent en même temps et au même rythme** (`09_EQUIPE.md` §3) : interface, combat, monstres, animations, progression, objets, histoire, son et carte. Il ne doit plus arriver que la carte soit loin devant alors qu'aucun monstre ni aucune interface n'est en jeu. Le détail de ce que veut le créateur pour les étapes A à G est dans `GUIDE_INTERFACES_ET_JEU.md`.

## La cible : dix minutes parfaites
Au Val d'Aube, sur le téléphone du créateur : je marche, un monstre m'attaque, **je lis sa vie à côté de lui**, je le bats, l'expérience file vers mon bras, je monte de niveau, j'ouvre la marque, je choisis mon premier nœud, je sens la différence sur le monstre suivant, je forge une arme et je lui donne un nom. **Ce qui ne sert pas ces dix minutes attend.** Ensuite on élargit aux deux premières heures (plan directeur §23).

## Principe : réveiller avant d'écrire
Pour chaque étape, dans l'ordre :
1. les fiches du domaine sont lues (porte 2) ;
2. on **branche** ce qui existe, tel quel, et on le regarde dans Studio ;
3. on **corrige** ce qu'on a vu ;
4. on **crée** seulement ce qui manque vraiment.

### Brancher un système endormi
1. Lire son en-tête : il dit souvent quel drapeau il attend. Les notes `.claude/branchement/*.md` qu'il cite n'existent que dans l'ancien dossier du PC, pas sur GitHub. Si tu as retrouvé ce dossier, elles valent de l'or.
2. Déclarer le drapeau dans `ServerConfig.features` (éteint), puis l'ajouter à un **profil d'essai**, jamais directement à `balade`.
3. Ajouter ses lignes dans `init.server.lua` et `init.client.lua`, au bon endroit : certains doivent partir avant `PlayerService` ou `NpcService`.
4. Déclarer ses remotes (`RemoteDefinitionsExtra`) et ses textes (`StringsExtra`).
5. Tests ciblés : `FeatureFlags`, `WiringStatic`, `RemotesCroises`, `DemarrageEssai`, plus ceux du système.
6. Essai dans une **copie** de la place, capture, puis accord du créateur avant `balade`.

Le profil d'essai s'appelle `tranche`. Il part de `balade` et reçoit une étape à la fois. Il lit une sauvegarde **à part** (`storeName` existe pour cela dans un profil).

## Étape 0. Comprendre
Porte 1 de `07_ANALYSE.md`. Fini quand `docs/analyse/JEU.md` existe et que le créateur a reçu son résumé.

## Les vagues
**Vague 0, tout de suite** : tous les lots de lecture en parallèle, avec des `lecteur`. Pendant ce temps, `carte` avance déjà : elle ne touche pas au code du jeu.
**Vague 1, dès que `JEU.md` existe** : chaque front dont les lots sont lus démarre. Les étapes A à E partent **ensemble**, elles ne s'attendent pas :

| Front | Première livraison | Hors Studio d'abord |
|---|---|---|
| interface | étape A, puis la page unique | logique et tests des barres |
| animations | la mort, la marche et l'attaque des quadrupèdes ; le geste de la marque (B) | poses et aperçus calculés |
| monstres | retirer la première génération, installer un nouveau monstre, un repaire (C) | données, test des espèces retirées |
| combat | esquive, armure, impact (C) | tests |
| progression | stats automatiques, arbre (D) | tout, sauf l'écran |
| objets | qui écrit au profil, puis la forge (E) | tout, sauf la scène |
| histoire | les 43 habitants, le prologue (G) | tests du prologue |
| son | un son par action de combat et de menu | choix et raccords |
| carte | le Val d'Aube, puis `05_CARTE.md` | plans et lots |

**Vague 2** : assemblage dans `tranche`, essai, version privée. **Ensuite**, on recommence, toujours par le front le plus bas.

## Les étapes du jeu
Ce sont des **points d'assemblage**, pas une file d'attente.
| # | Étape | On réveille | On crée | Fini quand |
|---|---|---|---|---|
| **A** | **Barres vivantes** (guide §2) | `HudVisibility`, `BossBar` en rappel | `BarresVivantes`, son contrôleur, tests | la vie d'une cible à 30 studs se lit en une seconde sur téléphone, de jour et de nuit |
| **B** | **La marque et la carte** (guide §3) | `InterfaceGestures`, `GestureData`, `HeldObjects`, tels quels d'abord | caméra à la première personne, marque sur l'avant-bras, sac | on a envie de rouvrir le menu ; un coup reçu rend la caméra tout de suite |
| **C** | **Un monstre, un combat** (guide §9) | `ReperesMonstresService`, `MonsterService`, `CombatController`, `HitFeelController`, un nouveau monstre d'Atelier prévu au Val d'Aube (`herisson_orageux` ou `abeille_ouvriere`) | effets manquants, expérience qui vole vers la marque | il vit, attaque, meurt et récompense ; taper est agréable |
| **D** | **Niveaux et arbre** (guide §5 et §6) | `Progression`, `Stats`, `ProgressionService` | sauvegarde version 12, stats automatiques, 20 premiers anneaux de l'arbre | le choix du joueur se sent au combat suivant ; une ancienne sauvegarde se charge |
| **E** | **Forger et s'équiper** (guide §4 et §7) | `ForgeGestesService`, `ForgeController`, `ForgeAtelier`, `InventoryPage` | page unique liste et fiche, qualité des objets | première arme forgée, nommée, équipée sans aide |
| **F** | **Le premier boss** | `DungeonService` et la Cave qui respire, `BossPhases`, `Telegraph` | arcs multiples du boss | le Dormeur se bat en trois arcs, seul ou à plusieurs |
| **G** | **Les deux premières heures** | `OuvertureService`, `NpcValDAubeService`, `StoryService`, cuisine, récolte, pêche, marché | arbre infini complet, raccords | critères du plan directeur §23, joués par le créateur |

**Une étape finie** = au-dessus du seuil, tests ciblés verts, capture regardée. Regroupe plusieurs étapes dans une version privée et demande son avis au créateur. **N'attends pas sa réponse pour avancer** : son retour passe devant dès qu'il arrive.

### Premier pas de chaque étape
- **A** : un modèle déjà livré, posé dans `ServerStorage._Test_barres`, avec les attributs `Health` et `MaxHealth`. Un seul ruban. Capture sur fond clair, sombre et neige.
- **B** : allumer `interfaceGestures` dans `tranche` sans rien changer, filmer ou capturer chaque geste, dire au créateur ce qui est déjà bon.
- **C** : d'abord empêcher les 210 espèces retirées d'apparaître (`10_SEUIL_DE_QUALITE.md` §5). Puis lancer `ReperesMonstresService` avec une seule espèce et un seul repaire. Vérifier que `BalanceTuningApply` ne change pas les chiffres prévus.
- **D** : écrire d'abord le test de migration v11 vers v12, et `simulations/params.json` avant le code.
- **E** : décider qui de `ForgeService` ou `ForgeGestesService` écrit au profil. **Jamais les deux** : risque d'objets en double.
- **F** : la question du créateur sur les donjons géants ne concerne pas la Cave : elle est petite et sur place.
- **G** : l'ouverture demande `remotes/Ouverture.lua` déclaré, et part **avant** `PlayerService`.

### À contrôler pendant l'analyse
Le plan directeur §24.1 listait dix défauts le 23 décembre : prologue impossible à finir, objet équipé qu'on peut vendre, esquive sans effet, armure sans effet, boss qui reviennent en 6 secondes… Certains ont été corrigés depuis. Vérifie chacun dans le code et note son état dans `JEU.md`.

## La carte
Toujours au moins un agent, un quart de l'équipe au plus. `05_CARTE.md` dans l'ordre, mais **le Val d'Aube passe avant les villes lointaines** chaque fois que l'étape en cours en a besoin (forge de Haldren, abords de la Cave, repaires des monstres). Une étape visible de carte par version publiée.

## Après la tranche : le reste du jeu
Les jalons de `docs/refonte/FEUILLE_DE_ROUTE.md`, dans l'ordre. Chaque système rejoint l'arbre, les barres et le modèle de page unique.

| Jalon | Contenu |
|---|---|
| 3 | Auréval, Tour de la Guilde, contrats, factions, marché lisible (guide §8), groupe, chapitre 1 |
| 4 | Côte et marais, zones de combat, crime, boutiques, premier grand chantier, chapitres 2 et 3 |
| 5 | Steppe et désert, guildes, étage privé, évolutions du niveau 100, chapitres 4 et 5 |
| 6 | Neige, jungle et volcan, villes attaquées, boss de monde, chapitres 6 et 7 |
| 7 | Confins, fin de l'histoire, chemin du Revenant |
| 8 | 104 espèces, équilibrage, anglais, performances, règles Roblox, puis sortie **si le créateur le décide** |

Les 104 espèces du plan sont à relire avec `MONSTRES.csv` : beaucoup sont retirées ou remplacées. Règle du plan directeur : une région n'est finie qu'avec ville, donjon, chapitre, espèces, règle, musique, secrets et deux langues. Pas dix régions à la fois.

## À chaque séance
1. `PROGRES.md`, messages d'Atelier, `registre.py` pour voir ce qui a changé.
2. Retours du créateur d'abord.
3. Regarder les niveaux des fronts, puis lancer **tout** ce qui peut avancer, en commençant par le plus bas. Relire **soi-même** chaque livraison, images comprises.
4. En fin de séance : place enregistrée, commits poussés, `PROGRES.md`, un message court au créateur (fait, une image, ce qui suit, une question au plus).
