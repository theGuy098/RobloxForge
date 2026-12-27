# 133 · SENTINELLE ASTROLABE
**Cité Céleste / gardien orbital** · Rare · cible 5200 tris · hauteur ≈ 6.5 studs

## Concept
Armure flottante sans jambes dont le torse est un astrolabe.
**Détail signature :** Trois anneaux imbriqués tournant à des vitesses différentes.

## Palette
- C1 `#20305A`
- C2 `#3F5C9A`
- C3 `#C9A23A`
- C4 `#EFE4C2`
- C5 `#7FDBFF`
- C6 `#FF8FB1`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Sphère noyau | 1 | 1.4x1.4x1.4 | 0,3.8,0 | astre facetté | C5 (Neon) | 590 |
| Anneaux | 3 | 3x3x0.2 | 0,3.8,0 | gradués, inclinés différemment | C3, C4 | 1460 |
| Tête-heaume | 1 | 1.2x1.3x1.2 | 0,6,0 | fente en étoile | C1, C3 | 510 |
| Épaulières | 2 | 1.2x0.8x1.2 | ±2,5,0 | croissants | C2, C3 | 630 |
| Gantelets | 2 | 0.9x1.4x0.9 | ±2.4,3.4,-0.3 | détachés | C1, C3 | 630 |
| Lance | 1 | 0.3x5.6x0.6 | 2.6,3.8,-0.7 | pointe en étoile | C3, C4, C5 (Neon) | 550 |
| Pointe inférieure | 1 | 0.8x1.6x0.8 | 0,1.6,0 | pendule de laiton | C3 | 420 |
| Planètes | 4 | 0.5x0.5x0.5 | 0,3.8,0 | en orbite, rayon 2.6 | C5, C6, C4 | 410 |

## Vues
- **Face :** armure flottante sans jambes dont le torse est un astrolabe.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Cadran gravé.
- **Dessus :** Cercles concentriques.

## Poses et animations
- **Repos / déplacement :** Lévitation.
- **Attaque :** Lance stellaire.
- **Spéciale :** Alignement des anneaux.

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
