# 106 · LICHE BORÉALE
**Toundra Éternelle / mage d’aurore** · Élite · cible 7100 tris · hauteur ≈ 7.5 studs

## Concept
Squelette mage flottant, couronne de glace, robe faite de voiles d’aurore.
**Détail signature :** Aurore boréale qui ondule en cape.

## Palette
- C1 `#1B2440`
- C2 `#35507A`
- C3 `#D9E2EA`
- C4 `#57E39B`
- C5 `#B46CFF`
- C6 `#C9A45A`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Cage thoracique | 1 | 1.4x1.6x1 | 0,4.2,0 | côtes et gemme | C3, C6 | 810 |
| Crâne | 1 | 1.2x1.4x1.3 | 0,5.7,-0.1 | mâchoire fine | C3 | 790 |
| Couronne | 7 | 0.3x1x0.3 | 0,6.8,0 | aiguilles en cercle | C2, C6 | 770 |
| Voiles d’aurore | 5 | 1x3.8x0.2 | 0,3.2,0.8 | rubans verts et violets | C4, C5 (Neon) | 1860 |
| Robe | 1 | 1.8x2.6x1.4 | 0,2.2,0 | pointe effilée sans pieds | C1, C2, C6 | 1200 |
| Mains | 2 | 0.6x0.7x0.5 | ±1.6,4,-0.7 | osseuses | C3 | 490 |
| Bâton | 1 | 0.4x5.4x0.4 | 1.9,3.8,-0.6 | cristal en croissant | C2, C6, C4 (Neon) | 740 |
| Grimoire flottant | 1 | 0.9x1.2x0.3 | -1.8,4.4,-0.8 | fermoir d’or | C1, C6 | 440 |

## Vues
- **Face :** squelette mage flottant, couronne de glace, robe faite de voiles d’aurore.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Voiles en trois couleurs.
- **Dessus :** Arc des voiles autour d’un point central.

## Poses et animations
- **Repos / déplacement :** Lévitation.
- **Attaque :** Orbe d’aurore.
- **Spéciale :** Prison de glace.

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
