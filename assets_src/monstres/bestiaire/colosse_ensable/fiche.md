# 98 · COLOSSE ENSABLÉ
**Désert des Rois Oubliés / statue-guerrier** · Élite · cible 6700 tris · hauteur ≈ 8.5 studs

## Concept
Statue royale animée, un bras brisé remplacé par un tourbillon de sable, grande épée-faucille.
**Détail signature :** Sable qui s’écoule en continu des fissures.

## Palette
- C1 `#CBA86A`
- C2 `#9C7A45`
- C3 `#5E4A2E`
- C4 `#2A7C8C`
- C5 `#E0B84A`
- C6 `#FFAA33`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Torse | 1 | 3.4x3x2 | 0,5.2,0 | pierre fissurée, pectoral émaillé | C1, C2, C4 | 1220 |
| Tête | 1 | 1.8x2x1.8 | 0,7.7,-0.2 | coiffe rayée, visage serein | C1, C4, C5 | 800 |
| Yeux | 2 | 0.4x0.15x0.1 | ±0.4,7.8,-1.15 | incandescents | C6 (Neon) | 100 |
| Bras pierre | 1 | 1.3x3.4x1.3 | 2.4,4.6,0 | brassards | C2, C5 | 800 |
| Bras de sable | 8 | 0.6x0.6x0.6 | -2.5,4.6,0 | cubes adoucis en spirale | C1, C2 | 720 |
| Épée-faucille | 1 | 0.5x6x2.2 | 3,3.6,-1.2 | lame de bronze gravée | C5, C3 | 1050 |
| Pagne de dalles | 5 | 0.8x1.6x0.4 | 0,2.9,-0.8 | plaques articulées | C2, C4 | 830 |
| Jambes | 2 | 1.4x2.8x1.6 | ±1,1.4,0 | blocs ébréchés | C2, C3 | 1180 |

## Vues
- **Face :** statue royale animée, un bras brisé remplacé par un tourbillon de sable, grande épée-faucille.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Cartouche gravé et coiffe tombante.
- **Dessus :** Larges épaules et lame en travers.

## Poses et animations
- **Repos / déplacement :** Pas lourds.
- **Attaque :** Fauche circulaire.
- **Spéciale :** Tempête de sable.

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
