# 135 · GARDIENNE DES BALANCES
**Cité Céleste / juge ailée** · Élite · cible 6500 tris · hauteur ≈ 8 studs

## Concept
Guerrière céleste aux yeux bandés, grande balance d’une main et épée de lumière.
**Détail signature :** Plateaux de la balance : l’un soigne, l’autre frappe.

## Palette
- C1 `#F7F1E1`
- C2 `#D9B75A`
- C3 `#A8C6E8`
- C4 `#3E4C7A`
- C5 `#C24F5E`
- C6 `#9FF7FF`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Torse | 1 | 1.6x2.2x1 | 0,5,0 | cuirasse ciselée | C1, C2 | 710 |
| Tête | 1 | 1.3x1.4x1.3 | 0,6.8,0 | bandeau flottant | C1, C5 | 590 |
| Ailes hautes | 2 | 3.8x2.4x0.3 | ±2.6,6.6,0.6 | plumes blanches | C1, C3 | 1300 |
| Ailes basses | 2 | 2.6x2x0.3 | ±2,4.4,0.7 | plumes dorées | C2, C3 | 970 |
| Balance | 1 | 2.8x2.4x0.6 | -2,4.8,-0.8 | fléau et 2 plateaux | C2 | 830 |
| Épée | 1 | 0.6x4.6x0.3 | 1.8,4.6,-0.9 | lame de lumière | C6, C2 (Neon) | 530 |
| Robe | 1 | 2x3.4x1.6 | 0,2.6,0 | plis en pointes | C1, C4 | 1060 |
| Bras | 2 | 0.5x1.8x0.5 | ±1.2,4.8,-0.3 | brassards | C1, C2 | 510 |

## Vues
- **Face :** guerrière céleste aux yeux bandés, grande balance d’une main et épée de lumière.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Quatre ailes étagées.
- **Dessus :** X des ailes.

## Poses et animations
- **Repos / déplacement :** Vol solennel.
- **Attaque :** Taille de lumière.
- **Spéciale :** Verdict des plateaux.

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
