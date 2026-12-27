# 124 · SCARABÉE GÉODE
**Cavernes de Cristal / insecte minéral** · Commun · cible 3600 tris · hauteur ≈ 3.5 studs

## Concept
Scarabée trapu dont le dos est une géode ouverte.
**Détail signature :** Cristaux qui tintent et brillent quand on le frappe.

## Palette
- C1 `#54483F`
- C2 `#7A6A5C`
- C3 `#8E5BD6`
- C4 `#C49BFF`
- C5 `#F0E6FF`
- C6 `#FFB347`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Carapace | 1 | 2.6x1.6x2.8 | 0,1.6,0.2 | croûte rocheuse ouverte | C1, C2 | 1000 |
| Cristaux | 9 | 0.5x1.4x0.5 | 0,2.9,0.3 | hexagonaux inclinés | C3, C4, C5 | 960 |
| Tête | 1 | 1.2x0.9x1 | 0,1.3,-1.6 | plate | C2, C1 | 410 |
| Corne | 1 | 0.4x1x0.8 | 0,2,-2 | fourchue | C4 | 280 |
| Yeux | 2 | 0.3x0.3x0.2 | ±0.4,1.5,-2.1 | ambre | C6 (Neon) | 140 |
| Pattes | 6 | 0.4x1x1 | ±1.5,0.5,0.2 | segmentées | C1, C2 | 810 |

## Vues
- **Face :** scarabée trapu dont le dos est une géode ouverte.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Bouquet de cristaux.
- **Dessus :** Ovale avec étoile de pointes.

## Poses et animations
- **Repos / déplacement :** Marche lente.
- **Attaque :** Coup de corne.
- **Spéciale :** Éclats projetés.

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
