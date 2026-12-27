# 18 · PHALÈNE ASTRALE
**Cosmos / papillon de nuit** · Légendaire · cible 8000 tris · hauteur ≈ 9 studs

## Concept
Quatre ailes immenses, petit corps duveteux, anneaux planétaires.
**Détail signature :** Croissants et étoiles en relief sur les ailes.

## Palette
- C1 `#1B1E55`
- C2 `#4B3FA6`
- C3 `#F6E7B0`
- C4 `#FF9BE0`
- C5 `#6FF3FF`
- C6 `#FFFFFF`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Thorax | 1 | 1.6x2.4x1.4 | 0,5,0 | col de fourrure en pointes | C3, C6 | 800 |
| Tête | 1 | 1.4x1.4x1.3 | 0,6.8,-0.2 | grands yeux à facettes | C2, C5 | 800 |
| Antennes | 2 | 1.6x2x0.2 | ±1,8.2,-0.2 | plumeuses, étoile au bout | C3 | 640 |
| Ailes hautes | 2 | 5x4.5x0.2 | ±3.4,6.6,0.5 | bord festonné, 3 couches | C1, C2, C4 | 2240 |
| Ailes basses | 2 | 3.5x3.5x0.2 | ±2.6,3.4,0.6 | prolongées en traîne | C2, C4 | 1440 |
| Abdomen | 1 | 1.2x2.6x1.2 | 0,2.6,0.4 | 6 anneaux effilés | C1, C3 | 640 |
| Bras | 4 | 0.3x1.6x0.3 | ±1,4.6,-0.8 | fins, tenant un orbe | C2 | 480 |
| Anneaux | 2 | 4x0.2x4 | 0,4.2,0 | tores inclinés à 25° | C5, C3 | 960 |

## Vues
- **Face :** quatre ailes immenses, petit corps duveteux, anneaux planétaires.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Ailes à constellations et abdomen annelé.
- **Dessus :** Large X avec halo circulaire.

## Poses et animations
- **Repos / déplacement :** Battement lent.
- **Attaque :** Pluie d’étoiles.
- **Spéciale :** Éclipse.

## Règles de production
- Style : low-poly stylisé « mobile RPG », facettes nettes (flat shading), arêtes biseautées, silhouette lisible de loin, pièces superposées et liserés contrastés. Aucun cube ou sphère brut.
- Livrable : un script Blender Python (bpy) qui construit le modèle, pièce par pièce, puis exporte un FBX.
- Unités : 1 unité = 1 stud. Positions = centre de la pièce (x, y, z), x = droite du monstre, y = haut, l’AVANT est -Z (convention Roblox). Dans Blender (Z en haut) : (x, z, y), avant = +Y ; régler l’export pour garder l’avant en -Z et l’échelle dans Roblox. « ±x » = paire en miroir. Pour les pièces multiples à x = 0, les répartir de façon cohérente autour de ce point.
- Les positions sont un guide : ajuster pour que les pièces s’emboîtent sans trou ni traversée visible.
- Couleurs : une petite texture palette partagée (6 cases) et des UV posés sur les cases. Les éléments lumineux sont des objets séparés (matériau Neon dans Roblox).
- Animation : chaque pièce mobile est un objet séparé, pivot placé à l’articulation, nommé en clair (ex. Bras_G), prêt pour des Motor6D.
- Limite : moins de 20 000 triangles par mesh. Appliquer les transformations, normales vers l’extérieur.
- Contrôle : rendre face, gauche, arrière, dessus et 3/4, comparer à la fiche, corriger, et donner le nombre réel de triangles.
