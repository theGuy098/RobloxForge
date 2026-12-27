# 40 · VALGRIM
**Nord / roi-givre chevalier** · Boss · cible 10000 tris · hauteur ≈ 12 studs

## Concept
Chevalier géant en armure de glace, épée plantée, loup spectral sur les épaules.
**Détail signature :** Lame en cristal translucide.

## Palette
- C1 `#1C2A44`
- C2 `#5B7FB5`
- C3 `#BDF1FF`
- C4 `#F5F8FF`
- C5 `#C9A24B`
- C6 `#7A1F2B`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris |
|---|---|---|---|---|---|---|
| Cuirasse | 1 | 4.4x4x3 | 0,7,0 | plaques givrées | C1, C2, C5 | 1600 |
| Heaume | 1 | 2x2.4x2.2 | 0,10.4,0 | visière en T Neon | C2, C3 | 1000 |
| Couronne | 7 | 0.4x1.8x0.4 | 0,12,0 | pics de glace | C3, C5 | 800 |
| Épaulières | 2 | 3x2.4x3 | ±3.4,9,0 | glaciers | C2, C4 | 1400 |
| Bras | 2 | 1.4x4.4x1.6 | ±3.4,6,-0.4 | gantelets | C1, C2 | 1200 |
| Jambes | 2 | 1.8x5x2.2 | ±1.3,2.5,0 | grèves | C1, C2 | 1400 |
| Épée | 1 | 2.4x11x0.6 | 0,5.5,-3 | garde en ailes | C3, C5 | 1400 |
| Cape | 1 | 5x7x0.4 | 0,5.5,1.9 | fourrure | C4, C6 | 1200 |

## Vues
- **Arrière :** Cape de fourrure.
- **Dessus :** Couronne de pics et épaules en glaciers.

## Animations et effets de boss
- **Entrée en scène :** 3 s : la glace qui l’enferme éclate, brume au sol.
- **Attaque 1 :** Fente verticale : ligne de stalagmites sur 30 studs.
- **Attaque 2 :** Loup spectral détaché qui charge et revient.
- **Ultime :** Hiver éternel : blizzard, piliers à utiliser comme abri, onde de gel.
- **Phase 2 :** À 50 % : casque brisé, visage spectral, seconde épée de glace.
- **Mort :** Se fige en statue puis se fend en deux.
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
