# 20 · HIPPOCAMPE PALADIN
**Récif corallien / chevalier** · Élite · cible 7100 tris · hauteur ≈ 9 studs

## Concept
Hippocampe dressé en S, lance et bouclier-coquillage.
**Détail signature :** Heaume à crête de corail ramifié.

## Palette
- C1 `#FF7F6A`
- C2 `#FFB89A`
- C3 `#1FA7A0`
- C4 `#F7E9C6`
- C5 `#5B4BB7`
- C6 `#E9C15A`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Poitrail | 1 | 2.4x3x2.2 | 0,5,0 | plaques nacrées annelées | C1, C4, C6 | 1140 |
| Tête | 1 | 1.6x1.8x3 | 0,7.4,-0.9 | museau tubulaire, yeux | C1, C2 | 990 |
| Heaume | 1 | 2x1.8x2 | 0,8.4,-0.4 | coquille et corail | C6, C1, C3 | 850 |
| Queue | 1 | 1.6x4x3 | 0,2,0.6 | enroulée, 10 anneaux, épines | C1, C2 | 1280 |
| Nageoire-cape | 1 | 0.3x4x2.4 | 0,5,2 | 5 rayons et membrane | C5, C3 | 710 |
| Bras | 2 | 0.6x2x0.6 | ±1.5,5,-0.6 | gantelets | C3, C6 | 570 |
| Lance | 1 | 0.8x8x0.8 | 2.2,4.8,-1.2 | corne de narval torsadée | C4, C6 | 710 |
| Bouclier | 1 | 2.6x3x0.6 | -2.2,4.6,-1.4 | coquille Saint-Jacques, perle | C4, C1, C6 | 850 |

## Vues
- **Face :** hippocampe dressé en s, lance et bouclier-coquillage.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Nageoire dorsale en cape ondulante.
- **Dessus :** Profil étroit, bouclier et lance écartés.

## Poses et animations
- **Repos / déplacement :** Flottement.
- **Attaque :** Estocade.
- **Spéciale :** Mur de bulles.

## Règles de production
- Style : low-poly stylisé « mobile RPG », facettes nettes (flat shading), arêtes biseautées, silhouette lisible de loin, pièces superposées et liserés contrastés. Aucun cube ou sphère brut.
- Livrable : un script Blender Python (bpy) qui construit le modèle, pièce par pièce, puis exporte un FBX.
- Unités : 1 unité = 1 stud. Positions = centre de la pièce (x, y, z), x = droite du monstre, y = haut, l’AVANT est -Z (convention Roblox). Dans Blender (Z en haut) : (x, z, y), avant = +Y ; régler l’export pour garder l’avant en -Z et l’échelle dans Roblox. « ±x » = paire en miroir. Pour les pièces multiples à x = 0, les répartir de façon cohérente autour de ce point.
- Les positions sont un guide : ajuster pour que les pièces s’emboîtent sans trou ni traversée visible.
- Couleurs : une petite texture palette partagée (6 cases) et des UV posés sur les cases. Les éléments lumineux sont des objets séparés (matériau Neon dans Roblox).
- Animation : chaque pièce mobile est un objet séparé, pivot placé à l’articulation, nommé en clair (ex. Bras_G), prêt pour des Motor6D.
- Limite : moins de 20 000 triangles par mesh. Appliquer les transformations, normales vers l’extérieur.
- Contrôle : rendre face, gauche, arrière, dessus et 3/4, comparer à la fiche, corriger, et donner le nombre réel de triangles.
