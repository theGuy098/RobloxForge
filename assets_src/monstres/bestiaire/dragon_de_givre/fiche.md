# 83 · DRAGON DE GIVRE-CIME
**Pics des Dragons / dragon ailé ancien** · Légendaire · cible 8000 tris · hauteur ≈ 9 studs

## Concept
Dragon élancé aux écailles blanc bleuté, perché sur un pic, long cou en S.
**Détail signature :** Barbe et crêtes de cristaux de givre qui brillent avant le souffle.

## Palette
- C1 `#DCEAF5`
- C2 `#8FB3D9`
- C3 `#4A6A96`
- C4 `#2A3550`
- C5 `#B7F1FF`
- C6 `#E6B85C`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Corps | 1 | 2.8x2.8x4 | 0,3.8,0.4 | plastron à plaques imbriquées | C1, C2 | 1290 |
| Cou | 1 | 1.2x3.2x1.6 | 0,6,-1.6 | 4 segments courbés | C1, C2 | 730 |
| Tête | 1 | 1.8x1.6x2.8 | 0,8,-2.4 | 4 cornes, barbe de glace | C1, C3, C6 | 790 |
| Crêtes de givre | 9 | 0.4x1x0.6 | 0,6,0.6 | prismes du front à la queue | C5 (Neon) | 740 |
| Ailes | 2 | 6x4x0.5 | ±4.2,6,0.6 | doigts apparents, membrane translucide | C2, C3 | 1840 |
| Pattes | 4 | 1x2.4x1.4 | ±1.4,1.2,0.4 | serres agrippant le roc | C2, C4 | 1250 |
| Queue | 1 | 1.2x1.2x5 | 0,3,4.4 | lame de glace au bout | C1, C2, C5 | 820 |
| Anneaux d’or | 2 | 1.4x0.4x1.4 | 0,7,-2 | torques gravés au cou | C6 | 540 |

## Vues
- **Face :** dragon élancé aux écailles blanc bleuté, perché sur un pic, long cou en S.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Double rangée de stalactites le long de l’échine.
- **Dessus :** Croix formée par les ailes et la queue.

## Poses et animations
- **Repos / déplacement :** Envol majestueux.
- **Attaque :** Souffle de givre en cône.
- **Spéciale :** Tempête d’ailes.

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
