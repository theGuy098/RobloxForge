# 134 · SCRIBE CONSTELLÉ
**Cité Céleste / lettré des étoiles** · Rare · cible 4700 tris · hauteur ≈ 7 studs

## Concept
Silhouette drapée de ciel nocturne, plume géante, pages en orbite.
**Détail signature :** Constellations en relief qui se dessinent sur la robe.

## Palette
- C1 `#14183A`
- C2 `#2E3575`
- C3 `#7C6BD6`
- C4 `#E6D3A3`
- C5 `#FFF7DA`
- C6 `#6BF5FF`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Robe | 1 | 2.2x3.2x1.8 | 0,2,0 | évasée, sans pieds | C1, C2 | 1110 |
| Étoiles en relief | 12 | 0.25x0.25x0.1 | 0,2.2,-0.95 | reliées par des traits | C5 (Neon) | 280 |
| Col | 1 | 2x1x1.6 | 0,3.9,0 | haut et pointu | C3, C4 | 680 |
| Tête | 1 | 1.2x1.3x1.2 | 0,4.8,0 | masque de lune | C4, C5 | 540 |
| Chapeau | 1 | 1.8x1.6x1.8 | 0,6,0 | croissant | C2, C4 | 790 |
| Plume-lance | 1 | 0.8x4.4x0.2 | 1.6,3.4,-0.6 | barbes argentées | C5, C6 | 540 |
| Pages | 8 | 0.6x0.8x0.05 | 0,3.5,0 | orbite, rayon 2.4 | C4 | 530 |
| Mains | 2 | 0.4x0.4x0.4 | ±1.3,3,-0.6 | gantées | C3 | 230 |

## Vues
- **Face :** silhouette drapée de ciel nocturne, plume géante, pages en orbite.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Étui à parchemins en demi-lune.
- **Dessus :** Cercle de pages.

## Poses et animations
- **Repos / déplacement :** Glissement.
- **Attaque :** Trait de plume tranchant.
- **Spéciale :** Constellation piège.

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
