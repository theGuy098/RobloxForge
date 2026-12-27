# 56 · TRONC GRINCHEUX
**Forêt / souche** · Commun · cible 3900 tris · hauteur ≈ 5 studs

## Concept
Souche à racines-pieds, hache plantée.
**Détail signature :** Anneaux sur le dessus.

## Palette
- C1 `#7A5334`
- C2 `#C49A6C`
- C3 `#4E8B3A`
- C4 `#8E939C`
- C5 `#E24A33`
- C6 `#FFD55A`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris |
|---|---|---|---|---|---|---|
| Souche | 1 | 3x3x3 | 0,2.2,0 | écorce en lames | C1, C2 | 1320 |
| Yeux | 2 | 0.7x0.6x0.3 | ±0.7,2.8,-1.5 | orange | C5, C6 | 390 |
| Bouche | 1 | 1.6x0.6x0.3 | 0,1.8,-1.5 | échardes | C2 | 310 |
| Racines | 4 | 0.8x1x2 | ±1.4,0.5,0 | noueuses | C1 | 780 |
| Bras | 2 | 0.5x2x0.5 | ±2,2.4,0 | branches | C1, C3 | 550 |
| Hache | 1 | 1.8x2.4x0.4 | 0.8,4.6,0 | rouillée | C4, C1 | 550 |

## Vues
- **Arrière :** Champignons.
- **Dessus :** Cercles de croissance.

## Poses et animations
- **Repos / déplacement :** Traînement.
- **Attaque :** Fouet.
- **Spéciale :** Roulade.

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
