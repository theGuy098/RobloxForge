# 01 · MAGMAROC
**Volcan / golem** · Élite · cible 7200 tris · hauteur ≈ 9 studs

## Concept
Colosse voûté en V, poings énormes touchant presque le sol, petites jambes.
**Détail signature :** Fissures de lave en géométrie séparée (matériau Neon) qui pulsent.

## Palette
- C1 `#2B2226`
- C2 `#4A3638`
- C3 `#FF5A1F`
- C4 `#FFB627`
- C5 `#8C2F1B`
- C6 `#D9C7B0`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Torse | 1 | 5x3.5x3 | 0,5,0 | rocher facetté trapézoïdal, fissure en Y sur le poitrail | C1, C2, C3 | 1290 |
| Tête | 1 | 1.8x1.4x1.6 | 0,6.8,-1.2 | enfoncée entre les épaules, mâchoire carrée, 2 yeux en fentes | C1, C4 | 720 |
| Épaulières | 2 | 2.4x2x2.4 | ±3,6.6,0 | blocs de basalte hérissés de 3 prismes | C1, C5 | 1010 |
| Avant-bras | 2 | 2x3x2 | ±3.6,3.8,-0.3 | colonnes hexagonales soudées, anneau de magma au coude | C2, C3 | 1150 |
| Poings | 2 | 2.4x2x2.4 | ±3.8,1.4,-0.5 | 4 doigts en blocs, jointures lumineuses | C1, C4 | 1300 |
| Bassin | 1 | 3x1.2x2 | 0,2.9,0 | ceinture de pierres taillées avec gemme de lave | C5, C4 | 430 |
| Jambes | 2 | 1.6x2.4x1.8 | ±1.3,1.2,0.2 | courtes, pieds larges à 3 orteils | C2, C1 | 720 |
| Cheminées | 3 | 1x2.2x1 | 0,7.6,1.4 | cônes tronqués creux, inclinés à -20°/0°/20° | C1, C3 | 580 |

## Vues
- **Face :** colosse voûté en v, poings énormes touchant presque le sol, petites jambes.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** 3 cheminées de basalte en éventail crachant des braises.
- **Dessus :** Cratère incandescent au centre du dos, épaules débordant largement.

## Poses et animations
- **Repos / déplacement :** Marche sismique.
- **Attaque :** Double poing au sol.
- **Spéciale :** Éruption dorsale.

## Règles de production
- Style : low-poly stylisé « mobile RPG », facettes nettes (flat shading), arêtes biseautées, silhouette lisible de loin, pièces superposées et liserés contrastés. Aucun cube ou sphère brut.
- Livrable : un script Blender Python (bpy) qui construit le modèle, pièce par pièce, puis exporte un FBX.
- Unités : 1 unité = 1 stud. Positions = centre de la pièce (x, y, z), x = droite du monstre, y = haut, l’AVANT est -Z (convention Roblox). Dans Blender (Z en haut) : (x, z, y), avant = +Y ; régler l’export pour garder l’avant en -Z et l’échelle dans Roblox. « ±x » = paire en miroir. Pour les pièces multiples à x = 0, les répartir de façon cohérente autour de ce point.
- Les positions sont un guide : ajuster pour que les pièces s’emboîtent sans trou ni traversée visible.
- Couleurs : une petite texture palette partagée (6 cases) et des UV posés sur les cases. Les éléments lumineux sont des objets séparés (matériau Neon dans Roblox).
- Animation : chaque pièce mobile est un objet séparé, pivot placé à l’articulation, nommé en clair (ex. Bras_G), prêt pour des Motor6D.
- Limite : moins de 20 000 triangles par mesh. Appliquer les transformations, normales vers l’extérieur.
- Contrôle : rendre face, gauche, arrière, dessus et 3/4, comparer à la fiche, corriger, et donner le nombre réel de triangles.
