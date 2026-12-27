# 36 · MYCÉLIA
**Forêt corrompue / reine fongique** · Boss · cible 11000 tris · hauteur ≈ 12 studs

## Concept
Reine à robe-champignon géante, bois de cerf, racines-tentacules.
**Détail signature :** Spores luminescentes permanentes.

## Palette
- C1 `#4A1F5C`
- C2 `#B23A7A`
- C3 `#F2D7C0`
- C4 `#7DFF8A`
- C5 `#5A3E2B`
- C6 `#FF9F43`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris |
|---|---|---|---|---|---|---|
| Robe-chapeau | 1 | 8x5x8 | 0,2.8,0 | dôme à plis, pois | C1, C2 | 2200 |
| Buste | 1 | 1.8x3x1.4 | 0,6.8,0 | corset d’écorce | C3, C5 | 1320 |
| Tête | 1 | 1.6x1.8x1.6 | 0,9.2,-0.1 | masque pâle, 4 yeux | C3, C4 | 1320 |
| Bois | 2 | 3x3.5x0.8 | ±2,11,0 | ramures à champignons | C5, C6 | 1540 |
| Bras | 2 | 0.6x4x0.6 | ±2,6.4,-0.6 | longs, doigts-racines | C5, C3 | 1100 |
| Chapeaux dorsaux | 5 | 1.8x1.6x1.8 | 0,8,2 | grappe | C2, C6 | 1320 |
| Racines | 8 | 0.8x1x5 | 0,0.6,0 | rampantes | C5, C4 | 2200 |

## Vues
- **Arrière :** Grappe de chapeaux.
- **Dessus :** Corolle de champignons.

## Animations et effets de boss
- **Entrée en scène :** 4 s : un champignon géant s’ouvre et révèle la reine, nuage de spores.
- **Attaque 1 :** Racines-lances surgissant en étoile.
- **Attaque 2 :** Jet de spores en cloche : flaques toxiques persistantes.
- **Ultime :** Floraison fatale : 8 bulbes à détruire avant 10 s, sinon explosion.
- **Phase 2 :** À 50 % : la robe s’ouvre sur une gueule à dents, lumière rose.
- **Mort :** Elle se fane, des fleurs saines poussent sur le corps.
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
