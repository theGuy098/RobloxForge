# 79 · BOUQUETIN GRAVELAME
**Pics des Dragons / herbivore des cimes** · Commun · cible 4500 tris · hauteur ≈ 5.5 studs

## Concept
Bouquetin trapu à toison claire, cornes de pierre en lames enroulées.
**Détail signature :** Cornes striées de veines de minerai bleu.

## Palette
- C1 `#9AA3AD`
- C2 `#5F6873`
- C3 `#E9E2D0`
- C4 `#8C5A3C`
- C5 `#4FA3C7`
- C6 `#F2B441`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Corps | 1 | 2x2x2.8 | 0,2.6,0.3 | toison en touffes facettées | C3, C1 | 1030 |
| Tête | 1 | 1.4x1.5x1.6 | 0,3.9,-1.4 | barbiche tressée, front bombé | C3, C4 | 660 |
| Cornes-lames | 2 | 0.7x2x1.8 | ±1,4.7,-0.7 | spirales à arêtes vives | C1, C2 | 930 |
| Veines de minerai | 6 | 0.15x0.5x0.15 | ±1,4.8,-0.8 | éclats incrustés dans les cornes | C5 (Neon) | 240 |
| Rochers dorsaux | 3 | 0.9x0.7x0.8 | 0,3.9,0.5 | galets anguleux | C2, C1 | 610 |
| Pattes | 4 | 0.6x1.8x0.6 | ±0.75,0.9,0.3 | sabots larges | C4, C2 | 830 |
| Queue | 1 | 0.4x0.6x0.5 | 0,3.1,1.9 | touffe | C3 | 200 |

## Vues
- **Face :** bouquetin trapu à toison claire, cornes de pierre en lames enroulées.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Selle naturelle de rochers et herbe rase.
- **Dessus :** Deux spirales de pierre encadrant la tête.

## Poses et animations
- **Repos / déplacement :** Saut de corniche.
- **Attaque :** Coup de tête.
- **Spéciale :** Éboulis.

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
