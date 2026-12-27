# 82 · GOLEM-MENHIR RUNIQUE
**Pics des Dragons / colosse de pierres dressées** · Élite · cible 6800 tris · hauteur ≈ 8 studs

## Concept
Colosse fait de menhirs en lévitation reliés par l’énergie, sans cou, bras en piliers gravés.
**Détail signature :** Runes bleues qui s’allument une à une avant de frapper.

## Palette
- C1 `#7F8A8F`
- C2 `#55616A`
- C3 `#9DAA5B`
- C4 `#3FD0E8`
- C5 `#C9C2AE`
- C6 `#2E333A`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Torse-dolmen | 1 | 4x3.2x2.4 | 0,5,0 | 2 dalles et linteau, fente centrale | C1, C2 | 1320 |
| Noyau | 1 | 1.2x1.2x1.2 | 0,5,-0.6 | octaèdre flottant | C4 (Neon) | 460 |
| Tête | 1 | 1.6x1.4x1.4 | 0,7.3,-0.6 | pierre plate à une rune-œil | C1, C6 | 570 |
| Bras-piliers | 2 | 1.4x4x1.4 | ±3.3,4,0 | menhirs gravés détachés du torse | C1, C2 | 1230 |
| Poings | 2 | 2x1.6x2 | ±3.5,1.4,-0.3 | blocs à jointures mousseuses | C2, C3 | 1080 |
| Jambes | 2 | 1.4x2.6x1.6 | ±1.3,1.3,0 | pierres empilées | C2, C1 | 1060 |
| Runes | 10 | 0.4x0.6x0.1 | 0,5,-1.3 | glyphes en relief répartis sur torse et bras | C4 (Neon) | 400 |
| Pierres d’épaules | 5 | 0.6x1.2x0.6 | 0,7.2,0.6 | cercle miniature | C5, C1 | 680 |

## Vues
- **Face :** colosse fait de menhirs en lévitation reliés par l’énergie, sans cou, bras en piliers gravés.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Cercle de pierres levées miniature sur les épaules.
- **Dessus :** Couronne de 5 pierres autour d’une tête basse.

## Poses et animations
- **Repos / déplacement :** Dérive lourde.
- **Attaque :** Marteau de menhirs.
- **Spéciale :** Onde runique.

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
