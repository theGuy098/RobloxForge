# 78 · WYVERNON DES FALAISES
**Pics des Dragons / jeune wyverne** · Commun · cible 3700 tris · hauteur ≈ 5 studs

## Concept
Bébé wyverne joueur mais féroce, grosses ailes, tête ronde à cornillons.
**Détail signature :** Membranes d’ailes orangées traversées par la lumière.

## Palette
- C1 `#7A8899`
- C2 `#4E5A6B`
- C3 `#C46A3A`
- C4 `#E8D9B5`
- C5 `#F0B429`
- C6 `#2A2F38`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Corps | 1 | 1.6x1.8x2.2 | 0,1.9,0.2 | plastron en plaques claires | C1, C4 | 750 |
| Tête | 1 | 1.8x1.5x1.8 | 0,3.4,-1.1 | museau court, crocs apparents | C1, C2, C4 | 680 |
| Yeux | 2 | 0.35x0.4x0.2 | ±0.55,3.6,-1.9 | pupilles fendues | C5 | 150 |
| Cornillons | 2 | 0.3x0.9x0.6 | ±0.6,4.4,-0.6 | courbés en arrière | C4, C6 | 300 |
| Ailes | 2 | 2.8x2x0.3 | ±2,3,0.4 | 3 doigts et membrane festonnée | C2, C3 | 880 |
| Pattes | 2 | 0.8x1.2x1 | ±0.7,0.6,0 | serres claires | C2, C4 | 550 |
| Queue | 1 | 0.6x0.6x2.4 | 0,1.4,2.2 | bout en pointe de flèche | C1, C3 | 390 |

## Vues
- **Face :** bébé wyverne joueur mais féroce, grosses ailes, tête ronde à cornillons.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Rangée de petites épines rocheuses.
- **Dessus :** Envergure en M.

## Poses et animations
- **Repos / déplacement :** Sautillements d’envol.
- **Attaque :** Morsure piquée.
- **Spéciale :** Cri strident.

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
