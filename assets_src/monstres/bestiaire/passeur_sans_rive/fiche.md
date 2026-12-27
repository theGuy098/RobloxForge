# 90 · PASSEUR SANS RIVE
**Marais des Brumes / spectre batelier** · Élite · cible 7200 tris · hauteur ≈ 6.5 studs

## Concept
Silhouette encapuchonnée debout sur une barque fantôme qui flotte dans la brume.
**Détail signature :** Lanterne enfermant des âmes qui tournent.

## Palette
- C1 `#20262E`
- C2 `#3E4B57`
- C3 `#6B5A45`
- C4 `#9AA9A6`
- C5 `#5FFFE0`
- C6 `#B08D57`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Barque | 1 | 2.4x1.4x6 | 0,0.9,0 | planches disjointes, proue et poupe courbes | C3, C2 | 1750 |
| Robe | 1 | 2x3.4x1.6 | 0,3.2,0.4 | pans déchirés | C1, C2 | 1320 |
| Capuche | 1 | 1.5x1.6x1.6 | 0,5.5,0.2 | vide noir | C1, C2 | 880 |
| Yeux | 2 | 0.25x0.15x0.1 | ±0.3,5.5,-0.55 | fentes pâles | C5 (Neon) | 110 |
| Rame-faux | 1 | 0.4x6x1.2 | 1.6,3.4,-0.4 | lame en pelle tranchante | C3, C4 | 1050 |
| Lanterne | 1 | 0.9x1.4x0.9 | -1.4,4,-0.8 | cage de laiton | C6, C5 (Neon) | 570 |
| Mains osseuses | 2 | 0.5x0.5x0.7 | ±1.2,3.9,-0.6 | phalanges | C4 | 420 |
| Brumes | 5 | 1x0.6x1 | 0,0.3,0 | volutes autour de la coque | C4 | 1100 |

## Vues
- **Face :** silhouette encapuchonnée debout sur une barque fantôme qui flotte dans la brume.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Poupe relevée en tête de héron.
- **Dessus :** Fuseau de la barque, rame en travers.

## Poses et animations
- **Repos / déplacement :** Glisse silencieuse.
- **Attaque :** Fauchage de rame.
- **Spéciale :** Appel des noyés.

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

## Consigne du tri
ne pas confondre avec la faction des Passeurs : nom de jeu à revoir
