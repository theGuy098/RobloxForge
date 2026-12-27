# 52 · ARMURE VIDE
**Château / spectre** · Élite · cible 6000 tris · hauteur ≈ 8 studs

## Concept
Armure flottante sans corps, flamme à l’intérieur.
**Détail signature :** Pièces disjointes.

## Palette
- C1 `#7D8594`
- C2 `#454C5C`
- C3 `#B28D42`
- C4 `#48E0FF`
- C5 `#7A2436`
- C6 `#20232B`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris |
|---|---|---|---|---|---|---|
| Plastron | 1 | 2.8x2.8x2 | 0,4.6,0 | cannelé | C1, C3 | 1320 |
| Heaume | 1 | 1.6x1.8x1.8 | 0,7,0 | plumet | C2, C5 | 840 |
| Flamme | 1 | 1x2x1 | 0,6,0 | âme | C4 | 600 |
| Gantelets | 2 | 1.2x1.6x1.2 | ±2.6,4,-0.4 | détachés | C1, C2 | 960 |
| Solerets | 2 | 1x2x1.6 | ±0.8,1.4,0 | détachés | C2 | 720 |
| Bouclier | 1 | 2.4x3x0.4 | -3,4,-1 | blason abstrait | C5, C3 | 840 |
| Épée | 1 | 0.8x6x0.3 | 3,4,-1 | ébréchée | C1, C3 | 720 |

## Vues
- **Arrière :** Cape déchirée.
- **Dessus :** Épaules larges, bouclier.

## Poses et animations
- **Repos / déplacement :** Pas flottant.
- **Attaque :** Taille.
- **Spéciale :** Cri.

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
