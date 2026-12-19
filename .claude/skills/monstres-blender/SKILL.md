---
name: monstres-blender
description: Modéliser dans Blender (bpy + bmesh, en ligne de commande) un monstre Roblox à partir de sa fiche (spec.json, fiche.md, reference.jpg) pour que le rendu reproduise la capture de référence détail par détail, avec caméra calée sur la capture, comparaison côte à côte, superposition de contours et boucle de correction. À utiliser pour toute fiche de monstre du dossier monstres_roblox_fiches (cerbère, golem, oni, djinn, dragon...), dès qu'on demande de modéliser, refaire, corriger ou rendre un monstre « fidèle à la capture », même si le mot Blender n'est pas prononcé.
---

# Monstres Blender fidèles à la capture

Le but est un rendu qu'on confond avec la capture : même silhouette, mêmes proportions, mêmes détails (mains, crêtes, bracelets, veines, gradins, biseaux), même cadrage. Construire la liste de pièces du spec.json en boîtes et en cônes ne suffit pas : ça donne une « copie cheap ». Le spec sert pour la palette, l'échelle et le repère. La forme se lit sur `reference.jpg`, et c'est elle qui fait foi.

## Entrées et sorties

- **Fiche** (lecture seule, ne jamais modifier ce dossier ni rien écrire dedans) : `assets_src/monstres/fiches/NN_slug/` (dans le dépôt RobloxForge) avec `reference.jpg`, `spec.json` et `fiche.md`. La planche `fiche.png` n'est pas dans le dépôt : elle est dans les archives extraites sous le scratchpad, si elles y sont encore.
- **Lanceur** : `tools/blender/blender --background --python <script.py> -- <args>` (dans le dépôt RobloxForge). C'est le module bpy, Blender 5.3, avec un émulateur de ligne de commande. S'il n'est pas installé, lance `sh tools/blender/setup.sh` (une minute, réseau PyPI autorisé).
- **Sorties** : un dossier par monstre, `assets_src/monstres/NN_slug/` (dans le dépôt RobloxForge), sauf si on t'en donne un autre. Garde les fichiers intermédiaires (zooms, essais) dans le scratchpad, pas dans le dépôt. Les livrables du dossier sont :
  - `NN_slug.py` : le script de construction et de rendu, autonome ;
  - `golem_NN.blend`, ou `<slug>.blend` ;
  - `capture.png` (même cadrage que `reference.jpg`) et `capture_alpha.png` ;
  - `face.png`, `profil.png`, `dessus.png`, `trois_quarts.png` en 640 px ;
  - `_compare.png` et les `_zoom_*.png`.
- **Aucun identifiant de modèle** dans les fichiers produits.

## Fichiers fournis avec ce skill

