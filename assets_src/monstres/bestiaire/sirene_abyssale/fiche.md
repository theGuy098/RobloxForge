# 119 · SIRÈNE ABYSSALE
**Récifs Engloutis / enchanteresse des fosses** · Élite · cible 6600 tris · hauteur ≈ 7.5 studs

## Concept
Sirène majestueuse et inquiétante, chevelure de tentacules, conque-harpe.
**Détail signature :** Chant visible en anneaux lumineux.

## Palette
- C1 `#16233F`
- C2 `#2D4E7A`
- C3 `#6FD3D9`
- C4 `#D98CC4`
- C5 `#EFE3F2`
- C6 `#7CFFE4`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Buste | 1 | 1.2x1.8x0.9 | 0,4.6,0 | corset de coquillages | C4, C5 | 590 |
| Tête | 1 | 1.3x1.4x1.3 | 0,6.2,-0.1 | regard mi-clos | C5, C2 | 620 |
| Chevelure | 9 | 0.4x2.6x0.4 | 0,6,0.6 | tentacules à pointes lumineuses | C2, C4, C6 (Neon) | 1270 |
| Bras | 2 | 0.4x1.8x0.4 | ±0.9,4.4,-0.4 | voiles aux coudes | C5, C3 | 470 |
| Conque-harpe | 1 | 1.6x2x0.6 | -1.3,4,-1 | cordes de lumière | C5, C6 (Neon) | 620 |
| Queue | 1 | 1.4x3.6x2.2 | 0,2.2,0.4 | courbe, écailles | C1, C2 | 1130 |
| Nageoire caudale | 1 | 3x1.6x0.3 | 0,0.6,1.6 | voile bilobée | C3, C4 | 670 |
| Anneaux de chant | 3 | 2.4x2.4x0.1 | 0,5.5,-2 | concentriques | C6 (Neon) | 1230 |

## Vues
- **Face :** sirène majestueuse et inquiétante, chevelure de tentacules, conque-harpe.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Longue nageoire en voile.
- **Dessus :** Halo de chevelure.

## Poses et animations
- **Repos / déplacement :** Dérive gracieuse.
- **Attaque :** Onde de chant.
- **Spéciale :** Charme attirant.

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
