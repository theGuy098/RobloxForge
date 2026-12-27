# 58 · CHAUVE-GLACE
**Grotte gelée / volant** · Commun · cible 3600 tris · hauteur ≈ 4 studs

## Concept
Petite chauve-souris à ailes de givre.
**Détail signature :** Membranes translucides.

## Palette
- C1 `#3B5F8A`
- C2 `#8FC7EB`
- C3 `#E8F8FF`
- C4 `#FF7FA0`
- C5 `#1D2B45`
- C6 `#B7FFF5`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris |
|---|---|---|---|---|---|---|
| Corps | 1 | 1.8x2x1.6 | 0,3,0 | fourrure | C1, C3 | 1090 |
| Oreilles | 2 | 0.6x1.4x0.3 | ±0.7,4.6,0 | pointues | C1, C4 | 430 |
| Ailes | 2 | 3x2x0.2 | ±2.4,3.4,0.2 | 3 doigts | C2, C6 | 1150 |
| Yeux | 2 | 0.5x0.6x0.3 | ±0.4,3.3,-0.8 | grands | C5, C3 | 360 |
| Crocs | 2 | 0.2x0.5x0.2 | ±0.3,2.5,-0.8 | blancs | C3 | 140 |
| Pattes | 2 | 0.3x0.8x0.4 | ±0.4,1.7,0 | griffes | C5 | 290 |
| Cristaux | 3 | 0.4x1x0.4 | 0,4.2,0.6 | dos | C6 | 140 |

## Vues
- **Arrière :** Cristaux.
- **Dessus :** Envergure fine.

## Poses et animations
- **Repos / déplacement :** Vol.
- **Attaque :** Morsure.
- **Spéciale :** Cri glacial.

## Règles de production
- Style : low-poly stylisé « mobile RPG », facettes nettes (flat shading), arêtes biseautées, silhouette lisible de loin, pièces superposées et liserés contrastés. Aucun cube ou sphère brut.
- Livrable : un script Blender Python (bpy) qui construit le modèle, pièce par pièce, puis exporte un FBX.
- Unités : 1 unité = 1 stud. Positions = centre de la pièce (x, y, z), x = droite du monstre, y = haut, l’AVANT est -Z (convention Roblox). Dans Blender (Z en haut) : (x, z, y), avant = +Y ; régler l’export pour garder l’avant en -Z et l’échelle dans Roblox. « ±x » = paire en miroir. Pour les pièces multiples à x = 0, les répartir de façon cohérente autour de ce point.
- Les positions sont un guide : ajuster pour que les pièces s’emboîtent sans trou ni traversée visible.
- Couleurs : une petite texture palette partagée (6 cases) et des UV posés sur les cases. Les éléments lumineux sont des objets séparés (matériau Neon dans Roblox).
- Animation : chaque pièce mobile est un objet séparé, pivot placé à l’articulation, nommé en clair (ex. Bras_G), prêt pour des Motor6D.
- Fiche : le texte fait foi pour les formes et les détails.
- Limite : moins de 20 000 triangles par mesh. Appliquer les transformations, normales vers l’extérieur.
- Contrôle : rendre face, gauche, arrière, dessus et 3/4, comparer à la fiche, corriger, et donner le nombre réel de triangles.
