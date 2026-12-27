# 60 · HÉRISSON ORAGEUX
**Prairie / électrique** · Commun · cible 4300 tris · hauteur ≈ 4 studs

## Concept
Hérisson rond aux piquants chargés.
**Détail signature :** Pointes Neon.

## Palette
- C1 `#4C3A63`
- C2 `#F0D6B5`
- C3 `#FFE13B`
- C4 `#62D9FF`
- C5 `#2A2036`
- C6 `#F27A93`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris |
|---|---|---|---|---|---|---|
| Corps | 1 | 3x2.4x3.4 | 0,1.8,0.2 | dos violet | C1, C5 | 1120 |
| Visage | 1 | 1.6x1.4x1.4 | 0,1.6,-1.8 | museau crème | C2 | 690 |
| Piquants | 18 | 0.4x1.6x0.4 | 0,3.2,0.6 | en 3 rangs | C1, C3 | 1290 |
| Yeux | 2 | 0.4x0.5x0.2 | ±0.5,2,-2.1 | vifs | C5, C4 | 340 |
| Oreilles | 2 | 0.6x0.7x0.3 | ±0.8,2.6,-1.4 | rondes | C2, C6 | 340 |
| Pattes | 4 | 0.6x0.7x0.8 | ±1,0.35,0 | petites | C2 | 520 |

## Vues
- **Arrière :** Forêt de piquants.
- **Dessus :** Disque étoilé.

## Poses et animations
- **Repos / déplacement :** Course.
- **Attaque :** Roulade.
- **Spéciale :** Décharge.

## Règles de production
- Style : low-poly stylisé « mobile RPG », facettes nettes (flat shading), arêtes biseautées, silhouette lisible de loin, pièces superposées et liserés contrastés. Aucun cube ou sphère brut.
- Livrable : un script Blender Python (bpy) qui construit le modèle, pièce par pièce, puis exporte un FBX.
- Unités : 1 unité = 1 stud. Positions = centre de la pièce (x, y, z), x = droite du monstre, y = haut, l’AVANT est -Z (convention Roblox). Dans Blender (Z en haut) : (x, z, y), avant = +Y ; régler l’export pour garder l’avant en -Z et l’échelle dans Roblox. « ±x » = paire en miroir. Pour les pièces multiples à x = 0, les répartir de façon cohérente autour de ce point.
- Les positions sont un guide : ajuster pour que les pièces s’emboîtent sans trou ni traversée visible.
- Couleurs : une petite texture palette partagée (6 cases) et des UV posés sur les cases. Les éléments lumineux sont des objets séparés (matériau Neon dans Roblox).
- Animation : chaque pièce mobile est un objet séparé, pivot placé à l’articulation, nommé en clair (ex. Bras_G), prêt pour des Motor6D.
- Fiche : le texte fait foi pour les formes et les détails.
- Limite : moins de 20 000 triangles par mesh. Appliquer les transformations, normales vers l’extérieur.
- Contrôle : rendre face, gauche, arrière, dessus et 3/4, comparer à la fiche, corriger, et donner le nombre réel de triangles.
