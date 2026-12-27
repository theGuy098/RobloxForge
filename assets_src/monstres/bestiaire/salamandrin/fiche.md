# 108 · SALAMANDRIN
**Terres de Braise / lézard de feu** · Commun · cible 3400 tris · hauteur ≈ 2.5 studs

## Concept
Petite salamandre joueuse au dos en flammèches.
**Détail signature :** Queue dont le bout est une flamme vivante.

## Palette
- C1 `#B5301F`
- C2 `#E8571E`
- C3 `#FFA726`
- C4 `#FFE28A`
- C5 `#3A2320`
- C6 `#FFF3C4`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Corps | 1 | 1.4x1x2.4 | 0,0.9,0 | ventre orange | C1, C2 | 670 |
| Tête | 1 | 1.6x1x1.4 | 0,1.4,-1.7 | large sourire | C1, C2 | 580 |
| Yeux | 2 | 0.45x0.5x0.3 | ±0.55,2,-1.8 | ronds | C4, C5 | 240 |
| Flammèches | 5 | 0.3x0.8x0.5 | 0,1.8,0.1 | en file | C3, C4 (Neon) | 500 |
| Pattes | 4 | 0.5x0.6x0.8 | ±0.9,0.3,0 | doigts ronds | C1, C5 | 550 |
| Queue | 1 | 0.6x0.6x2 | 0,1,2 | relevée | C1, C2 | 410 |
| Flamme de queue | 1 | 0.9x1.4x0.9 | 0,2,3 | 3 langues | C3, C4, C6 (Neon) | 450 |

## Vues
- **Face :** petite salamandre joueuse au dos en flammèches.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Taches claires en file.
- **Dessus :** S allongé.

## Poses et animations
- **Repos / déplacement :** Course zigzag.
- **Attaque :** Petit crachat de feu.
- **Spéciale :** Traînée brûlante.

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
