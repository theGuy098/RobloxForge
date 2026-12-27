# 99 · SPHINGE DES ÉNIGMES
**Désert des Rois Oubliés / gardienne ailée** · Légendaire · cible 7600 tris · hauteur ≈ 8 studs

## Concept
Corps de lionne couchée-dressée, buste et visage majestueux, ailes d’azur et d’or.
**Détail signature :** Trois glyphes flottants, un par énigme.

## Palette
- C1 `#E2C488`
- C2 `#B48A4C`
- C3 `#1F6F8B`
- C4 `#E8B730`
- C5 `#F4EBD6`
- C6 `#55E6FF`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Corps | 1 | 2.6x2.4x4 | 0,2.4,0.8 | flancs lisses, harnais | C1, C2 | 1440 |
| Poitrail-buste | 1 | 1.8x2.2x1.4 | 0,4,-0.9 | large pectoral | C3, C4 | 820 |
| Tête | 1 | 1.5x1.6x1.5 | 0,5.8,-1.1 | coiffe à bandes | C5, C3, C4 | 700 |
| Yeux | 2 | 0.35x0.2x0.1 | ±0.35,5.9,-1.9 | khôl allongé | C6 (Neon) | 110 |
| Ailes | 2 | 3.8x3.6x0.5 | ±2.4,4.8,0.8 | plumes en rangs émaillés | C3, C4 | 1670 |
| Pattes avant | 2 | 0.9x2.2x1.6 | ±0.9,1.1,-1.4 | griffes dorées | C1, C4 | 1010 |
| Pattes arrière | 2 | 1.1x1.8x1.8 | ±1.2,0.9,2 | pliées | C1, C2 | 1030 |
| Queue | 1 | 0.4x0.4x2.8 | 0,2.6,3.8 | bijou au bout | C2, C4 | 390 |
| Glyphes | 3 | 0.8x0.8x0.2 | 0,7.5,0 | en arc au-dessus | C6 (Neon) | 430 |

## Vues
- **Face :** corps de lionne couchée-dressée, buste et visage majestueux, ailes d’azur et d’or.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Ailes repliées en éventail émaillé.
- **Dessus :** Forme allongée, ailes en ogive.

## Poses et animations
- **Repos / déplacement :** Démarche royale.
- **Attaque :** Griffes solaires.
- **Spéciale :** Énigme : glyphe qui explose.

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
