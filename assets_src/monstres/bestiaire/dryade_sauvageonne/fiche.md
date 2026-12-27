# 74 · DRYADE SAUVAGEONNE
**Forêt Ancestrale / esprit archère** · Rare · cible 5400 tris · hauteur ≈ 6 studs

## Concept
Archère élancée mi-femme mi-arbrisseau, chevelure de saule, arc vivant plus grand qu’elle.
**Détail signature :** La flèche est un bourgeon lumineux qui éclot au tir.

## Palette
- C1 `#7A5638`
- C2 `#D9B48A`
- C3 `#3F7D46`
- C4 `#A8D05A`
- C5 `#E86A8A`
- C6 `#FFF0C2`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Buste | 1 | 1.3x1.8x0.9 | 0,3.4,0 | corsage de feuilles cousues | C3, C2 | 630 |
| Tête | 1 | 1.5x1.5x1.4 | 0,5,-0.1 | visage doux, marques vertes sur les joues | C2, C4 | 710 |
| Chevelure | 1 | 2.2x3x1.4 | 0,4.4,0.6 | 7 mèches de saule étagées, fleurs | C3, C4 | 1080 |
| Bras | 2 | 0.4x1.8x0.4 | ±1,3.4,-0.3 | brassards d’écorce | C2, C1 | 480 |
| Arc vivant | 1 | 0.5x4x1 | -1.5,3,-0.9 | branche recourbée à feuilles, corde de sève | C1, C6 | 710 |
| Flèche-bourgeon | 1 | 0.3x0.3x2.4 | -0.6,3.6,-1.4 | pointe en bouton de fleur | C5, C6 (Neon) | 320 |
| Jupe de pétales | 1 | 2.2x1.2x2 | 0,2.2,0 | 8 pétales superposés | C5, C3 | 880 |
| Jambes | 2 | 0.5x1.8x0.6 | ±0.45,0.9,0 | fines, pieds-racines | C1, C2 | 590 |

## Vues
- **Face :** archère élancée mi-femme mi-arbrisseau, chevelure de saule, arc vivant plus grand qu’elle.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Chevelure tombante et carquois en écorce roulée.
- **Dessus :** Cascade de feuillage asymétrique.

## Poses et animations
- **Repos / déplacement :** Pas dansé.
- **Attaque :** Tir bourgeon.
- **Spéciale :** Pluie de pétales entravante.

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
