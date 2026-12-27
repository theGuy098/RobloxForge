# 137 · DRAGON ASTRAL NYXAR
**Cité Céleste / serpent d’étoiles** · Légendaire · cible 8100 tris · hauteur ≈ 9.5 studs

## Concept
Long dragon serpentin sans ailes flottant en boucles, moustaches de comète.
**Détail signature :** Corps incrusté d’étoiles formant une constellation continue.

## Palette
- C1 `#0E0F2E`
- C2 `#2A2F7A`
- C3 `#6D5BD0`
- C4 `#D9CCFF`
- C5 `#FFD86B`
- C6 `#5FFFFF`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Segments | 12 | 1.6x1.6x1.6 | 0,4,1 | le long d’une double boucle de rayon 3, diamètre décroissant | C1, C2 | 2750 |
| Plastrons | 12 | 1.2x0.4x1.2 | 0,3.3,1 | sous chaque segment | C3, C4 | 1450 |
| Tête | 1 | 2x1.8x2.8 | 0,7,-3 | mufle long | C2, C4 | 980 |
| Bois | 2 | 0.6x2x1 | ±0.8,8.6,-2.4 | ramifiés dorés | C5 | 700 |
| Moustaches | 2 | 0.2x0.2x3.6 | ±1.2,6.8,-3.6 | traînées | C6 (Neon) | 410 |
| Étoiles | 20 | 0.3x0.3x0.2 | 0,4.5,1 | incrustées sur les flancs | C5, C4 (Neon) | 500 |
| Pattes | 4 | 0.6x1.4x0.8 | ±1.4,3,0 | griffes tenant des orbes | C3, C5 | 800 |
| Orbes | 4 | 0.6x0.6x0.6 | ±1.4,2,0 | lunes miniatures | C6 (Neon) | 510 |

## Vues
- **Face :** long dragon serpentin sans ailes flottant en boucles, moustaches de comète.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Crinière nébuleuse.
- **Dessus :** Double boucle en huit.

## Poses et animations
- **Repos / déplacement :** Ondulation céleste.
- **Attaque :** Pluie de comètes.
- **Spéciale :** Spirale gravitationnelle.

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
