# 25 · QUETZAL SOLAIRE
**Mésoamérique / serpent à plumes** · Boss · cible 8900 tris · hauteur ≈ 9 studs

## Concept
Serpent enroulé dressé, collerette solaire, petites ailes.
**Détail signature :** Disque d’or gravé derrière la tête.

## Palette
- C1 `#119C6B`
- C2 `#23D3B0`
- C3 `#E63950`
- C4 `#FFB000`
- C5 `#1E3A6E`
- C6 `#F5E8C7`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Anneaux de base | 1 | 6x2.4x6 | 0,1.2,0 | un tour et demi, ventre segmenté | C1, C6 | 1790 |
| Cou | 1 | 1.8x5x2.4 | 0,4.6,0 | courbe en S, écailles en losanges | C1, C2 | 1420 |
| Tête | 1 | 2.4x2x3.2 | 0,7.8,-1.2 | mâchoires ouvertes, crocs, bijoux | C1, C4, C6 | 1420 |
| Collerette | 16 | 0.7x2.4x0.15 | 0,8,0.2 | plumes rayonnantes | C3, C4, C2 | 1420 |
| Disque | 1 | 3.6x3.6x0.3 | 0,8,0.6 | gravures concentriques | C4, C5 | 710 |
| Ailes | 2 | 3.5x2.5x0.3 | ±2.4,5.6,0.4 | 3 couches de plumes | C2, C5, C3 | 1250 |
| Crête | 14 | 0.3x1x0.6 | 0,5,1 | plumes dorsales | C3, C4 | 530 |
| Queue | 1 | 0.8x2x2 | 2.8,2.4,1.5 | bouquet de plumes | C5, C3 | 360 |

## Vues
- **Face :** serpent enroulé dressé, collerette solaire, petites ailes.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Longue crête de plumes sur l’échine.
- **Dessus :** Spirale avec collerette en soleil.

## Poses et animations
- **Repos / déplacement :** Ondulation.
- **Attaque :** Morsure plongeante.
- **Spéciale :** Zénith aveuglant.

## Règles de production
- Style : low-poly stylisé « mobile RPG », facettes nettes (flat shading), arêtes biseautées, silhouette lisible de loin, pièces superposées et liserés contrastés. Aucun cube ou sphère brut.
- Livrable : un script Blender Python (bpy) qui construit le modèle, pièce par pièce, puis exporte un FBX.
- Unités : 1 unité = 1 stud. Positions = centre de la pièce (x, y, z), x = droite du monstre, y = haut, l’AVANT est -Z (convention Roblox). Dans Blender (Z en haut) : (x, z, y), avant = +Y ; régler l’export pour garder l’avant en -Z et l’échelle dans Roblox. « ±x » = paire en miroir. Pour les pièces multiples à x = 0, les répartir de façon cohérente autour de ce point.
- Les positions sont un guide : ajuster pour que les pièces s’emboîtent sans trou ni traversée visible.
- Couleurs : une petite texture palette partagée (6 cases) et des UV posés sur les cases. Les éléments lumineux sont des objets séparés (matériau Neon dans Roblox).
- Animation : chaque pièce mobile est un objet séparé, pivot placé à l’articulation, nommé en clair (ex. Bras_G), prêt pour des Motor6D.
- Limite : moins de 20 000 triangles par mesh. Appliquer les transformations, normales vers l’extérieur.
- Contrôle : rendre face, gauche, arrière, dessus et 3/4, comparer à la fiche, corriger, et donner le nombre réel de triangles.
