# 05 · MAMMOUTH GLACIER
**Âge de glace / bête de guerre** · Boss · cible 8800 tris · hauteur ≈ 10 studs

## Concept
Masse haute en avant, défenses gigantesques en croissant, autel de glace sur le dos.
**Détail signature :** Cristaux de glace translucides (Transparency 0.25).

## Palette
- C1 `#6B4A3A`
- C2 `#A9745B`
- C3 `#BFEFFF`
- C4 `#4FB3E8`
- C5 `#F4F0E6`
- C6 `#C9A24B`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Corps | 1 | 5.5x5x7 | 0,5.5,0.8 | bosse haute, fourrure en 3 rangées de mèches triangulaires | C1, C2 | 1760 |
| Tête | 1 | 3.5x3.5x3 | 0,6.4,-3.6 | front bombé, sourcils givrés | C2, C1 | 1060 |
| Trompe | 1 | 1.2x5x1.6 | 0,3.8,-5.2 | 6 segments, anneaux dorés | C2, C6 | 880 |
| Défenses | 2 | 1x4x4 | ±1.8,4,-5.5 | croissants à 8 sections, embouts de glace | C5, C3, C6 | 1230 |
| Oreilles | 2 | 0.4x2.4x1.8 | ±2.2,6.6,-3 | éventails bordés de givre | C1, C3 | 530 |
| Pattes | 4 | 1.8x3.6x1.8 | ±1.9,1.8,0.8 | colonnes, 3 ongles, bracelets de glace | C1, C5, C3 | 1760 |
| Autel dorsal | 1 | 3x1x3.5 | 0,8.3,0.8 | plateforme en bois sanglée, frises | C6, C1 | 700 |
| Cristaux | 7 | 0.9x2.4x0.9 | 0,9.4,1 | prismes hexagonaux inégaux | C3, C4 | 880 |

## Vues
- **Face :** masse haute en avant, défenses gigantesques en croissant, autel de glace sur le dos.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Glaçons suspendus à la toison et petite queue tressée.
- **Dessus :** Cristaux en couronne sur un dos ovale.

## Poses et animations
- **Repos / déplacement :** Pas lourd.
- **Attaque :** Barrissement givrant.
- **Spéciale :** Charge des défenses.

## Règles de production
- Style : low-poly stylisé « mobile RPG », facettes nettes (flat shading), arêtes biseautées, silhouette lisible de loin, pièces superposées et liserés contrastés. Aucun cube ou sphère brut.
- Livrable : un script Blender Python (bpy) qui construit le modèle, pièce par pièce, puis exporte un FBX.
- Unités : 1 unité = 1 stud. Positions = centre de la pièce (x, y, z), x = droite du monstre, y = haut, l’AVANT est -Z (convention Roblox). Dans Blender (Z en haut) : (x, z, y), avant = +Y ; régler l’export pour garder l’avant en -Z et l’échelle dans Roblox. « ±x » = paire en miroir. Pour les pièces multiples à x = 0, les répartir de façon cohérente autour de ce point.
- Les positions sont un guide : ajuster pour que les pièces s’emboîtent sans trou ni traversée visible.
- Couleurs : une petite texture palette partagée (6 cases) et des UV posés sur les cases. Les éléments lumineux sont des objets séparés (matériau Neon dans Roblox).
- Animation : chaque pièce mobile est un objet séparé, pivot placé à l’articulation, nommé en clair (ex. Bras_G), prêt pour des Motor6D.
- Limite : moins de 20 000 triangles par mesh. Appliquer les transformations, normales vers l’extérieur.
- Contrôle : rendre face, gauche, arrière, dessus et 3/4, comparer à la fiche, corriger, et donner le nombre réel de triangles.
