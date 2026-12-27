# 67 · YACK CARAVANIER
**Montagne / marchand** · Rare · cible 5800 tris · hauteur ≈ 7 studs

## Concept
Yack laineux surchargé de ballots et cloches.
**Détail signature :** Cloches dorées.

## Palette
- C1 `#5B4033`
- C2 `#9A7158`
- C3 `#E9DCC3`
- C4 `#C0392B`
- C5 `#2E86AB`
- C6 `#E0A93B`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris |
|---|---|---|---|---|---|---|
| Corps | 1 | 3.4x3x4.6 | 0,3,0 | laine en franges | C1, C2 | 1620 |
| Tête | 1 | 2x2x2 | 0,3.4,-3 | frange | C1, C3 | 810 |
| Cornes | 2 | 2x1.4x0.5 | ±1.6,4.6,-2.8 | en lyre | C3 | 700 |
| Pattes | 4 | 1x1.8x1 | ±1.3,0.9,0 | sabots | C1 | 930 |
| Ballots | 4 | 1.8x1.4x1.8 | 0,5.3,0.6 | sanglés | C4, C5 | 1160 |
| Cloches | 3 | 0.6x0.7x0.6 | 0,1.9,-2.6 | collier | C6 | 350 |
| Lanterne | 1 | 0.6x1x0.6 | 1.8,4.2,1.8 | balancée | C6, C4 | 230 |

## Vues
- **Arrière :** Ballots et tapis.
- **Dessus :** Rectangle chargé.

## Poses et animations
- **Repos / déplacement :** Marche.
- **Attaque :** Charge.
- **Spéciale :** Lancer de sacs.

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
