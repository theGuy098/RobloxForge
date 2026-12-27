# 87 · HYDRE DES ROSEAUX
**Marais des Brumes / reptile à trois têtes** · Rare · cible 5300 tris · hauteur ≈ 6 studs

## Concept
Jeune hydre trapue, trois cous d’expression différente : rageur, rusé, endormi.
**Détail signature :** Collerettes de roseaux autour de chaque tête.

## Palette
- C1 `#2F5D50`
- C2 `#4E8C6A`
- C3 `#B8C77A`
- C4 `#7A4E8C`
- C5 `#EDE3B8`
- C6 `#FFB000`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Corps | 1 | 3x2x3 | 0,1.8,0.5 | ventre à plaques | C2, C3 | 1010 |
| Cous | 3 | 0.8x2.6x0.8 | 0,3.8,-0.6 | courbés, écartés à x 0 et ±1.4 | C1, C2 | 830 |
| Têtes | 3 | 1.2x1x1.6 | 0,5.4,-1.4 | à x 0 et ±1.8, expressions différentes | C1, C2, C5 | 820 |
| Yeux | 6 | 0.25x0.3x0.15 | 0,5.7,-2 | 2 par tête | C6 (Neon) | 180 |
| Collerettes | 3 | 1.6x1.6x0.3 | 0,5.2,-0.8 | lames de roseau | C3, C2 | 700 |
| Nénuphars | 3 | 1x0.2x1 | 0,2.9,0.9 | avec une fleur | C2, C4 | 420 |
| Pattes | 4 | 0.9x1.2x1.1 | ±1.4,0.6,0.5 | palmes et griffes | C2, C1 | 800 |
| Queue | 1 | 1x1x2.8 | 0,1.4,3 | massue de joncs | C1, C2 | 540 |

## Vues
- **Face :** jeune hydre trapue, trois cous d’expression différente : rageur, rusé, endormi.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Dos tapissé de nénuphars.
- **Dessus :** Trois cous en éventail.

## Poses et animations
- **Repos / déplacement :** Dandinement.
- **Attaque :** Triple morsure.
- **Spéciale :** Une tête crache du poison.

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
