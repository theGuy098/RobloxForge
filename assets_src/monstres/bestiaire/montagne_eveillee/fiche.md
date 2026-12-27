# 114 · VULKRAGOR, LA MONTAGNE ÉVEILLÉE
**Terres de Braise / boss dragon-volcan** · Boss · cible 11200 tris · hauteur ≈ 11.5 studs

## Concept
Colosse quadrupède à tête de dragon dont l’échine forme un volcan actif, ailes atrophiées en orgues de basalte.
**Détail signature :** Cratère qui enfle et annonce l’éruption.

## Palette
- C1 `#241A1C`
- C2 `#4B3636`
- C3 `#7A2B1D`
- C4 `#FF5A0A`
- C5 `#FFC83D`
- C6 `#C9B8A0`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Corps | 1 | 8x3.4x9 | 0,5.5,0.5 | muscles de roche, plaques fissurées | C1, C2 | 2430 |
| Volcan | 1 | 4.6x4x4.6 | 0,9,1 | cône creux à coulées | C2, C3, C4 | 1560 |
| Magma du cratère | 1 | 2x0.6x2 | 0,11,1 | surface bouillonnante | C4, C5 (Neon) | 460 |
| Tête | 1 | 3x2.6x4 | 0,5,-6 | cornes, mâchoire en enclume | C1, C2, C5 | 1090 |
| Yeux | 2 | 0.6x0.4x0.3 | ±1,5.8,-7.6 | jaunes | C5 (Neon) | 170 |
| Pattes | 4 | 2.6x4x3 | ±4,2,0.5 | colonnes à griffes | C2, C1 | 2330 |
| Orgues de basalte | 2 | 2.4x5x1.6 | ±4,9,1 | ailes atrophiées en colonnes | C1, C2 | 1400 |
| Coulées | 6 | 0.5x3x0.3 | 0,7,1 | le long du cône | C4 (Neon) | 750 |
| Queue | 1 | 2x1.8x6 | 0,3.5,7.5 | boule de basalte | C1, C2, C3 | 1010 |

## Vues
- **Face :** colosse quadrupède à tête de dragon dont l’échine forme un volcan actif, ailes atrophiées en orgues de basalte.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Orgues de basalte et coulées.
- **Dessus :** Cratère central, quatre pattes aux coins.

## Animations et effets de boss
- **Entrée en scène :** Une colline se soulève et ouvre les yeux.
- **Attaque 1 :** Morsure et souffle de lave.
- **Attaque 2 :** Séisme des pattes.
- **Ultime :** Éruption totale : bombes volcaniques annoncées au sol.
- **Phase 2 (à 50 %) :** La cuirasse se fend, coulées permanentes.
- **Mort :** La lave fige et une porte vers un donjon apparaît.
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
