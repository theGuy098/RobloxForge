# 85 · TÉTARD VASEUX
**Marais des Brumes / larve des marais** · Commun · cible 4100 tris · hauteur ≈ 3.5 studs

## Concept
Créature globuleuse à deux pattes, grande gueule, nageoire dorsale déchirée.
**Détail signature :** Sac de gaz sous la gorge qui gonfle et luit.

## Palette
- C1 `#4C6B3C`
- C2 `#7FA650`
- C3 `#C9D66B`
- C4 `#5B4632`
- C5 `#E9F0C4`
- C6 `#FF7A45`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Corps | 1 | 2.4x2.2x2.6 | 0,1.7,0 | dos bosselé, ventre pâle | C1, C2 | 1100 |
| Gueule | 1 | 2x0.9x1 | 0,1.5,-1.3 | lèvre épaisse, petites dents | C3, C5 | 540 |
| Yeux | 2 | 0.8x0.8x0.6 | ±0.8,3,-0.7 | globes saillants à paupières | C5, C6 | 440 |
| Sac de gorge | 1 | 1.4x1x0.9 | 0,0.9,-1.2 | poche translucide | C3 (Neon) | 460 |
| Nageoire | 1 | 0.3x1.2x1.8 | 0,3,0.7 | 3 rayons osseux | C2, C4 | 420 |
| Pattes | 2 | 0.9x0.8x1.4 | ±1.1,0.4,0 | palmées | C2, C1 | 630 |
| Queue | 1 | 0.6x1.2x2 | 0,1.4,2 | en rame | C2, C3 | 510 |

## Vues
- **Face :** créature globuleuse à deux pattes, grande gueule, nageoire dorsale déchirée.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Nageoire et pustules claires.
- **Dessus :** Goutte avec queue ondulante.

## Poses et animations
- **Repos / déplacement :** Bonds mous.
- **Attaque :** Crachat de vase.
- **Spéciale :** Gonflement explosif.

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
