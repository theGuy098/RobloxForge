# 140 · HÉRAUT DU VIDE XAL’THUUN
**Terres de l’Abîme / boss entité dévorante d’âmes** · Boss · cible 13300 tris · hauteur ≈ 15.5 studs

## Concept
Entité titanesque à trois masques, côtes ouvertes sur une étoile morte, mains détachées géantes.
**Détail signature :** Trois masques (colère, deuil, rire) qui passent au centre et changent ses attaques.

## Palette
- C1 `#0A0712`
- C2 `#241340`
- C3 `#5B1E86`
- C4 `#B23BD1`
- C5 `#FF2F6E`
- C6 `#7DF9FF`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Buste-cage | 1 | 5x5x3 | 0,8,0 | côtes recourbées ouvertes | C1, C2 | 2000 |
| Étoile morte | 1 | 2x2x2 | 0,8,-0.4 | polyèdre pulsant | C4, C6 (Neon) | 870 |
| Masque central | 1 | 2.6x3.2x1 | 0,12,-1.2 | porcelaine fendue | C5, C4 | 950 |
| Masques latéraux | 2 | 1.8x2.4x0.8 | ±3,11,-0.6 | deuil et rire | C4, C5 | 990 |
| Mains | 2 | 3.4x4x2 | ±6,5,-2.5 | doigts articulés détachés | C1, C3 | 2040 |
| Cornes-couronne | 7 | 0.8x3.4x0.8 | 0,14,0.4 | en arc | C2, C3 | 1740 |
| Queue de néant | 1 | 4x6x3 | 0,3,0.8 | effilochée en 8 lambeaux | C1, C2 | 1980 |
| Fragments de roche | 9 | 1.2x1x1.2 | 0,9,2 | arc derrière lui | C1, C2 | 1550 |
| Chaînes d’ombre | 4 | 0.5x5x0.5 | ±4,6,1 | maillons | C3, C4 | 1180 |

## Vues
- **Face :** entité titanesque à trois masques, côtes ouvertes sur une étoile morte, mains détachées géantes.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Arcs de roche brisée et chaînes d’ombre.
- **Dessus :** Triangle des masques et deux mains en avant.

## Animations et effets de boss
- **Entrée en scène :** Le ciel se déchire et les mains sortent en premier.
- **Attaque 1 :** Masque Colère : poings écrasants.
- **Attaque 2 :** Masque Deuil : pluie de larmes corrosives.
- **Ultime :** Masque Rire : néant aspirant, s’accrocher aux piliers.
- **Phase 2 (à 50 %) :** Les trois masques agissent à la fois.
- **Mort :** L’étoile se rallume, illumine la zone et il se dissipe.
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
