# 93 · CHACAL SENTINELLE
**Désert des Rois Oubliés / gardien funéraire** · Commun · cible 4000 tris · hauteur ≈ 6.5 studs

## Concept
Chacal debout à collier royal, lance courte, posture droite.
**Détail signature :** Oreilles immenses cerclées d’or.

## Palette
- C1 `#2B2B3A`
- C2 `#4A4A63`
- C3 `#D4A73C`
- C4 `#2E7F8F`
- C5 `#E9DCC0`
- C6 `#FF8A2B`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Torse | 1 | 1.6x1.8x1 | 0,3,0 | collier en 3 rangs de plaques | C1, C3, C4 | 650 |
| Tête | 1 | 1.1x1.2x1.8 | 0,4.6,-0.3 | museau fin | C1, C2 | 590 |
| Oreilles | 2 | 0.5x1.6x0.4 | ±0.5,5.8,0 | bord doré | C1, C3 | 450 |
| Yeux | 2 | 0.3x0.15x0.1 | ±0.35,4.8,-0.9 | traits de khôl | C6 (Neon) | 90 |
| Bras | 2 | 0.5x1.7x0.5 | ±1.1,2.9,-0.2 | bracelets | C1, C3 | 490 |
| Lance | 1 | 0.3x5x0.6 | 1.4,2.8,-0.7 | pointe en croissant | C3, C5 | 540 |
| Pagne | 1 | 1.6x1.2x1.1 | 0,1.8,0 | plis et ceinture | C5, C3 | 570 |
| Jambes | 2 | 0.6x1.8x0.8 | ±0.45,0.9,0.1 | digitigrades | C1, C2 | 620 |

## Vues
- **Face :** chacal debout à collier royal, lance courte, posture droite.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Pagne plissé et queue touffue.
- **Dessus :** Deux pointes d’oreilles et large collier.

## Poses et animations
- **Repos / déplacement :** Patrouille.
- **Attaque :** Estoc.
- **Spéciale :** Hurlement d’alerte.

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
