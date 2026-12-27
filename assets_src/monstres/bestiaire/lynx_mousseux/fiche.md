# 72 · LYNX MOUSSEUX
**Forêt Ancestrale / félin des sous-bois** · Commun · cible 4200 tris · hauteur ≈ 5 studs

## Concept
Lynx au pelage de mousse, pattes larges, pinceaux d’oreilles en fougères.
**Détail signature :** Yeux ambrés et traces de pollen lumineux sur les flancs.

## Palette
- C1 `#8A6A45`
- C2 `#C9A87A`
- C3 `#4F7A34`
- C4 `#9CC25A`
- C5 `#F2EBD8`
- C6 `#FFC93C`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Corps | 1 | 2x1.8x3.2 | 0,2,0.3 | poitrail large, flancs à spirales de pollen | C2, C1, C6 | 850 |
| Manteau-mousse | 1 | 2.2x0.8x3 | 0,3,0.5 | plaques de mousse étagées | C3, C4 | 680 |
| Tête | 1 | 1.9x1.7x1.6 | 0,3.3,-1.7 | museau court, moustaches en brindilles | C2, C5 | 620 |
| Yeux | 2 | 0.35x0.3x0.2 | ±0.45,3.5,-2.5 | amande à pupille fendue | C6 (Neon) | 120 |
| Oreilles-fougères | 2 | 0.5x1.4x0.4 | ±0.8,4.5,-1.6 | pointe en crosse de fougère | C3, C4 | 330 |
| Pattes avant | 2 | 0.8x2x1 | ±0.8,1,-0.8 | griffes en épines | C2, C5 | 610 |
| Pattes arrière | 2 | 0.9x2x1.2 | ±0.8,1,1.4 | cuisses puissantes | C1, C2 | 680 |
| Queue | 1 | 0.8x0.8x1.2 | 0,2.6,2.4 | touffe de feuilles | C3, C4 | 310 |

## Vues
- **Face :** lynx au pelage de mousse, pattes larges, pinceaux d’oreilles en fougères.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Tapis de mousse à petits champignons.
- **Dessus :** Dos vert, queue courte en touffe.

## Poses et animations
- **Repos / déplacement :** Trot feutré.
- **Attaque :** Bond toutes griffes.
- **Spéciale :** Camouflage dans la mousse.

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
