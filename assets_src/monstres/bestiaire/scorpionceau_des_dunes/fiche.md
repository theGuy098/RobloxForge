# 92 · SCORPIONCEAU DES DUNES
**Désert des Rois Oubliés / arachnide** · Commun · cible 4400 tris · hauteur ≈ 4.5 studs

## Concept
Petit scorpion cuirassé aux grosses pinces, carapace gravée de motifs anciens.
**Détail signature :** Dard serti d’une gemme rouge.

## Palette
- C1 `#D9A55B`
- C2 `#A86F35`
- C3 `#6E4220`
- C4 `#F2DCA6`
- C5 `#3A2A20`
- C6 `#FF5C39`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Carapace | 1 | 2.2x1x2.4 | 0,1.1,0 | plaque gravée | C1, C2 | 950 |
| Yeux | 4 | 0.25x0.25x0.15 | 0,1.5,-1.2 | alignés | C5 | 190 |
| Pinces | 2 | 1.4x0.9x1.8 | ±1.8,1,-1.6 | dentelées | C2, C3 | 990 |
| Queue | 5 | 0.7x0.7x0.8 | 0,2.4,1.4 | segments en arc montant | C2, C1 | 850 |
| Dard-gemme | 1 | 0.6x1x0.8 | 0,3.9,-0.1 | aiguillon et rubis | C3, C6 (Neon) | 380 |
| Pattes | 8 | 0.3x0.9x1 | ±1.4,0.5,0.3 | articulées | C3, C5 | 1040 |

## Vues
- **Face :** petit scorpion cuirassé aux grosses pinces, carapace gravée de motifs anciens.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Segments de queue bagués.
- **Dessus :** Pinces en avant, queue recourbée.

## Poses et animations
- **Repos / déplacement :** Trottinement.
- **Attaque :** Double pince.
- **Spéciale :** Piqûre.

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
