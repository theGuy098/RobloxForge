# 04 · SCARAMÉCANIQUE
**Horlogerie steampunk / scarabée** · Élite · cible 6600 tris · hauteur ≈ 6 studs

## Concept
Scarabée trapu et large, 6 pattes articulées, corne en aiguille d’horloge.
**Détail signature :** Engrenages visibles sous les élytres, rotation indépendante.

## Palette
- C1 `#B87333`
- C2 `#E3B75F`
- C3 `#3B2F2F`
- C4 `#1F6F6A`
- C5 `#EDE6D6`
- C6 `#FF7A2F`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Châssis | 1 | 4x2x5 | 0,2.4,0 | coque rivetée, ventre en plaques | C1, C3 | 920 |
| Élytres | 2 | 2.2x1.4x4 | ±1.2,3.8,0.3 | demi-coques à chiffres romains en relief | C4, C2, C5 | 1190 |
| Tête | 1 | 2x1.4x1.6 | 0,2.6,-3 | casque à visière, 2 lentilles | C1, C3, C6 | 660 |
| Corne-aiguille | 1 | 0.6x3x2 | 0,4.3,-3.6 | aiguille ornementale courbée vers l’avant | C2 | 530 |
| Mandibules | 2 | 0.8x0.5x1.4 | ±0.8,2,-4 | pinces dentées | C2 | 400 |
| Pattes | 6 | 0.7x2.4x2.2 | ±2.8,1.4,0 | 3 segments, rotules en boulons | C1, C2, C3 | 1580 |
| Engrenages | 5 | 1.4x0.3x1.4 | 0,3.4,0.5 | roues à 8-12 dents | C2, C1 | 790 |
| Clé | 1 | 2.4x2x0.5 | 0,4.2,3 | deux anneaux sur tige | C2 | 330 |
| Cheminées | 2 | 0.5x1.6x0.5 | ±1,4.4,2 | tuyaux évasés | C3, C1 | 200 |

## Vues
- **Face :** scarabée trapu et large, 6 pattes articulées, corne en aiguille d’horloge.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Clé de remontage géante qui tourne.
- **Dessus :** Deux élytres en demi-cadrans.

## Poses et animations
- **Repos / déplacement :** Cliquetis de marche.
- **Attaque :** Charge à la corne.
- **Spéciale :** Ouverture des élytres à vapeur.

## Règles de production
- Style : low-poly stylisé « mobile RPG », facettes nettes (flat shading), arêtes biseautées, silhouette lisible de loin, pièces superposées et liserés contrastés. Aucun cube ou sphère brut.
- Livrable : un script Blender Python (bpy) qui construit le modèle, pièce par pièce, puis exporte un FBX.
- Unités : 1 unité = 1 stud. Positions = centre de la pièce (x, y, z), x = droite du monstre, y = haut, l’AVANT est -Z (convention Roblox). Dans Blender (Z en haut) : (x, z, y), avant = +Y ; régler l’export pour garder l’avant en -Z et l’échelle dans Roblox. « ±x » = paire en miroir. Pour les pièces multiples à x = 0, les répartir de façon cohérente autour de ce point.
- Les positions sont un guide : ajuster pour que les pièces s’emboîtent sans trou ni traversée visible.
- Couleurs : une petite texture palette partagée (6 cases) et des UV posés sur les cases. Les éléments lumineux sont des objets séparés (matériau Neon dans Roblox).
- Animation : chaque pièce mobile est un objet séparé, pivot placé à l’articulation, nommé en clair (ex. Bras_G), prêt pour des Motor6D.
- Limite : moins de 20 000 triangles par mesh. Appliquer les transformations, normales vers l’extérieur.
- Contrôle : rendre face, gauche, arrière, dessus et 3/4, comparer à la fiche, corriger, et donner le nombre réel de triangles.
