# Feuillancre

*Une feuille posée dans les arbres : une grande nervure, des nervures de côté, des planchers autour des troncs* Plan : `plan.png` ; données : `plan.json`. Proposition, rien n'est posé ni vu dans Roblox Studio.

## Pourquoi une ville ici
Au sol, la forêt noie tout et les bêtes rôdent. Quarante studs plus haut, l'air est sec, les feuilles sèchent, l'encre prend. La ville s'est posée autour de la Fleur-Mère, qui s'ouvre à cette hauteur une fois l'an.

## L'arrivée
On arrive par en dessous : la Route des Racines, les maisons entre les racines, puis les planchers qui cachent le ciel et la montée par le Tronc Couché. En haut, la fleur est au milieu d'un puits de lumière.

## La place et sa fête
La Corolle est un anneau de planches autour de la Fleur-Mère. À la **Grande Floraison**, la fleur s'ouvre face aux gradins et les nervures s'allument.

## Quartiers
- **La grande nervure** : de la Tige à la Pointe, l'axe de la ville.
- **Les nervures de côté** : un métier chacune (soie, teintures, miel, cordes, orchidées, plumes, encres).
- **Le Dessous** : au sol, forge, écurie, la route et huit hameaux entre les racines, chacun avec sa cour, son feu ou son bassin, et une ruelle vers une montée.

## Matières et toits
Bois vivant, bambou, soie, feuilles géantes en guise de toits, liane d'acier. Pas de pierre ni de feu en haut.

## La porte fermée
La Maison étreinte, seule au bout du dernier plancher : une liane la serre tout entière et une lampe brûle dedans.

## Chemins de l'histoire
- `c7_02` : l'Atelier d'Ombeline, sur le Plancher des Copistes.

## Lumière et habitants
Des lampes de résine aux bouts des passerelles ; pas de flamme nue en haut.

## Services
| Service | Lot | Position | Depuis le centre |
|---|---|---|---|
| auberge, contrats | 38 `auberge_feuillancre` (Auberge de la Goutte) | 24563, -8219 | -137, +31 |
| halle, marché | 39 `halle_aux_encres` (Halle aux Encres) | 24805, -8293 | +105, -43 |
| coffre de ville | 39 `halle_aux_encres` (Halle aux Encres) | 24805, -8293 | +105, -43 |
| maison du maître | 40 `atelier_ombeline` (Atelier d'Ombeline) | 24506, -8284 | -194, -34 |
| guérisseur | 41 `maison_des_baumes` (Maison des Baumes) | 24675, -8059 | -25, +191 |
| poste de garde | 42 `guet_de_la_tige` (Guet de la Tige) | 25076, -8106 | +376, +144 |
| porte fermée | 43 `maison_etreinte` (La Maison étreinte) | 24039, -8449 | -661, -199 |
| écurie du passeur | 187 `ecurie_des_racines` (Écurie des Racines) | 24892, -7760 | +192, +490 |
| forge | 188 `forge_du_sol` (Forge du Sol) | 24763, -8023 | +63, +227 |

## Relief à préparer par Studio
- Aucun grand travail.
- Asseoir chaque maison à la hauteur `sol` du plan. Dénivelé le plus fort sous une maison : 2,5 studs, aucun muret à prévoir.

## Ouvrages
- Ce qui porte les planchers : arbres porteurs (arbre_pilier_a, b, c), largeur 28. Un tronc au milieu de chaque plancher, consoles de bois vivant sous le tablier, à la hauteur `y` de `planchers` ; six à huit troncs sous le bord de la Corolle. Aucun plancher ne flotte : poser le tronc avant le plancher.
- Passerelles : tabliers de planches sur deux câbles de liane d'acier, largeur 18. Nervures de 6 à 18 de large, ancrées de plancher à plancher ; flèche de 1 stud au milieu, garde-corps de 5, filet dessous ; au-delà de 150 studs, ajouter un tronc ou une liane de suspension au milieu.
- Le Tronc Couché (montée principale) : rampe sur un tronc abattu, largeur 14. De la Route des Racines au Plancher de la Tige, à pied, sans saut ni échelle.
- La Vrille : rampe de bois vivant en spirale, largeur 11. Un tour autour de la Fleur-Mère, du Pied de la Fleur à la Corolle, 40 studs de haut.
- La Racine aux Marches : racine taillée, largeur 10. Troisième montée, au nord, au bout de la Sente de la Racine.

## Contrôle
- Centre : (24700, -8250), sol à 12. Dans `plan.json`, `x`, `z` sont absolus ; `rx`, `rz` et `axe_rel` partent du centre.
- 225 bâtiments (attendu 200 à 400), 25 modèles ; le plus répété : `feuillancre_maison_nid`, 33 fois.
- 52 rues, 7650 studs ; 20 % sur deux directions (60 % serait une grille).
- Repères vus de la place, avec les bâtiments du plan, sans les arbres : La Fleur-Mère (0 studs), Temple-Colosse (3,1 km).
- Refaire : `python tools/plans_villes/fabriquer.py feuillancre`.
