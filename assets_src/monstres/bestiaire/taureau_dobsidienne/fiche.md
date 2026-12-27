# 110 · TAUREAU D’OBSIDIENNE
**Terres de Braise / bête de fonte** · Rare · cible 4600 tris · hauteur ≈ 5 studs

## Concept
Taureau aux plaques de verre volcanique tranchantes, naseaux fumants.
**Détail signature :** Cornes en fusion dont la pointe coule.

## Palette
- C1 `#17141C`
- C2 `#3A3344`
- C3 `#6E5F7A`
- C4 `#FF4E17`
- C5 `#FFC23C`
- C6 `#B9A88F`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Corps | 1 | 3x2.8x3.8 | 0,2.8,0.4 | facettes luisantes | C1, C2 | 1250 |
| Tête | 1 | 1.8x1.7x1.8 | 0,3.3,-2.2 | front massif, anneau de fer | C1, C2, C6 | 660 |
| Cornes | 2 | 1.8x0.6x0.6 | ±1.7,4.3,-2.2 | pointes incandescentes | C2, C4 (Neon) | 470 |
| Yeux | 2 | 0.3x0.2x0.1 | ±0.55,3.6,-3.1 | braise | C5 (Neon) | 80 |
| Éclats dorsaux | 7 | 0.4x1.2x0.6 | 0,4.6,0.5 | lames de verre | C2, C3 | 690 |
| Veines | 8 | 0.2x1x0.1 | ±1.55,2.8,0.4 | coulées sur flancs | C4, C5 (Neon) | 320 |
| Pattes | 4 | 0.9x1.6x1 | ±1.1,0.8,0.4 | sabots rougis | C1, C4 | 880 |
| Queue | 1 | 0.4x0.4x1.8 | 0,3,3 | flamme en pinceau | C3, C4 | 250 |

## Vues
- **Face :** taureau aux plaques de verre volcanique tranchantes, naseaux fumants.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Arête d’éclats noirs.
- **Dessus :** Cornes en croissant très large.

## Poses et animations
- **Repos / déplacement :** Raclement de sabot.
- **Attaque :** Charge incendiaire.
- **Spéciale :** Piétinement de magma.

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
