# 24 · MÉDUSE DU NÉANT
**Vide cosmique / horreur élégante** · Légendaire · cible 7400 tris · hauteur ≈ 10 studs

## Concept
Cloche flottante avec iris central, longs rubans, fragments en orbite.
**Détail signature :** Noyau noir entouré d’un anneau Neon.

## Palette
- C1 `#0B0716`
- C2 `#2D1459`
- C3 `#8B3DFF`
- C4 `#FF4FD8`
- C5 `#D8C9FF`
- C6 `#38FFE0`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Cloche | 1 | 5x3x5 | 0,7.5,0 | dôme à 8 pans, bord festonné | C1, C2, C3 | 1620 |
| Iris | 1 | 2x2x0.8 | 0,7.2,-2.4 | sphère noire, anneaux concentriques | C1, C4, C6 | 890 |
| Petits yeux | 6 | 0.5x0.5x0.3 | 0,7,0 | autour de la cloche | C6 | 440 |
| Couronne | 8 | 0.4x1.8x0.4 | 0,9.4,0 | échardes flottantes | C5, C3 | 740 |
| Rubans | 6 | 0.8x6x0.15 | 0,3.6,0 | ondulés, dégradé violet-rose | C3, C4 | 1780 |
| Filaments | 10 | 0.2x5x0.2 | 0,4,0 | fins avec perles lumineuses | C5, C6 | 1040 |
| Fragments | 7 | 0.8x1x0.8 | ±4,6,0 | rochers en orbite | C2, C1 | 890 |

## Vues
- **Face :** cloche flottante avec iris central, longs rubans, fragments en orbite.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Second anneau d’yeux plus petits.
- **Dessus :** Disque à 8 lobes.

## Poses et animations
- **Repos / déplacement :** Pulsation.
- **Attaque :** Regard-rayon.
- **Spéciale :** Effondrement gravitationnel.

## Règles de production
- Style : low-poly stylisé « mobile RPG », facettes nettes (flat shading), arêtes biseautées, silhouette lisible de loin, pièces superposées et liserés contrastés. Aucun cube ou sphère brut.
- Livrable : un script Blender Python (bpy) qui construit le modèle, pièce par pièce, puis exporte un FBX.
- Unités : 1 unité = 1 stud. Positions = centre de la pièce (x, y, z), x = droite du monstre, y = haut, l’AVANT est -Z (convention Roblox). Dans Blender (Z en haut) : (x, z, y), avant = +Y ; régler l’export pour garder l’avant en -Z et l’échelle dans Roblox. « ±x » = paire en miroir. Pour les pièces multiples à x = 0, les répartir de façon cohérente autour de ce point.
- Les positions sont un guide : ajuster pour que les pièces s’emboîtent sans trou ni traversée visible.
- Couleurs : une petite texture palette partagée (6 cases) et des UV posés sur les cases. Les éléments lumineux sont des objets séparés (matériau Neon dans Roblox).
- Animation : chaque pièce mobile est un objet séparé, pivot placé à l’articulation, nommé en clair (ex. Bras_G), prêt pour des Motor6D.
- Limite : moins de 20 000 triangles par mesh. Appliquer les transformations, normales vers l’extérieur.
- Contrôle : rendre face, gauche, arrière, dessus et 3/4, comparer à la fiche, corriger, et donner le nombre réel de triangles.
