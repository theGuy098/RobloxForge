# 22 · GRENOUILLE ALAMBIC
**Laboratoire toxique / mutant** · Commun · cible 4800 tris · hauteur ≈ 6 studs

## Concept
Grenouille ronde avec cuve de produit sur le dos.
**Détail signature :** Liquide Neon visible dans le verre.

## Palette
- C1 `#7ED321`
- C2 `#3F7A2A`
- C3 `#F5E663`
- C4 `#A24BD6`
- C5 `#9FD8E0`
- C6 `#3A3A44`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Corps | 1 | 4x3x3.5 | 0,2.2,0 | ventre à plis, pustules | C1, C3 | 1160 |
| Yeux | 2 | 1.4x1.4x1.4 | ±1.3,4.2,-0.8 | globes saillants, pupilles en croix | C3, C6 | 670 |
| Bouche | 1 | 3.4x0.6x1 | 0,2.6,-1.8 | large, langue amovible | C4, C2 | 380 |
| Pattes avant | 2 | 0.9x2x1.2 | ±2.2,1,-1.2 | 3 doigts à ventouses | C1, C2 | 580 |
| Cuisses | 2 | 1.4x2x2.6 | ±2.5,1.2,0.8 | repliées, palmes | C2, C1 | 670 |
| Cuve | 1 | 2.6x2.8x2.6 | 0,4.6,1.2 | dôme de verre cerclé | C5, C6, C1 | 670 |
| Tuyaux | 3 | 0.4x2x1.6 | 0,4,0.2 | coudés vers la nuque | C6, C4 | 380 |
| Harnais | 1 | 4.2x0.5x3.7 | 0,3,0 | sangles et cadran | C6, C3 | 290 |

## Vues
- **Face :** grenouille ronde avec cuve de produit sur le dos.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Grande cuve à bulles et tuyaux.
- **Dessus :** Ovale surmonté d’un dôme de verre.

## Poses et animations
- **Repos / déplacement :** Bonds.
- **Attaque :** Coup de langue.
- **Spéciale :** Geyser acide.

## Règles de production
- Style : low-poly stylisé « mobile RPG », facettes nettes (flat shading), arêtes biseautées, silhouette lisible de loin, pièces superposées et liserés contrastés. Aucun cube ou sphère brut.
- Livrable : un script Blender Python (bpy) qui construit le modèle, pièce par pièce, puis exporte un FBX.
- Unités : 1 unité = 1 stud. Positions = centre de la pièce (x, y, z), x = droite du monstre, y = haut, l’AVANT est -Z (convention Roblox). Dans Blender (Z en haut) : (x, z, y), avant = +Y ; régler l’export pour garder l’avant en -Z et l’échelle dans Roblox. « ±x » = paire en miroir. Pour les pièces multiples à x = 0, les répartir de façon cohérente autour de ce point.
- Les positions sont un guide : ajuster pour que les pièces s’emboîtent sans trou ni traversée visible.
- Couleurs : une petite texture palette partagée (6 cases) et des UV posés sur les cases. Les éléments lumineux sont des objets séparés (matériau Neon dans Roblox).
- Animation : chaque pièce mobile est un objet séparé, pivot placé à l’articulation, nommé en clair (ex. Bras_G), prêt pour des Motor6D.
- Limite : moins de 20 000 triangles par mesh. Appliquer les transformations, normales vers l’extérieur.
- Contrôle : rendre face, gauche, arrière, dessus et 3/4, comparer à la fiche, corriger, et donner le nombre réel de triangles.
