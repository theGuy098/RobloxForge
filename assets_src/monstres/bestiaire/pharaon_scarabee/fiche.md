# 07 · PHARAON SCARABION
**Égypte antique / momie volante** · Boss · cible 8200 tris · hauteur ≈ 9 studs

## Concept
Buste royal flottant, grandes ailes de scarabée déployées, bas du corps en bandelettes.
**Détail signature :** Œil central du pectoral en Neon.

## Palette
- C1 `#1F4E8C`
- C2 `#E7B93F`
- C3 `#2BB3A3`
- C4 `#EBDDB8`
- C5 `#3A2416`
- C6 `#FF4D3D`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Torse | 1 | 2.6x3x1.6 | 0,5,0 | pectoral large à 3 rangées de perles | C2, C1, C3 | 1150 |
| Tête | 1 | 1.6x1.8x1.5 | 0,7.2,-0.2 | masque doré, barbe tressée, yeux luisants | C2, C6 | 980 |
| Némès | 1 | 2.8x2.4x1.8 | 0,7.5,0 | coiffe rayée, cobra frontal | C1, C2 | 980 |
| Disque solaire | 1 | 3x3x0.4 | 0,8,1 | anneau à 12 rayons | C2, C6 | 660 |
| Ailes | 2 | 4.5x4x0.4 | ±3.8,5.8,0.8 | 3 rangées de plumes-lames étagées | C1, C3, C2 | 2130 |
| Bras | 2 | 0.8x2.8x0.8 | ±1.8,4.8,-0.4 | bandelettes, bracelets larges | C4, C2 | 820 |
| Sceptres | 2 | 0.4x3.5x0.6 | ±2.2,4,-1.2 | crosse et fléau | C2, C1 | 660 |
| Queue de bandelettes | 1 | 1.8x3.5x1.8 | 0,1.8,0 | spirale effilée, bouts flottants | C4, C5 | 820 |

## Vues
- **Face :** buste royal flottant, grandes ailes de scarabée déployées, bas du corps en bandelettes.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Disque solaire et pans de bandelettes.
- **Dessus :** Envergure en croissant, coiffe triangulaire.

## Poses et animations
- **Repos / déplacement :** Lévitation.
- **Attaque :** Rayon du disque.
- **Spéciale :** Tourbillon de sable.

## Règles de production
- Style : low-poly stylisé « mobile RPG », facettes nettes (flat shading), arêtes biseautées, silhouette lisible de loin, pièces superposées et liserés contrastés. Aucun cube ou sphère brut.
- Livrable : un script Blender Python (bpy) qui construit le modèle, pièce par pièce, puis exporte un FBX.
- Unités : 1 unité = 1 stud. Positions = centre de la pièce (x, y, z), x = droite du monstre, y = haut, l’AVANT est -Z (convention Roblox). Dans Blender (Z en haut) : (x, z, y), avant = +Y ; régler l’export pour garder l’avant en -Z et l’échelle dans Roblox. « ±x » = paire en miroir. Pour les pièces multiples à x = 0, les répartir de façon cohérente autour de ce point.
- Les positions sont un guide : ajuster pour que les pièces s’emboîtent sans trou ni traversée visible.
- Couleurs : une petite texture palette partagée (6 cases) et des UV posés sur les cases. Les éléments lumineux sont des objets séparés (matériau Neon dans Roblox).
- Animation : chaque pièce mobile est un objet séparé, pivot placé à l’articulation, nommé en clair (ex. Bras_G), prêt pour des Motor6D.
- Limite : moins de 20 000 triangles par mesh. Appliquer les transformations, normales vers l’extérieur.
- Contrôle : rendre face, gauche, arrière, dessus et 3/4, comparer à la fiche, corriger, et donner le nombre réel de triangles.
