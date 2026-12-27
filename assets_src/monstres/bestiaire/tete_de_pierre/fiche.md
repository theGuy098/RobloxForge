# 50 · MOAI GROGNON
**Île ancienne / pierre** · Élite · cible 5600 tris · hauteur ≈ 7 studs

## Concept
Tête de pierre géante à petits bras, palmier sur le crâne.
**Détail signature :** Yeux Neon sous l’arcade.

## Palette
- C1 `#8C8F8A`
- C2 `#6B6F6A`
- C3 `#4F8A3C`
- C4 `#B08150`
- C5 `#FF7B39`
- C6 `#5FD3C6`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris |
|---|---|---|---|---|---|---|
| Tête | 1 | 3.6x5x3 | 0,3.6,0 | visage taillé | C1, C2 | 1900 |
| Nez | 1 | 1x2.2x1 | 0,3.8,-1.8 | long | C2 | 560 |
| Arcade | 1 | 3.8x0.8x1 | 0,5.2,-1.4 | saillante | C2 | 450 |
| Bras | 2 | 0.8x2x0.8 | ±2.3,2.6,0 | moignons | C1 | 780 |
| Pieds | 2 | 1.4x1x1.8 | ±1,0.5,-0.2 | blocs | C2 | 560 |
| Palmier | 5 | 0.8x2.4x0.3 | 0,7,0 | feuilles | C3, C4 | 900 |
| Colliers | 1 | 3.8x0.5x3.2 | 0,1.4,0 | coquillages | C5, C6 | 450 |

## Vues
- **Arrière :** Glyphes.
- **Dessus :** Bloc allongé et palmes.

## Poses et animations
- **Repos / déplacement :** Dandinement.
- **Attaque :** Coup de tête.
- **Spéciale :** Rayon.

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
garder le sérieux d'une statue oubliée
