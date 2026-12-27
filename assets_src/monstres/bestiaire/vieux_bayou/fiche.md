# 12 · VIEUX BAYOU
**Marais / crocodile-village** · Boss · cible 9000 tris · hauteur ≈ 8 studs

## Concept
Crocodile long et bas portant une cabane sur pilotis.
**Détail signature :** Lanternes allumées et racines pendantes.

## Palette
- C1 `#4F6B3A`
- C2 `#87995A`
- C3 `#D8C98F`
- C4 `#6B4B32`
- C5 `#FF9D2E`
- C6 `#2F3B33`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Corps | 1 | 4x2.2x6 | 0,2,0 | écailles en plaques, ventre segmenté | C1, C3 | 1440 |
| Tête | 1 | 3x1.4x4 | 0,2.4,-4.8 | museau long, yeux surélevés | C1, C2, C5 | 1260 |
| Mâchoire | 1 | 2.8x0.8x3.6 | 0,1.3,-4.6 | dents alternées | C2, C3 | 900 |
| Pattes | 4 | 1.4x1.6x2 | ±2.6,0.8,0 | écartées, 4 griffes | C1, C3 | 1260 |
| Queue | 1 | 1.8x1.6x6 | 0,1.8,5.8 | 7 segments, double crête | C1, C2 | 1260 |
| Cabane | 1 | 3x2.6x3 | 0,4.6,0.3 | planches, fenêtre éclairée, porte | C4, C5 | 1260 |
| Toit | 1 | 3.8x1.8x3.8 | 0,6.9,0.3 | chaume pentu, cheminée tordue | C3, C4 | 720 |
| Pilotis | 4 | 0.4x1.4x0.4 | ±1.3,3.2,0.3 | poteaux cordés | C4 | 360 |
| Lanternes | 3 | 0.6x0.9x0.6 | ±2,4.5,-1 | suspendues | C5, C6 | 540 |

## Vues
- **Face :** crocodile long et bas portant une cabane sur pilotis.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Longue queue crêtée et barque accrochée.
- **Dessus :** Toit de chaume sur un long fuseau écailleux.

## Poses et animations
- **Repos / déplacement :** Reptation.
- **Attaque :** Roulade de la mort.
- **Spéciale :** Lancer de lanternes.

## Règles de production
- Style : low-poly stylisé « mobile RPG », facettes nettes (flat shading), arêtes biseautées, silhouette lisible de loin, pièces superposées et liserés contrastés. Aucun cube ou sphère brut.
- Livrable : un script Blender Python (bpy) qui construit le modèle, pièce par pièce, puis exporte un FBX.
- Unités : 1 unité = 1 stud. Positions = centre de la pièce (x, y, z), x = droite du monstre, y = haut, l’AVANT est -Z (convention Roblox). Dans Blender (Z en haut) : (x, z, y), avant = +Y ; régler l’export pour garder l’avant en -Z et l’échelle dans Roblox. « ±x » = paire en miroir. Pour les pièces multiples à x = 0, les répartir de façon cohérente autour de ce point.
- Les positions sont un guide : ajuster pour que les pièces s’emboîtent sans trou ni traversée visible.
- Couleurs : une petite texture palette partagée (6 cases) et des UV posés sur les cases. Les éléments lumineux sont des objets séparés (matériau Neon dans Roblox).
- Animation : chaque pièce mobile est un objet séparé, pivot placé à l’articulation, nommé en clair (ex. Bras_G), prêt pour des Motor6D.
- Limite : moins de 20 000 triangles par mesh. Appliquer les transformations, normales vers l’extérieur.
- Contrôle : rendre face, gauche, arrière, dessus et 3/4, comparer à la fiche, corriger, et donner le nombre réel de triangles.
