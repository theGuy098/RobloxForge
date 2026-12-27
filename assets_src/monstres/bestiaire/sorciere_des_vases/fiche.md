# 88 · SORCIÈRE DES VASES
**Marais des Brumes / chamane du marécage** · Rare · cible 4800 tris · hauteur ≈ 6 studs

## Concept
Vieille créature voûtée au grand chapeau de roseaux, bâton à crâne de poisson.
**Détail signature :** Chaudron-besace bouillonnant accroché à la hanche.

## Palette
- C1 `#3B4A3A`
- C2 `#6E8B5B`
- C3 `#5A3D2B`
- C4 `#B7A27D`
- C5 `#8E44AD`
- C6 `#9DFF57`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Robe | 1 | 2.4x2.4x2.2 | 0,1.2,0.2 | lambeaux en 3 étages | C1, C3 | 1090 |
| Buste | 1 | 1.6x1.4x1.3 | 0,2.9,0 | bossu, colliers d’os | C2, C4 | 640 |
| Tête | 1 | 1.3x1.3x1.3 | 0,4,-0.6 | long nez, un œil plus gros | C2, C6 | 570 |
| Chapeau | 1 | 2.8x2x2.8 | 0,5.1,-0.3 | roseaux tressés, pointe tordue | C4, C3 | 1190 |
| Bâton | 1 | 0.4x5x0.4 | 1.6,2.8,-0.8 | bois tordu, crâne de poisson | C3, C4, C6 (Neon) | 510 |
| Chaudron | 1 | 1.1x1x1.1 | -1.3,1.8,-0.6 | bouillon vert à bulles | C1, C6 (Neon) | 460 |
| Mains | 2 | 0.6x0.5x0.6 | ±1.3,2.8,-0.8 | doigts longs crochus | C2 | 340 |

## Vues
- **Face :** vieille créature voûtée au grand chapeau de roseaux, bâton à crâne de poisson.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Fioles, herbes séchées et cape en filets.
- **Dessus :** Large disque du chapeau.

## Poses et animations
- **Repos / déplacement :** Claudication.
- **Attaque :** Jet de fiole.
- **Spéciale :** Malédiction tourbillonnante.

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
