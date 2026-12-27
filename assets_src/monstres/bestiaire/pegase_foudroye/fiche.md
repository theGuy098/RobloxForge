# 132 · PÉGASE FOUDROYÉ
**Cité Céleste / cheval ailé rebelle** · Rare · cible 5700 tris · hauteur ≈ 6.5 studs

## Concept
Cheval ailé gris orageux, crinière d’éclairs, cabré.
**Détail signature :** Sabots qui laissent des marques électriques.

## Palette
- C1 `#3B3F5C`
- C2 `#6E739B`
- C3 `#D9DCF2`
- C4 `#FFD23F`
- C5 `#5CE1FF`
- C6 `#1F2133`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Corps | 1 | 1.8x2x3 | 0,3.4,0.3 | poitrail puissant | C1, C2 | 990 |
| Encolure-tête | 1 | 1x2.6x2 | 0,5.2,-1.4 | naseaux fins | C1, C2 | 790 |
| Crinière | 7 | 0.2x1x0.6 | 0,5.6,-0.6 | éclairs | C4, C5 (Neon) | 620 |
| Yeux | 2 | 0.25x0.2x0.1 | ±0.5,6.1,-2 | électriques | C5 (Neon) | 90 |
| Ailes | 2 | 3.6x3x0.4 | ±2.4,5,0.4 | plumes sombres à pointes claires | C1, C2, C3 | 1370 |
| Pattes | 4 | 0.5x2.4x0.6 | ±0.7,1.2,0.3 | avant levées | C1, C3 | 870 |
| Sabots | 4 | 0.6x0.4x0.7 | ±0.7,0.2,0.3 | dorés | C4 | 460 |
| Queue | 1 | 0.6x1x2.4 | 0,3.6,2.8 | éclair ramifié | C4, C5 (Neon) | 510 |

## Vues
- **Face :** cheval ailé gris orageux, crinière d’éclairs, cabré.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Crinière en zigzag.
- **Dessus :** Ailes en V et encolure.

## Poses et animations
- **Repos / déplacement :** Trot aérien.
- **Attaque :** Ruade foudroyante.
- **Spéciale :** Charge-éclair.

## Règles de production
- Style : low-poly stylisé « mobile RPG », facettes nettes (flat shading), arêtes biseautées, silhouette lisible de loin, pièces superposées et liserés contrastés. Aucun cube ou sphère brut.
- Livrable : un script Blender Python (bpy) qui construit le modèle, pièce par pièce, puis exporte un FBX.
- Unités : 1 unité = 1 stud. Positions = centre de la pièce (x, y, z), x = droite du monstre, y = haut, l’AVANT est -Z (convention Roblox). Dans Blender (Z en haut) : (x, z, y), avant = +Y ; régler l’export pour garder l’avant en -Z et l’échelle dans Roblox. « ±x » = paire en miroir. Pour les pièces multiples à x = 0, les répartir de façon cohérente autour de ce point.
- Les positions sont un guide : ajuster pour que les pièces s’emboîtent sans trou ni traversée visible.
- Couleurs : une petite texture palette partagée (6 cases) et des UV posés sur les cases. Les éléments lumineux sont des objets séparés (matériau Neon dans Roblox).
- Animation : chaque pièce mobile est un objet séparé, pivot placé à l’articulation, nommé en clair (ex. Bras_G), prêt pour des Motor6D.
- Fiche : le texte fait foi pour le contenu et les dimensions donnent les proportions. La planche du monstre, si elle est jointe, fait foi pour le design.
- Finition : formes sculptées à facettes, visage modelé, griffes, liserés et détails du thème ; aucune pièce qui flotte sans que la fiche le demande.
- Limite : moins de 20 000 triangles par mesh. Appliquer les transformations, normales vers l’extérieur.
- Contrôle : rendre face, gauche, arrière, dessus et 3/4, comparer à la fiche, corriger, et donner le nombre réel de triangles.
