# 89 · BASILIC TOURBEUX
**Marais des Brumes / lézard pétrificateur** · Élite · cible 6400 tris · hauteur ≈ 5 studs

## Concept
Grand lézard à six pattes, crête en voile, regard fixe.
**Détail signature :** Yeux qui blanchissent puis figent la cible en pierre.

## Palette
- C1 `#46552E`
- C2 `#7C8F3F`
- C3 `#C2B45A`
- C4 `#8A8578`
- C5 `#5B2A2A`
- C6 `#E8FF3A`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Corps | 1 | 2.6x2x4.6 | 0,2,0 | écailles en plaques, ventre jaune | C1, C2, C3 | 1550 |
| Tête | 1 | 2x1.5x2.2 | 0,3,-3 | couronne de 5 cornes | C1, C2, C4 | 940 |
| Yeux | 2 | 0.5x0.5x0.3 | ±0.8,3.4,-3.7 | disques concentriques | C6 (Neon) | 270 |
| Crête voile | 1 | 0.3x2x4 | 0,3.8,0.2 | 6 rayons et membrane | C3, C5 | 900 |
| Pattes | 6 | 0.7x1.4x1 | ±1.6,0.7,0 | écartées, griffes | C2, C1 | 1270 |
| Queue | 1 | 1.2x1.2x4 | 0,1.6,4 | enroulée au bout | C1, C2 | 960 |
| Débris pétrifiés | 3 | 0.6x0.8x0.5 | 0,4.2,1 | main, casque, écu de pierre | C4 | 510 |

## Vues
- **Face :** grand lézard à six pattes, crête en voile, regard fixe.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Fragments de statues pétrifiées coincés dans la crête.
- **Dessus :** Long corps en S à six pattes.

## Poses et animations
- **Repos / déplacement :** Marche chaloupée.
- **Attaque :** Coup de queue.
- **Spéciale :** Regard pétrifiant.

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
