# 77 · YGGDRAKHAN, CŒUR-RACINE
**Forêt Ancestrale / boss arbre-dragon** · Boss · cible 10500 tris · hauteur ≈ 12.5 studs

## Concept
Dragon fait d’un arbre millénaire enroulé, gueule de bois fendu, ailes-canopées, quatre pattes-racines.
**Détail signature :** Graine-cœur géante pulsant dans la cage de racines du poitrail.

## Palette
- C1 `#35241A`
- C2 `#6D4C2F`
- C3 `#3C6E37`
- C4 `#9BD35A`
- C5 `#D7C49E`
- C6 `#7CFFB2`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Poitrail-cage | 1 | 4.6x4x4 | 0,6,-1 | racines entrelacées ajourées | C1, C2 | 1520 |
| Graine-cœur | 1 | 2x2.4x2 | 0,6,-1.6 | amande facettée veinée | C6, C4 (Neon) | 720 |
| Cou | 1 | 2x4x2 | 0,9,-2.6 | 3 segments de tronc | C2, C1 | 890 |
| Tête | 1 | 3x2.4x3.8 | 0,11.4,-3.8 | mâchoire fendue, cornes-branches, barbe de lierre | C2, C1, C5 | 1070 |
| Ailes-canopées | 2 | 7x5x1.4 | ±6,9.5,0.5 | 3 branches maîtresses et bouquets de feuilles | C2, C3 | 2210 |
| Pattes-racines | 4 | 1.8x4x2.2 | ±2.8,2,0 | griffes enfoncées dans le sol | C1, C2 | 1910 |
| Queue-tronc | 1 | 2x2x7 | 0,3,4.5 | fuselée, bourgeons le long | C1, C2, C4 | 1150 |
| Ruine dorsale | 1 | 2.4x2x2.4 | 0,8.8,1 | colonnes brisées et arche moussue | C5, C3 | 770 |
| Lucioles | 8 | 0.3x0.3x0.3 | 0,9,0 | en orbite, rayon 6 | C6 (Neon) | 260 |

## Vues
- **Face :** dragon fait d’un arbre millénaire enroulé, gueule de bois fendu, ailes-canopées, quatre pattes-racines.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Crête d’arbrisseaux et ruine de temple prise dans le bois.
- **Dessus :** Deux dômes de feuillage de part et d’autre d’un long corps serpentin.

## Animations et effets de boss
- **Entrée en scène :** Se déracine dans un fracas de terre.
- **Attaque 1 :** Souffle de spores vertes.
- **Attaque 2 :** Racines jaillissant en cercle.
- **Ultime :** Floraison cataclysmique : pluie de graines explosives.
- **Phase 2 (à 50 %) :** Les feuilles rougissent et tombent, vitesse accrue.
- **Mort :** La graine roule à terre et fait repousser un arbre paisible.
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
