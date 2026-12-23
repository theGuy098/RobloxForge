# Brief commun : bâtiments géants visitables

À lire en entier par chaque agent, avec `art/blender/batiments/commun.py` (l'API) et `art/blender/common.py` (`Builder`).

## 1. Ce que veut le créateur
Trois bâtiments uniques, visitables à pied et **meublés, jamais vides** : bibliothèque médiévale (≥ 700 × 700 m), tour de guilde futuriste (immenses parois vitrées, extérieur bleu et blanc, forme risquée et singulière ; ni voile, ni copie d'une tour existante), cathédrale (≥ 600 × 600 m) avec prison d'au moins 15 cellules. Échelle du dépôt : **1 stud = 0,28 m**. Personnage : 5 studs de haut, 16 studs/s.

## 2. Principe technique
- Un bâtiment est un **kit** de pièces réutilisées, posées des centaines de fois. Roblox ne charge chaque mesh qu'une fois : la répétition est gratuite, les meshes uniques coûtent.
- `commun.py` produit tout : kits GLB, secteurs GLB, `.blend`, `plan_<nom>.rbxmx`, `manifeste.json`, rendus, test de marche.
- Les MeshParts n'ont **aucune collision** dans Studio. Tout ce qui porte ou arrête le joueur doit être déclaré : `kit.col`, `kit.col_rampe`, `bat.col`, `bat.col_rampe`. Escaliers = rampe de collision (pente ≤ 35°). Pour les sols et les longs murs, préfère de grandes boîtes `bat.col` aux boîtes par pièce. Boîte de 2 048 studs maximum par axe.
- Un mesh = un matériau uni, sans texture. Le détail vient de la géométrie et de la couleur. Vitraux = verre de plusieurs couleurs (5 à 7 matériaux `Vitrail_*`), avec plombs et remplages en relief.
- `echelle` reste à 1 pour les pièces qui portent une lumière.

## 3. Limites (vérifiées par le code ou dans le manifeste)
| | Maximum |
|---|---|
| Triangles par mesh | 10 000 ; mobilier courant : 300 à 1 500 par pièce |
| Kits | 120 par bâtiment, en 3 à 5 fichiers |
| MeshParts posés | 22 000 (vise 4 matériaux au plus par pièce répétée) |
| Boîtes de collision | 14 000 |
| Triangles posés | 12 millions |
| Lumières ponctuelles | 700, portée ≤ 60, sans ombre ; ailleurs, un matériau Neon suffit |

Regroupe les petits objets répétés dans une seule pièce (une travée de rayonnage pleine de livres, une table avec ses chaises).

## 4. Dimensions de confort
Portes ≥ 10 de large et 14 de haut (monumentales : 40 à 80). Couloirs ≥ 14. Marches de 1 de haut. Garde-corps de 4 avec collision le long de tout vide. Mobilier à l'échelle du personnage : assise à 2, table à 3,5, lit de 7 × 4. L'architecture est colossale, le mobilier reste humain, complété par des pièces monumentales (statues, lustres, colonnes) qui remplissent le volume.

## 5. Qualité attendue
- Semi-réaliste, matières nobles, pas de couleurs criardes hors vitraux et lumières. Les noms sont inventés et français, sans marque ni œuvre existante.
- Silhouette forte de loin, détail à hauteur d'œil : moulures, chapiteaux, ferrures, livres de tailles variées, objets posés.
- Chaque salle a une fonction lisible, un point focal et un mobilier propre. Aucune salle vide, aucun grand sol nu sans raison. Varie les poses avec `random.Random("graine")` fixe.
- Pas de faces confondues qui scintillent (décale d'au moins 0,05), pas de pièces flottantes, pas de trou dans l'enveloppe ni de meuble dans un mur.
- Enveloppe étanche : on ne traverse ni murs, ni toits accessibles, ni garde-corps.

## 6. Règles de travail
1. Tu écris **uniquement** : `art/blender/batiments/<nom>.py`, `art/export/batiments/<nom>/`, `art/preview/batiments/<nom>/`, `docs/batiments/<nom>.md`. `commun.py`, l'assembleur et le reste du dépôt sont en lecture seule. Si tu trouves un bug dans `commun.py`, contourne-le dans ton script et signale-le dans ton rapport.
2. Pas de commit, pas de push, pas d'envoi vers Roblox, rien de téléchargé, pas de sous-agent. Fichiers temporaires dans `/tmp/claude-0/s/466780341681/scratchpad/<nom>/`.
3. **4 cœurs pour trois agents** : un seul processus Blender à la fois. Commande : `sh tools/blender/blender --background --python art/blender/batiments/<nom>.py -- <options>` (le `sh` est nécessaire). Le script lit `commun.options()` : `--rapide` (construit et teste la marche, rien d'autre), `--rendu vue1,vue2` (seulement ces vues), `--final` (exporte et rend tout). En mise au point : vues de 960 × 540 à 12 échantillons ; un appel dure de préférence moins d'une minute.
4. **Regarde tes rendus** (outil Read sur les PNG) : construire, regarder, corriger, au moins 4 tours. Vues obligatoires : extérieur de face, extérieur 3/4 aérien, un plan en coupe par niveau principal (`ortho` et `coupe`), et l'intérieur de **chaque type de salle à hauteur de joueur** (caméra à z = sol + 6). Ne déclare jamais réussie une salle que tu n'as pas vue.
5. `bat.point(...)` pour l'extérieur devant l'entrée (en premier), puis pour **chaque salle, étage et cellule**. `tester_marche()` doit tous les atteindre.
6. Après l'export final, lance `python3 tools/batiments/verifier_assemblage.py <nom> /tmp/claude-0/s/466780341681/scratchpad/lune/lune` : 0 erreur attendue.
7. Relance le `--final` après ta dernière modification : les fichiers livrés doivent venir du script livré.

## 7. Livrables
Le script, les exports, 10 à 16 aperçus définitifs (1280 × 720 ; supprime les essais), et `docs/batiments/<nom>.md` en français clair : dimensions en mètres et en studs, liste des salles par niveau avec coordonnées, ce que contient chaque secteur, réglages conseillés dans Studio (éclairage, brouillard, StreamingEnabled), chiffres du manifeste, limites connues. N'y réexplique pas l'import : renvoie à `RECONSTRUCTION.md`.

Rapport final (20 lignes maximum) : dimensions, chiffres du manifeste, résultats de la marche et de l'assemblage recopiés tels quels, ce que tu as vu et jugé bon, défauts restants, ce qui n'est pas fait ou pas vérifié. Dis la vérité : un défaut signalé vaut mieux qu'un défaut découvert par le créateur.

## 8. Exigences ajoutées par le créateur (prioritaires sur le reste)
Résultat attendu : **premium et professionnel**, même si cela prend du temps.
- **Aucun mur vide.** Tout pan de mur de plus de 20 studs visible par le joueur porte quelque chose : peinture encadrée, fresque ou bas-relief sculpté, tapisserie, niche à statue, boiserie, arcature, vitrail. Prévois plusieurs motifs différents, pas une seule peinture répétée.
- **Aucun endroit vide.** Tout espace libre de plus de 60 × 60 studs reçoit un point d'intérêt : statue, fontaine intérieure, vasque, jardinière, vitrine, globe, grand vase, banc et tapis.
- **Aucun plafond nu** : voûtes, caissons, poutres ou lustres.
- Même niveau de détail partout, y compris la prison, les escaliers, les couloirs et les arrières-salles.
- Autant de pièces que nécessaire pour des salles vivantes. Les plafonds du § 3 montent à : 180 kits, 32 000 MeshParts posés, 18 000 collisions, 18 millions de triangles posés. 10 000 triangles par mesh et 700 lumières restent fermes.
- Rendus intermédiaires : dès qu'une vue est présentable, enregistre-la dans `art/preview/batiments/<nom>/` sous le nom `wip_<vue>.png` (1280 × 720). Ils sont montrés au créateur en cours de route. Supprime les `wip_*` à la livraison finale.

## Tour : demandes du créateur sur la façade (prioritaires)
- Les étages doivent se deviner nettement à travers le verre, de jour comme de nuit (« hyper important »).
- La façade n'est pas que du verre : piliers, murs, poutres et bandeaux, tous blancs, composés pour être beaux.
- Forme générale des deux lames de cristal conservée.

## Livraison finale (demande du créateur, remplace les zips)
Une fois tout terminé et vérifié, bâtiments ET matériaux vont dans le dossier `nouveautés à intégrer/` à la racine du dépôt,
avec un LISEZMOI.md destiné à la session qui a accès à Roblox Studio (ordre d'import, commandes, contrôles). Rien d'inachevé dedans.

## 9. Phase 2 : le détail (demande du créateur, après la livraison de la version 1)
Constat du créateur : bâtiments grands et pleins, mais « tous très basiques, faits avec des formes géométriques simples et sans texture ».
Attendu : **sur chaque centimètre, le niveau de détail des icônes de matériaux** (`nouveautés à intégrer/materiaux/icones/`), assets des abords compris.
À ne plus voir : murs lisses, vitraux d'une seule couleur, socles en cube, sphère posée sur un cylindre, jets d'eau en tuyau, feuillage en boule, livres en brique.

- **Textures partout.** Aujourd'hui aucun mesh n'a d'UV. Chaque pièce reçoit des UV à l'échelle réelle (même densité partout) et une matière texturée : couleur, relief, rugosité. Jeu commun et raccordable : pierre de taille, marbre veiné, bois sculpté, ardoise, cuivre patiné, bronze, cuir, tissu brodé, papier, plâtre, verre.
- **Volume.** Toute arête visible est biseautée ou moulurée. Chaque objet a trois échelles de lecture : silhouette, éléments secondaires, petits détails (rivets, veines, coutures, gravures, usure).
- **Uniques, pas répétés.** Au moins 3 variantes des pièces les plus posées, réparties au hasard mais de façon reproductible.
- **Budget.** Le détail va d'abord à hauteur de joueur et aux pièces maîtresses ; les textures portent le reste. Les plafonds du § 8 restent valables, 10 000 triangles par mesh aussi. Pièces lointaines ou hautes : version simple.
- **Preuve.** Chaque pièce de kit est rendue en gros plan et comparée à une planche d'icônes ; en dessous du niveau, elle est refaite.

### 9 bis. Outils de la phase 2 (feu vert du créateur donné le 22 décembre)
- `textures.py` : 41 matières raccordables (couleur, relief, rugosité, métal). `bat.materiau(..., texture="pierre_taille")` les affiche au rendu et les transmet à Studio (`MaterialVariant` nommée `RF_<texture>`). Pas d'UV à faire. Dossier lu au rendu : variable `RF_TEXTURES`.
- `details.py` : moulures à onglets, corniches, cannelures, volutes, feuilles d'acanthe, livres reliés, jets d'eau fins, vraies feuilles, boîtes biseautées. `bat.angle_lisse = 38` pour des arêtes nettes et des courbes lisses.
- `temoin.py` : niveau de référence (pilier, rayonnage, lampadaire, banc, vase, fontaine, vitrail).
- **MeshParts** : une pièce compte autant de MeshParts que de matières. Pièce posée plus de 50 fois : 4 matières au plus. Pièce maîtresse : 14 au plus. Le plafond de 32 000 reste valable.
- **Triangles** : version détaillée à portée du joueur ; version simple mais texturée au-dessus de 25 studs du sol de l'étage.

### 9 ter. Méthode de la phase 2
Le créateur a validé les pièces témoins (`art/preview/batiments/temoin/*.png`, à regarder avant de commencer) : c'est le niveau **minimum** à portée du joueur.

1. **Matières d'abord** : une texture sur chaque matière du bâtiment (sauf Neon, flammes, eau vive). C'est gratuit en objets et transforme tout. Contrôler l'échelle : joints de pierre et lames de parquet crédibles à côté d'un joueur de 5,5 studs.
2. **Pièces ensuite**, dans l'ordre de ce que le joueur voit le plus : entrée et abords, circulation, salles, puis le reste. Remplacer, ne pas ajouter. Pour chaque pièce : silhouette travaillée, éléments secondaires, petits détails.
3. **Abords compris** : arbres, haies, fontaines, lampadaires, bancs, statues, vases, dallages, grilles.
4. **Budgets** : 32 000 MeshParts, 18 M triangles posés, 700 lumières, 10 000 triangles par mesh : inchangés. Kits : 240 au plus (au lieu de 180), pour permettre les variantes et les versions simples du haut. Fusionner les matières proches d'une même pièce pour regagner des MeshParts.
5. **Reprendre les fonctions de `temoin.py`** en les copiant dans le script du bâtiment et en les adaptant à son style ; ne pas importer `temoin.py` (il crée une scène). `commun.py`, `details.py`, `textures.py` sont partagés entre agents : n'y faire que des ajouts compatibles.
6. **Défauts connus des témoins à ne pas reproduire** : facettes visibles sur les petites boules et les volutes (au moins 16 côtés près du joueur), feuilles d'acanthe trop simples.
7. **Rendus** : ébauches 960×540, 8 échantillons, en arrière-plan ; 1280×720 seulement pour les vues finales. Machine partagée : deux Blender au plus par agent.
8. **Preuve** : pour chaque famille de pièces, un gros plan à hauteur de joueur dans `art/preview/batiments/<nom>/detail_*.png`, comparé aux témoins. En dessous, refaire.
9. À la fin : marche complète, exportation, vérification d'assemblage, fiche mise à jour, vues finales refaites, rapport honnête (vu / pas vu).
