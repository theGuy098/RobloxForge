# 11 · GRIMOIRE VORACE
**Bibliothèque maudite / livre vivant** · Rare · cible 5000 tris · hauteur ≈ 7 studs

## Concept
Livre ouvert en gueule, mains spectrales détachées, pages en tornade.
**Détail signature :** Marque-page en langue fourchue.

## Palette
- C1 `#5A1E2C`
- C2 `#8E3140`
- C3 `#F1E2BF`
- C4 `#D4A23A`
- C5 `#8A5CFF`
- C6 `#221A2B`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Couvertures | 2 | 3.5x4.5x0.5 | ±1.6,3.8,0 | ouvertes à 50°, coins métalliques | C1, C2, C4 | 1100 |
| Reliure | 1 | 1x4.6x1 | 0,3.8,0.6 | nervures, titre illisible en runes | C1, C4 | 400 |
| Pages | 2 | 3x4x0.6 | ±1.4,3.8,-0.2 | feuilletées en 5 couches | C3 | 700 |
| Dents | 14 | 0.4x0.8x0.3 | 0,3.8,-1.4 | sur les bords des pages | C3, C4 | 500 |
| Œil | 1 | 1.6x1.6x0.6 | 0,6.2,-0.4 | serti dans un fermoir | C5, C4 | 500 |
| Langue-marque-page | 1 | 0.8x3.5x0.2 | 0,2,-1.6 | ruban ondulé fourchu | C2 | 300 |
| Mains | 2 | 1.4x1.8x1 | ±3.8,3,-1 | gantelets flottants violets | C5, C6 | 800 |
| Pages volantes | 10 | 0.8x1x0.05 | 0,5,0 | en orbite | C3 | 400 |
| Chaînes | 2 | 0.4x2.5x0.4 | ±2,1.8,0.8 | maillons pendants | C6, C4 | 300 |

## Vues
- **Face :** livre ouvert en gueule, mains spectrales détachées, pages en tornade.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Reliure à nerfs et chaînes brisées.
- **Dessus :** Forme en V du livre ouvert.

## Poses et animations
- **Repos / déplacement :** Battement des couvertures.
- **Attaque :** Claquement dévorant.
- **Spéciale :** Tempête de pages.

## Règles de production
- Style : low-poly stylisé « mobile RPG », facettes nettes (flat shading), arêtes biseautées, silhouette lisible de loin, pièces superposées et liserés contrastés. Aucun cube ou sphère brut.
- Livrable : un script Blender Python (bpy) qui construit le modèle, pièce par pièce, puis exporte un FBX.
- Unités : 1 unité = 1 stud. Positions = centre de la pièce (x, y, z), x = droite du monstre, y = haut, l’AVANT est -Z (convention Roblox). Dans Blender (Z en haut) : (x, z, y), avant = +Y ; régler l’export pour garder l’avant en -Z et l’échelle dans Roblox. « ±x » = paire en miroir. Pour les pièces multiples à x = 0, les répartir de façon cohérente autour de ce point.
- Les positions sont un guide : ajuster pour que les pièces s’emboîtent sans trou ni traversée visible.
- Couleurs : une petite texture palette partagée (6 cases) et des UV posés sur les cases. Les éléments lumineux sont des objets séparés (matériau Neon dans Roblox).
- Animation : chaque pièce mobile est un objet séparé, pivot placé à l’articulation, nommé en clair (ex. Bras_G), prêt pour des Motor6D.
- Limite : moins de 20 000 triangles par mesh. Appliquer les transformations, normales vers l’extérieur.
- Contrôle : rendre face, gauche, arrière, dessus et 3/4, comparer à la fiche, corriger, et donner le nombre réel de triangles.
