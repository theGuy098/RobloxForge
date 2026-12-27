# 129 · MATRIARCHE PRISMATIQUE
**Cavernes de Cristal / boss reine-mante de cristal** · Boss · cible 12200 tris · hauteur ≈ 11.5 studs

## Concept
Immense mante de cristal, quatre faux, abdomen-géode contenant des œufs lumineux.
**Détail signature :** Prisme thoracique qui décompose la lumière en rayons colorés.

## Palette
- C1 `#1E1638`
- C2 `#4B2E83`
- C3 `#9B6DFF`
- C4 `#56E6E0`
- C5 `#FF7BD5`
- C6 `#F5F0FF`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Thorax | 1 | 2.4x4x2.2 | 0,7,-0.5 | facettes obliques | C2, C3 | 1190 |
| Prisme | 1 | 1.2x1.6x0.8 | 0,7.4,-1.8 | octaèdre | C4, C5, C6 (Neon) | 460 |
| Tête | 1 | 2.4x1.8x1.8 | 0,10,-1.4 | triangulaire, mandibules | C2, C3 | 810 |
| Yeux | 2 | 0.9x1.1x0.6 | ±1,10.2,-2 | à facettes | C5 (Neon) | 470 |
| Faux supérieures | 2 | 0.8x6x2 | ±3,8,-2 | lames courbes | C3, C4, C6 | 1510 |
| Faux inférieures | 2 | 0.6x4x1.6 | ±2.4,5,-2.2 | courtes | C3, C4 | 1070 |
| Ailes | 2 | 6x4.4x0.3 | ±4,9.5,1.2 | panneaux de quartz | C4, C6 | 1950 |
| Abdomen-géode | 1 | 4x3.6x5.5 | 0,5,3.5 | ouvert, parois hérissées | C1, C2, C3 | 1910 |
| Œufs | 7 | 0.8x1.1x0.8 | 0,5,4 | lumineux | C4 (Neon) | 980 |
| Pattes | 4 | 0.8x5x1.6 | ±2.6,2.5,1 | articulées en pointe | C1, C2 | 1850 |

## Vues
- **Face :** immense mante de cristal, quatre faux, abdomen-géode contenant des œufs lumineux.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Ailes en vitraux de quartz.
- **Dessus :** X des quatre faux.

## Animations et effets de boss
- **Entrée en scène :** Descend du plafond sur un pilier brisé.
- **Attaque 1 :** Fauche croisée.
- **Attaque 2 :** Rayons prismatiques tournants.
- **Ultime :** Chant de la géode : éclosion de gardiens.
- **Phase 2 (à 50 %) :** Les ailes s’ouvrent et les rayons rebondissent sur les cristaux.
- **Mort :** Se fige et éclate en pluie de gemmes.
- **Repos :** respiration lente, aura de particules.
- **Mise en œuvre Roblox :** TweenService / Motor6D, ParticleEmitter, Beam, Trail, PointLight, secousse caméra ; annoncer chaque attaque 0,6 à 1,5 s avant l’impact.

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
