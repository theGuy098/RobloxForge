# 102 · MORSE BRISE-BANQUISE
**Toundra Éternelle / colosse marin** · Commun · cible 3800 tris · hauteur ≈ 4.5 studs

## Concept
Morse dressé sur ses nageoires, défenses immenses, harnais de glace.
**Détail signature :** Défenses serties d’anneaux bleus.

## Palette
- C1 `#6E5B5A`
- C2 `#A38884`
- C3 `#EFE6D2`
- C4 `#3D7EA6`
- C5 `#C9E8F5`
- C6 `#2E2626`

## Vue éclatée
| Pièce | Qté | L×H×P | Position x,y,z | Forme et détails | Couleurs | Tris (total) |
|---|---|---|---|---|---|---|
| Corps | 1 | 3x2.8x3.6 | 0,1.9,0.4 | plis de peau | C1, C2 | 990 |
| Tête | 1 | 2x1.8x1.6 | 0,3.8,-1.2 | front bombé | C1, C2 | 540 |
| Moustaches | 2 | 1x0.8x0.8 | ±0.5,3.4,-2 | coussinets à poils raides | C2, C3 | 350 |
| Défenses | 2 | 0.4x2.4x0.6 | ±0.6,2.2,-2.2 | courbes | C3 | 390 |
| Anneaux | 4 | 0.5x0.25x0.5 | ±0.6,2.4,-2.2 | sur les défenses | C4 (Neon) | 230 |
| Nageoires | 2 | 1.6x0.5x1.8 | ±1.8,0.4,-0.6 | à griffes | C1, C6 | 520 |
| Givre dorsal | 5 | 0.7x0.8x0.7 | 0,3.4,1 | cristaux | C5, C4 | 490 |
| Queue | 1 | 2x0.4x1 | 0,0.5,2.5 | bilobée | C1, C6 | 290 |

## Vues
- **Face :** morse dressé sur ses nageoires, défenses immenses, harnais de glace.
- **Gauche :** profil défini par les profondeurs et positions z du tableau ; l’avant doit rester identifiable.
- **Arrière :** Bourrelets et plaques de givre.
- **Dessus :** Goutte large.

## Poses et animations
- **Repos / déplacement :** Traînée lourde.
- **Attaque :** Coup de défenses.
- **Spéciale :** Plaque de glace brisée.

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
