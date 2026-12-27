# 91 · MORVRANE, MÈRE DES BOURBIERS
**Marais des Brumes / boss reine du marais** · Boss · cible 11600 tris · hauteur ≈ 11 studs

## Concept
Géante à demi immergée, corps de tourbe et de saules, couronne d’os de héron, bras démesurés.
**Détail signature :** Ventre-chaudron ouvert où bouillonne la vase verte.

## Palette
- C1 `#223328`
- C2 `#47613C`
- C3 `#8AA04E`
- C4 `#5A3A5E`
- C5 `#C8BF8A`
- C6 `#B4FF3C`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Bassin de tourbe | 1 | 7x2x6 | 0,1,0 | mare bosselée avec racines | C1, C2 | 1960 |
| Torse | 1 | 4.4x4.6x3.4 | 0,4.4,0.3 | tourbe stratifiée, côtes de bois | C1, C2 | 1670 |
| Ventre-chaudron | 1 | 2.4x2x1 | 0,3.6,-1.6 | ouverture dentelée | C6 (Neon) | 650 |
| Tête | 1 | 2.6x2.8x2.4 | 0,8,-0.8 | visage allongé, longue mâchoire | C2, C5 | 1010 |
| Couronne d’os | 1 | 3.4x2x2.4 | 0,10,-0.6 | 7 becs et plumes | C5, C4 | 990 |
| Bras | 2 | 1.6x6x1.8 | ±3.6,3.6,-1 | coudes noueux | C2, C1 | 1590 |
| Mains | 2 | 2.4x1.2x2.8 | ±4,0.8,-2.6 | 5 doigts-racines | C1, C2 | 1150 |
| Saule dorsal | 1 | 6x5x4 | 0,8,2 | 12 rideaux de feuilles | C2, C3 | 2080 |
| Feux follets | 6 | 0.5x0.7x0.5 | 0,7,0 | en orbite, rayon 5 | C6 (Neon) | 500 |

## Vues
- **Face :** géante à demi immergée, corps de tourbe et de saules, couronne d’os de héron, bras démesurés.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Saule pleureur poussant sur son dos.
- **Dessus :** Frondaison ronde et deux bras en pince.

## Animations et effets de boss
- **Entrée en scène :** Émerge lentement, la brume envahit l’arène.
- **Attaque 1 :** Balayage des deux bras.
- **Attaque 2 :** Vomit une marée toxique.
- **Ultime :** Étreinte du bourbier : mains jaillissant sous chaque joueur.
- **Phase 2 (à 50 %) :** Le saule s’enflamme de feux verts, invoque des sangsues.
- **Mort :** S’effondre et devient un îlot fleuri.
- **Repos :** respiration lente, aura de particules.
- **Mise en œuvre Roblox :** TweenService / Motor6D, ParticleEmitter, Beam, Trail, PointLight, secousse caméra ; annoncer chaque attaque 0,6 à 1,5 s avant l’impact.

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
