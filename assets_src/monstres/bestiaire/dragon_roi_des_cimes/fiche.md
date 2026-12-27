# 84 · ORAGEON, ROI DES CIMES
**Pics des Dragons / boss dragon de tempête** · Boss · cible 13000 tris · hauteur ≈ 15 studs

## Concept
Immense dragon bipède couronné, ailes comme des nuages d’orage, marteau-queue.
**Détail signature :** Paratonnerres-cornes reliés par des arcs électriques permanents.

## Palette
- C1 `#2C2F5B`
- C2 `#4B4F8F`
- C3 `#8A8FD1`
- C4 `#E9E6FF`
- C5 `#FFD84D`
- C6 `#66E8FF`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Torse | 1 | 4.4x5x3.4 | 0,7,0 | plaques en chevrons, cœur d’orage | C1, C3 | 1820 |
| Tête | 1 | 3x2.6x3.6 | 0,11.2,-1.8 | mâchoire lourde, yeux électriques | C1, C2, C6 (Neon) | 1270 |
| Cornes-paratonnerres | 4 | 0.6x3x0.8 | 0,13.4,-1 | à x ±0.8 et ±1.8, pointes dorées | C5, C4 | 1020 |
| Arcs électriques | 6 | 0.2x0.2x1.6 | 0,13.8,-1 | zigzags entre les cornes | C6 (Neon) | 440 |
| Ailes | 2 | 8x6x1 | ±6.5,9,1.5 | membrane en volutes de nuages | C2, C3 | 2890 |
| Bras | 2 | 1.6x3.8x1.8 | ±3,7,-1 | griffes crochues | C1, C2 | 1360 |
| Jambes | 2 | 2x5x2.6 | ±1.8,2.5,0.4 | cuirasses dorées aux genoux | C1, C5 | 1870 |
| Tambours dorsaux | 5 | 1.4x1.4x0.5 | 0,9.5,2.4 | disques en arc de cercle | C5, C4 | 960 |
| Queue-marteau | 1 | 2x2x7 | 0,3.5,5 | masse cristalline au bout | C1, C3, C6 | 1370 |

## Vues
- **Face :** immense dragon bipède couronné, ailes comme des nuages d’orage, marteau-queue.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Tambours d’écailles en demi-cercle chargeant la foudre.
- **Dessus :** Ailes en fer à cheval autour d’une couronne d’arcs.

## Animations et effets de boss
- **Entrée en scène :** Descend dans un éclair géant.
- **Attaque 1 :** Morsure foudroyante.
- **Attaque 2 :** Coup de queue-marteau.
- **Ultime :** Jugement céleste : colonnes de foudre annoncées au sol.
- **Phase 2 (à 50 %) :** Les écailles deviennent blanches, double souffle.
- **Mort :** Retombe en pluie et l’arc-en-ciel apparaît.
- **Repos :** respiration lente, aura de particules.
- **Mise en œuvre Roblox :** TweenService / Motor6D, ParticleEmitter, Beam, Trail, PointLight, secousse caméra ; annoncer chaque attaque 0,6 à 1,5 s avant l’impact.

## Règles de production
- Style : low-poly stylisé « mobile RPG », facettes nettes (flat shading), arêtes biseautées, silhouette lisible de loin, pièces superposées et liserés contrastés. Aucun cube ou sphère brut.
- Livrable : un script Blender Python (bpy) qui construit le modèle, pièce par pièce, puis exporte un FBX.
- Unités : 1 unité = 1 stud. Positions = centre de la pièce (x, y, z), x = droite du monstre, y = haut, l’AVANT est -Z (convention Roblox). Dans Blender (Z en haut) : (x, z, y), avant = +Y ; régler l’export pour garder l’avant en -Z et l’échelle dans Roblox. « ±x » = paire en miroir. Pour les pièces multiples à x = 0, les répartir de façon cohérente autour de ce point.
- Les positions sont un guide : ajuster pour que les pièces s’emboîtent sans trou ni traversée visible.
- Couleurs : une petite texture palette partagée (6 cases) et des UV posés sur les cases. Les éléments lumineux sont des objets séparés (matériau Neon dans Roblox).
- Animation : chaque pièce mobile est un objet séparé, pivot placé à l’articulation, nommé en clair (ex. Bras_G), prêt pour des Motor6D.
- Fiche : le texte fait foi pour le contenu et les dimensions donnent les proportions. La planche du monstre, si elle est jointe, fait foi pour le design.
- Finition : formes sculptées à facettes, visage modelé, griffes, liserés et détails du thème ; aucune pièce qui flotte sans que la fiche le demande.
- Limite : moins de 20 000 triangles par mesh. Appliquer les transformations, normales vers l’extérieur.
- Contrôle : rendre face, gauche, arrière, dessus et 3/4, comparer à la fiche, corriger, et donner le nombre réel de triangles.
