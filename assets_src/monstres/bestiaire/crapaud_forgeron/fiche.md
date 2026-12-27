# 65 · CRAPAUD BÛCHERON DE LAVE
**Forge naine / hybride** · Commun · cible 4400 tris · hauteur ≈ 5 studs

## Concept
Salamandre trapue en tablier avec pince de forgeron.
**Détail signature :** Ventre Neon.

## Palette
- C1 `#C8361F`
- C2 `#FF8A2A`
- C3 `#FFD45A`
- C4 `#4A3A33`
- C5 `#8D949E`
- C6 `#241A18`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris |
|---|---|---|---|---|---|---|
| Corps | 1 | 2.6x2.6x2.4 | 0,2.2,0 | ventre lumineux | C1, C3 | 1230 |
| Tête | 1 | 2.6x1.6x2 | 0,4,-0.4 | large | C1, C2 | 790 |
| Tablier | 1 | 2x2x0.3 | 0,1.8,-1.3 | cuir | C4 | 350 |
| Bras | 2 | 0.7x1.8x0.7 | ±1.7,2.4,-0.3 | courts | C1 | 530 |
| Pince | 1 | 0.8x3x0.6 | 2.3,2,-1.2 | fer | C5, C6 | 440 |
| Queue | 1 | 0.9x0.9x3 | 0,1,2.4 | flamme au bout | C1, C2 | 620 |
| Crête | 5 | 0.5x1x0.5 | 0,4.9,0.4 | flammes | C2, C3 | 440 |

## Vues
- **Arrière :** Crête de flammes.
- **Dessus :** Forme en goutte.

## Poses et animations
- **Repos / déplacement :** Dandinement.
- **Attaque :** Pince.
- **Spéciale :** Crachat.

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
