# Hautépine

*La ville qui parle bas : huit clairières sous les grands arbres* Plan : `plan.png` ; données : `plan.json`. Proposition, rien n'est posé ni vu dans Roblox Studio.

## Pourquoi une ville ici
Une cuvette abritée, une rivière lente pour flotter les troncs, et les plus grands arbres des Marches. La ville vit du bois sans avoir rasé la forêt : elle s'est glissée dans les trouées laissées par les arbres tombés.

## L'arrivée
La Route de la Sylve descend du sud, dans la brume. On entend une cloche avant de voir un toit. On passe entre les deux troncs penchés de la Porte de la Sylve, puis le poste des forestiers ; les arbres s'écartent, et le Vieux Chêne apparaît seul, couvert de lanternes vertes. Derrière lui, la façade éclairée de l'auberge et le clocher, reliés par une galerie en l'air. En se retournant, la Tour de la Guilde est pile dans l'axe de la route.

## La place et sa fête
La Place du Vieux-Chêne n'a pas été dessinée : c'est l'ombre de l'arbre. Pas de pavés, un sol d'aiguilles et de grosses racines où l'on s'assoit. À la **Grande Chasse**, la foule remonte l'Allée jusqu'à la Clairière des Chasseurs ; le départ se donne au cor, dans l'axe de la Cime des Hérons.

## Quartiers
- **Scieurs**, à l'ouest : la scierie, le bief en bois au-dessus de la rivière, le bruit et l'odeur de sève.
- **Chasseurs** et **Charbon**, au nord : fumoirs et meules noires. Une passerelle de 6 studs de haut va de l'auberge au pavillon de chasse par le clocher, sans toucher terre.
- **Peaux** et **Conteuses**, au sud : tanneurs près de la route, veillées autour des petites maisons rondes.
- **Archers** et **Ruches**, à l'est : pré de tir, miel noir, maison des soins.
- **La Clairière des Dix**, tout au bout : calme, trop calme.

## Matières et toits
Rondins, bardeaux gris-vert, mousse, torchis brun. Toits très pentus, presque jusqu'au sol, aucun plâtre blanc, aucune tuile. Lumière verte des lanternes à brume, orange des foyers.

## La porte fermée
La Maison des dix lits. Dix paires de sabots attendent dehors, un ruban barre la porte. Par la fenêtre, on voit des lits faits.

## Chemins de l'histoire
- `c1_02` finit au poste des forestiers.
- `c1_03` : la Clairière des Dix, d'où les traces partent vers l'est.
- `c1_04` : la leçon de Maëlis, à la scierie.
- `c1_05` : départ de nuit du pavillon, par la Clairière des Chasseurs.
- `c1_07` : la voiture s'arrête devant l'auberge.
- Si la cachette est dite, dix habitants reviennent dans leur clairière ; sinon, elle reste vide et les prix montent.

## Lumière et habitants
Une lanterne verte tous les 90 studs sur les routes, tous les 120 sur les chemins, aucune sur les sentes : la nuit, on suit les cloches.

## Services
| Service | Lot | Position | Depuis le centre |
|---|---|---|---|
| auberge, contrats | 2 `auberge_hautepine` (Auberge des Trois Troncs) | -1108, -10900 | -108, -150 |
| halle, marché | 3 `halle_aux_bois` (Halle aux bois) | -1119, -10760 | -119, -10 |
| coffre de ville | 3 `halle_aux_bois` (Halle aux bois) | -1119, -10760 | -119, -10 |
| maison du maître | 6 `scierie_maelis` (Scierie de Maëlis) | -1552, -10800 | -552, -50 |
| forge | 8 `forge_seve` (Forge à la sève) | -955, -10715 | +45, +35 |
| écurie du passeur | 9 `ecurie_brume` (Écurie de la Brume) | -1068, -10586 | -68, +164 |
| poste de garde | 10 `poste_forestiers` (Poste des forestiers) | -1188, -10344 | -188, +406 |
| guérisseur | 11 `hospice_mousses` (Maison des Mousses) | -738, -10652 | +262, +98 |
| porte fermée | 12 `maison_des_dix_lits` (Maison des dix lits) | -470, -10800 | +530, -50 |

## Relief à préparer par Studio
- Aucun grand travail.
- Asseoir chaque maison à la hauteur `sol` du plan. Dénivelé le plus fort sous une maison : 2,7 studs, aucun muret à prévoir.

## Arbres
- 873 arbres placés un par un dans `arbres` (x, z, lacet, échelle), aucun dans une vue à garder ni devant une porte.
- `Arbre_chataignier_01` : 163.
- `Arbre_chataignier_02` : 148.
- `Arbre_frene_01` : 104.
- `Arbre_orme_03` : 113.
- `Arbre_pin_noir_v2_02` : 154.
- `hautepine_grand_arbre_a` : 107.
- `hautepine_grand_arbre_b` : 13.
- `hautepine_grand_arbre_c` : 71.

## Ouvrages
- Bief des Hérons : aqueduc de bois sur pieux, largeur 4. Part d'une source à créer sur le versant, sol à 60, passe la rivière et arrive au chenal de la scierie (`eau` du manifeste).
- Pont du Gel : pont de bois couvert, largeur 18. Route du Gel ; tablier à 45, portée 56, milieu (-991, -11610) dans `RELIEF_VILLES.md`.

## Contrôle
- Centre : (-1000, -10750), sol à 41. Dans `plan.json`, `x`, `z` sont absolus ; `rx`, `rz` et `axe_rel` partent du centre.
- 258 bâtiments (attendu 250 à 400), 30 modèles ; le plus répété : `hautepine_maison_archer`, 18 fois.
- 48 rues, 11756 studs ; 25 % sur deux directions (60 % serait une grille).
- Repères vus de la place, avec les bâtiments du plan, sans les arbres : Le Vieux Chêne (30 studs), Clocher à brume (120 studs), Cime des Hérons (2,3 km), Tour de la Guilde (6,1 km), Cathédrale (flèche) (12,0 km).
- Refaire : `python tools/plans_villes/fabriquer.py hautepine`.
