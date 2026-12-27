# 138 · ARCHONTE SOLMIRA, L’AUBE JUGEUSE
**Cité Céleste / boss archange solaire** · Boss · cible 10800 tris · hauteur ≈ 14 studs

## Concept
Archange géant sans visage derrière un masque d’or, six ailes, couronne de miroirs solaires et lance.
**Détail signature :** Miroirs qui renvoient un rayon annonçant la prochaine attaque.

## Palette
- C1 `#FFF8E4`
- C2 `#EBC04F`
- C3 `#E2702C`
- C4 `#7A2E5C`
- C5 `#2F3B73`
- C6 `#8FF6FF`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Torse | 1 | 3x4x2 | 0,9,0 | armure d’aube étagée | C1, C2 | 1060 |
| Masque-tête | 1 | 1.8x2.2x1.8 | 0,12.4,-0.2 | visage lisse fendu | C2, C5 | 660 |
| Miroirs solaires | 8 | 1.2x2x0.3 | 0,13,1.4 | en couronne, rayon 3.5 | C2, C6 (Neon) | 1070 |
| Ailes hautes | 2 | 7x3.4x0.5 | ±4.8,12,1 | plumes blanches | C1, C2 | 1640 |
| Ailes moyennes | 2 | 8x3x0.5 | ±5.4,8.8,1.2 | plumes or | C2, C3 | 1660 |
| Ailes basses | 2 | 5x3x0.5 | ±3.6,5.6,1.2 | plumes pourpres | C4, C5 | 1300 |
| Bras | 2 | 1x4x1 | ±2.4,8.6,-0.4 | gantelets | C2, C1 | 860 |
| Lance d’aube | 1 | 1.2x12x0.6 | 3.2,7.5,-1.2 | pointe soleil | C2, C6, C3 (Neon) | 970 |
| Robe | 1 | 4x6x3 | 0,4,0 | pans flottants sans pieds | C1, C5, C4 | 1580 |

## Vues
- **Face :** archange géant sans visage derrière un masque d’or, six ailes, couronne de miroirs solaires et lance.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Six attaches d’ailes et nervures gravées.
- **Dessus :** Grande étoile à six branches.

## Animations et effets de boss
- **Entrée en scène :** Descend dans une colonne de lumière.
- **Attaque 1 :** Jets de lance en ligne.
- **Attaque 2 :** Plumes-lames en pluie.
- **Ultime :** Midi absolu : se cacher dans les ombres portées.
- **Phase 2 (à 50 %) :** Le masque se fend, crépuscule pourpre, ailes doublées en vitesse.
- **Mort :** S’éparpille en plumes qui élèvent un portail.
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
