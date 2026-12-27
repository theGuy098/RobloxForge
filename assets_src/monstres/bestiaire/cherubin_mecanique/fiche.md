# 130 · CHÉRUBIN MÉCANIQUE
**Cité Céleste / sentinelle ailée** · Commun · cible 4000 tris · hauteur ≈ 4.5 studs

## Concept
Petit automate d’ivoire et d’or à ailes de métal et mini-trompette.
**Détail signature :** Halo en engrenage qui tourne.

## Palette
- C1 `#F3EAD2`
- C2 `#D4AF37`
- C3 `#8FBCE6`
- C4 `#4A5A8A`
- C5 `#FFFFFF`
- C6 `#66F2FF`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Corps | 1 | 1.2x1.3x1 | 0,2.4,0 | ivoire à filets d’or | C1, C2 | 650 |
| Tête | 1 | 1.3x1.2x1.2 | 0,3.6,-0.1 | joues rondes, visière | C1, C2 | 690 |
| Yeux | 2 | 0.3x0.3x0.1 | ±0.3,3.7,-0.7 | bleus | C6 (Neon) | 160 |
| Halo | 1 | 1.4x0.2x1.4 | 0,4.6,0 | denté | C2 | 500 |
| Ailes | 2 | 1.6x1.4x0.2 | ±1.4,2.9,0.5 | 5 lames | C2, C5 | 780 |
| Trompette | 1 | 0.6x0.6x1.8 | 0.6,2.6,-1.1 | pavillon évasé | C2 | 500 |
| Bras | 2 | 0.3x0.8x0.3 | ±0.8,2.3,-0.3 | articulés | C1, C2 | 320 |
| Pieds | 2 | 0.4x0.7x0.5 | ±0.3,1.3,0 | pendants | C2 | 400 |

## Vues
- **Face :** petit automate d’ivoire et d’or à ailes de métal et mini-trompette.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Clé et attaches d’ailes.
- **Dessus :** Halo et deux ailes.

## Poses et animations
- **Repos / déplacement :** Vol rebondissant.
- **Attaque :** Note percutante.
- **Spéciale :** Bouclier de halo.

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
