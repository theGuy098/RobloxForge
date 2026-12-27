# 61 · GARDIEN JADE
**Temple d’Asie / lion de pierre** · Élite · cible 6300 tris · hauteur ≈ 6 studs

## Concept
Lion-gardien assis, crinière en volutes, boule sacrée.
**Détail signature :** Boule d’or.

## Palette
- C1 `#2E9E78`
- C2 `#8FD8B5`
- C3 `#E5B847`
- C4 `#B5323A`
- C5 `#F3ECD8`
- C6 `#174D3E`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris |
|---|---|---|---|---|---|---|
| Corps | 1 | 2.6x2.8x2.8 | 0,2.4,0.4 | poitrail | C1, C2 | 1270 |
| Tête | 1 | 2.6x2.4x2.2 | 0,4.6,-0.8 | gueule ouverte | C1, C4, C5 | 1260 |
| Crinière | 12 | 0.9x0.9x0.9 | 0,4.8,0 | boucles | C6, C1 | 1260 |
| Pattes | 4 | 0.9x2x1.2 | ±1.2,1,-0.4 | griffes | C1, C3 | 1130 |
| Sphère | 1 | 1.4x1.4x1.4 | 1.4,0.8,-2 | ajourée | C3 | 630 |
| Queue | 1 | 0.8x2.6x1 | 0,3,2.2 | flamme | C2, C3 | 500 |
| Collier | 1 | 2.8x0.5x2.4 | 0,3.4,-0.4 | grelot | C4, C3 | 250 |

## Vues
- **Arrière :** Queue en flamme.
- **Dessus :** Crinière ronde.

## Poses et animations
- **Repos / déplacement :** Bond.
- **Attaque :** Griffe.
- **Spéciale :** Rugissement.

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
