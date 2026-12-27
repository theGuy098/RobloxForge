# 73 · HIBOU AUGURE
**Forêt Ancestrale / oiseau prophète** · Rare · cible 4600 tris · hauteur ≈ 6.5 studs

## Concept
Grand hibou au plumage d’écorce, perché sur ses serres, ailes à demi ouvertes en cape.
**Détail signature :** Un troisième œil runique s’ouvre sur le front.

## Palette
- C1 `#5C4632`
- C2 `#B08A5A`
- C3 `#EFE3C6`
- C4 `#3E6B48`
- C5 `#E9B23C`
- C6 `#6FE7C8`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Corps | 1 | 2.4x3x2 | 0,2.4,0 | plastron de plumes en chevrons | C2, C3 | 990 |
| Tête | 1 | 2.2x1.8x1.8 | 0,4.6,-0.2 | disques faciaux en coupelles, bec crochu | C3, C2, C5 | 760 |
| Troisième œil | 1 | 0.5x0.7x0.2 | 0,5.2,-1.1 | losange serti d’écorce | C6, C5 (Neon) | 150 |
| Yeux | 2 | 0.6x0.6x0.25 | ±0.55,4.7,-1.1 | grands iris cerclés | C5 (Neon) | 230 |
| Aigrettes | 2 | 0.5x1.4x0.4 | ±0.9,5.9,0 | petites ramures | C1, C4 | 360 |
| Ailes | 2 | 2.8x2.6x0.6 | ±2.2,2.8,0.3 | 3 rangs de plumes épaisses | C1, C2, C4 | 1080 |
| Serres | 2 | 0.9x1x1.2 | ±0.7,0.5,-0.2 | 3 doigts courbes | C1, C5 | 560 |
| Queue | 1 | 1.6x1.8x0.5 | 0,1.2,1.3 | éventail à 5 plumes | C1, C4 | 470 |

## Vues
- **Face :** grand hibou au plumage d’écorce, perché sur ses serres, ailes à demi ouvertes en cape.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Plumes en tuiles formant un glyphe d’arbre.
- **Dessus :** Aigrettes en ramure et ailes en demi-cercle.

## Poses et animations
- **Repos / déplacement :** Vol plané silencieux.
- **Attaque :** Rafale de plumes-lames.
- **Spéciale :** Regard de l’augure.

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
