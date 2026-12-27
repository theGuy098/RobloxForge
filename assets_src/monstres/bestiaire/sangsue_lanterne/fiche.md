# 86 · SANGSUE LANTERNE
**Marais des Brumes / ver luminescent** · Commun · cible 3600 tris · hauteur ≈ 5.5 studs

## Concept
Ver annelé dressé, bouche ronde à couronnes de dents.
**Détail signature :** Anneaux qui s’illuminent en vague de la queue à la tête.

## Palette
- C1 `#3A2440`
- C2 `#6B3A6E`
- C3 `#A55C8C`
- C4 `#E0A6B8`
- C5 `#C6FF5E`
- C6 `#2A1A2E`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Segment base | 1 | 2x1.2x2 | 0,0.6,1 | anneau large au sol | C1, C2 | 580 |
| Segments | 4 | 1.6x0.8x1.6 | 0,2.2,0.4 | empilés en courbe, de y 1.2 à 3.4 | C2, C3 | 920 |
| Anneaux lumineux | 4 | 1.8x0.2x1.8 | 0,2.4,0.3 | entre les segments | C5 (Neon) | 800 |
| Tête-ventouse | 1 | 1.8x1.4x1.8 | 0,4.2,-0.5 | lèvre évasée | C2, C6 | 560 |
| Dents | 12 | 0.2x0.5x0.2 | 0,4.2,-1.4 | 2 cercles concentriques | C4 | 310 |
| Antennes | 2 | 0.2x1x0.2 | ±0.6,5.1,-0.4 | à perles lumineuses | C3, C5 | 160 |
| Épines | 8 | 0.2x0.6x0.2 | 0,2.6,1.2 | dorsales | C3, C4 | 270 |

## Vues
- **Face :** ver annelé dressé, bouche ronde à couronnes de dents.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Segments à épines molles.
- **Dessus :** Virgule enroulée.

## Poses et animations
- **Repos / déplacement :** Reptation ondulante.
- **Attaque :** Morsure ventouse.
- **Spéciale :** Siphon de vie.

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
