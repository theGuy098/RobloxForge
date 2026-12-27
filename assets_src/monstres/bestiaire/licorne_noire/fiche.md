# 70 · LICORNE DES SUCRES NOIRS
**Féerie sombre / équidé** · Légendaire · cible 6400 tris · hauteur ≈ 8 studs

## Concept
Licorne noire à crinière de flammes roses.
**Détail signature :** Corne Neon.

## Palette
- C1 `#1C1528`
- C2 `#43305C`
- C3 `#FF4FA3`
- C4 `#8AF7FF`
- C5 `#E9D8FF`
- C6 `#F2C14E`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris |
|---|---|---|---|---|---|---|
| Corps | 1 | 2x2.4x3.8 | 0,4,0 | selle brisée | C1, C2 | 1530 |
| Encolure | 1 | 1x2.6x1.4 | 0,5.8,-1.7 | arquée | C1, C2 | 770 |
| Tête | 1 | 1.2x1.4x2.2 | 0,7.2,-2.4 | naseaux | C1, C5 | 770 |
| Corne | 1 | 0.4x2.6x0.4 | 0,9,-2.8 | spirale | C4, C6 | 510 |
| Pattes | 4 | 0.6x3x0.6 | ±0.8,1.5,0 | fanons flammes | C1, C3 | 1410 |
| Crinière | 8 | 0.6x2x0.3 | 0,6.6,-0.6 | mèches | C3, C5 | 900 |
| Queue | 1 | 0.8x3x2 | 0,3.4,2.8 | flamme | C3, C2 | 510 |

## Vues
- **Arrière :** Crinière longue.
- **Dessus :** Silhouette fine.

## Poses et animations
- **Repos / déplacement :** Galop.
- **Attaque :** Estoc.
- **Spéciale :** Arc maudit.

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

## Consigne du tri
tirer vers la légende sombre : corne d'os et braises roses, aucune sucrerie
