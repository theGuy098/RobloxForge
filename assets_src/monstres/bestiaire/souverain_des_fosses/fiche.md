# 122 · ABYSSARQUE NÉRËON
**Récifs Engloutis / boss souverain des fosses** · Boss · cible 13600 tris · hauteur ≈ 14.5 studs

## Concept
Roi marin titanesque à barbe de tentacules, trident, monté d’une vague figée.
**Détail signature :** Couronne de corail avec perle géante qui commande la marée.

## Palette
- C1 `#0B1B33`
- C2 `#17406B`
- C3 `#2E8F9E`
- C4 `#8A5FBF`
- C5 `#E6C36A`
- C6 `#69FFF0`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Vague | 1 | 9x3x8 | 0,1.5,0.5 | écume et volutes | C2, C3, C6 | 2930 |
| Torse | 1 | 4.6x4.6x3 | 0,6.5,0 | cuirasse de nacre | C2, C5 | 1760 |
| Tête | 1 | 2.8x3x2.8 | 0,10.2,-0.4 | sourcils de corail | C3, C4 | 1210 |
| Barbe | 9 | 0.6x3.6x0.6 | 0,8.4,-1.8 | tentacules | C2, C4 | 1630 |
| Couronne | 1 | 3.4x2x3 | 0,12.4,-0.3 | branches de corail | C5, C4 | 1170 |
| Perle | 1 | 1.2x1.2x1.2 | 0,13.8,-0.3 | flottante | C6 (Neon) | 470 |
| Bras | 2 | 1.6x4.6x1.6 | ±3.6,6,-0.4 | bracelets de coquillages | C3, C5 | 1460 |
| Trident | 1 | 2.4x11x0.6 | 4.4,7,-1.4 | 3 dents et runes | C5, C6 (Neon) | 1460 |
| Manteau | 1 | 5x6x0.6 | 0,5.5,2 | algues en lanières | C2, C3 | 1510 |

## Vues
- **Face :** roi marin titanesque à barbe de tentacules, trident, monté d’une vague figée.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Manteau d’algues et coquillages.
- **Dessus :** Cercle de la vague autour de lui.

## Animations et effets de boss
- **Entrée en scène :** La mer se retire puis il surgit.
- **Attaque 1 :** Balayage du trident.
- **Attaque 2 :** Tentacules de barbe saisissants.
- **Ultime :** Raz-de-marée : se mettre sur les piliers.
- **Phase 2 (à 50 %) :** La perle noircit, arène plongée dans le noir avec lueurs.
- **Mort :** La vague retombe et la perle reste comme butin.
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
