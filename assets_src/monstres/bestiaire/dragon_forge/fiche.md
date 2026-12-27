# 31 · IGNAROK
**Dragon-forge / enclume vivante** · Boss · cible 13000 tris · hauteur ≈ 14 studs

## Concept
Dragon massif dont le torse est un haut fourneau, ailes de tôle, marteau caudal.
**Détail signature :** Cœur-fournaise visible derrière une grille.

## Palette
- C1 `#1E1A1D`
- C2 `#5C2A22`
- C3 `#FF6A00`
- C4 `#FFD23F`
- C5 `#8A8F99`
- C6 `#C9372C`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris |
|---|---|---|---|---|---|---|
| Torse-fournaise | 1 | 5x5x4 | 0,7,0 | ventre à grille, rivets | C1, C2, C3 | 2080 |
| Tête | 1 | 3x2.4x4 | 0,11,-2.6 | museau cuirassé, mâchoire ouvrante | C1, C2, C4 | 1820 |
| Cornes | 2 | 1x3x1.2 | ±1.3,13,-1.8 | torsadées, bouts chauffés | C5, C4 | 780 |
| Ailes | 2 | 7x6x0.4 | ±6,10,1 | tôles rivetées sur 4 doigts | C5, C2, C6 | 3120 |
| Pattes | 4 | 2x4x2.4 | ±2.4,2,0.3 | griffes d’acier | C1, C5 | 2340 |
| Queue-marteau | 1 | 2x2x8 | 0,3,5.5 | 8 anneaux, tête de marteau | C1, C3 | 1820 |
| Cheminées | 3 | 1x3x1 | 0,10.5,1.8 | tuyaux évasés | C5, C3 | 1040 |

## Vues
- **Arrière :** Cheminées et soufflets.
- **Dessus :** Large T d’ailes, braises au centre.

## Animations et effets de boss
- **Entrée en scène :** 3,0 s : les braises s’allument une à une, les ailes claquent, onde de chaleur et secousse caméra.
- **Attaque 1 :** Souffle en cône (charge 0,8 s, la grille s’ouvre) : ParticleEmitter de flammes + traînée au sol persistante 4 s.
- **Attaque 2 :** Coup de queue-marteau : arc 180°, gerbe d’étincelles, anneau de fissures Neon.
- **Ultime :** Coulée du Monde (2,5 s d’envol) : pluie de 12 météores annoncés par des cercles rouges.
- **Phase 2 :** À 50 % : la grille explose, lave sur les ailes, lumière qui passe de l’orange au blanc.
- **Mort :** Le cœur refroidit en 4 s, le corps devient basalte puis se brise en blocs.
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
