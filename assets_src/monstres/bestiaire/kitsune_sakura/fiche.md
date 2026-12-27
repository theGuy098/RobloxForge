# 03 · KITSUNE SAKURA
**Folklore japonais / renard esprit** · Boss · cible 8400 tris · hauteur ≈ 8 studs

## Concept
Renard élancé assis-debout, 9 queues en éventail formant un halo.
**Détail signature :** Masque de renard levé sur le côté de la tête, grelot doré.

## Palette
- C1 `#FFF4F1`
- C2 `#FF9EBB`
- C3 `#C93C63`
- C4 `#2E2A4F`
- C5 `#E8B54A`
- C6 `#7FE3FF`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Torse | 1 | 2x2.6x3 | 0,3.8,0 | poitrail à 3 touffes en chevrons | C1, C2 | 1000 |
| Tête | 1 | 2.2x2x2.4 | 0,6,-1.4 | museau pointu, marques rouges sous les yeux | C1, C3, C6 | 1180 |
| Oreilles | 2 | 0.8x1.8x0.4 | ±0.8,7.3,-1.1 | triangles hauts, intérieur rose | C1, C2 | 420 |
| Masque | 1 | 1.2x1.4x0.4 | 1.2,6.5,-1.6 | porté de biais, traits peints en relief | C1, C3, C5 | 590 |
| Corde shimenawa | 1 | 3x1x3 | 0,4.8,-0.6 | tore torsadé, papiers pliés, grelot | C5, C3, C1 | 670 |
| Pattes avant | 2 | 0.8x3x0.9 | ±0.8,1.5,-1.1 | fines, bracelets dorés | C1, C4, C5 | 670 |
| Pattes arrière | 2 | 1.2x2.6x1.6 | ±1.1,1.3,0.9 | repliées, griffes | C1, C4 | 670 |
| Queues | 9 | 0.9x5x0.9 | 0,5.5,2.4 | courbes en S réparties sur 180°, pointes roses | C1, C2 | 2860 |
| Feux follets | 3 | 0.6x0.9x0.6 | ±3.2,6,0 | flammes en Neon | C6 | 340 |

## Vues
- **Face :** renard élancé assis-debout, 9 queues en éventail formant un halo.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Éventail de queues et gros nœud de corde sacrée.
- **Dessus :** Demi-cercle de queues autour d’un corps fin.

## Poses et animations
- **Repos / déplacement :** Trot aérien.
- **Attaque :** Balayage des queues.
- **Spéciale :** Feux follets en orbite.

## Règles de production
- Style : low-poly stylisé « mobile RPG », facettes nettes (flat shading), arêtes biseautées, silhouette lisible de loin, pièces superposées et liserés contrastés. Aucun cube ou sphère brut.
- Livrable : un script Blender Python (bpy) qui construit le modèle, pièce par pièce, puis exporte un FBX.
- Unités : 1 unité = 1 stud. Positions = centre de la pièce (x, y, z), x = droite du monstre, y = haut, l’AVANT est -Z (convention Roblox). Dans Blender (Z en haut) : (x, z, y), avant = +Y ; régler l’export pour garder l’avant en -Z et l’échelle dans Roblox. « ±x » = paire en miroir. Pour les pièces multiples à x = 0, les répartir de façon cohérente autour de ce point.
- Les positions sont un guide : ajuster pour que les pièces s’emboîtent sans trou ni traversée visible.
- Couleurs : une petite texture palette partagée (6 cases) et des UV posés sur les cases. Les éléments lumineux sont des objets séparés (matériau Neon dans Roblox).
- Animation : chaque pièce mobile est un objet séparé, pivot placé à l’articulation, nommé en clair (ex. Bras_G), prêt pour des Motor6D.
- Limite : moins de 20 000 triangles par mesh. Appliquer les transformations, normales vers l’extérieur.
- Contrôle : rendre face, gauche, arrière, dessus et 3/4, comparer à la fiche, corriger, et donner le nombre réel de triangles.
