# 117 · TRITON HARPONNEUR
**Récifs Engloutis / chasseur des profondeurs** · Rare · cible 5000 tris · hauteur ≈ 6.5 studs

## Concept
Homme-poisson à longue queue, crête en aileron, harpon d’os et filet.
**Détail signature :** Branchies lumineuses sur le cou.

## Palette
- C1 `#1D6F78`
- C2 `#38A89D`
- C3 `#BFE8D4`
- C4 `#6C4A8C`
- C5 `#C79A4B`
- C6 `#FF5D73`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Torse | 1 | 1.8x2x1.1 | 0,3.8,0 | écailles, baudrier | C1, C2 | 790 |
| Tête | 1 | 1.3x1.3x1.4 | 0,5.4,-0.2 | bouche large, yeux latéraux | C2, C3 | 650 |
| Aileron | 1 | 0.2x2.6x1.2 | 0,5,0.8 | rayons et membrane | C4, C6 | 540 |
| Branchies | 6 | 0.4x0.12x0.1 | ±0.65,4.9,-0.3 | 3 par côté | C6 (Neon) | 190 |
| Bras | 2 | 0.5x1.9x0.5 | ±1.2,3.7,-0.3 | palmes | C1, C2 | 570 |
| Harpon | 1 | 0.3x5.4x0.6 | 1.5,3.4,-0.8 | pointe barbelée | C5, C3 | 630 |
| Filet | 1 | 1.6x1.6x0.3 | -1.5,2.6,-0.6 | mailles et plombs | C5, C4 | 510 |
| Queue | 1 | 1.3x2.8x2.6 | 0,1.4,0.8 | courbée au sol, nageoire large | C1, C2, C4 | 1120 |

## Vues
- **Face :** homme-poisson à longue queue, crête en aileron, harpon d’os et filet.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Aileron dorsal continu.
- **Dessus :** Queue en boucle, harpon en travers.

## Poses et animations
- **Repos / déplacement :** Nage dressée.
- **Attaque :** Lancer de harpon.
- **Spéciale :** Filet entravant.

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
