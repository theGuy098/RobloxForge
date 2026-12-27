# 104 · VALKYRE DES GLACIERS
**Toundra Éternelle / guerrière ailée de glace** · Rare · cible 5100 tris · hauteur ≈ 6 studs

## Concept
Guerrière en armure polaire, casque à ailerons, hache de glace et bouclier rond.
**Détail signature :** Ailes faites de plaques de glace indépendantes.

## Palette
- C1 `#2F4A6B`
- C2 `#5E86B0`
- C3 `#CFE6F5`
- C4 `#E8C9A8`
- C5 `#D8B25A`
- C6 `#7FF0FF`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Torse | 1 | 1.4x1.8x1 | 0,3.6,0 | cuirasse et col de fourrure | C1, C2, C5 | 590 |
| Tête | 1 | 1.2x1.3x1.2 | 0,5.1,-0.1 | casque ailé, tresses | C4, C1, C5 | 520 |
| Ailes de glace | 10 | 0.5x2x0.2 | ±2,4.4,0.7 | lames en éventail, 5 par côté | C3, C2, C6 (Neon) | 1020 |
| Bras | 2 | 0.5x1.8x0.5 | ±1,3.5,-0.2 | brassards | C2, C4 | 490 |
| Hache | 1 | 0.4x3.6x1.6 | 1.5,3.2,-0.9 | lame de glacier | C6, C3, C5 | 700 |
| Bouclier | 1 | 1.8x1.8x0.4 | -1.3,3,-0.9 | rosace de givre | C1, C3, C5 | 530 |
| Jupe d’écailles | 1 | 1.8x1.1x1.4 | 0,2.3,0 | lamelles | C1, C2 | 610 |
| Jambes | 2 | 0.6x2x0.8 | ±0.45,1,0 | bottes fourrées | C1, C3 | 640 |

## Vues
- **Face :** guerrière en armure polaire, casque à ailerons, hache de glace et bouclier rond.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Tresse blanche et attaches d’ailes.
- **Dessus :** Deux éventails de cristaux.

## Poses et animations
- **Repos / déplacement :** Garde fière.
- **Attaque :** Hache tournoyante.
- **Spéciale :** Lance de givre en piqué.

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
