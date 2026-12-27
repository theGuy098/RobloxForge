# 14 · SCAPHANDRIER NOYÉ
**Épave hantée / revenant** · Élite · cible 6700 tris · hauteur ≈ 8 studs

## Concept
Scaphandre massif flottant, ancre traînée, tentacules à la place des jambes.
**Détail signature :** Flamme spectrale visible derrière la grille du casque.

## Palette
- C1 `#3E5F5A`
- C2 `#B9853D`
- C3 `#7CFFD2`
- C4 `#5A4632`
- C5 `#C9D6C4`
- C6 `#1C2B33`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Casque | 1 | 2.8x2.8x2.8 | 0,6.4,0 | sphère boulonnée, 3 hublots à grille | C2, C3, C6 | 1200 |
| Col | 1 | 3.6x0.8x3 | 0,5,0 | plaque à 10 gros rivets | C2 | 400 |
| Torse | 1 | 3x2.4x2.2 | 0,3.8,0 | combinaison plissée, harnais, plomb | C1, C4 | 940 |
| Bras | 2 | 1.2x3x1.2 | ±2.2,3.8,-0.3 | manches gonflées, gants épais | C1, C4 | 940 |
| Tentacules | 6 | 0.8x3x0.8 | 0,1.5,0 | spectraux, ventouses | C3, C5 | 1340 |
| Ancre | 1 | 3x4.5x0.8 | 3.4,2.4,-0.5 | rouillée, coquillages | C4, C2 | 940 |
| Chaîne | 1 | 0.5x2x2 | 2.6,3,-0.8 | 9 maillons | C6 | 400 |
| Bouteilles | 2 | 0.9x2.4x0.9 | ±0.7,4.2,1.5 | cylindres à valves et tuyaux | C2, C5 | 540 |

## Vues
- **Face :** scaphandre massif flottant, ancre traînée, tentacules à la place des jambes.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Deux bouteilles et tuyaux serpentants.
- **Dessus :** Casque rond, ancre décalée à droite.

## Poses et animations
- **Repos / déplacement :** Dérive lente.
- **Attaque :** Coup d’ancre circulaire.
- **Spéciale :** Bulle-prison.

## Règles de production
- Style : low-poly stylisé « mobile RPG », facettes nettes (flat shading), arêtes biseautées, silhouette lisible de loin, pièces superposées et liserés contrastés. Aucun cube ou sphère brut.
- Livrable : un script Blender Python (bpy) qui construit le modèle, pièce par pièce, puis exporte un FBX.
- Unités : 1 unité = 1 stud. Positions = centre de la pièce (x, y, z), x = droite du monstre, y = haut, l’AVANT est -Z (convention Roblox). Dans Blender (Z en haut) : (x, z, y), avant = +Y ; régler l’export pour garder l’avant en -Z et l’échelle dans Roblox. « ±x » = paire en miroir. Pour les pièces multiples à x = 0, les répartir de façon cohérente autour de ce point.
- Les positions sont un guide : ajuster pour que les pièces s’emboîtent sans trou ni traversée visible.
- Couleurs : une petite texture palette partagée (6 cases) et des UV posés sur les cases. Les éléments lumineux sont des objets séparés (matériau Neon dans Roblox).
- Animation : chaque pièce mobile est un objet séparé, pivot placé à l’articulation, nommé en clair (ex. Bras_G), prêt pour des Motor6D.
- Limite : moins de 20 000 triangles par mesh. Appliquer les transformations, normales vers l’extérieur.
- Contrôle : rendre face, gauche, arrière, dessus et 3/4, comparer à la fiche, corriger, et donner le nombre réel de triangles.

## Consigne du tri
cuivre et cuir, rien de moderne
