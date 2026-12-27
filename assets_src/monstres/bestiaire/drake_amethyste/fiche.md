# 126 · DRAKE AMÉTHYSTE
**Cavernes de Cristal / dragonnet de gemme** · Rare · cible 5300 tris · hauteur ≈ 4.5 studs

## Concept
Dragon quadrupède sans ailes, écailles taillées comme des gemmes.
**Détail signature :** Souffle de cristaux qui restent plantés au sol.

## Palette
- C1 `#2E1E4F`
- C2 `#5B3A99`
- C3 `#9A6BFF`
- C4 `#D9C6FF`
- C5 `#FFCC66`
- C6 `#FF6FD8`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Corps | 1 | 2.2x2x3.4 | 0,2.2,0.2 | facettes brillantes | C1, C2 | 1260 |
| Tête | 1 | 1.5x1.3x2 | 0,3.5,-2.1 | cornes en prisme | C2, C3 | 760 |
| Yeux | 2 | 0.3x0.25x0.15 | ±0.55,3.8,-2.8 | roses | C6 (Neon) | 130 |
| Crête | 8 | 0.4x1.2x0.5 | 0,3.7,0.3 | prismes | C3, C4 | 900 |
| Pattes | 4 | 0.8x1.6x1 | ±1.1,0.8,0.2 | griffes dorées | C1, C5 | 1100 |
| Queue | 1 | 0.8x0.8x3 | 0,2,3.2 | amas cristallin | C2, C3 | 630 |
| Collier | 1 | 1.6x0.4x1.6 | 0,2.9,-1.4 | or serti | C5, C6 | 520 |

## Vues
- **Face :** dragon quadrupède sans ailes, écailles taillées comme des gemmes.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Crête de prismes croissants.
- **Dessus :** Fuseau hérissé.

## Poses et animations
- **Repos / déplacement :** Démarche féline.
- **Attaque :** Souffle d’éclats.
- **Spéciale :** Roulade tranchante.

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
