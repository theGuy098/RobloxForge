# 38 · ANUBARAK SOBEK
**Nil / dieu crocodile de guerre** · Boss · cible 10500 tris · hauteur ≈ 12 studs

## Concept
Guerrier à tête de crocodile, khépesh géants, cape de sable.
**Détail signature :** Bijoux à gemmes Neon.

## Palette
- C1 `#1F6F55`
- C2 `#E4B94A`
- C3 `#243B6B`
- C4 `#EAD9B0`
- C5 `#C4432B`
- C6 `#53E0C0`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris |
|---|---|---|---|---|---|---|
| Torse | 1 | 4x4x2.6 | 0,7,0 | pectoral à perles | C1, C2, C3 | 1680 |
| Tête | 1 | 2.2x2x4.4 | 0,10,-1.4 | gueule dentée | C1, C4 | 1680 |
| Coiffe | 1 | 4x3x2 | 0,10.8,0.4 | rayée | C3, C2 | 1260 |
| Disque | 1 | 3x3x0.4 | 0,13,0.6 | plumes | C2, C5 | 840 |
| Bras | 2 | 1.4x4.6x1.4 | ±3,6.4,-0.3 | brassards | C1, C2 | 1470 |
| Khépesh | 2 | 1x7x2.4 | ±4.4,5,-1.6 | lames en faucille | C2, C6 | 1470 |
| Jambes | 2 | 1.6x4.4x1.8 | ±1.3,2.2,0 | pagne | C1, C4 | 1260 |
| Cape | 1 | 4x6x0.3 | 0,5,1.8 | lambeaux | C5, C4 | 840 |

## Vues
- **Arrière :** Cape et disque solaire.
- **Dessus :** Museau long et coiffe large.

## Animations et effets de boss
- **Entrée en scène :** 3 s : statue de pierre qui se fissure et s’anime.
- **Attaque 1 :** Croix de khépesh avec deux traînées dorées.
- **Attaque 2 :** Saut écrasant : vague de sable circulaire.
- **Ultime :** Crue du Nil : l’arène s’inonde, 3 mâchoires d’eau surgissent.
- **Phase 2 :** À 50 % : peau qui devient obsidienne, veines d’or.
- **Mort :** Redevient statue puis s’effrite en sable.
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
