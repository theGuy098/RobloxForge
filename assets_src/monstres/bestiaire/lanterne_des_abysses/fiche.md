# 02 · LANTERNE DES ABYSSES
**Profondeurs / poisson-lanterne** · Rare · cible 5800 tris · hauteur ≈ 7 studs

## Concept
Grosse tête-gueule ronde flottante, corps qui s’effile, leurre très haut.
**Détail signature :** Ampoule du leurre en Neon dans une cage de corail.

## Palette
- C1 `#0E2A3B`
- C2 `#1C5470`
- C3 `#38E1D0`
- C4 `#E9F7C9`
- C5 `#7A3E8E`
- C6 `#F2EBDD`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Tête-corps | 1 | 5x4.5x4 | 0,3.8,-0.5 | sphère facettée, plaques sur le front | C1, C2 | 1270 |
| Mâchoire inférieure | 1 | 4.6x1.6x3 | 0,2,-1.4 | proéminente, articulée | C2, C6 | 700 |
| Crocs | 16 | 0.3x1.1x0.3 | 0,2.9,-2.6 | aiguilles courbes de tailles variées | C6 | 700 |
| Yeux | 2 | 1x1x0.5 | ±1.5,4.8,-2.3 | globes pâles, pupille minuscule | C4, C1 | 460 |
| Leurre | 1 | 0.4x3x2 | 0,6,-2 | tige en 4 segments terminée par une lanterne | C5, C3, C4 | 810 |
| Nageoires latérales | 2 | 2.4x2x0.2 | ±3,3.5,0.3 | membranes à 4 rayons | C5, C3 | 700 |
| Queue | 1 | 1x3x3.5 | 0,3.5,3 | 3 segments puis voile fendue | C1, C5 | 810 |
| Arête dorsale | 7 | 0.3x1.2x0.5 | 0,6,1 | épines décroissantes | C5 | 350 |

## Vues
- **Face :** grosse tête-gueule ronde flottante, corps qui s’effile, leurre très haut.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Arête dorsale dentelée et queue en voile.
- **Dessus :** Forme de goutte, nageoires en étoile.

## Poses et animations
- **Repos / déplacement :** Flottaison ondulée.
- **Attaque :** Morsure gobeuse.
- **Spéciale :** Flash aveuglant.

## Règles de production
- Style : low-poly stylisé « mobile RPG », facettes nettes (flat shading), arêtes biseautées, silhouette lisible de loin, pièces superposées et liserés contrastés. Aucun cube ou sphère brut.
- Livrable : un script Blender Python (bpy) qui construit le modèle, pièce par pièce, puis exporte un FBX.
- Unités : 1 unité = 1 stud. Positions = centre de la pièce (x, y, z), x = droite du monstre, y = haut, l’AVANT est -Z (convention Roblox). Dans Blender (Z en haut) : (x, z, y), avant = +Y ; régler l’export pour garder l’avant en -Z et l’échelle dans Roblox. « ±x » = paire en miroir. Pour les pièces multiples à x = 0, les répartir de façon cohérente autour de ce point.
- Les positions sont un guide : ajuster pour que les pièces s’emboîtent sans trou ni traversée visible.
- Couleurs : une petite texture palette partagée (6 cases) et des UV posés sur les cases. Les éléments lumineux sont des objets séparés (matériau Neon dans Roblox).
- Animation : chaque pièce mobile est un objet séparé, pivot placé à l’articulation, nommé en clair (ex. Bras_G), prêt pour des Motor6D.
- Limite : moins de 20 000 triangles par mesh. Appliquer les transformations, normales vers l’extérieur.
- Contrôle : rendre face, gauche, arrière, dessus et 3/4, comparer à la fiche, corriger, et donner le nombre réel de triangles.
