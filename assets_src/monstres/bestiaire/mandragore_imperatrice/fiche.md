# 44 · MANDRAGORE IMPÉRATRICE
**Jardin carnivore / plante reine** · Boss · cible 10000 tris · hauteur ≈ 12 studs

## Concept
Fleur géante à gueule, lianes-bras, bulbe à racines.
**Détail signature :** Pistil lumineux point faible.

## Palette
- C1 `#2F8F3E`
- C2 `#9BD13C`
- C3 `#E8285A`
- C4 `#FFB3C7`
- C5 `#FFD84A`
- C6 `#5B2A55`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris |
|---|---|---|---|---|---|---|
| Bulbe | 1 | 5x3.5x5 | 0,2,0 | nervuré | C1, C6 | 1400 |
| Tige | 1 | 2x6x2 | 0,6,0.4 | segments épineux | C1, C2 | 1400 |
| Gueule | 1 | 3.6x3x3.6 | 0,10,-0.8 | deux lèvres dentées | C3, C4 | 1800 |
| Pétales | 8 | 1.8x4x0.3 | 0,10,0.3 | corolle | C3, C4 | 2000 |
| Pistil | 1 | 0.8x2x0.8 | 0,10,-2.6 | globe Neon | C5 | 600 |
| Lianes | 2 | 0.9x7x0.9 | ±4,5,-1 | à épines | C1, C2 | 1600 |
| Feuilles | 6 | 2.4x0.3x3.4 | 0,3.4,0 | dentelées | C2, C1 | 1200 |

## Vues
- **Arrière :** Feuilles en manteau.
- **Dessus :** Corolle à 8 pétales.

## Animations et effets de boss
- **Entrée en scène :** 3 s : un bourgeon géant éclot en gueule.
- **Attaque 1 :** Plongeon-morsure avec longue extension de tige.
- **Attaque 2 :** Fouets de lianes balayant à deux hauteurs.
- **Ultime :** Chant de la mandragore : ondes soniques, pollen aveuglant.
- **Phase 2 :** À 50 % : 3 têtes filles poussent.
- **Mort :** Se flétrit, graines dorées en butin.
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
