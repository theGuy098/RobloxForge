# 54 · BERNARD CANON
**Pirates / bernard-l’ermite** · Rare · cible 5400 tris · hauteur ≈ 5 studs

## Concept
Crustacé logé dans un canon sur roues.
**Détail signature :** Mèche allumée.

## Palette
- C1 `#D9603B`
- C2 `#F2A26B`
- C3 `#3A3F47`
- C4 `#8A5A34`
- C5 `#E8C558`
- C6 `#EFE6D2`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris |
|---|---|---|---|---|---|---|
| Canon | 1 | 2.6x2.6x5 | 0,2.8,0.8 | cerclé | C3, C5 | 1510 |
| Roues | 2 | 0.6x2.4x2.4 | ±1.8,1.4,1 | rayons | C4, C5 | 760 |
| Tête | 1 | 1.8x1.4x1.6 | 0,2,-2 | yeux sur tiges | C1, C2 | 860 |
| Pinces | 2 | 1.6x1.4x1.8 | ±2,1.6,-2.4 | asymétriques | C1, C2 | 970 |
| Pattes | 4 | 0.4x1.4x1.6 | ±1.6,0.7,-1 | pointues | C1 | 760 |
| Boulets | 3 | 0.9x0.9x0.9 | 0,4.4,1.6 | empilés | C3 | 540 |

## Vues
- **Arrière :** Boulets arrimés.
- **Dessus :** Tube long.

## Poses et animations
- **Repos / déplacement :** Pas latéral.
- **Attaque :** Tir.
- **Spéciale :** Repli.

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
