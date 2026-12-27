# 112 · PHÉNIX CENDRÉ
**Terres de Braise / oiseau renaissant** · Légendaire · cible 8200 tris · hauteur ≈ 9 studs

## Concept
Grand oiseau de feu au long cou, aigrette royale, trois longues traînes.
**Détail signature :** Passe de cendre grise à plumage d’or en renaissant.

## Palette
- C1 `#7A1320`
- C2 `#E2401C`
- C3 `#FF8C1A`
- C4 `#FFD23F`
- C5 `#FFF6D5`
- C6 `#3B2A2E`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Corps | 1 | 1.8x2x2.8 | 0,4.5,0 | poitrail doré | C2, C3 | 1330 |
| Cou | 1 | 0.7x2x0.8 | 0,6.2,-1.4 | courbe gracieuse | C2, C3 | 620 |
| Tête | 1 | 1.1x1.1x1.4 | 0,7.4,-1.9 | bec effilé | C2, C4 | 690 |
| Aigrette | 5 | 0.25x1.4x0.3 | 0,8.4,-1.4 | plumes-flammes | C3, C4 (Neon) | 680 |
| Ailes | 2 | 5x3.4x0.4 | ±3.4,6,0.3 | 3 rangs, du rouge au jaune | C1, C2, C3 | 2390 |
| Traînes | 3 | 0.6x0.3x5 | 0,3.5,3.8 | à x 0 et ±1, bout en œil de feu | C2, C3, C4 (Neon) | 1320 |
| Serres | 2 | 0.6x1x0.8 | ±0.6,3,0 | repliées | C6 | 640 |
| Braises | 10 | 0.3x0.3x0.3 | 0,4,1 | flottantes | C4, C5 (Neon) | 530 |

## Vues
- **Face :** grand oiseau de feu au long cou, aigrette royale, trois longues traînes.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Manteau de plumes superposées.
- **Dessus :** Ailes en cœur et trois rubans.

## Poses et animations
- **Repos / déplacement :** Vol ondoyant.
- **Attaque :** Lames de plumes.
- **Spéciale :** Nova de renaissance.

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
