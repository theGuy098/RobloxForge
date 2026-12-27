# 32 · THALASSOR
**Océan / léviathan roi** · Boss · cible 12500 tris · hauteur ≈ 13 studs

## Concept
Serpent marin dressé, collerette de nageoires, trident, couronne de corail.
**Détail signature :** Perle géante enchâssée dans le front.

## Palette
- C1 `#063B5C`
- C2 `#0F7C8C`
- C3 `#5CF2D6`
- C4 `#F2E2B0`
- C5 `#FF6B6B`
- C6 `#B8D8FF`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris |
|---|---|---|---|---|---|---|
| Anneaux | 1 | 7x4x7 | 0,2,0 | deux tours, ventre segmenté | C1, C4 | 2250 |
| Buste | 1 | 3.4x5x3 | 0,6.5,0 | écailles en plaques | C1, C2 | 1750 |
| Tête | 1 | 3x2.8x3.8 | 0,10.4,-1 | mâchoires, barbillons | C2, C1, C3 | 2000 |
| Collerette | 9 | 1x3.4x0.2 | 0,10.8,0.6 | nageoires rayonnantes | C3, C5 | 1750 |
| Couronne | 7 | 0.5x2x0.5 | 0,12.5,-0.6 | branches de corail | C5, C4 | 1000 |
| Bras | 2 | 1x3.2x1 | ±2.6,6.6,-0.6 | palmés, brassards | C1, C4 | 1250 |
| Trident | 1 | 2.4x10x0.5 | 3.8,6,-1.4 | 3 pointes barbelées | C4, C3 | 1500 |
| Perle | 1 | 1x1x1 | 0,11.6,-2.6 | sertie | C6, C3 | 1000 |

## Vues
- **Arrière :** Double rangée d’ailerons.
- **Dessus :** Spirale immense.

## Animations et effets de boss
- **Entrée en scène :** 3,5 s : jaillissement hors de l’eau, colonne d’éclaboussures, rugissement avec anneaux soniques.
- **Attaque 1 :** Triple estoc du trident : traînées bleues, geyser à chaque impact.
- **Attaque 2 :** Balayage de queue : mur d’eau qui avance de 40 studs.
- **Ultime :** Abysse (3 s) : tourbillon qui aspire les joueurs, ciel assombri, éclairs, puis explosion d’eau.
- **Phase 2 :** À 50 % : collerette déployée en rouge, 4 tentacules d’eau Neon surgissent.
- **Mort :** Se dissout en pluie, la perle tombe et roule.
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
