# 49 · LUCIOLE LANTERNIER
**Marais nocturne / insecte** · Commun · cible 4000 tris · hauteur ≈ 5 studs

## Concept
Insecte porteur d’un gros abdomen-lanterne.
**Détail signature :** Abdomen Neon en cage.

## Palette
- C1 `#2D3A2E`
- C2 `#5C7A3A`
- C3 `#E8FF6A`
- C4 `#9ADBE8`
- C5 `#B07A3A`
- C6 `#1B1B1F`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris |
|---|---|---|---|---|---|---|
| Thorax | 1 | 1.6x1.6x1.6 | 0,3,-0.2 | carapace | C1, C2 | 640 |
| Tête | 1 | 1.4x1.3x1.3 | 0,4,-1.1 | gros yeux | C1, C4 | 640 |
| Lanterne | 1 | 2.4x2.6x2.4 | 0,2,1.4 | cage de laiton | C3, C5 | 960 |
| Ailes | 2 | 3x1.6x0.1 | ±2,4.2,0.3 | nervurées | C4 | 640 |
| Pattes | 6 | 0.3x1.6x0.8 | ±1,1.8,-0.4 | fines | C6 | 720 |
| Antennes | 2 | 0.2x1.4x0.2 | ±0.5,5,-1.2 | à billes | C5 | 400 |

## Vues
- **Arrière :** Ailes translucides.
- **Dessus :** Croix d’ailes.

## Poses et animations
- **Repos / déplacement :** Vol zigzag.
- **Attaque :** Piqûre.
- **Spéciale :** Flash.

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
