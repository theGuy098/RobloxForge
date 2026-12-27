# 139 · GARGOUILLON D’OMBRE
**Terres de l’Abîme / rejeton du vide** · Commun · cible 4300 tris · hauteur ≈ 3 studs

## Concept
Petite ombre à griffes, un grand œil unique, queue fumeuse.
**Détail signature :** Contour qui se délite en volutes.

## Palette
- C1 `#1A1424`
- C2 `#38264F`
- C3 `#6B3FA0`
- C4 `#C08CFF`
- C5 `#FF3D7F`
- C6 `#E8E0F0`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Corps | 1 | 1.6x1.6x1.4 | 0,1.5,0 | masse facettée | C1, C2 | 960 |
| Œil | 1 | 0.9x0.9x0.4 | 0,1.9,-0.8 | iris rose | C5, C6 (Neon) | 420 |
| Cornes | 2 | 0.4x1x0.5 | ±0.6,2.7,0 | crochues | C2, C3 | 510 |
| Griffes-bras | 2 | 0.6x1.4x0.8 | ±1.1,0.9,-0.4 | trop longues | C2, C6 | 790 |
| Volutes | 6 | 0.5x0.7x0.5 | 0,0.6,0.8 | autour de la base | C2, C3 | 860 |
| Queue | 1 | 0.5x0.5x2 | 0,1.2,1.6 | fumée effilée | C1, C3 | 520 |
| Dents | 5 | 0.15x0.3x0.15 | 0,1.1,-0.75 | en sourire | C6 | 240 |

## Vues
- **Face :** petite ombre à griffes, un grand œil unique, queue fumeuse.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Épines courtes.
- **Dessus :** Tache ronde à longue queue.

## Poses et animations
- **Repos / déplacement :** Rampement.
- **Attaque :** Coup de griffes.
- **Spéciale :** Disparition-réapparition.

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
