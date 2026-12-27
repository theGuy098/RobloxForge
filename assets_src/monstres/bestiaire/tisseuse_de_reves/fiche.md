# 41 · LA TISSEUSE DE RÊVES
**Cauchemar / marionnettiste** · Boss · cible 10000 tris · hauteur ≈ 13 studs

## Concept
Grande dame à 6 bras tenant des fils, lit-trône flottant, masques.
**Détail signature :** Fils en Beam reliés à des pantins.

## Palette
- C1 `#2B1842`
- C2 `#6D3FA0`
- C3 `#F2C9E8`
- C4 `#FFE27A`
- C5 `#5FE1E6`
- C6 `#B01E4F`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris |
|---|---|---|---|---|---|---|
| Robe | 1 | 5x6x5 | 0,3.5,0 | volants effilochés | C1, C2 | 1800 |
| Buste | 1 | 1.8x3x1.4 | 0,8,0 | corsage cousu | C2, C3 | 1000 |
| Tête | 1 | 1.8x2x1.8 | 0,10.6,0 | masque fendu | C3, C6 | 1200 |
| Bras | 6 | 0.5x4x0.5 | ±2.8,8,-0.3 | articulés à boules | C3, C1 | 2400 |
| Masques | 3 | 1.2x1.6x0.4 | 0,11.5,1.4 | joie, colère, pleurs | C4, C5, C6 | 1200 |
| Croix de fils | 6 | 2x0.2x2 | 0,12.6,-1 | en bois | C4 | 800 |
| Trône-lit | 1 | 6x1x3 | 0,6,2.4 | baldaquin brisé | C6, C4 | 1600 |

## Vues
- **Arrière :** Trois masques au dos.
- **Dessus :** Six bras en étoile.

## Animations et effets de boss
- **Entrée en scène :** 3,5 s : les fils descendent et assemblent son corps.
- **Attaque 1 :** Fils tranchants tendus en grille, à sauter ou éviter.
- **Attaque 2 :** Pantins-joueurs invoqués qui imitent les attaques.
- **Ultime :** Grand Sommeil : écran violet, arène inversée, 3 masques à briser.
- **Phase 2 :** À 50 % : masque tombé, visage-vide, bras deux fois plus rapides.
- **Mort :** Les fils cassent, elle s’écroule comme une poupée.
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
