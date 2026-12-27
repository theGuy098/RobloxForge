# 55 · CERF LUNAIRE
**Nuit d’hiver / esprit** · Légendaire · cible 6500 tris · hauteur ≈ 8 studs

## Concept
Cerf élancé, ramure en croissants, lanternes d’argent.
**Détail signature :** Bois Neon.

## Palette
- C1 `#24325F`
- C2 `#6D83C9`
- C3 `#DCE8FF`
- C4 `#9FF5FF`
- C5 `#C7B8FF`
- C6 `#F5D77A`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris |
|---|---|---|---|---|---|---|
| Corps | 1 | 2x2.4x3.6 | 0,4,0 | pelage constellé | C1, C2 | 1430 |
| Encolure | 1 | 1x2.4x1.2 | 0,5.6,-1.6 | fine | C2, C3 | 650 |
| Tête | 1 | 1.2x1.2x2 | 0,7,-2.2 | museau | C1, C3 | 780 |
| Bois | 2 | 3x3x0.4 | ±1.4,9,-1.8 | croissants ramifiés | C4, C6 | 1560 |
| Pattes | 4 | 0.6x3.2x0.6 | ±0.8,1.6,0 | sabots argent | C1, C3 | 1300 |
| Queue | 1 | 0.8x1x1.6 | 0,4.4,2.4 | panache | C3, C5 | 390 |
| Lanternes | 3 | 0.5x0.8x0.5 | 0,6.4,-0.5 | suspendues | C6, C4 | 390 |

## Vues
- **Arrière :** Crinière étoilée.
- **Dessus :** Ramure en disque.

## Poses et animations
- **Repos / déplacement :** Pas léger.
- **Attaque :** Ruade.
- **Spéciale :** Clair de lune.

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
