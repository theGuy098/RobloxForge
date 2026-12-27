# 48 · RAIE DES DUNES
**Désert / glisseur** · Rare · cible 5000 tris · hauteur ≈ 4 studs

## Concept
Raie plate volant au ras du sable, queue à dard.
**Détail signature :** Cristaux dorsaux.

## Palette
- C1 `#D9A55B`
- C2 `#B9733C`
- C3 `#F2DDB0`
- C4 `#3D8B8B`
- C5 `#7A2E2E`
- C6 `#FFD166`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris |
|---|---|---|---|---|---|---|
| Corps | 1 | 3x1.2x4 | 0,2.5,0 | ventre clair | C1, C3 | 1100 |
| Ailes | 2 | 4x0.3x3.4 | ±3.2,2.5,0 | bords ondulés | C1, C2 | 1500 |
| Queue | 1 | 0.6x0.6x5 | 0,2.5,4 | effilée | C2, C5 | 800 |
| Dard | 1 | 0.5x1.4x0.5 | 0,3,6.4 | crochet | C5, C6 | 400 |
| Cornes | 2 | 0.5x0.5x1.4 | ±0.9,2.5,-2.4 | céphaliques | C2 | 400 |
| Yeux | 2 | 0.5x0.5x0.4 | ±1.1,3,-1.6 | ambre | C6 | 300 |
| Cristaux | 5 | 0.4x0.9x0.4 | 0,3.4,0.6 | arête | C4 | 500 |

## Vues
- **Arrière :** Motifs en chevrons.
- **Dessus :** Grand losange.

## Poses et animations
- **Repos / déplacement :** Planage.
- **Attaque :** Dard.
- **Spéciale :** Plongée.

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
