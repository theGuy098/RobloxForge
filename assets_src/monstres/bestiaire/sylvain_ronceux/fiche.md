# 71 · SYLVAIN RONCEUX
**Forêt Ancestrale / gardien de ronces** · Commun · cible 3400 tris · hauteur ≈ 5.5 studs

## Concept
Petit guerrier d’écorce tressée, épaules hérissées de ronces, poing-bouclier en nœud de bois.
**Détail signature :** Une rose sauvage lumineuse bat à la place du cœur.

## Palette
- C1 `#4A3526`
- C2 `#6E5236`
- C3 `#5E8C3A`
- C4 `#A7C957`
- C5 `#C8385A`
- C6 `#F4E7C5`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Torse | 1 | 2.2x2x1.6 | 0,2.6,0 | écorce tressée en X, cavité sur le poitrail | C1, C2 | 710 |
| Cœur-rose | 1 | 0.8x0.8x0.4 | 0,2.7,-0.9 | rose à 8 pétales facettés | C5, C6 (Neon) | 210 |
| Tête | 1 | 1.6x1.5x1.5 | 0,4.2,-0.2 | masque de bois à fentes, mâchoire en racine | C2, C1, C6 | 540 |
| Couronne | 1 | 2.2x0.8x2 | 0,5.1,-0.1 | 9 feuilles pointues et 4 épines | C3, C4 | 570 |
| Bras-fouet | 1 | 0.6x2.6x0.6 | 1.5,2.4,-0.3 | liane torsadée terminée par un dard | C3, C5 | 370 |
| Poing-nœud | 1 | 1.4x1.6x1 | -1.6,2,-0.5 | souche bombée cerclée de ronces | C2, C1 | 460 |
| Jambes | 2 | 0.8x1.6x0.9 | ±0.7,0.8,0 | racines à 3 orteils | C1, C2 | 540 |

## Vues
- **Face :** petit guerrier d’écorce tressée, épaules hérissées de ronces, poing-bouclier en nœud de bois.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Carquois d’épines plantées dans le dos.
- **Dessus :** Couronne de feuilles en étoile.

## Poses et animations
- **Repos / déplacement :** Marche craquante.
- **Attaque :** Fouet de ronce.
- **Spéciale :** Enracinement défensif.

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
