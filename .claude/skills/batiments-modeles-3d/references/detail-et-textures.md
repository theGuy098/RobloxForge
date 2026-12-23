# Niveau de détail et textures

Le créateur a refusé une première version pourtant grande et meublée : « tous très basiques, faits avec des formes géométriques simples et sans texture ». Le niveau attendu est celui de `temoin.py` et des icônes de matériaux.

## 1. Trois échelles de lecture par objet
1. **Silhouette** : reconnaissable à contre-jour.
2. **Éléments secondaires** : base, corps, couronnement, poignées, panneaux.
3. **Petits détails** : moulures, rivets, nervures, coutures, gravures, usure.

| À ne plus faire | À faire |
|---|---|
| Boule sur un tube | pied à griffes, fût torsadé, lanterne cerclée, fleuron |
| Brique de couleur | livre à dos rond, nervures, dorures, tranche de papier, certains penchés ou couchés |
| Planches | bois sculpté, accoudoirs à volutes, assise en damas |
| Panneau de verre uni | pièces nuancées, plombs en relief, remplage de pierre |
| Tuyau bleu | filets fins en parabole qui s'amincissent, gouttes, eau ridée |
| Boule verte | centaines de feuilles pliées, tiges, fleurs |
| Cube | arêtes biseautées, corniche, base moulurée, panneaux |

## 2. Textures sans UV
`bat.materiau(cle, rgb, matiere, texture="marbre")` suffit. Dans Studio la texture devient une `MaterialVariant` nommée `RF_<texture>`, projetée par Roblox : **aucun dépliage UV**. La couleur de la texture est claire et presque neutre, car elle est **multipliée** par la couleur de la pièce : une seule texture sert donc à toutes les teintes.

Quatre cartes : couleur, relief (normales, convention OpenGL), rugosité, métal. La carte `hauteur` ne sert qu'à l'aperçu Blender et ne s'envoie pas.

Créer une texture (`textures.py`) :
- une fonction `nom(r)` qui rend `(couleur, hauteur, rugosité, métal)` et une ligne dans `TEXTURES` : matière Roblox de base, studs par carreau, force du relief ;
- raccordable obligatoirement : bruit par transformée de Fourier, Voronoï et motifs avec modulo ;
- couleur moyenne 0,8 à 0,95, écarts chauds/froids très légers ;
- usure discrète : joints sombres, éclats, taches larges plutôt que pois ;
- vérifier l'échelle à côté d'un joueur : bloc de pierre de 3 à 5 studs, lame de parquet d'environ 2, grain de cuir très fin.

Produire : `python3 art/blender/batiments/textures.py <dossier> [noms]` (Python, numpy et Pillow, sans Blender). Lancer plusieurs moitiés en parallèle.

## 3. Formes (`details.py`)
`boite` (biseautée), `tour` (révolution, avec `cannelures` et `godrons`), `moulure` (profil tiré le long d'un chemin, onglets justes), `corniche`, `cadre_rect`, `tube` (courbe, rayon variable), `spirale` (volute), `acanthe`, `rang_feuilles`, `perles`, `bille`, `livre`, `jet`, `feuilles`, `grille` (surface libre).

- `bat.angle_lisse = 38` : courbes lisses et arêtes nettes.
- Au moins 16 côtés sur ce qui est rond et proche ; 32 à 64 sur les grandes révolutions. Les facettes se voient d'abord sur les boules et les volutes.
- Feuilles d'acanthe : peu nombreuses et espacées. Trop larges, elles se fondent en une masse.
- Un relief très fin va dans la texture, pas dans la géométrie.

## 4. Où mettre les triangles
- À portée du joueur : version complète.
- Au-dessus d'environ 25 studs du sol de l'étage : forme simple, **toujours texturée**.
- Repères des pièces témoins : pilier 23 000 triangles, rayonnage 32 000, fontaine 22 000, lampadaire 14 000, vase fleuri 13 000, vitrail 9 000, banc 6 000. Un rayonnage à 32 000 ne peut pas être posé 800 fois : version dense en bas, version légère en haut.
- Ordre de travail : textures partout, entrée et abords, circulations, salles, reste.

## 5. Vitraux
Pierre moulurée, meneaux, rosace, médaillons, bordure de carreaux, tête découpée en assises. Chaque pièce de verre a son plomb et une nuance tirée au hasard dans une petite palette (deux rouges, trois bleus, deux ambres, un vert, un opale). Aucun vide derrière : un fond de verre sombre ferme les écoinçons.

## 6. Contrôle
Gros plan à hauteur de joueur de chaque famille, comparé côte à côte aux témoins et à une planche d'icônes. En dessous : refaire.
