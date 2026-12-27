# 136 · LION SOLAIRE AURION
**Cité Céleste / fauve céleste** · Élite · cible 6000 tris · hauteur ≈ 5.5 studs

## Concept
Grand lion d’or, crinière en rayons de soleil, armure de poitrail.
**Détail signature :** Crinière-couronne rotative.

## Palette
- C1 `#FFF1C2`
- C2 `#F5B82E`
- C3 `#D9771E`
- C4 `#8C3F12`
- C5 `#FFFFFF`
- C6 `#5FD8FF`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Corps | 1 | 2.4x2.2x3.8 | 0,3,0.8 | pelage doré | C2, C4 | 1350 |
| Tête | 1 | 1.9x1.8x1.7 | 0,4.6,-1.7 | museau noble | C2, C3 | 840 |
| Crinière-rayons | 16 | 0.5x1.8x0.3 | 0,4.6,-1.1 | 2 cercles de pointes | C2, C3 (Neon) | 1440 |
| Yeux | 2 | 0.35x0.25x0.1 | ±0.45,4.8,-2.6 | bleus | C6 (Neon) | 120 |
| Poitrail | 1 | 2x1.6x0.6 | 0,3.1,-1.3 | armure et gemme | C5, C2, C6 | 610 |
| Pattes | 4 | 0.9x2x1.1 | ±1,1,0.8 | griffes blanches | C2, C5 | 1250 |
| Queue | 1 | 0.4x0.4x2.8 | 0,3.6,3.6 | soleil au bout | C3, C4 | 390 |

## Vues
- **Face :** grand lion d’or, crinière en rayons de soleil, armure de poitrail.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Plaques gravées sur l’échine.
- **Dessus :** Soleil de la crinière et longue queue.

## Poses et animations
- **Repos / déplacement :** Marche fière.
- **Attaque :** Griffes solaires.
- **Spéciale :** Rugissement aveuglant.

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
