# 107 · FENRHYN, LE DÉVOREUR D’HIVER
**Toundra Éternelle / boss loup mythique** · Boss · cible 12600 tris · hauteur ≈ 11 studs

## Concept
Loup colossal enchaîné, crinière hérissée en stalagmites, gueule béante.
**Détail signature :** Chaînes runiques brisées qui fouettent autour de lui.

## Palette
- C1 `#20283A`
- C2 `#3E4D6E`
- C3 `#A9BCD6`
- C4 `#EEF4FA`
- C5 `#FF3B3B`
- C6 `#7FE9FF`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Corps | 1 | 4.4x4.6x7 | 0,5.5,0.5 | poitrail profond, fourrure en lames | C1, C2 | 2620 |
| Tête | 1 | 3.2x3x4 | 0,8,-4 | babines retroussées | C1, C2 | 1600 |
| Crocs | 10 | 0.35x1.1x0.35 | 0,7,-5.4 | haut et bas | C4 | 760 |
| Yeux | 2 | 0.6x0.3x0.2 | ±0.9,8.7,-5.6 | rouges | C5 (Neon) | 190 |
| Oreilles | 2 | 0.8x2x0.6 | ±1.2,10.2,-3.4 | déchirées | C1, C2 | 640 |
| Crinière de glace | 14 | 0.6x2.4x0.8 | 0,8.8,0 | 2 rangs de pics | C3, C6 | 2050 |
| Pattes | 4 | 1.6x4x2 | ±2.2,2,0.5 | griffes de glace | C2, C1 | 2380 |
| Queue | 1 | 1.6x1.6x5 | 0,6,5.8 | panache hérissé | C2, C3 | 1140 |
| Chaînes | 4 | 0.6x0.4x5 | ±3.6,4,0 | maillons gravés, pendantes | C1, C6 (Neon) | 1220 |

## Vues
- **Face :** loup colossal enchaîné, crinière hérissée en stalagmites, gueule béante.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Crête de pics de glace.
- **Dessus :** Fuseau massif et chaînes en étoile.

## Animations et effets de boss
- **Entrée en scène :** Brise ses chaînes dans un hurlement.
- **Attaque 1 :** Morsure bondissante.
- **Attaque 2 :** Coup de chaînes rotatif.
- **Ultime :** Hiver sans fin : la neige réduit la vue et des pics surgissent.
- **Phase 2 (à 50 %) :** Les yeux et la gueule s’embrasent de bleu, vitesse doublée.
- **Mort :** S’allonge et s’endort, le printemps éclot.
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
