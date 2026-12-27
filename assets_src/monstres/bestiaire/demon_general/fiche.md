# 45 · SHOGUN RAIJIN-ONI
**Yokai / démon général** · Boss · cible 11000 tris · hauteur ≈ 12 studs

## Concept
Oni géant cuirassé, massue kanabo, masque à cornes, bannières.
**Détail signature :** Tatouages bleus Neon.

## Palette
- C1 `#8E1B2D`
- C2 `#1A1A24`
- C3 `#E8B43C`
- C4 `#F4E9D8`
- C5 `#3A7BFF`
- C6 `#5B5F6B`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris |
|---|---|---|---|---|---|---|
| Torse | 1 | 4.6x4x3 | 0,7,0 | armure lacée | C1, C2, C3 | 1760 |
| Tête | 1 | 2.4x2.4x2.4 | 0,10.2,-0.2 | masque à crocs | C1, C4 | 1540 |
| Cornes | 2 | 0.6x2.6x0.8 | ±1,12.2,-0.4 | courbes | C4, C3 | 660 |
| Sode | 2 | 2.6x3x0.8 | ±3.6,8.4,0 | plaques | C2, C3 | 1100 |
| Bras | 2 | 1.6x4.6x1.6 | ±3.4,6,-0.4 | tatoués | C1, C5 | 1540 |
| Jambes | 2 | 2x4.6x2.2 | ±1.5,2.3,0 | hakama | C2, C6 | 1540 |
| Kanabo | 1 | 1.8x10x1.8 | 5,6,-1 | cloutée | C6, C3 | 1760 |
| Bannières | 4 | 1.2x4x0.15 | 0,11,2 | sur hampes | C4, C1 | 1100 |

## Vues
- **Arrière :** Quatre bannières.
- **Dessus :** Cornes et épaules larges.

## Animations et effets de boss
- **Entrée en scène :** 3,5 s : tambours, portail torii, il le traverse en le brisant.
- **Attaque 1 :** Trois coups de kanabo crescendo, fissures électriques.
- **Attaque 2 :** Dash-éclair avec image rémanente.
- **Ultime :** Colère céleste : massue levée, 16 éclairs en motif tournant.
- **Phase 2 :** À 50 % : armure du torse arrachée, peau bleue, aura.
- **Mort :** À genoux, le masque se fend, pétales dispersés.
- **Repos :** respiration lente, pièces flottantes en décalé, aura de particules.
- **Mise en œuvre Roblox :** TweenService / Motor6D, ParticleEmitter, Beam, Trail, PointLight, secousse caméra ; annoncer chaque attaque 0,6 à 1,5 s avant l’impact.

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
