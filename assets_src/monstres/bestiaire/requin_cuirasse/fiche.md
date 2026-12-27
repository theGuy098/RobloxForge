# 120 · REQUIN-CUIRASSÉ BRISE-COQUE
**Récifs Engloutis / prédateur blindé** · Élite · cible 6100 tris · hauteur ≈ 6.5 studs

## Concept
Requin massif portant des plaques d’épave rivetées, éperon frontal.
**Détail signature :** Mâchoire à trois rangées qui claque.

## Palette
- C1 `#44607A`
- C2 `#7E97AC`
- C3 `#E9EEF2`
- C4 `#5A4632`
- C5 `#B8863B`
- C6 `#FF3E3E`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Corps | 1 | 2.8x2.8x5.4 | 0,3.5,0.3 | dos ardoise, ventre blanc | C1, C2, C3 | 1820 |
| Mâchoire | 1 | 2x0.9x1.8 | 0,2.4,-2.2 | 3 rangées de dents | C3, C6 | 710 |
| Yeux | 2 | 0.35x0.35x0.2 | ±1.2,4,-2.3 | rouges | C6 (Neon) | 170 |
| Éperon | 1 | 0.6x0.8x2.2 | 0,4,-3.6 | proue de bronze | C5 | 490 |
| Plaques | 6 | 1.2x1x0.25 | ±1.45,3.8,0 | bois et métal rivetés | C4, C5 | 890 |
| Aileron | 1 | 0.3x2x1.6 | 0,5.6,0.4 | ancre fichée | C1, C5 | 540 |
| Nageoires | 2 | 2x0.3x1.4 | ±2,2.6,-0.4 | cicatrices | C1, C2 | 750 |
| Queue | 1 | 0.4x3x1.8 | 0,3.8,3.8 | croissant | C1, C2 | 730 |

## Vues
- **Face :** requin massif portant des plaques d’épave rivetées, éperon frontal.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Aileron percé d’une ancre.
- **Dessus :** Torpille à nageoires en delta.

## Poses et animations
- **Repos / déplacement :** Cercle en nageant.
- **Attaque :** Charge-éperon.
- **Spéciale :** Frénésie.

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
