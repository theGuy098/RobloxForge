# 131 · BÉLOUGA DES NUÉES
**Cité Céleste / cétacé volant** · Commun · cible 3500 tris · hauteur ≈ 4.5 studs

## Concept
Baleineau blanc nageant dans l’air, harnais doré et nuage sous le ventre.
**Détail signature :** Évent qui souffle de petits nuages.

## Palette
- C1 `#EAF4FF`
- C2 `#A9CDF0`
- C3 `#5C86C4`
- C4 `#F6C6D8`
- C5 `#E8C15A`
- C6 `#7EF0E6`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Corps | 1 | 2.4x2.2x4 | 0,2.8,0 | lisse facetté, front rond | C1, C2 | 990 |
| Yeux | 2 | 0.35x0.4x0.2 | ±1.15,3,-1.3 | doux | C3 | 130 |
| Bouche | 1 | 1.2x0.2x0.3 | 0,2.3,-2 | sourire | C4 | 140 |
| Nageoires | 2 | 1.4x0.3x1 | ±1.7,2.2,-0.4 | arrondies | C2, C3 | 390 |
| Queue | 1 | 2.4x0.3x1.2 | 0,3,2.6 | bilobée | C2, C3 | 370 |
| Harnais-tapis | 1 | 2.6x0.6x1.6 | 0,4,0.2 | franges | C5, C4 | 500 |
| Nuage | 5 | 1.2x0.8x1.2 | 0,1.2,0 | boules facettées | C1 | 820 |
| Évent | 1 | 0.5x0.6x0.5 | 0,4,-1.1 | jet | C6 (Neon) | 160 |

## Vues
- **Face :** baleineau blanc nageant dans l’air, harnais doré et nuage sous le ventre.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Tapis brodé sanglé.
- **Dessus :** Goutte avec queue horizontale.

## Poses et animations
- **Repos / déplacement :** Nage aérienne.
- **Attaque :** Coup de queue.
- **Spéciale :** Souffle de nuage.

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
