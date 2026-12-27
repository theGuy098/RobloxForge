# 125 · KOBOLD PROSPECTEUR
**Cavernes de Cristal / pillard des galeries** · Commun · cible 4400 tris · hauteur ≈ 4.5 studs

## Concept
Petit reptile rusé avec casque à bougie, pioche trop grande et sac de gemmes.
**Détail signature :** Sac débordant de gemmes lumineuses.

## Palette
- C1 `#8C4A36`
- C2 `#C7795A`
- C3 `#4C5A6E`
- C4 `#D9B46B`
- C5 `#3FE0C5`
- C6 `#2D2622`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Torse | 1 | 1.1x1.2x0.9 | 0,1.7,0 | gilet de cuir | C3, C2 | 510 |
| Tête | 1 | 1.3x1.1x1.6 | 0,2.9,-0.3 | museau, grandes oreilles | C1, C2 | 650 |
| Casque-bougie | 1 | 1.3x1x1.3 | 0,3.8,-0.2 | cire et flamme | C3, C4 | 580 |
| Pioche | 1 | 0.3x3x1.8 | 1,2,-0.7 | fer ébréché | C6, C3 | 780 |
| Sac | 1 | 1.4x1.6x1.2 | 0,2,1 | toile rapiécée | C4, C1 | 690 |
| Gemmes | 5 | 0.4x0.4x0.4 | 0,3,1 | dépassent du sac | C5 (Neon) | 420 |
| Jambes | 2 | 0.5x1x0.8 | ±0.4,0.5,0 | pieds nus griffus | C1, C2 | 510 |
| Queue | 1 | 0.3x0.3x1.5 | 0,1,1.4 | enroulée | C1 | 260 |

## Vues
- **Face :** petit reptile rusé avec casque à bougie, pioche trop grande et sac de gemmes.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Gros sac à boucles.
- **Dessus :** Casque et sac ronds.

## Poses et animations
- **Repos / déplacement :** Trot pressé.
- **Attaque :** Coup de pioche.
- **Spéciale :** Lancer de gemme explosive.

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
