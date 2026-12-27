# 118 · MURÈNE DES ÉPAVES
**Récifs Engloutis / serpent marin tapi** · Rare · cible 5800 tris · hauteur ≈ 6 studs

## Concept
Longue murène sortant d’un canon brisé couvert de coraux.
**Détail signature :** Seconde mâchoire qui jaillit.

## Palette
- C1 `#3F5B2A`
- C2 `#7B9A3A`
- C3 `#D6C85A`
- C4 `#5B3B22`
- C5 `#8A8F94`
- C6 `#FF4747`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Canon | 1 | 2.2x2.2x4 | 0,1.2,1 | bronze fendu, roue | C5, C4 | 1600 |
| Corps | 1 | 1.2x3.6x1.6 | 0,3,-0.8 | S montant, taches | C1, C2 | 1130 |
| Tête | 1 | 1.4x1.3x2.4 | 0,5.2,-1.8 | museau long | C1, C2 | 920 |
| Seconde mâchoire | 1 | 0.6x0.5x1.2 | 0,4.9,-2.6 | rétractable | C6, C3 | 380 |
| Yeux | 2 | 0.35x0.35x0.2 | ±0.65,5.6,-2.4 | fixes | C6 (Neon) | 200 |
| Nageoire ruban | 1 | 0.2x3x0.8 | 0,3.6,0 | ondulée | C2, C3 | 540 |
| Coraux | 7 | 0.6x0.9x0.6 | 0,2.4,1.4 | sur le canon | C6, C2 | 1030 |

## Vues
- **Face :** longue murène sortant d’un canon brisé couvert de coraux.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Nageoire en ruban.
- **Dessus :** Canon en travers, corps en S.

## Poses et animations
- **Repos / déplacement :** Guette et ondule.
- **Attaque :** Morsure double.
- **Spéciale :** Retrait dans le canon.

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
