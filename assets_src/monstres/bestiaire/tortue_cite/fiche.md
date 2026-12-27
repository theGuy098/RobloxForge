# 42 · TITANOTORTUE BABYLONE
**Antiquité / cité sur carapace** · Boss · cible 13500 tris · hauteur ≈ 14 studs

## Concept
Tortue colossale portant une ziggourat et des jardins suspendus.
**Détail signature :** Cascades en plans animés.

## Palette
- C1 `#5E7A45`
- C2 `#8FA35E`
- C3 `#D9B77A`
- C4 `#B5562F`
- C5 `#3FC1C9`
- C6 `#F2E9D0`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris |
|---|---|---|---|---|---|---|
| Carapace | 1 | 10x5x12 | 0,6,0 | écailles-remparts | C1, C2 | 2700 |
| Tête | 1 | 3x2.8x4 | 0,5,-7.6 | bec crochu | C2, C1 | 1620 |
| Pattes | 4 | 3x4x3 | ±4.4,2,0 | griffes de pierre | C2, C1 | 2430 |
| Ziggourat | 1 | 5x4x5 | 0,10.5,0.4 | 4 étages, escaliers | C3, C4, C6 | 2430 |
| Jardins | 8 | 1.4x1.6x1.4 | 0,9,1 | arbres et lianes | C1, C2 | 1620 |
| Balistes | 4 | 1x1x2.4 | ±3.4,8.6,-2 | bois et bronze | C4, C3 | 1350 |
| Queue | 1 | 2x2x5 | 0,3.6,8 | massue | C2, C3 | 1350 |

## Vues
- **Arrière :** Queue-massue et aqueduc.
- **Dessus :** Cité carrée sur ovale.

## Animations et effets de boss
- **Entrée en scène :** 4 s : la colline bouge, la tête sort, oiseaux qui s’envolent.
- **Attaque 1 :** Piétinement : 3 anneaux de poussière successifs.
- **Attaque 2 :** Balistes de la cité tirant des javelots.
- **Ultime :** Effondrement du ciel : rentre dans sa carapace et tournoie, ricochets.
- **Phase 2 :** À 50 % : la ziggourat s’ouvre et révèle un canon de cristal.
- **Mort :** S’endort, la cité reste comme décor.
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
