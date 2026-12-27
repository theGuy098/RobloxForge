# 109 · CENDRELIN
**Terres de Braise / diablotin des cendres** · Commun · cible 4200 tris · hauteur ≈ 4 studs

## Concept
Diablotin farceur au corps de charbon, grandes oreilles, petite fourche.
**Détail signature :** Fissures orange qui s’avivent quand il rit.

## Palette
- C1 `#2D2528`
- C2 `#5A4A4E`
- C3 `#C7422B`
- C4 `#FF9433`
- C5 `#E9D9C4`
- C6 `#FFDD55`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Corps | 1 | 1.1x1.3x0.9 | 0,1.6,0 | charbon craquelé | C1, C2 | 620 |
| Tête | 1 | 1.5x1.3x1.3 | 0,2.9,-0.1 | grand rictus | C1, C2 | 790 |
| Fissures | 6 | 0.15x0.5x0.1 | 0,1.9,-0.5 | sur torse et tête | C4 (Neon) | 280 |
| Oreilles | 2 | 1.2x0.5x0.3 | ±1.2,3.2,0 | pointues | C1, C3 | 470 |
| Cornes | 2 | 0.3x0.7x0.3 | ±0.4,3.8,-0.1 | courtes | C3, C5 | 310 |
| Ailes | 2 | 1.1x0.9x0.2 | ±0.9,2.1,0.6 | trouées | C2, C3 | 540 |
| Fourche | 1 | 0.6x3x0.2 | 1,1.8,-0.4 | 3 dents rougies | C5, C4 | 510 |
| Jambes | 2 | 0.4x0.9x0.5 | ±0.35,0.45,0 | sabots | C2, C1 | 450 |
| Queue | 1 | 0.2x0.2x1.4 | 0,1.1,1 | flammèche au bout | C2, C4 | 230 |

## Vues
- **Face :** diablotin farceur au corps de charbon, grandes oreilles, petite fourche.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Petites ailes de suie.
- **Dessus :** Oreilles écartées.

## Poses et animations
- **Repos / déplacement :** Sautillement.
- **Attaque :** Coup de fourche.
- **Spéciale :** Bombe de cendres.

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
