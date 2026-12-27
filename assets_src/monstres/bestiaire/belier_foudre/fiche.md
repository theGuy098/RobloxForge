# 10 · BÉLIER FOUDRE
**Orage / mythologie nordique** · Élite · cible 6900 tris · hauteur ≈ 8 studs

## Concept
Bélier cabré sur nuage, cornes spirales démesurées.
**Détail signature :** Arcs électriques en géométrie zigzag Neon entre les cornes.

## Palette
- C1 `#EDEFF5`
- C2 `#7D8BB5`
- C3 `#26335C`
- C4 `#FFD93B`
- C5 `#6FD8FF`
- C6 `#B68A45`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Corps | 1 | 3.6x3x4 | 0,4.4,0.3 | toison en boules facettées | C1, C2 | 1380 |
| Tête | 1 | 1.8x2.2x2 | 0,6,-2.2 | chanfrein renforcé, rune frontale | C3, C6, C5 | 830 |
| Cornes | 2 | 2.4x3x2.4 | ±1.9,6.6,-1.6 | spirales d’un tour et demi, anneaux | C6, C4 | 1520 |
| Pattes | 4 | 0.9x2.8x1 | ±1.3,2,0.3 | sabots fendus dorés | C3, C6 | 1100 |
| Manteau | 1 | 4x0.6x3 | 0,6,0.6 | tapis de selle à franges et runes | C3, C4 | 690 |
| Nuage | 1 | 6x1.4x6 | 0,0.7,0 | amas de sphères basses | C1, C2 | 970 |
| Éclairs | 4 | 0.2x1.8x0.6 | 0,7.8,-1.6 | zigzags extrudés | C5, C4 | 410 |

## Vues
- **Face :** bélier cabré sur nuage, cornes spirales démesurées.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Manteau runique et queue en éclair.
- **Dessus :** Deux spirales symétriques encadrant le corps.

## Poses et animations
- **Repos / déplacement :** Sauts sur nuages.
- **Attaque :** Coup de tête tonnant.
- **Spéciale :** Appel de la foudre.

## Règles de production
- Style : low-poly stylisé « mobile RPG », facettes nettes (flat shading), arêtes biseautées, silhouette lisible de loin, pièces superposées et liserés contrastés. Aucun cube ou sphère brut.
- Livrable : un script Blender Python (bpy) qui construit le modèle, pièce par pièce, puis exporte un FBX.
- Unités : 1 unité = 1 stud. Positions = centre de la pièce (x, y, z), x = droite du monstre, y = haut, l’AVANT est -Z (convention Roblox). Dans Blender (Z en haut) : (x, z, y), avant = +Y ; régler l’export pour garder l’avant en -Z et l’échelle dans Roblox. « ±x » = paire en miroir. Pour les pièces multiples à x = 0, les répartir de façon cohérente autour de ce point.
- Les positions sont un guide : ajuster pour que les pièces s’emboîtent sans trou ni traversée visible.
- Couleurs : une petite texture palette partagée (6 cases) et des UV posés sur les cases. Les éléments lumineux sont des objets séparés (matériau Neon dans Roblox).
- Animation : chaque pièce mobile est un objet séparé, pivot placé à l’articulation, nommé en clair (ex. Bras_G), prêt pour des Motor6D.
- Limite : moins de 20 000 triangles par mesh. Appliquer les transformations, normales vers l’extérieur.
- Contrôle : rendre face, gauche, arrière, dessus et 3/4, comparer à la fiche, corriger, et donner le nombre réel de triangles.
