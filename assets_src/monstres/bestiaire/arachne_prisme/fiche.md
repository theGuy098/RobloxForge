# 13 · ARACHNE PRISME
**Cavernes de cristal / araignée** · Élite · cible 7000 tris · hauteur ≈ 6 studs

## Concept
Araignée haute sur pattes en lames de cristal, abdomen-géode.
**Détail signature :** Cristaux translucides au dégradé rose-cyan.

## Palette
- C1 `#2A1E4F`
- C2 `#5B3FA8`
- C3 `#9EF0FF`
- C4 `#FF8AD8`
- C5 `#D9D4F5`
- C6 `#1A1426`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Céphalothorax | 1 | 2.2x1.6x2.4 | 0,3.2,-0.8 | carapace facettée, diadème | C1, C2 | 840 |
| Abdomen-géode | 1 | 3.6x3x3.8 | 0,3.8,2 | coque fendue | C1, C6 | 1120 |
| Cristaux | 12 | 0.7x2x0.7 | 0,5,2.2 | prismes jaillissant de la fente | C3, C4 | 1260 |
| Yeux | 8 | 0.35x0.35x0.2 | 0,3.5,-2 | 2 gros et 6 petits en arc | C3 | 420 |
| Crocs | 2 | 0.5x1.4x0.6 | ±0.5,2.2,-2.1 | lames translucides | C5, C3 | 420 |
| Pattes | 8 | 0.6x4x3.2 | ±3,2.4,0 | 3 segments, pointe de cristal, joints sertis | C2, C1, C3 | 2660 |
| Pédipalpes | 2 | 0.4x1x1.2 | ±1,2.8,-2.2 | petites pinces | C2 | 280 |

## Vues
- **Face :** araignée haute sur pattes en lames de cristal, abdomen-géode.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Géode ouverte remplie de pointes.
- **Dessus :** Étoile à 8 branches.

## Poses et animations
- **Repos / déplacement :** Marche alternée.
- **Attaque :** Plongée des crocs.
- **Spéciale :** Toile de lumière.

## Règles de production
- Style : low-poly stylisé « mobile RPG », facettes nettes (flat shading), arêtes biseautées, silhouette lisible de loin, pièces superposées et liserés contrastés. Aucun cube ou sphère brut.
- Livrable : un script Blender Python (bpy) qui construit le modèle, pièce par pièce, puis exporte un FBX.
- Unités : 1 unité = 1 stud. Positions = centre de la pièce (x, y, z), x = droite du monstre, y = haut, l’AVANT est -Z (convention Roblox). Dans Blender (Z en haut) : (x, z, y), avant = +Y ; régler l’export pour garder l’avant en -Z et l’échelle dans Roblox. « ±x » = paire en miroir. Pour les pièces multiples à x = 0, les répartir de façon cohérente autour de ce point.
- Les positions sont un guide : ajuster pour que les pièces s’emboîtent sans trou ni traversée visible.
- Couleurs : une petite texture palette partagée (6 cases) et des UV posés sur les cases. Les éléments lumineux sont des objets séparés (matériau Neon dans Roblox).
- Animation : chaque pièce mobile est un objet séparé, pivot placé à l’articulation, nommé en clair (ex. Bras_G), prêt pour des Motor6D.
- Limite : moins de 20 000 triangles par mesh. Appliquer les transformations, normales vers l’extérieur.
- Contrôle : rendre face, gauche, arrière, dessus et 3/4, comparer à la fiche, corriger, et donner le nombre réel de triangles.
