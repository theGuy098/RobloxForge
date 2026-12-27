# 94 · VAUTOUR RAPACE-ROI
**Désert des Rois Oubliés / charognard couronné** · Commun · cible 3500 tris · hauteur ≈ 6 studs

## Concept
Vautour au long cou déplumé, collerette blanche, petite couronne volée.
**Détail signature :** Bec crochu démesuré et regard moqueur.

## Palette
- C1 `#5A4636`
- C2 `#8C7256`
- C3 `#E6D3AE`
- C4 `#B8402F`
- C5 `#D9A62E`
- C6 `#2A211C`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Corps | 1 | 2x2.2x2.4 | 0,2.2,0.3 | plumes en écailles | C1, C2 | 740 |
| Cou | 1 | 0.6x1.8x0.8 | 0,3.8,-0.8 | courbe en S | C3, C4 | 310 |
| Tête | 1 | 1x1x1.2 | 0,4.9,-1.2 | crâne lisse, sourcil | C3, C4 | 330 |
| Bec | 1 | 0.5x0.7x1.3 | 0,4.7,-2.2 | crochet | C5, C6 | 240 |
| Collerette | 1 | 1.8x0.7x1.6 | 0,3.2,-0.4 | touffes | C3 | 420 |
| Couronne | 1 | 0.8x0.5x0.8 | 0,5.6,-1.1 | bosselée, inclinée | C5 | 210 |
| Ailes | 2 | 2.4x2.4x0.6 | ±1.7,2.4,0.5 | rémiges en doigts | C1, C2, C6 | 830 |
| Serres | 2 | 0.8x1x1 | ±0.6,0.5,0 | longs doigts | C5, C6 | 420 |

## Vues
- **Face :** vautour au long cou déplumé, collerette blanche, petite couronne volée.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Ailes repliées en manteau.
- **Dessus :** Losange des ailes entrouvertes.

## Poses et animations
- **Repos / déplacement :** Sauts lourds.
- **Attaque :** Coup de bec.
- **Spéciale :** Cercle de charognard.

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
