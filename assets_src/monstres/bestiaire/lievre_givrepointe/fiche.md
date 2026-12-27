# 101 · LIÈVRE GIVREPOINTE
**Toundra Éternelle / petit prédateur des neiges** · Commun · cible 4300 tris · hauteur ≈ 5.5 studs

## Concept
Lièvre nerveux aux longues oreilles gelées et dents de sabre.
**Détail signature :** Oreilles terminées en lames de glace.

## Palette
- C1 `#F4F8FB`
- C2 `#C5D8E8`
- C3 `#7FA7C9`
- C4 `#3C5A78`
- C5 `#9FF3FF`
- C6 `#F28C8C`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Corps | 1 | 1.6x1.6x2 | 0,1.4,0.3 | fourrure en touffes | C1, C2 | 920 |
| Tête | 1 | 1.5x1.4x1.4 | 0,2.7,-0.8 | joues touffues | C1, C2 | 740 |
| Yeux | 2 | 0.35x0.35x0.2 | ±0.45,2.9,-1.5 | vifs | C4 | 190 |
| Sabres | 2 | 0.2x0.7x0.3 | ±0.25,2.1,-1.5 | crocs de glace | C5 | 240 |
| Oreilles-lames | 2 | 0.4x2.2x0.5 | ±0.4,4.3,-0.5 | intérieur rose, pointe cristal | C1, C6, C5 | 610 |
| Pattes arrière | 2 | 0.6x1x1.8 | ±0.7,0.5,0.5 | grandes | C2, C3 | 790 |
| Pattes avant | 2 | 0.4x1x0.5 | ±0.5,0.5,-0.7 | fines | C1, C2 | 420 |
| Queue | 1 | 0.8x0.8x0.8 | 0,1.6,1.5 | pompon à éclats | C1, C5 | 390 |

## Vues
- **Face :** lièvre nerveux aux longues oreilles gelées et dents de sabre.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Croupe ronde à cristaux.
- **Dessus :** Deux longues oreilles parallèles.

## Poses et animations
- **Repos / déplacement :** Bonds rapides.
- **Attaque :** Coup d’oreilles-lames.
- **Spéciale :** Ruade de neige.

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
