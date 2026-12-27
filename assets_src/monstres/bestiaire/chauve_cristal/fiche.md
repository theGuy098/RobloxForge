# 123 · CHAUVE-CRISTAL ÉCHO
**Cavernes de Cristal / volant des grottes** · Commun · cible 4100 tris · hauteur ≈ 5.5 studs

## Concept
Petite chauve-souris aux oreilles géantes en quartz.
**Détail signature :** Onde sonore visible depuis les oreilles.

## Palette
- C1 `#3B2E5A`
- C2 `#6A55A0`
- C3 `#A98FE0`
- C4 `#E7DBFF`
- C5 `#5CF2FF`
- C6 `#2A1F3D`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Corps | 1 | 1.2x1.3x1.1 | 0,2.6,0 | fourrure violette | C1, C2 | 680 |
| Tête | 1 | 1.3x1.1x1.1 | 0,3.7,-0.2 | nez en feuille | C1, C2 | 660 |
| Oreilles-quartz | 2 | 0.7x1.6x0.4 | ±0.7,4.8,0 | prismes | C3, C4 | 660 |
| Yeux | 2 | 0.35x0.35x0.15 | ±0.3,3.8,-0.8 | cyan | C5 (Neon) | 200 |
| Ailes | 2 | 2.6x1.6x0.2 | ±2,2.9,0.2 | doigts et membrane | C2, C3 | 1090 |
| Éclats | 3 | 0.4x0.8x0.4 | 0,3.2,0.7 | sur le dos | C4, C5 | 490 |
| Pieds | 2 | 0.3x0.6x0.4 | ±0.35,1.7,0 | griffus | C6 | 320 |

## Vues
- **Face :** petite chauve-souris aux oreilles géantes en quartz.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Éclats sur le dos.
- **Dessus :** Ailes en M.

## Poses et animations
- **Repos / déplacement :** Vol saccadé.
- **Attaque :** Morsure.
- **Spéciale :** Cri d’écho.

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
