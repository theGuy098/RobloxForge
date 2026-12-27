# 08 · CHAMAN CÈPE
**Forêt enchantée / champignon** · Rare · cible 5400 tris · hauteur ≈ 6.5 studs

## Concept
Petit corps, chapeau immense tombant, bâton tordu plus haut que lui.
**Détail signature :** Lamelles sous le chapeau modélisées, spores en Neon.

## Palette
- C1 `#C8452F`
- C2 `#F3E3C3`
- C3 `#5B7F3A`
- C4 `#8A5A3B`
- C5 `#B6FF7A`
- C6 `#3E2A3F`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Chapeau | 1 | 6x2.4x6 | 0,5,0 | dôme affaissé, bord déchiré, pois en relief | C1, C2 | 1290 |
| Lamelles | 24 | 0.1x0.5x2 | 0,4,0 | rayonnantes sous le chapeau | C2, C4 | 540 |
| Corps | 1 | 2x2.4x1.8 | 0,2.4,0 | pied renflé, ventre côtelé | C2, C4 | 650 |
| Visage | 1 | 1.4x1x0.4 | 0,2.9,-0.9 | yeux ronds lumineux, barbe de mousse | C6, C5, C3 | 540 |
| Bras | 2 | 0.6x1.8x0.6 | ±1.3,2.2,-0.3 | racines à 3 doigts | C4 | 540 |
| Jambes | 2 | 0.8x1.2x1.2 | ±0.6,0.6,0 | bottes-racines | C4 | 430 |
| Cape | 1 | 2.8x2.6x1 | 0,2.6,0.9 | 14 feuilles superposées | C3 | 650 |
| Bâton | 1 | 1.2x6x1.2 | 2,3,-1 | tronc torsadé, crâne d’oiseau, fiole | C4, C2, C5 | 540 |
| Mini champignons | 6 | 0.5x0.7x0.5 | 0,5.9,0.5 | semés sur le chapeau | C1, C2 | 220 |

## Vues
- **Face :** petit corps, chapeau immense tombant, bâton tordu plus haut que lui.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Cape de feuilles et mousse.
- **Dessus :** Grand disque à pois irréguliers.

## Poses et animations
- **Repos / déplacement :** Dandinement.
- **Attaque :** Nuage de spores.
- **Spéciale :** Plantation du bâton.

## Règles de production
- Style : low-poly stylisé « mobile RPG », facettes nettes (flat shading), arêtes biseautées, silhouette lisible de loin, pièces superposées et liserés contrastés. Aucun cube ou sphère brut.
- Livrable : un script Blender Python (bpy) qui construit le modèle, pièce par pièce, puis exporte un FBX.
- Unités : 1 unité = 1 stud. Positions = centre de la pièce (x, y, z), x = droite du monstre, y = haut, l’AVANT est -Z (convention Roblox). Dans Blender (Z en haut) : (x, z, y), avant = +Y ; régler l’export pour garder l’avant en -Z et l’échelle dans Roblox. « ±x » = paire en miroir. Pour les pièces multiples à x = 0, les répartir de façon cohérente autour de ce point.
- Les positions sont un guide : ajuster pour que les pièces s’emboîtent sans trou ni traversée visible.
- Couleurs : une petite texture palette partagée (6 cases) et des UV posés sur les cases. Les éléments lumineux sont des objets séparés (matériau Neon dans Roblox).
- Animation : chaque pièce mobile est un objet séparé, pivot placé à l’articulation, nommé en clair (ex. Bras_G), prêt pour des Motor6D.
- Limite : moins de 20 000 triangles par mesh. Appliquer les transformations, normales vers l’extérieur.
- Contrôle : rendre face, gauche, arrière, dessus et 3/4, comparer à la fiche, corriger, et donner le nombre réel de triangles.
