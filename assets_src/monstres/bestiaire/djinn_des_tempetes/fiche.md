# 35 · ZÉPHYRION
**Tempête / djinn des vents** · Boss · cible 10500 tris · hauteur ≈ 12 studs

## Concept
Buste musclé sur tornade, quatre bras, tambours de tonnerre.
**Détail signature :** Tornade faite de disques animés.

## Palette
- C1 `#2E5BD6`
- C2 `#6FB7FF`
- C3 `#F4F7FF`
- C4 `#FFD83D`
- C5 `#7A4BC2`
- C6 `#C98A3A`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris |
|---|---|---|---|---|---|---|
| Torse | 1 | 4x3.6x2.6 | 0,8,0 | pectoraux, collier | C1, C2, C6 | 1680 |
| Tête | 1 | 1.8x2x1.8 | 0,10.8,-0.2 | barbe en nuage, chignon | C1, C3, C4 | 1260 |
| Bras | 4 | 1.2x3.6x1.2 | ±3,8,-0.4 | bracelets d’or | C1, C6 | 2310 |
| Tambours | 6 | 1.8x1.8x1 | 0,11,1.6 | en arc | C5, C3, C6 | 2100 |
| Tornade | 1 | 4x6x4 | 0,3,0 | 6 disques effilés | C2, C3 | 1890 |
| Ceinture | 1 | 3.4x1x3 | 0,6,0 | nœud et pans | C4, C5 | 630 |
| Éclairs | 4 | 0.4x3x1 | ±4.6,9,-1 | zigzags | C4 | 630 |

## Vues
- **Arrière :** Cercle de tambours.
- **Dessus :** Couronne de tambours en arc.

## Animations et effets de boss
- **Entrée en scène :** 3 s : des vents convergent et forment le corps, flash et tonnerre.
- **Attaque 1 :** Combo tambours : 4 frappes, 4 éclairs sur cercles annoncés.
- **Attaque 2 :** Lame de vent croisée, 2 croissants qui ricochent.
- **Ultime :** Œil du cyclone : arène entourée d’un mur de vent, débris en orbite.
- **Phase 2 :** À 50 % : peau orageuse, arcs permanents entre les mains.
- **Mort :** La tornade se défait en brise, les tambours tombent.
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
