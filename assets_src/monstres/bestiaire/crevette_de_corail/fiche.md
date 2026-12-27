# 115 · CREVETTE BOXEUSE CORAIL
**Récifs Engloutis / combattante des récifs** · Commun · cible 3700 tris · hauteur ≈ 5 studs

## Concept
Crevette-mante dressée, pinces massues blindées, carapace irisée.
**Détail signature :** Yeux pédonculés qui tournent indépendamment.

## Palette
- C1 `#FF6F61`
- C2 `#FF9E7A`
- C3 `#2EC4B6`
- C4 `#1B6B8F`
- C5 `#FFF1DA`
- C6 `#FFD447`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Corps | 5 | 1.6x0.8x0.9 | 0,2,0.3 | segments courbés de y 1 à 3 | C1, C2, C3 | 1030 |
| Tête | 1 | 1.4x1.1x1.2 | 0,3.5,-0.6 | rostre denté | C1, C2 | 500 |
| Yeux | 2 | 0.6x1x0.6 | ±0.7,4.4,-0.8 | pédoncules | C3, C6 | 410 |
| Massues | 2 | 1x1.1x1.3 | ±1.2,2.4,-1.3 | poings blindés | C1, C6 | 670 |
| Antennes | 2 | 0.1x0.1x2.4 | ±0.5,4.2,0 | fines, courbes | C5 | 220 |
| Pattes | 6 | 0.2x1x0.3 | ±0.7,0.5,0.3 | 3 paires | C2, C4 | 420 |
| Queue-éventail | 1 | 2x0.4x1.2 | 0,0.8,1.5 | 5 lames | C1, C3, C4 | 450 |

## Vues
- **Face :** crevette-mante dressée, pinces massues blindées, carapace irisée.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Segments en tuiles.
- **Dessus :** Antennes en éventail.

## Poses et animations
- **Repos / déplacement :** Petits pas.
- **Attaque :** Double frappe sonique.
- **Spéciale :** Parade carapace.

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
