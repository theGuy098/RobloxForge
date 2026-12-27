# 111 · FORGERONNE INFERNALE
**Terres de Braise / artisane démone** · Rare · cible 5400 tris · hauteur ≈ 7 studs

## Concept
Démone robuste en tablier de cuir, marteau double et pince portant une lame rougie.
**Détail signature :** Chevelure de flammes retenue par un bandeau de fer.

## Palette
- C1 `#6E2A24`
- C2 `#B84A32`
- C3 `#35303A`
- C4 `#8C7B6A`
- C5 `#FFB01F`
- C6 `#F2D7B6`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Torse | 1 | 2x2x1.3 | 0,3.4,0 | tablier riveté | C1, C3 | 730 |
| Tête | 1 | 1.3x1.3x1.3 | 0,5,-0.1 | cornes courbes | C2, C3 | 520 |
| Chevelure | 1 | 1.6x2x1.4 | 0,6,0.3 | flammes en mèches | C5 (Neon) | 680 |
| Bras | 2 | 0.9x2.2x0.9 | ±1.5,3.2,-0.2 | musclés, gantelets | C2, C6 | 740 |
| Marteau | 1 | 1.4x3.4x2 | 2,2.8,-0.9 | tête runique | C3, C4, C5 (Neon) | 930 |
| Pince et lame | 1 | 0.4x0.8x2.8 | -1.8,2.6,-1.4 | métal incandescent | C3, C5 | 440 |
| Soufflet | 1 | 1.6x1.6x1 | 0,3.6,1.2 | cuir plissé, tuyères | C1, C4 | 560 |
| Jambes | 2 | 0.9x2.4x1 | ±0.6,1.2,0 | bottes ferrées | C3, C4 | 800 |

## Vues
- **Face :** démone robuste en tablier de cuir, marteau double et pince portant une lame rougie.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Soufflet-réacteur sanglé.
- **Dessus :** Tête de flamme et marteau massif.

## Poses et animations
- **Repos / déplacement :** Démarche assurée.
- **Attaque :** Marteau explosif.
- **Spéciale :** Jet du soufflet.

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
