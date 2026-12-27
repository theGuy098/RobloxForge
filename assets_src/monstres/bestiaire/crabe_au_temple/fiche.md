# 121 · LEVIACRABE ATLANTE
**Récifs Engloutis / colosse à temple** · Légendaire · cible 7600 tris · hauteur ≈ 7.5 studs

## Concept
Crabe géant ancien portant les ruines d’un temple marin, pince droite démesurée.
**Détail signature :** Gemme du temple qui rayonne et déclenche des jets d’eau.

## Palette
- C1 `#1F4E5F`
- C2 `#3C8C8A`
- C3 `#D7E4C0`
- C4 `#C77B4A`
- C5 `#E5C158`
- C6 `#5FFFF0`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Carapace | 1 | 5x2x3.8 | 0,3,0 | bords crénelés | C1, C2 | 1540 |
| Temple | 1 | 3x2.6x2.6 | 0,5.3,0.3 | 4 colonnes et dôme | C3, C5 | 1170 |
| Gemme | 1 | 0.8x1x0.8 | 0,7,0.3 | flottante | C6 (Neon) | 330 |
| Yeux | 2 | 0.6x1.2x0.6 | ±0.8,4.3,-1.8 | pédoncules | C2, C3 | 430 |
| Grande pince | 1 | 2.6x2x3 | 3.4,3,-2 | dentée, anneaux d’or | C1, C4, C5 | 1070 |
| Petite pince | 1 | 1.4x1.1x1.8 | -3,2.6,-1.8 | fine | C1, C4 | 570 |
| Pattes | 8 | 0.7x2.4x1 | ±3.2,1.2,0.6 | 4 paires | C2, C1 | 1580 |
| Coraux | 9 | 0.6x1x0.6 | 0,4.3,1.4 | bouquets | C4, C6 | 910 |

## Vues
- **Face :** crabe géant ancien portant les ruines d’un temple marin, pince droite démesurée.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Colonnes et dôme couverts de coraux.
- **Dessus :** Dôme au centre, pinces en tenaille.

## Poses et animations
- **Repos / déplacement :** Marche latérale.
- **Attaque :** Écrasement de pince.
- **Spéciale :** Geyser du temple.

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
