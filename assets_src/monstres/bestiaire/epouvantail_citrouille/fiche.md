# 26 · ÉPOUVANTAIL CITROUILLE
**Halloween / champs hantés** · Commun · cible 4700 tris · hauteur ≈ 8 studs

## Concept
Grand épouvantail dégingandé, tête-citrouille, faux.
**Détail signature :** Intérieur de la citrouille en Neon.

## Palette
- C1 `#E8761F`
- C2 `#5A7D2A`
- C3 `#8C6A43`
- C4 `#D9B65C`
- C5 `#4B2E5E`
- C6 `#FFE55C`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Tête | 1 | 2.6x2.3x2.4 | 0,6,0 | citrouille à 12 côtes, sourire découpé | C1, C6 | 940 |
| Chapeau | 1 | 3x2x3 | 0,7.6,0.1 | pointe cassée, pièce cousue | C5, C3 | 560 |
| Torse | 1 | 2x2.2x1.2 | 0,3.9,0 | chemise rapiécée, corde | C3, C5 | 560 |
| Paille | 20 | 0.15x0.9x0.15 | 0,4,0 | aux poignets, col, chevilles | C4 | 470 |
| Bras | 2 | 0.5x3.4x0.5 | ±2,4.4,0 | branches, doigts-brindilles | C3 | 660 |
| Jambes | 2 | 0.6x2.8x0.6 | ±0.6,1.4,0 | poteaux, pantalon déchiré | C3, C5 | 470 |
| Faux | 1 | 3x7x0.4 | 2.8,3.8,-0.6 | manche noueux, lame courbe | C3, C4 | 660 |
| Corbeau | 1 | 0.9x0.9x1.4 | -1.6,5.3,0 | perché sur l’épaule | C5, C6 | 380 |

## Vues
- **Face :** grand épouvantail dégingandé, tête-citrouille, faux.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Cape rapiécée et corbeau perché.
- **Dessus :** Grand chapeau pointu et faux en travers.

## Poses et animations
- **Repos / déplacement :** Pas désarticulé.
- **Attaque :** Fauchage.
- **Spéciale :** Nuée de corbeaux.

## Règles de production
- Style : low-poly stylisé « mobile RPG », facettes nettes (flat shading), arêtes biseautées, silhouette lisible de loin, pièces superposées et liserés contrastés. Aucun cube ou sphère brut.
- Livrable : un script Blender Python (bpy) qui construit le modèle, pièce par pièce, puis exporte un FBX.
- Unités : 1 unité = 1 stud. Positions = centre de la pièce (x, y, z), x = droite du monstre, y = haut, l’AVANT est -Z (convention Roblox). Dans Blender (Z en haut) : (x, z, y), avant = +Y ; régler l’export pour garder l’avant en -Z et l’échelle dans Roblox. « ±x » = paire en miroir. Pour les pièces multiples à x = 0, les répartir de façon cohérente autour de ce point.
- Les positions sont un guide : ajuster pour que les pièces s’emboîtent sans trou ni traversée visible.
- Couleurs : une petite texture palette partagée (6 cases) et des UV posés sur les cases. Les éléments lumineux sont des objets séparés (matériau Neon dans Roblox).
- Animation : chaque pièce mobile est un objet séparé, pivot placé à l’articulation, nommé en clair (ex. Bras_G), prêt pour des Motor6D.
- Limite : moins de 20 000 triangles par mesh. Appliquer les transformations, normales vers l’extérieur.
- Contrôle : rendre face, gauche, arrière, dessus et 3/4, comparer à la fiche, corriger, et donner le nombre réel de triangles.

## Consigne du tri
Halloween adouci : une courge de fin de moisson, pas une décoration de fête
