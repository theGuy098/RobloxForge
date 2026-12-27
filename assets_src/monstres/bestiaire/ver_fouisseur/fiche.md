# 96 · VER FOUISSEUR DE SABLE
**Désert des Rois Oubliés / colosse souterrain** · Rare · cible 5200 tris · hauteur ≈ 7 studs

## Concept
Énorme ver émergeant du sable, mâchoire à quatre volets en pétales.
**Détail signature :** Gueule en fleur révélant des cercles de dents.

## Palette
- C1 `#C98F4E`
- C2 `#8F5A2E`
- C3 `#EBD49A`
- C4 `#5B3322`
- C5 `#7A2430`
- C6 `#FFE08A`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Cratère | 1 | 4.4x0.8x4.4 | 0,0.4,0 | bourrelet de sable | C1, C3 | 1070 |
| Corps | 4 | 2.4x1.4x2.4 | 0,2.8,0.3 | anneaux en arc de y 1 à 4.6 | C1, C2 | 1520 |
| Plaques | 6 | 1.2x0.8x0.5 | 0,3.2,1.4 | boucliers chitineux | C2, C4 | 690 |
| Volets de gueule | 4 | 1.4x2x0.5 | 0,6,-0.8 | en croix, intérieur rouge | C1, C2, C5 | 870 |
| Dents | 16 | 0.2x0.6x0.2 | 0,5.8,-0.8 | 2 cercles | C3 | 410 |
| Gosier | 1 | 1.2x0.6x1.2 | 0,5.4,-0.6 | fond lumineux | C6 (Neon) | 320 |
| Grains projetés | 6 | 0.4x0.4x0.4 | 0,1.2,0 | autour du cratère | C3 | 320 |

## Vues
- **Face :** énorme ver émergeant du sable, mâchoire à quatre volets en pétales.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Plaques dorsales superposées.
- **Dessus :** Cercle de la gueule et remous de sable.

## Poses et animations
- **Repos / déplacement :** Plongée dans le sable.
- **Attaque :** Jaillissement.
- **Spéciale :** Aspiration.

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
