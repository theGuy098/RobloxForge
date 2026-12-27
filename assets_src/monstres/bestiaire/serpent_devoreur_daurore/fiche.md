# 100 · APOPHIS, LE DÉVOREUR D’AURORE
**Désert des Rois Oubliés / boss serpent du chaos** · Boss · cible 14000 tris · hauteur ≈ 15 studs

## Concept
Serpent titanesque dressé hors des sables, cornes en croissant, il tient un soleil noir dans ses anneaux.
**Détail signature :** Soleil captif fissuré qui fuit une lumière orange.

## Palette
- C1 `#241022`
- C2 `#5A1E4A`
- C3 `#C9972F`
- C4 `#1D5E73`
- C5 `#EDE0BE`
- C6 `#FF5A1F`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Anneaux | 2 | 9x2x9 | 0,1.4,0.5 | écailles larges, ventre doré | C1, C2, C3 | 4440 |
| Corps dressé | 1 | 2.6x8x2.6 | 0,6,0.8 | S montant, plastrons à bandes | C2, C3 | 1860 |
| Capuchon | 1 | 7x5x1 | 0,10,0.4 | membrane à motifs d’yeux | C2, C4, C3 | 1830 |
| Tête | 1 | 2.8x2.4x4 | 0,11.8,-1.4 | mâchoire déboîtable, langue fourchue | C1, C3 | 1370 |
| Cornes | 2 | 0.8x3.4x2 | ±1.6,13.4,-0.6 | croissants dorés | C3 | 1210 |
| Crocs | 4 | 0.3x1.4x0.3 | 0,10.6,-2.8 | ivoire recourbé | C5 | 450 |
| Yeux | 2 | 0.6x0.3x0.2 | ±0.9,12.2,-3 | fentes de braise | C6 (Neon) | 180 |
| Soleil noir | 1 | 3x3x3 | 0,5.5,-2 | polyèdre craquelé et couronne de rayons | C1, C3, C6 (Neon) | 1350 |
| Lames dorsales | 12 | 0.3x1.4x1 | 0,7,2 | du cou à la queue | C3, C4 | 1310 |

## Vues
- **Face :** serpent titanesque dressé hors des sables, cornes en croissant, il tient un soleil noir dans ses anneaux.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Crête de lames dorées tout le long de l’échine.
- **Dessus :** Spirale géante autour du soleil.

## Animations et effets de boss
- **Entrée en scène :** Le sable se creuse en entonnoir et il jaillit.
- **Attaque 1 :** Morsure plongeante.
- **Attaque 2 :** Balayage de queue.
- **Ultime :** Éclipse : l’arène s’assombrit, seuls ses yeux et le soleil luisent.
- **Phase 2 (à 50 %) :** Il mue, peau noire veinée d’or, attaques doublées.
- **Mort :** Le soleil s’échappe et l’aube revient.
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
