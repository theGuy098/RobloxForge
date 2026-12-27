# 105 · OURS GLACERUNE
**Toundra Éternelle / berserker polaire** · Élite · cible 6200 tris · hauteur ≈ 7 studs

## Concept
Ours blanc debout, épaules couvertes de plaques de glace gravées, pattes énormes.
**Détail signature :** Runes bleues courant sur les avant-bras.

## Palette
- C1 `#EDF2F5`
- C2 `#B9C9D6`
- C3 `#4A6280`
- C4 `#2B3242`
- C5 `#5CD6FF`
- C6 `#C28A4A`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Corps | 1 | 3.4x3.4x2.6 | 0,3.6,0.2 | pelage en mèches larges | C1, C2 | 1100 |
| Tête | 1 | 2x1.8x2 | 0,5.9,-0.8 | cicatrice, truffe noire | C1, C2, C4 | 650 |
| Yeux | 2 | 0.3x0.2x0.1 | ±0.5,6.2,-1.8 | froids | C5 (Neon) | 70 |
| Bras | 2 | 1.4x3.2x1.6 | ±2.3,3.2,-0.5 | énormes | C1, C2 | 980 |
| Griffes | 8 | 0.25x0.7x0.4 | ±2.5,1.5,-1.2 | 4 par patte | C3, C4 | 390 |
| Plaques d’épaules | 2 | 1.8x1.2x2 | ±1.9,5.2,0.2 | glace biseautée | C5, C3 | 800 |
| Runes | 8 | 0.3x0.4x0.1 | ±2.3,3,-1.35 | sur avant-bras | C5 (Neon) | 220 |
| Jambes | 2 | 1.4x1.8x1.8 | ±1,0.9,0.3 | trapues | C1, C2 | 800 |
| Sangles | 3 | 3.5x0.3x2.7 | 0,3.6,0.2 | cuir à boucles | C6, C4 | 1190 |

## Vues
- **Face :** ours blanc debout, épaules couvertes de plaques de glace gravées, pattes énormes.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Bosse de glace et sangles de cuir.
- **Dessus :** Masse ronde, pattes avancées.

## Poses et animations
- **Repos / déplacement :** Dandinement menaçant.
- **Attaque :** Double gifle.
- **Spéciale :** Rugissement gelant.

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
