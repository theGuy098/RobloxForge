# 37 · OMEGA-9
**Arme orbitale / méca final** · Boss · cible 14000 tris · hauteur ≈ 15 studs

## Concept
Méca blanc anguleux, canon dorsal, lames flottantes, réacteurs.
**Détail signature :** Noyau rotatif dans la poitrine.

## Palette
- C1 `#EEF1F6`
- C2 `#2A2F3D`
- C3 `#FF3B30`
- C4 `#00D5FF`
- C5 `#FFB800`
- C6 `#6B7385`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris |
|---|---|---|---|---|---|---|
| Torse | 1 | 5x4.4x3.4 | 0,9,0 | plaques superposées | C1, C2, C6 | 2240 |
| Noyau | 1 | 2x2x1 | 0,9,-1.9 | anneaux rotatifs | C4, C3 | 1120 |
| Tête | 1 | 1.8x1.6x2 | 0,12.4,-0.3 | visière fine, antennes | C1, C2, C3 | 1120 |
| Épaulières | 2 | 3x2.4x3 | ±4,11,0 | chevrons | C1, C5 | 1680 |
| Bras | 2 | 1.6x5.5x1.8 | ±4.4,7,-0.2 | vérins, poings | C2, C1 | 1960 |
| Jambes | 2 | 2x6x2.6 | ±1.8,3,0 | propulseurs aux mollets | C1, C6 | 2240 |
| Canon | 1 | 2.2x2.2x8 | 0,13,2 | replié sur le dos | C2, C4 | 1960 |
| Drones-lames | 6 | 0.8x4x0.3 | 0,11,3 | en couronne | C1, C3 | 1680 |

## Vues
- **Arrière :** Réacteurs et canon replié.
- **Dessus :** Étoile de 6 lames.

## Animations et effets de boss
- **Entrée en scène :** 4 s : largage depuis le ciel, atterrissage en cratère, plaques qui se verrouillent.
- **Attaque 1 :** Rafale de missiles en éventail avec traînées de fumée.
- **Attaque 2 :** 6 drones-lames forment un laser hexagonal qui rétrécit.
- **Ultime :** Canon Omega : charge 3 s, déploiement, rayon géant qui balaie, écran qui tremble.
- **Phase 2 :** À 40 % : armure éjectée, squelette rouge, vitesse x1,5 et images rémanentes.
- **Mort :** Courts-circuits en chaîne, effondrement, explosion en dôme.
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
