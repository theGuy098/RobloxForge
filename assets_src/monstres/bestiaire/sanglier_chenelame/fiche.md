# 75 · SANGLIER CHÊNELAME
**Forêt Ancestrale / bête de charge** · Élite · cible 6000 tris · hauteur ≈ 5 studs

## Concept
Sanglier massif cuirassé de plaques de chêne, défenses recourbées comme des faux.
**Détail signature :** Glands incandescents enchâssés le long de l’échine.

## Palette
- C1 `#3D2A1E`
- C2 `#6B4B2F`
- C3 `#55702F`
- C4 `#D9CDB0`
- C5 `#B5651D`
- C6 `#FF9F1C`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Corps | 1 | 3.6x3x4.4 | 0,2.6,0.4 | bosse dorsale, ventre clair | C2, C1 | 1570 |
| Plaques de chêne | 4 | 1.6x0.6x1.4 | 0,4.2,0.6 | écorces imbriquées en écailles | C1, C2 | 950 |
| Tête | 1 | 2.4x2x2.4 | 0,2.4,-2.5 | groin large cerclé, sourcils épais | C2, C4, C5 | 930 |
| Défenses | 2 | 0.5x0.5x2.2 | ±1.3,2,-3.5 | lames d’ivoire courbées vers le haut | C4 | 490 |
| Glands-braises | 5 | 0.6x0.8x0.6 | 0,4.7,0.8 | cupules de bois et cœur orange | C5, C6 (Neon) | 580 |
| Oreilles | 2 | 0.6x0.9x0.3 | ±1.1,3.6,-2 | crantées | C2, C5 | 300 |
| Pattes | 4 | 1x1.5x1.1 | ±1.3,0.75,0.4 | sabots fendus renforcés | C1, C4 | 980 |
| Queue | 1 | 0.4x0.4x1 | 0,3,2.9 | fouet à touffe de mousse | C2, C3 | 200 |

## Vues
- **Face :** sanglier massif cuirassé de plaques de chêne, défenses recourbées comme des faux.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Crête de jeunes branches et lichen.
- **Dessus :** Forme en coin, défenses débordant à l’avant.

## Poses et animations
- **Repos / déplacement :** Fouille du sol.
- **Attaque :** Charge dévastatrice.
- **Spéciale :** Explosion de glands.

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
