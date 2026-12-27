# 57 · SABLIER ERRANT
**Temps / artefact** · Élite · cible 5200 tris · hauteur ≈ 6 studs

## Concept
Sablier flottant à bras de sable.
**Détail signature :** Sable en particules.

## Palette
- C1 `#B5873C`
- C2 `#5B3A1E`
- C3 `#F2D58A`
- C4 `#8FE3F0`
- C5 `#6A4C93`
- C6 `#FFF4D6`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris |
|---|---|---|---|---|---|---|
| Bulbe haut | 1 | 2.2x2x2.2 | 0,4.8,0 | verre | C4, C3 | 830 |
| Bulbe bas | 1 | 2.2x2x2.2 | 0,2.4,0 | sable | C4, C3 | 830 |
| Plateaux | 2 | 3x0.6x3 | 0,6,0 | sculptés | C1, C2 | 940 |
| Colonnes | 4 | 0.3x4x0.3 | ±1.3,3.6,0 | torsadées | C1 | 830 |
| Œil | 1 | 0.9x0.9x0.5 | 0,3.6,-1.1 | serti | C5, C6 | 520 |
| Bras | 2 | 0.8x2.6x0.8 | ±2.4,3.4,0 | flux de sable | C3 | 830 |
| Engrenage | 1 | 2x2x0.3 | 0,3.6,1.6 | dents | C1 | 420 |

## Vues
- **Arrière :** Engrenage.
- **Dessus :** Hexagone.

## Poses et animations
- **Repos / déplacement :** Rotation.
- **Attaque :** Jet de sable.
- **Spéciale :** Retour arrière.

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
