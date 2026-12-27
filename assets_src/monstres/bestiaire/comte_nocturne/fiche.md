# 21 · COMTE NOCTURNE
**Gothique / chauve-souris vampire** · Boss · cible 7600 tris · hauteur ≈ 9 studs

## Concept
Aristocrate chauve-souris, col très haut, ailes-cape.
**Détail signature :** Médaillon rubis en Neon.

## Palette
- C1 `#2A1232`
- C2 `#6E1030`
- C3 `#B9B4C9`
- C4 `#E9DCD6`
- C5 `#FF2E4C`
- C6 `#C79A45`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Torse | 1 | 2x3x1.4 | 0,4.8,0 | redingote, jabot en 3 volants | C1, C4, C2 | 1060 |
| Tête | 1 | 1.8x1.8x1.6 | 0,7.2,-0.2 | museau court, crocs, mèche en pointe | C3, C4, C5 | 1060 |
| Oreilles | 2 | 0.8x1.8x0.4 | ±1,8.3,0 | grandes, nervurées | C3, C2 | 460 |
| Col | 1 | 3x2.4x1 | 0,7,0.7 | éventail à pointes | C1, C2 | 610 |
| Ailes | 2 | 5x5.5x0.3 | ±3.6,5,0.6 | 4 doigts osseux, membranes dentelées | C1, C2, C3 | 2280 |
| Bras | 2 | 0.6x2.6x0.6 | ±1.4,4.8,-0.5 | manchettes, ongles | C1, C4 | 610 |
| Basques | 1 | 2.4x2.6x1 | 0,2.6,0.2 | queue-de-pie fendue | C1, C6 | 610 |
| Jambes | 2 | 0.8x2.6x1 | ±0.6,1.3,0 | bottes à boucles | C1, C6 | 610 |
| Médaillon | 1 | 0.7x0.9x0.3 | 0,5.6,-0.9 | rubis serti | C5, C6 | 300 |

## Vues
- **Face :** aristocrate chauve-souris, col très haut, ailes-cape.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Ailes repliées formant une cape.
- **Dessus :** Ailes en M, col en éventail.

## Poses et animations
- **Repos / déplacement :** Pas glissé.
- **Attaque :** Nuée.
- **Spéciale :** Drain écarlate.

## Règles de production
- Style : low-poly stylisé « mobile RPG », facettes nettes (flat shading), arêtes biseautées, silhouette lisible de loin, pièces superposées et liserés contrastés. Aucun cube ou sphère brut.
- Livrable : un script Blender Python (bpy) qui construit le modèle, pièce par pièce, puis exporte un FBX.
- Unités : 1 unité = 1 stud. Positions = centre de la pièce (x, y, z), x = droite du monstre, y = haut, l’AVANT est -Z (convention Roblox). Dans Blender (Z en haut) : (x, z, y), avant = +Y ; régler l’export pour garder l’avant en -Z et l’échelle dans Roblox. « ±x » = paire en miroir. Pour les pièces multiples à x = 0, les répartir de façon cohérente autour de ce point.
- Les positions sont un guide : ajuster pour que les pièces s’emboîtent sans trou ni traversée visible.
- Couleurs : une petite texture palette partagée (6 cases) et des UV posés sur les cases. Les éléments lumineux sont des objets séparés (matériau Neon dans Roblox).
- Animation : chaque pièce mobile est un objet séparé, pivot placé à l’articulation, nommé en clair (ex. Bras_G), prêt pour des Motor6D.
- Limite : moins de 20 000 triangles par mesh. Appliquer les transformations, normales vers l’extérieur.
- Contrôle : rendre face, gauche, arrière, dessus et 3/4, comparer à la fiche, corriger, et donner le nombre réel de triangles.
