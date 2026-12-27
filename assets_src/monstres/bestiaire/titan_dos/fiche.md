# 34 · NÉCROLITHE
**Nécropole / titan d’os** · Boss · cible 11500 tris · hauteur ≈ 14 studs

## Concept
Squelette géant sortant de terre, tombe sur le dos, faux d’os.
**Détail signature :** Âme verte enfermée dans les côtes.

## Palette
- C1 `#E6DCC3`
- C2 `#A89C80`
- C3 `#2B2433`
- C4 `#7CFF6B`
- C5 `#6A2C7A`
- C6 `#8C5A2B`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris |
|---|---|---|---|---|---|---|
| Cage thoracique | 1 | 5x5x3.4 | 0,8,0 | côtes séparées | C1, C2 | 2070 |
| Crâne | 1 | 2.8x3x3 | 0,12.4,-0.8 | couronne brisée, orbites Neon | C1, C3, C4 | 1840 |
| Âme | 1 | 1.8x2x1.8 | 0,8,0 | flamme | C4 | 920 |
| Bras | 2 | 1.4x7x1.4 | ±4,7,-0.8 | humérus, radius, doigts | C1, C2 | 2300 |
| Bassin | 1 | 3.4x1.6x2.4 | 0,4.8,0 | os soudés | C2, C3 | 920 |
| Vertèbres | 9 | 1.2x0.6x1.2 | 0,5,1 | colonne | C1 | 1150 |
| Stèles | 4 | 1.2x2.6x0.5 | 0,11,2 | inclinées, mousse | C2, C5 | 920 |
| Faux | 1 | 5x12x0.6 | 5.4,7,-1.4 | lame faite d’une mâchoire | C1, C6, C4 | 1380 |

## Vues
- **Arrière :** Stèles plantées dans l’échine.
- **Dessus :** Cage thoracique en éventail.

## Animations et effets de boss
- **Entrée en scène :** 3,5 s : le sol se fend, une main puis le crâne sortent, poussière et corbeaux.
- **Attaque 1 :** Fauche 270° avec croissant spectral projeté.
- **Attaque 2 :** Poing planté : des mains d’os jaillissent en ligne jusqu’au joueur.
- **Ultime :** Moisson : 20 âmes montent vers la cage, onde verte en 3 anneaux.
- **Phase 2 :** À 50 % : se détache du sol, moitié basse remplacée par une tornade d’os.
- **Mort :** Les os s’écroulent, l’âme s’échappe vers le ciel.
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
