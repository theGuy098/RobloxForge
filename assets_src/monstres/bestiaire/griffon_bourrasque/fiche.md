# 80 · GRIFFON BOURRASQUE
**Pics des Dragons / chasseur ailé** · Rare · cible 5000 tris · hauteur ≈ 6 studs

## Concept
Jeune griffon à tête d’aigle blanche, arrière-train de lion, ailes dressées.
**Détail signature :** Plumes terminales bleu azur qui laissent une traînée.

## Palette
- C1 `#F2EEE3`
- C2 `#B8863B`
- C3 `#6B4A2B`
- C4 `#3E7CB1`
- C5 `#F4C542`
- C6 `#2B2620`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Corps | 1 | 2x2.2x3.2 | 0,2.6,0.3 | poitrail emplumé, croupe fauve | C1, C2 | 980 |
| Tête | 1 | 1.6x1.6x1.8 | 0,4.5,-1.4 | bec crochu, sourcil marqué | C1, C5, C6 | 650 |
| Huppe | 3 | 0.3x0.9x0.6 | 0,5.5,-1 | plumes dressées | C1, C4 | 370 |
| Ailes | 2 | 3.6x3x0.5 | ±2.4,4,0.4 | 3 rangs de plumes, pointes azur | C1, C3, C4 | 1260 |
| Pattes aigle | 2 | 0.8x2x1 | ±0.8,1,-0.8 | serres noires | C5, C6 | 670 |
| Pattes lion | 2 | 1x2x1.2 | ±0.8,1,1.4 | coussinets larges | C2, C3 | 760 |
| Queue | 1 | 0.4x0.4x2.6 | 0,2.8,2.8 | touffe de plumes au bout | C2, C1, C4 | 310 |

## Vues
- **Face :** jeune griffon à tête d’aigle blanche, arrière-train de lion, ailes dressées.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Crinière de plumes passant au pelage.
- **Dessus :** Grandes ailes en V et queue de lion.

## Poses et animations
- **Repos / déplacement :** Trot altier.
- **Attaque :** Piqué de serres.
- **Spéciale :** Bourrasque d’ailes.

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
