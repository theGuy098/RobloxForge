# 15 · KANIDONO
**Japon féodal / crabe samouraï** · Boss · cible 7800 tris · hauteur ≈ 7 studs

## Concept
Crabe très large, armure laquée, deux pinces-katanas.
**Détail signature :** Masque menpo et croissant doré sur le kabuto.

## Palette
- C1 `#B3202A`
- C2 `#1B1B24`
- C3 `#E5B84B`
- C4 `#F2E6D0`
- C5 `#2E7D6B`
- C6 `#E86A3A`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Carapace | 1 | 5x2.4x3.6 | 0,3,0 | lamelles d’armure lacées en 4 rangs | C1, C2, C3 | 1410 |
| Kabuto | 1 | 3x1.6x2.6 | 0,4.8,-0.3 | casque, croissant frontal | C2, C3 | 940 |
| Visage | 1 | 2x1.2x0.6 | 0,3.2,-2 | menpo grimaçant, yeux sur tiges | C1, C4, C6 | 780 |
| Pinces-katanas | 2 | 1.6x3x4 | ±3.8,2.8,-2 | pince basse, lame haute courbe, garde ronde | C1, C4, C3 | 1870 |
| Sode | 2 | 1.6x2x0.5 | ±3,4,0 | épaulières à plaques | C1, C2, C3 | 780 |
| Pattes | 6 | 0.8x2.4x2 | ±3,1.2,0.6 | pointues, jambières | C6, C2 | 1400 |
| Bannière | 1 | 1.8x3.5x0.1 | 0,6,1.8 | emblème de vague original | C4, C5, C3 | 620 |

## Vues
- **Face :** crabe très large, armure laquée, deux pinces-katanas.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Bannière sashimono dressée.
- **Dessus :** Hexagone large, pinces en avant.

## Poses et animations
- **Repos / déplacement :** Pas latéral.
- **Attaque :** Iaï croisé.
- **Spéciale :** Carapace-forteresse.

## Règles de production
- Style : low-poly stylisé « mobile RPG », facettes nettes (flat shading), arêtes biseautées, silhouette lisible de loin, pièces superposées et liserés contrastés. Aucun cube ou sphère brut.
- Livrable : un script Blender Python (bpy) qui construit le modèle, pièce par pièce, puis exporte un FBX.
- Unités : 1 unité = 1 stud. Positions = centre de la pièce (x, y, z), x = droite du monstre, y = haut, l’AVANT est -Z (convention Roblox). Dans Blender (Z en haut) : (x, z, y), avant = +Y ; régler l’export pour garder l’avant en -Z et l’échelle dans Roblox. « ±x » = paire en miroir. Pour les pièces multiples à x = 0, les répartir de façon cohérente autour de ce point.
- Les positions sont un guide : ajuster pour que les pièces s’emboîtent sans trou ni traversée visible.
- Couleurs : une petite texture palette partagée (6 cases) et des UV posés sur les cases. Les éléments lumineux sont des objets séparés (matériau Neon dans Roblox).
- Animation : chaque pièce mobile est un objet séparé, pivot placé à l’articulation, nommé en clair (ex. Bras_G), prêt pour des Motor6D.
- Limite : moins de 20 000 triangles par mesh. Appliquer les transformations, normales vers l’extérieur.
- Contrôle : rendre face, gauche, arrière, dessus et 3/4, comparer à la fiche, corriger, et donner le nombre réel de triangles.
