# 127 · GORGONITE
**Cavernes de Cristal / sculptrice des profondeurs** · Rare · cible 4800 tris · hauteur ≈ 7 studs

## Concept
Femme-serpent aux cheveux de vipères, arc de pierre, statues brisées à ses pieds.
**Détail signature :** Regard circulaire qui pétrifie.

## Palette
- C1 `#4A5D52`
- C2 `#7E9A84`
- C3 `#C9D3BF`
- C4 `#8E7F6A`
- C5 `#B03A6E`
- C6 `#D6FF4D`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Buste | 1 | 1.3x1.7x0.9 | 0,3.8,0 | plastron de bronze | C2, C5 | 560 |
| Tête | 1 | 1.3x1.3x1.2 | 0,5.3,-0.1 | diadème | C2, C4 | 560 |
| Vipères | 8 | 0.3x1.2x0.3 | 0,6.2,0.2 | têtes distinctes | C1, C2, C5 | 660 |
| Yeux | 2 | 0.3x0.2x0.1 | ±0.3,5.4,-0.75 | jaunes | C6 (Neon) | 100 |
| Bras | 2 | 0.4x1.8x0.4 | ±0.9,3.8,-0.4 | serpents en bracelets | C2, C4 | 440 |
| Arc | 1 | 0.3x3.6x0.9 | -1.4,3.6,-0.9 | pierre gravée | C4, C3 | 540 |
| Queue-corps | 1 | 3x2.2x3.2 | 0,1.2,0.4 | 2 anneaux | C1, C2, C3 | 1330 |
| Débris de statues | 3 | 0.8x0.8x0.8 | 1.8,0.4,-0.8 | tête, main, casque | C4 | 610 |

## Vues
- **Face :** femme-serpent aux cheveux de vipères, arc de pierre, statues brisées à ses pieds.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Écailles et carquois.
- **Dessus :** Anneaux et couronne de vipères.

## Poses et animations
- **Repos / déplacement :** Glisse sinueuse.
- **Attaque :** Flèche pétrifiante.
- **Spéciale :** Regard de pierre.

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
