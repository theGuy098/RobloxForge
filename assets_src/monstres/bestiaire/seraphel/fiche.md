# 33 · SÉRAPHEL
**Ange déchu / horloge céleste** · Boss · cible 12000 tris · hauteur ≈ 12 studs

## Concept
Figure ailée à 6 ailes, anneaux dorés tournants, visage remplacé par un œil.
**Détail signature :** Anneaux indépendants autour du buste.

## Palette
- C1 `#F7F3E8`
- C2 `#D9A93A`
- C3 `#3B1E5E`
- C4 `#8E5BD9`
- C5 `#FF3D7F`
- C6 `#7FF0FF`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris |
|---|---|---|---|---|---|---|
| Buste | 1 | 2.4x4x1.8 | 0,6.5,0 | armure à plis, gemme | C1, C2, C3 | 1680 |
| Œil-tête | 1 | 2x2x2 | 0,9.6,0 | globe serti | C1, C5, C6 | 1440 |
| Ailes hautes | 2 | 6x4x0.4 | ±4,10,0.8 | plumes-lames | C1, C2 | 2400 |
| Ailes basses | 4 | 5x3x0.4 | ±3.6,6,1 | deux paires étagées | C4, C3 | 2640 |
| Anneaux | 3 | 9x0.4x9 | 0,7,0 | gravés, inclinés | C2, C6 | 1920 |
| Bras | 4 | 0.6x3x0.6 | ±2,6.6,-0.8 | fins, gantelets | C1, C2 | 1200 |
| Traîne | 1 | 2x4x2 | 0,2.6,0 | voiles en spirale | C3, C4 | 720 |

## Vues
- **Arrière :** Trois paires d’ailes et roue dentée.
- **Dessus :** Trois anneaux concentriques.

## Animations et effets de boss
- **Entrée en scène :** 4 s : descente dans un pilier de lumière, les ailes s’ouvrent paire par paire.
- **Attaque 1 :** 12 lances de lumière matérialisées en arc puis tirées une par une, Beam + impact.
- **Attaque 2 :** Rayon de l’œil en balayage 120°, sol vitrifié Neon.
- **Ultime :** Jugement : les anneaux s’élargissent à 30 studs, compte à rebours de 12 runes, flash blanc.
- **Phase 2 :** À 40 % : ailes blanches qui deviennent violettes, halo brisé, double vitesse.
- **Mort :** Les anneaux tombent un à un, l’ange se replie en une sphère qui s’éteint.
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
