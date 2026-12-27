# 81 · LANCIER DRAKÉIDE
**Pics des Dragons / guerrier écailleux** · Rare · cible 5800 tris · hauteur ≈ 7 studs

## Concept
Guerrier draconique debout, armure d’ardoise, longue hallebarde, queue d’équilibre.
**Détail signature :** Collerette d’écailles qui se déploie avant l’attaque.

## Palette
- C1 `#7C2E2A`
- C2 `#B5503A`
- C3 `#D8C29A`
- C4 `#4A4F5C`
- C5 `#E3A83B`
- C6 `#1F1B1D`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Torse | 1 | 2x2.2x1.4 | 0,3.6,0 | cuirasse d’ardoise à liserés dorés | C4, C5 | 850 |
| Tête | 1 | 1.4x1.3x2 | 0,5.4,-0.4 | gueule allongée, cornes arrière | C1, C2, C3 | 700 |
| Collerette | 2 | 1.2x1.4x0.3 | ±1,5.3,0.2 | 3 pointes reliées par membrane | C2, C5 | 560 |
| Bras | 2 | 0.7x2x0.7 | ±1.5,3.6,-0.2 | brassards à pointes | C1, C4 | 660 |
| Hallebarde | 1 | 0.4x6.5x1.2 | 1.9,3.6,-1 | hampe cordée, lame en aile de dragon | C4, C6, C5 | 870 |
| Bouclier dorsal | 1 | 2x2x0.5 | 0,3.8,1 | umbo en tête de dragon | C4, C5 | 630 |
| Jambes | 2 | 0.9x2.4x1.3 | ±0.7,1.2,0.1 | digitigrades, griffes | C1, C6 | 950 |
| Queue | 1 | 0.8x0.8x2.8 | 0,1.8,1.9 | pointes le long | C1, C2 | 580 |

## Vues
- **Face :** guerrier draconique debout, armure d’ardoise, longue hallebarde, queue d’équilibre.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Bouclier rond sanglé dans le dos, crête épineuse.
- **Dessus :** Hallebarde dépassant vers l’avant.

## Poses et animations
- **Repos / déplacement :** Ronde de garde.
- **Attaque :** Fente de hallebarde.
- **Spéciale :** Collerette intimidante.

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
