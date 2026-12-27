# 103 · HARFANG SPECTRAL
**Toundra Éternelle / rapace de blizzard** · Rare · cible 5600 tris · hauteur ≈ 5.5 studs

## Concept
Chouette des neiges aux ailes déployées dont les bouts se changent en flocons.
**Détail signature :** Halo de flocons hexagonaux en rotation.

## Palette
- C1 `#FFFFFF`
- C2 `#D6E4F0`
- C3 `#8CA6C8`
- C4 `#47577A`
- C5 `#FFD447`
- C6 `#BDF6FF`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Corps | 1 | 1.8x2.2x1.6 | 0,3,0 | duvet en écailles | C1, C2 | 1020 |
| Tête | 1 | 1.8x1.5x1.5 | 0,4.7,-0.2 | face en cœur | C1, C2 | 870 |
| Yeux | 2 | 0.5x0.5x0.2 | ±0.4,4.8,-0.95 | or | C5 (Neon) | 270 |
| Ailes | 2 | 3.4x2.4x0.4 | ±2.5,3.8,0.2 | plumes longues se détachant en éclats | C1, C2, C3 | 1500 |
| Serres | 2 | 0.7x0.9x0.9 | ±0.5,1.6,-0.3 | noires | C4, C3 | 620 |
| Queue | 5 | 0.4x1.6x0.2 | 0,1.6,0.9 | éventail | C2, C3 | 700 |
| Flocons | 6 | 0.7x0.7x0.15 | 0,3.5,0 | en orbite, rayon 3.2 | C6 (Neon) | 620 |

## Vues
- **Face :** chouette des neiges aux ailes déployées dont les bouts se changent en flocons.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Motif de chevrons gris.
- **Dessus :** Envergure totale en croissant.

## Poses et animations
- **Repos / déplacement :** Vol stationnaire.
- **Attaque :** Serres gelantes.
- **Spéciale :** Blizzard tourbillonnant.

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
