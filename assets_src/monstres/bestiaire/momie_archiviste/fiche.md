# 95 · MOMIE ARCHIVISTE
**Désert des Rois Oubliés / prêtre embaumé** · Rare · cible 5700 tris · hauteur ≈ 5.5 studs

## Concept
Momie voûtée portant des rouleaux, bandelettes traînantes, masque d’or à demi brisé.
**Détail signature :** Bandelettes libres qui s’animent comme des tentacules.

## Palette
- C1 `#D8CBA3`
- C2 `#A8946A`
- C3 `#3A6E78`
- C4 `#C9972F`
- C5 `#2C2430`
- C6 `#69F0C4`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Torse | 1 | 1.6x2x1.2 | 0,3,0 | bandelettes croisées, pectoral | C1, C2 | 980 |
| Tête | 1 | 1.3x1.4x1.3 | 0,4.7,-0.3 | demi-masque d’or | C1, C4 | 810 |
| Œil | 1 | 0.3x0.25x0.1 | 0.3,4.8,-1 | seul visible | C6 (Neon) | 110 |
| Bras | 2 | 0.5x2x0.5 | ±1.1,2.9,-0.5 | mains ouvertes | C1, C2 | 740 |
| Bandelettes libres | 6 | 0.3x2.4x0.1 | 0,3,0.2 | rubans ondulés depuis bras et dos | C1, C2 | 860 |
| Hotte de rouleaux | 1 | 1.8x2x1 | 0,3.6,1.1 | 8 parchemins | C3, C2 | 970 |
| Grimoire-tablette | 1 | 0.9x1.2x0.2 | 0,2.6,-1.2 | glyphes | C3, C6 (Neon) | 400 |
| Jambes | 2 | 0.6x1.8x0.7 | ±0.45,0.9,0 | serrées | C2, C1 | 830 |

## Vues
- **Face :** momie voûtée portant des rouleaux, bandelettes traînantes, masque d’or à demi brisé.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Hotte de parchemins.
- **Dessus :** Hotte ronde et bandes en étoile.

## Poses et animations
- **Repos / déplacement :** Pas traînant.
- **Attaque :** Fouet de bandelettes.
- **Spéciale :** Lecture maudite.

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
