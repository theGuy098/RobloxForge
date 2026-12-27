# 53 · ABEILLE OUVRIÈRE ROYALE
**Ruche / insecte** · Commun · cible 4000 tris · hauteur ≈ 5 studs

## Concept
Abeille dodue en tablier avec pot de miel.
**Détail signature :** Miel translucide.

## Palette
- C1 `#FFC21F`
- C2 `#2A1E14`
- C3 `#FFF0B8`
- C4 `#9EE6FF`
- C5 `#C9781E`
- C6 `#E55353`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris |
|---|---|---|---|---|---|---|
| Abdomen | 1 | 2.4x2.4x3 | 0,2.6,1 | rayé | C1, C2 | 960 |
| Thorax | 1 | 1.8x1.8x1.6 | 0,3.2,-0.8 | duvet | C1, C3 | 560 |
| Tête | 1 | 2x1.8x1.6 | 0,4.4,-1.6 | yeux noirs | C1, C2 | 720 |
| Ailes | 2 | 2.4x1.8x0.1 | ±1.8,4.6,0 | facettées | C4 | 480 |
| Pot | 1 | 1.4x1.6x1.4 | 0,2,-2.2 | cuillère | C5, C3 | 560 |
| Bras | 2 | 0.4x1.4x0.4 | ±1.1,2.8,-1.6 | courts | C2 | 400 |
| Dard | 1 | 0.5x0.5x1.2 | 0,2.2,3 | pointu | C2, C6 | 320 |

## Vues
- **Arrière :** Rayures et dard.
- **Dessus :** Ailes en V.

## Poses et animations
- **Repos / déplacement :** Bourdonnement.
- **Attaque :** Dard.
- **Spéciale :** Jet de miel.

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

## Consigne du tri
garde le pot de miel (l'apiculteur du village), tablier en cuir usé
