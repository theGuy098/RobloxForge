# 116 · POISSON-GLOBE ÉPINEUX
**Récifs Engloutis / sentinelle flottante** · Commun · cible 4500 tris · hauteur ≈ 4 studs

## Concept
Poisson rond bougon couvert d’épines rétractables.
**Détail signature :** Triple de volume quand il se fâche.

## Palette
- C1 `#F2C14E`
- C2 `#E08A2E`
- C3 `#FFF3CF`
- C4 `#2F5C7A`
- C5 `#7A3B2E`
- C6 `#4CE0D2`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Corps | 1 | 2.6x2.6x2.6 | 0,2.4,0 | ventre clair | C1, C2, C3 | 1530 |
| Yeux | 2 | 0.7x0.8x0.3 | ±0.8,2.9,-1.2 | sourcils froncés | C3, C4 | 430 |
| Bouche | 1 | 0.7x0.5x0.4 | 0,2.1,-1.4 | moue lippue | C2, C5 | 260 |
| Épines | 24 | 0.25x0.9x0.25 | 0,2.4,0 | réparties sur la sphère | C3, C5 | 1160 |
| Nageoires | 2 | 0.9x0.7x0.2 | ±1.6,2.2,0 | frémissantes | C2, C6 | 410 |
| Queue | 1 | 1x1.2x0.3 | 0,2.4,1.7 | éventail | C2 | 410 |
| Crête | 1 | 0.2x0.6x1.2 | 0,3.9,0.3 | petite | C2, C5 | 300 |

## Vues
- **Face :** poisson rond bougon couvert d’épines rétractables.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Taches sombres en constellation.
- **Dessus :** Étoile d’épines.

## Poses et animations
- **Repos / déplacement :** Flottement.
- **Attaque :** Gonflement.
- **Spéciale :** Salve d’épines.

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
