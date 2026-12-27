# 46 · TAUPE MINEUSE
**Mine / fouisseur** · Commun · cible 4200 tris · hauteur ≈ 5 studs

## Concept
Boule trapue, pelles en guise de mains, casque-lampe.
**Détail signature :** Lampe Neon.

## Palette
- C1 `#6B4C3B`
- C2 `#A87C5F`
- C3 `#F2B134`
- C4 `#5A6270`
- C5 `#FFE66D`
- C6 `#E58F8F`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris |
|---|---|---|---|---|---|---|
| Corps | 1 | 3x3x2.8 | 0,2,0 | pelage facetté | C1, C2 | 1000 |
| Casque | 1 | 2.2x1.2x2.2 | 0,4,-0.2 | à rebord | C3, C4 | 590 |
| Lampe | 1 | 0.7x0.7x0.5 | 0,4.3,-1.3 | globe | C5 | 340 |
| Museau | 1 | 1x0.8x1 | 0,2.6,-1.7 | nez rose | C6, C2 | 420 |
| Pelles | 2 | 1.6x1.8x0.6 | ±2.1,1.4,-0.8 | griffes métal | C4 | 840 |
| Pieds | 2 | 1x0.6x1.4 | ±0.8,0.3,-0.3 | courts | C6 | 340 |
| Sac | 1 | 2x2x1.4 | 0,2.4,1.8 | gemmes dépassant | C1, C3 | 670 |

## Vues
- **Arrière :** Sac de minerai.
- **Dessus :** Casque rond.

## Poses et animations
- **Repos / déplacement :** Trot.
- **Attaque :** Coup de pelle.
- **Spéciale :** Tunnel.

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
casque à bougie ou lampe à huile, pas de lampe électrique
