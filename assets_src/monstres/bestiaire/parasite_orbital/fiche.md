# 30 · PARASITE ORBITAL
**Science-fiction / astronaute infecté** · Légendaire · cible 7900 tris · hauteur ≈ 9 studs

## Concept
Combinaison vide flottante envahie par un organisme à pattes.
**Détail signature :** Visière fêlée avec un œil unique Neon.

## Palette
- C1 `#E9ECF2`
- C2 `#9AA3B5`
- C3 `#FF7A1A`
- C4 `#6B1FA8`
- C5 `#B6FF3B`
- C6 `#20222C`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Torse | 1 | 2.8x3x2 | 0,4.8,0 | combinaison, console de poitrine | C1, C2, C3 | 1270 |
| Casque | 1 | 2.4x2.4x2.4 | 0,7.2,-0.2 | visière brisée | C1, C6 | 1110 |
| Œil | 1 | 1.1x1.1x0.6 | 0,7.2,-1.2 | iris fendu | C5, C4 | 630 |
| Bras humain | 1 | 1x3x1 | -2,4.6,0 | manche à joints | C1, C2, C3 | 550 |
| Bras mutant | 1 | 1.8x4x1.8 | 2.3,4,-0.4 | masse violette, pince à 3 branches | C4, C5 | 1030 |
| Jambes | 2 | 1.1x2.8x1.3 | ±0.8,1.8,0 | pendantes, bottes | C1, C2 | 790 |
| Module dorsal | 1 | 2.4x2.6x1.2 | 0,5,1.6 | plaques arrachées | C2, C6 | 630 |
| Pattes parasites | 4 | 0.6x4x3 | ±2.6,6,1.8 | 3 segments, griffes | C4, C6 | 1420 |
| Câble | 1 | 0.4x4x2 | 0,3,3 | ombilical sectionné | C3, C6 | 470 |

## Vues
- **Face :** combinaison vide flottante envahie par un organisme à pattes.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Module dorsal éventré d’où sortent 4 pattes.
- **Dessus :** Les 4 pattes parasites en X.

## Poses et animations
- **Repos / déplacement :** Dérive zéro-G.
- **Attaque :** Harpon organique.
- **Spéciale :** Spores.

## Règles de production
- Style : low-poly stylisé « mobile RPG », facettes nettes (flat shading), arêtes biseautées, silhouette lisible de loin, pièces superposées et liserés contrastés. Aucun cube ou sphère brut.
- Livrable : un script Blender Python (bpy) qui construit le modèle, pièce par pièce, puis exporte un FBX.
- Unités : 1 unité = 1 stud. Positions = centre de la pièce (x, y, z), x = droite du monstre, y = haut, l’AVANT est -Z (convention Roblox). Dans Blender (Z en haut) : (x, z, y), avant = +Y ; régler l’export pour garder l’avant en -Z et l’échelle dans Roblox. « ±x » = paire en miroir. Pour les pièces multiples à x = 0, les répartir de façon cohérente autour de ce point.
- Les positions sont un guide : ajuster pour que les pièces s’emboîtent sans trou ni traversée visible.
- Couleurs : une petite texture palette partagée (6 cases) et des UV posés sur les cases. Les éléments lumineux sont des objets séparés (matériau Neon dans Roblox).
- Animation : chaque pièce mobile est un objet séparé, pivot placé à l’articulation, nommé en clair (ex. Bras_G), prêt pour des Motor6D.
- Limite : moins de 20 000 triangles par mesh. Appliquer les transformations, normales vers l’extérieur.
- Contrôle : rendre face, gauche, arrière, dessus et 3/4, comparer à la fiche, corriger, et donner le nombre réel de triangles.
