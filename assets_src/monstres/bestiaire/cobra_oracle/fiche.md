# 97 · DJEBA LA COBRA-ORACLE
**Désert des Rois Oubliés / serpent divinatoire** · Rare · cible 4700 tris · hauteur ≈ 6 studs

## Concept
Cobra royal dressé, capuchon large orné, orbe de divination flottant devant lui.
**Détail signature :** Motif d’œil sur le capuchon qui s’ouvre.

## Palette
- C1 `#1F5F6B`
- C2 `#2F9C95`
- C3 `#D9B13B`
- C4 `#F1E4BF`
- C5 `#7A2E4A`
- C6 `#FF4FA3`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Anneaux | 1 | 3x1.4x3 | 0,0.7,0.3 | 2 tours, écailles | C1, C2 | 1410 |
| Corps dressé | 1 | 1x3x1 | 0,2.8,0 | plastron à bandes | C2, C4 | 850 |
| Capuchon | 1 | 3x2.4x0.6 | 0,4.4,0.2 | bord doré, œil peint en relief | C1, C3, C5 | 1060 |
| Tête | 1 | 1.1x0.9x1.5 | 0,5.4,-0.4 | diadème | C2, C3 | 630 |
| Yeux | 2 | 0.25x0.2x0.15 | ±0.35,5.6,-1 | fentes | C6 (Neon) | 130 |
| Orbe | 1 | 0.9x0.9x0.9 | 0,4,-1.8 | sphère à facettes et anneau | C6 (Neon) | 480 |
| Langue | 1 | 0.2x0.1x0.8 | 0,5.2,-1.4 | fourchue | C5 | 140 |

## Vues
- **Face :** cobra royal dressé, capuchon large orné, orbe de divination flottant devant lui.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Chevrons dorés le long de l’échine.
- **Dessus :** Spirale au sol et capuchon en losange.

## Poses et animations
- **Repos / déplacement :** Balancement hypnotique.
- **Attaque :** Morsure éclair.
- **Spéciale :** Vision de l’orbe.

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
