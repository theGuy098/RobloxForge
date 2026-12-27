# 128 · TUNNELIER ADAMANTIN
**Cavernes de Cristal / bête-foreuse** · Élite · cible 7000 tris · hauteur ≈ 4 studs

## Concept
Pangolin géant cuirassé de métal natif, griffes-pioches, museau en foret.
**Détail signature :** Écailles qui se hérissent en roulant.

## Palette
- C1 `#3E4450`
- C2 `#6C7686`
- C3 `#B7C2D0`
- C4 `#C9772F`
- C5 `#5AE3FF`
- C6 `#232830`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Corps | 1 | 3x2.6x4 | 0,2.4,0.3 | bombé | C1, C6 | 1610 |
| Écailles | 18 | 1x0.3x1.2 | 0,3.6,0.6 | tuiles en 3 rangs | C2, C3 | 1700 |
| Tête-foret | 1 | 1.4x1.4x2.6 | 0,2,-2.8 | spirale métallique | C3, C4 | 840 |
| Yeux | 2 | 0.3x0.2x0.15 | ±0.65,2.6,-2.4 | cyan | C5 (Neon) | 120 |
| Griffes-pioches | 2 | 1.2x1.6x2 | ±1.9,1,-1.4 | 3 lames | C3, C4 | 1100 |
| Pattes arrière | 2 | 1.1x1.4x1.3 | ±1.2,0.7,1.6 | trapues | C1, C6 | 860 |
| Queue | 1 | 1.2x1x3 | 0,1.6,3.6 | masse écailleuse | C2, C3 | 770 |

## Vues
- **Face :** pangolin géant cuirassé de métal natif, griffes-pioches, museau en foret.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Trois rangs d’écailles.
- **Dessus :** Ovale en tuiles.

## Poses et animations
- **Repos / déplacement :** Fouissage.
- **Attaque :** Roue destructrice.
- **Spéciale :** Onde sismique.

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
