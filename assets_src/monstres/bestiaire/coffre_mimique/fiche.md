# 23 · MIMIQUE FESTIVE
**Donjon / coffre piégé** · Rare · cible 5000 tris · hauteur ≈ 5 studs

## Concept
Coffre béant à grosse langue, petites pattes, trésor débordant.
**Détail signature :** Deux yeux brillant au fond du coffre.

## Palette
- C1 `#8B4A2B`
- C2 `#5E2F1C`
- C3 `#F2C14E`
- C4 `#D63A5A`
- C5 `#F7F1DC`
- C6 `#4FD1FF`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Caisse | 1 | 4.5x2x3 | 0,1.8,0 | planches, 3 cerclages cloutés | C1, C2, C3 | 1000 |
| Couvercle | 1 | 4.6x1.6x3.1 | 0,4,0.6 | bombé, ouvert à 40° | C1, C3 | 900 |
| Dents | 18 | 0.4x0.8x0.3 | 0,3,-1.4 | deux rangées irrégulières | C5 | 700 |
| Langue | 1 | 1.6x0.5x3.5 | 0,2.2,-2.2 | 3 segments, pendante | C4 | 600 |
| Yeux | 2 | 0.6x0.6x0.3 | ±0.8,3.4,0.4 | dans l’ombre | C6 | 300 |
| Serrure | 1 | 1.2x1.4x0.5 | 0,2.2,-1.7 | visage grimaçant | C3 | 400 |
| Pattes | 4 | 0.8x0.8x1.2 | ±1.7,0.4,0 | griffues | C2 | 600 |
| Trésor | 12 | 0.6x0.6x0.3 | 0,2.8,0 | pièces et gemmes | C3, C6, C4 | 500 |

## Vues
- **Face :** coffre béant à grosse langue, petites pattes, trésor débordant.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Charnières massives et queue-cadenas.
- **Dessus :** Rectangle bombé cerclé d’or.

## Poses et animations
- **Repos / déplacement :** Immobile piégeur.
- **Attaque :** Claquement.
- **Spéciale :** Pluie de pièces.

## Règles de production
- Style : low-poly stylisé « mobile RPG », facettes nettes (flat shading), arêtes biseautées, silhouette lisible de loin, pièces superposées et liserés contrastés. Aucun cube ou sphère brut.
- Livrable : un script Blender Python (bpy) qui construit le modèle, pièce par pièce, puis exporte un FBX.
- Unités : 1 unité = 1 stud. Positions = centre de la pièce (x, y, z), x = droite du monstre, y = haut, l’AVANT est -Z (convention Roblox). Dans Blender (Z en haut) : (x, z, y), avant = +Y ; régler l’export pour garder l’avant en -Z et l’échelle dans Roblox. « ±x » = paire en miroir. Pour les pièces multiples à x = 0, les répartir de façon cohérente autour de ce point.
- Les positions sont un guide : ajuster pour que les pièces s’emboîtent sans trou ni traversée visible.
- Couleurs : une petite texture palette partagée (6 cases) et des UV posés sur les cases. Les éléments lumineux sont des objets séparés (matériau Neon dans Roblox).
- Animation : chaque pièce mobile est un objet séparé, pivot placé à l’articulation, nommé en clair (ex. Bras_G), prêt pour des Motor6D.
- Limite : moins de 20 000 triangles par mesh. Appliquer les transformations, normales vers l’extérieur.
- Contrôle : rendre face, gauche, arrière, dessus et 3/4, comparer à la fiche, corriger, et donner le nombre réel de triangles.

## Consigne du tri
sans le côté fête : un vrai coffre de donjon
