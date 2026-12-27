# 113 · IFRIT DES CALDEIRAS
**Terres de Braise / seigneur de flamme** · Légendaire · cible 7900 tris · hauteur ≈ 9.5 studs

## Concept
Djinn de feu musculeux sans jambes, sorti d’une vasque de lave, deux cimeterres.
**Détail signature :** Cornes en couronne et barbe de flammes.

## Palette
- C1 `#3A0F14`
- C2 `#9C2016`
- C3 `#FF5B14`
- C4 `#FFB52E`
- C5 `#2B2530`
- C6 `#FFE9A8`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Vasque | 1 | 3.6x1.2x3.6 | 0,0.6,0 | roche et lave | C5, C4 | 1380 |
| Queue de flammes | 1 | 2x3x2 | 0,2.5,0 | spirale montante | C3, C4 (Neon) | 1170 |
| Torse | 1 | 3x2.8x1.8 | 0,5.2,0 | pectoraux, chaînes | C2, C5 | 1280 |
| Tête | 1 | 1.6x1.7x1.6 | 0,7.4,-0.2 | mâchoire forte | C2, C4 | 800 |
| Cornes | 4 | 0.5x1.6x0.5 | 0,8.6,0 | à x ±0.6 et ±1.2 | C5 | 770 |
| Barbe | 1 | 1.2x1.2x0.5 | 0,6.6,-1 | 3 flammes | C4, C6 (Neon) | 440 |
| Bras | 2 | 1x2.8x1 | ±2.3,5,-0.3 | bracelets | C2, C5 | 1050 |
| Cimeterres | 2 | 0.3x3.8x1.2 | ±3.2,4.6,-1.2 | lames larges rougies | C5, C4, C6 | 1010 |

## Vues
- **Face :** djinn de feu musculeux sans jambes, sorti d’une vasque de lave, deux cimeterres.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Chaînes d’obsidienne croisées.
- **Dessus :** Large V des bras et lames.

## Poses et animations
- **Repos / déplacement :** Ondulation.
- **Attaque :** Croix des cimeterres.
- **Spéciale :** Pilier de feu.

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
