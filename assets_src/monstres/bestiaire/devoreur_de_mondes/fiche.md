# 43 · VORAXIS
**Trou noir / dévoreur de mondes** · Boss · cible 12500 tris · hauteur ≈ 15 studs

## Concept
Entité sans jambes, gueule-portail au torse, planètes en orbite.
**Détail signature :** Portail à anneaux en rotation inverse.

## Palette
- C1 `#07060F`
- C2 `#221247`
- C3 `#7B2FF7`
- C4 `#FF5DA2`
- C5 `#FFC857`
- C6 `#54F0FF`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris |
|---|---|---|---|---|---|---|
| Tronc | 1 | 5x5.6x3 | 0,9,0 | carapace stellaire | C1, C2 | 1750 |
| Gueule-portail | 3 | 3.4x3.4x0.4 | 0,9,-1.8 | anneaux dentés | C3, C4, C6 | 1750 |
| Tête | 1 | 2x2.8x2 | 0,13,0 | sans visage, croissant | C1, C3 | 1250 |
| Mains | 2 | 3x3.4x2 | ±6,8,-1.5 | géantes, détachées | C2, C3 | 2250 |
| Disque | 1 | 12x0.5x12 | 0,8,0 | anneau d’accrétion | C5, C4 | 1750 |
| Planètes | 6 | 1.4x1.4x1.4 | ±6,12,0 | en orbite | C5, C6, C4 | 2000 |
| Traîne | 1 | 3x6x3 | 0,3,0 | spirale effilée | C2, C1 | 1750 |

## Vues
- **Arrière :** Disque d’accrétion.
- **Dessus :** Galaxie spirale.

## Animations et effets de boss
- **Entrée en scène :** 5 s : le ciel se plie en un point puis il en émerge, distorsion.
- **Attaque 1 :** Aspiration : joueurs et débris attirés vers la gueule, lignes de particules.
- **Attaque 2 :** Jet de planètes en fronde.
- **Ultime :** Supernova : tout devient noir, 5 s pour atteindre les zones claires, explosion.
- **Phase 2 :** À 40 % : les mains se détachent et agissent seules.
- **Mort :** Implosion en un point puis pluie d’étoiles.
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
