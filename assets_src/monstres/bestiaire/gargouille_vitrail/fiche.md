# 27 · GARGOUILLE VITRAIL
**Cathédrale / pierre et verre** · Élite · cible 7500 tris · hauteur ≈ 8 studs

## Concept
Gargouille accroupie, ailes en vitraux, cornes de pierre.
**Détail signature :** Panneaux de verre colorés translucides.

## Palette
- C1 `#8E8B96`
- C2 `#55525F`
- C3 `#E23B4E`
- C4 `#2F7BE8`
- C5 `#F7C948`
- C6 `#35C58A`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Torse | 1 | 2.8x2.8x2.2 | 0,3.4,0 | pierre taillée, rosace au poitrail | C1, C2, C5 | 1200 |
| Tête | 1 | 2x1.8x2.2 | 0,5.4,-1 | rictus, crocs, yeux | C1, C3 | 1050 |
| Cornes | 2 | 0.8x2x1.6 | ±0.9,6.8,-0.4 | de bélier, cannelées | C2 | 450 |
| Ailes-cadres | 2 | 4.5x5x0.4 | ±3.4,5,1 | arcs gothiques à 4 meneaux | C2, C1 | 1350 |
| Vitraux | 14 | 1x1.6x0.1 | ±3.4,5,1 | éclats sertis de plomb | C3, C4, C6 | 1200 |
| Bras | 2 | 1x2.6x1.2 | ±1.9,2.6,-0.8 | griffes posées au sol | C1 | 750 |
| Jambes | 2 | 1.4x2x2.4 | ±1.4,1,0.4 | repliées | C1, C2 | 750 |
| Queue | 1 | 0.6x0.8x3.5 | 0,1.4,2.6 | pointe en fleur de lys | C2, C5 | 450 |
| Socle | 1 | 4x0.6x3.5 | 0,0.3,0 | chapiteau mouluré | C2 | 300 |

## Vues
- **Face :** gargouille accroupie, ailes en vitraux, cornes de pierre.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Ailes en arcs brisés.
- **Dessus :** Ailes larges, cornes recourbées.

## Poses et animations
- **Repos / déplacement :** Accroupie-pierre.
- **Attaque :** Plongeon.
- **Spéciale :** Onde de cloche.

## Règles de production
- Style : low-poly stylisé « mobile RPG », facettes nettes (flat shading), arêtes biseautées, silhouette lisible de loin, pièces superposées et liserés contrastés. Aucun cube ou sphère brut.
- Livrable : un script Blender Python (bpy) qui construit le modèle, pièce par pièce, puis exporte un FBX.
- Unités : 1 unité = 1 stud. Positions = centre de la pièce (x, y, z), x = droite du monstre, y = haut, l’AVANT est -Z (convention Roblox). Dans Blender (Z en haut) : (x, z, y), avant = +Y ; régler l’export pour garder l’avant en -Z et l’échelle dans Roblox. « ±x » = paire en miroir. Pour les pièces multiples à x = 0, les répartir de façon cohérente autour de ce point.
- Les positions sont un guide : ajuster pour que les pièces s’emboîtent sans trou ni traversée visible.
- Couleurs : une petite texture palette partagée (6 cases) et des UV posés sur les cases. Les éléments lumineux sont des objets séparés (matériau Neon dans Roblox).
- Animation : chaque pièce mobile est un objet séparé, pivot placé à l’articulation, nommé en clair (ex. Bras_G), prêt pour des Motor6D.
- Limite : moins de 20 000 triangles par mesh. Appliquer les transformations, normales vers l’extérieur.
- Contrôle : rendre face, gauche, arrière, dessus et 3/4, comparer à la fiche, corriger, et donner le nombre réel de triangles.
