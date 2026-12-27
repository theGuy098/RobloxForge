# 16 · DOCTEUR CORBIN
**Peste médiévale / corbeau** · Rare · cible 6000 tris · hauteur ≈ 8 studs

## Concept
Silhouette haute et maigre, long bec, manteau en cloche, encensoir.
**Détail signature :** Fumée verte en volumes facettés Neon.

## Palette
- C1 `#1E1C24`
- C2 `#3B3446`
- C3 `#E8DCC0`
- C4 `#7A5230`
- C5 `#9CFF57`
- C6 `#A8323A`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Manteau | 1 | 3.4x4.5x2.6 | 0,2.8,0 | cloche à bords en plumes déchiquetées | C1, C2 | 1200 |
| Buste | 1 | 2x2x1.6 | 0,5.2,0 | gilet boutonné, ceintures | C2, C4 | 600 |
| Masque-bec | 1 | 1.2x1.4x3 | 0,6.6,-1.6 | bec cousu, lunettes rondes | C3, C5 | 960 |
| Chapeau | 1 | 3.4x1.6x3.4 | 0,7.6,0 | large bord, bande rouge | C1, C6 | 600 |
| Bras | 2 | 0.6x3x0.6 | ±1.6,4.4,-0.4 | maigres, gants à serres | C1, C4 | 840 |
| Encensoir | 1 | 1.2x1.6x1.2 | 2.2,2,-0.8 | ajouré au bout d’une chaîne | C4, C5 | 720 |
| Fioles | 5 | 0.4x0.8x0.4 | 0,4,-1 | en bandoulière | C5, C6 | 480 |
| Pattes | 2 | 0.8x1x1.6 | ±0.7,0.5,-0.3 | serres dépassant du manteau | C4 | 600 |

## Vues
- **Face :** silhouette haute et maigre, long bec, manteau en cloche, encensoir.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Manteau en plumes et sacoche à fioles.
- **Dessus :** Grand chapeau rond percé par le bec.

## Poses et animations
- **Repos / déplacement :** Démarche raide.
- **Attaque :** Balancier d’encensoir.
- **Spéciale :** Fiole explosive.

## Règles de production
- Style : low-poly stylisé « mobile RPG », facettes nettes (flat shading), arêtes biseautées, silhouette lisible de loin, pièces superposées et liserés contrastés. Aucun cube ou sphère brut.
- Livrable : un script Blender Python (bpy) qui construit le modèle, pièce par pièce, puis exporte un FBX.
- Unités : 1 unité = 1 stud. Positions = centre de la pièce (x, y, z), x = droite du monstre, y = haut, l’AVANT est -Z (convention Roblox). Dans Blender (Z en haut) : (x, z, y), avant = +Y ; régler l’export pour garder l’avant en -Z et l’échelle dans Roblox. « ±x » = paire en miroir. Pour les pièces multiples à x = 0, les répartir de façon cohérente autour de ce point.
- Les positions sont un guide : ajuster pour que les pièces s’emboîtent sans trou ni traversée visible.
- Couleurs : une petite texture palette partagée (6 cases) et des UV posés sur les cases. Les éléments lumineux sont des objets séparés (matériau Neon dans Roblox).
- Animation : chaque pièce mobile est un objet séparé, pivot placé à l’articulation, nommé en clair (ex. Bras_G), prêt pour des Motor6D.
- Limite : moins de 20 000 triangles par mesh. Appliquer les transformations, normales vers l’extérieur.
- Contrôle : rendre face, gauche, arrière, dessus et 3/4, comparer à la fiche, corriger, et donner le nombre réel de triangles.
