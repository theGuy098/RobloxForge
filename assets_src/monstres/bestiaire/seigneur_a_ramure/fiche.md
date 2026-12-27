# 76 · CERNUNN
**Forêt Ancestrale / seigneur à ramure** · Légendaire · cible 7400 tris · hauteur ≈ 10 studs

## Concept
Chasseur divin à tête de crâne de cervidé, torse humain, pattes de bouc, lance de bois sacré.
**Détail signature :** Ramure immense portant des lanternes d’âmes vertes.

## Palette
- C1 `#2E2118`
- C2 `#7B5A3C`
- C3 `#2F6B45`
- C4 `#8FD16A`
- C5 `#E8DCC0`
- C6 `#5CFFD0`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Torse | 1 | 2.4x2.6x1.5 | 0,5,0 | musculature d’écorce, torques d’or | C2, C5 | 1000 |
| Crâne | 1 | 1.4x1.6x2 | 0,7,-0.3 | museau long, orbites profondes | C5, C1, C6 | 750 |
| Ramure | 2 | 2.8x2.6x1 | ±1.8,8.8,0 | 6 andouillers facettés par côté | C5, C2 | 1410 |
| Lanternes d’âmes | 4 | 0.5x0.7x0.5 | 0,8.4,0 | suspendues aux andouillers, réparties à x ±1.4 et ±2.6 | C6, C4 (Neon) | 490 |
| Cape de feuilles | 1 | 3.2x4.6x0.6 | 0,4,1.1 | 24 feuilles en 4 rangs | C3, C4 | 1210 |
| Bras | 2 | 0.7x2.6x0.7 | ±1.7,4.6,-0.2 | bracelets de corde | C2, C1 | 750 |
| Lance | 1 | 0.4x8x0.4 | 2.2,4.6,-0.8 | bois noueux, pointe en feuille de jade | C1, C4, C6 | 660 |
| Jambes de bouc | 2 | 1x3x1.4 | ±0.8,1.5,0.2 | fourrure et sabots cerclés | C1, C2 | 1130 |

## Vues
- **Face :** chasseur divin à tête de crâne de cervidé, torse humain, pattes de bouc, lance de bois sacré.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Cape de feuilles mortes jusqu’aux jarrets.
- **Dessus :** Ramure large comme deux fois les épaules.

## Poses et animations
- **Repos / déplacement :** Marche solennelle.
- **Attaque :** Balayage de lance.
- **Spéciale :** Appel de la meute spectrale.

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