- `references/exemple_golem02.py` : un exemple complet qui marche (golem 02). Copie-le comme point de départ, garde les sections outils, matériaux, objets, caméra et rendus, puis remplace les sections du monstre. Il contient :
  - les outils bmesh : `block` (bloc chanfreiné avec taper et shear), `segment` (bloc tendu de a à b), `ovoid` (moufle ou gantelet), `hull` (enveloppe convexe de points, pour masques, crêtes et formes facettées), `sphere`, `cyl_y`, `annulus_y` (rondelle ou gradin), `torus_y`, `ring_on` (bracelet autour d'un axe), `merge` ;
  - `make(..., split=True)` pour la coupe nette de deux couleurs en x=0 ;
  - `vein()` : fissures et veines projetées sur la surface depuis la caméra ;
  - `decal()` : yeux et marques en polygone projeté ;
  - la caméra `CAP` calée sur la capture ;
  - les rendus Cycles.
- `scripts/compare.py` : la planche de comparaison. Elle assemble référence | rendu | fondu à 50 % | contour rouge du rendu posé sur la référence, ajoute des zooms ×3 par zone et affiche la boîte englobante du rendu. Usage : `python3 compare.py <reference.jpg> <dossier_sortie> '{"tete":[x0,y0,x1,y1], ...}'`, avec les zones en pixels de la capture.

## Procédure

### 1. Lire la capture avant tout

Ouvre `reference.jpg` avec Read, puis fais des recadrages agrandis ×2 ou ×3 (PIL) de chaque zone : tête, torse, chaque bras et chaque main, jambes et pieds. Note pour chaque pièce :

- sa forme réelle : arrondie ou facettée, effilée, en gradins ;
- son nombre de sous-parties (doigts, orteils, marches de crête, anneaux concentriques) ;
- sa couleur par moitié ou par zone ;
- le tracé des veines, de bout en bout.

Mesure les positions en pixels. Avec la hauteur du spec, déduis une échelle m/px, puis x_m = (px − axe) × échelle et z_m = (sol − py) × échelle. Ces mesures donnent les dimensions. Les tailles du spec sont souvent trop grossières.

### 2. Mise en scène bpy

- Commence par `bpy.ops.wm.read_factory_settings(use_empty=True)`, pour éviter le cube, la caméra et la lampe par défaut.
- Crée une collection `monster_NN_slug`.
- Matériaux : un par entrée de `palette` du spec.json, nommé `mat_<id>`, couleur hex convertie de sRGB en linéaire.
  - Finitions : matte en Roughness 0.7, metal en Metallic 0.75 et Roughness 0.3, emissive en Emission de même couleur.
  - Avec la vue « Standard », une Emission de 1.0 affiche exactement la couleur hex. À 2.0, l'orange vire au jaune. Choisis la force qui rend la couleur de la capture et signale l'écart au spec.
- Mets la gestion des couleurs en `view_transform = "Standard"`. AgX délave les couleurs de la palette.
- Appelle `bpy.context.view_layer.update()` avant de parenter (`matrix_parent_inverse = parent.matrix_world.inverted()`) et avant tout calcul de bornes. Sinon `matrix_world` est périmée et le parentage double les décalages.

### 3. Construire en bmesh, pas en boîtes

- **Géométrie** : construis directement en coordonnées monde (le monstre regarde vers −Y, Z en haut, pieds à z=0). Ensuite, `make()` recentre l'origine de chaque objet.
- **Volumes ronds** : sphères basse résolution déformées, ovoïdes, cylindres épais chanfreinés. Garde `block` pour les pièces vraiment cubiques (bottes, orteils, plaques), toujours avec un chanfrein (`bev`, `seg` de 1 à 3).
- **Formes taillées** (masque, crête, griffes, cornes) : `hull()` sur une liste de points mesurés. Une crête « en marches » se fait en blocs empilés avec une encoche d'un seul côté. Ne fais jamais une pile de tranches pleine largeur.
- **Détails** : construis chaque détail visible à sa vraie forme.
  - Doigts : chacun en deux segments, épais et serrés s'il s'agit d'une moufle.
  - Poing : rouleaux de phalanges empilés et pouce.
  - Bracelet : un anneau (`ring_on`), pas une dalle.
  - Œil : gradins concentriques (`annulus_y`), entonnoir, lèvre lumineuse, pupille, attaches.
  - Orteils : séparés.
- **Moitiés de couleur** : pour un volume partagé entre deux couleurs, construis une seule pièce symétrique, puis `make(..., (mat_gauche, mat_droite), split=True)` la coupe en x=0 (`bisect_plane`) et attribue les faces selon le signe de x. La couture est nette et droite. Les pièces d'un seul côté reçoivent directement leur couleur.
- **Ombrage** : `shade_smooth()` puis `set_sharp_from_angle(32°)`. On obtient de grandes faces nettes et des biseaux en dégradé, comme le rendu Roblox des captures. Les veines et les décors restent en plat.
- **Veines et marques** : `vein()` et `decal()` projettent les points depuis la caméra de la capture sur l'objet cible (BVHTree), en sous-segments denses, décollés de la surface de 7 mm.
  - Trace les veines continues : de l'épaule au poignet, de la cuisse à la cheville, avec leurs embranchements.
  - Un message « hors cible » signifie qu'un point tombe à côté de la pièce visée. Corrige ses coordonnées.
- **Pose** : celle de la capture (bras écartés ou fléchis, jambe avancée, etc.). Décale en y les membres qui sont plus près de la caméra.

### 4. Caméra calée sur la capture

Rends `capture.png` à la résolution exacte de `reference.jpg` (portrait 640×950, par exemple), avec un capteur vertical.

- **Champ de vision** : les captures Roblox sont souvent proches de 40° vertical en plan large. Essaie 40, puis vérifie la perspective : les dessus des pieds et des plaques doivent être visibles autant que sur la capture.
- **Hauteur et inclinaison** : l'horizon de la capture (ligne sol/ciel, en pixels) donne l'inclinaison avec `pitch = atan((cy − y_horizon) / f)`, où `f = (H/2) / tan(fov/2)`. Les pixels du haut de la tête et des pieds donnent la distance.
- **Lacet** (`yaw`) : il se lit sur le décalage entre la face avant d'un cylindre et sa silhouette.
- **Ajustement final** : affine avec `shift_x` et `shift_y` jusqu'à ce que la boîte englobante de `compare.py` coïncide à environ 10 px près avec celle de la capture.
- **Fond** : un ciel coloré vu seulement par la caméra (mélange avec Light Path, « Is Camera Ray ») et un sol à damier gris-bleu. Le rendu `capture_alpha.png` se fait avec le sol en shadow catcher et `film_transparent`, pour le contour de silhouette.
- **Vues orthographiques** face, profil, dessus et trois-quarts en 640 px : caméras ortho avec `TRACK_TO` sur le centre des bornes.

### 5. Boucle de correction, jusqu'à l'identité visuelle

À chaque itération :

1. Lance le script avec seulement la vue `capture`, pour aller vite (25 s environ).
2. Lance `compare.py` avec des zones de zoom (tête, œil ou torse, chaque bras, jambes).
3. Regarde `_compare.png` et chaque `_zoom_*.png` avec Read, à côté de la capture.
4. Écris la liste des écarts, du plus visible au plus fin, puis corrige-les tous :
   - silhouette (le contour rouge doit suivre le bord du monstre de la capture) ;
   - proportions ;
   - position de chaque membre ;
   - forme de chaque pièce ;
   - nombre et forme des détails ;
   - couleurs et luminosité (échantillonne des pixels si besoin) ;
   - continuité des veines ;
   - séparation des couleurs.
5. Recommence.

Il faut compter une dizaine d'itérations. Ne t'arrête pas parce que c'est long. Arrête-toi quand la superposition ne montre plus d'écart de forme notable et que les zooms se ressemblent pièce par pièce. Termine par un rendu de toutes les vues et la sauvegarde du .blend.

## Critères de validation (à vérifier avant de rendre)

- [ ] Le contour rouge suit la silhouette de la capture (tête, plaques et ailes, mains, pieds) à 10–15 px près, et la boîte englobante du rendu coïncide.
- [ ] Chaque zone zoomée a les mêmes sous-parties, dans le même nombre et le même ordre (doigts, orteils, gradins, marches, anneaux, bracelets).
- [ ] La séparation des couleurs est nette, au bon endroit, et les couleurs affichées sont proches de la capture.
- [ ] Les veines et les décors lumineux sont continus, aux mêmes endroits, et ont la bonne couleur.
- [ ] Les pieds sont à z=0, le monstre regarde vers −Y, les noms d'objets sont explicites et la hiérarchie est parentée (après `view_layer.update()`).
- [ ] Les quatre vues 640 px, `capture.png`, `_compare.png` et le .blend sont dans le dossier du monstre. Le dossier de la fiche n'est pas modifié.

## Rapport final (court, en français)

Donne :

- ce qui a été construit ;
- les chemins absolus des rendus, du .blend et du script ;
- le nombre d'objets et de triangles ;
- le nombre d'itérations et le temps passé ;
- les écarts restants, honnêtement : si le rendu n'est pas encore identique à la capture, dis où et pourquoi.
