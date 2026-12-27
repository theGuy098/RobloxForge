# Dernier-Feu

*Un anneau cassé autour d'un seul feu : ici, on ne répare pas* Plan : `plan.png` ; données : `plan.json`. Proposition, rien n'est posé ni vu dans Roblox Studio.

## Pourquoi une ville ici
Le dernier endroit où le sol tient avant les Confins. On s'y arrête parce qu'on ne peut pas aller plus loin sans avoir dormi, et certains ne repartent pas. La guerre a laissé des os, des boucliers et des lames : on s'abrite dessous sans rien remettre debout.

## L'arrivée
Le sentier monte longtemps sans rien montrer. Puis l'épée plantée, puis la fumée, puis le cercle de toiles. Personne ne demande d'où l'on vient.

## La place et sa fête
Le Rond du Feu : un foyer, des troncs pour s'asseoir. À la **Veillée**, chacun ajoute une bûche et dit ce qu'il ne réparera pas. La réputation se gagne en partageant son feu.

## Quartiers
- **La Ronde** : un anneau ouvert vers l'est, d'où l'on arrive ; les abris tournent le dos au vent.
- **Les petits feux** : Anciens, Chasseurs, Muets et Nouveaux, chacun son cercle.
- **La palissade cassée** au nord-ouest, et l'Épée plantée au-dessus.

## Matières et toits
Toile rapiécée, feutre gris, os, métal de guerre, pierres de ruine sans mortier. Rien de neuf, rien de réparé.

## La porte fermée
La Forge bâchée. Tarn a toute une forge sous une toile cordée. Elle dit qu'elle ne s'en sert pas. La suie dessous est tiède.

## Chemins de l'histoire
- `c8_01` : la tente de la Veuve Tarn.

## Lumière et habitants
Le grand feu, quatre petits, et quelques lanternes sur la Ronde. Au-delà de la palissade, rien.

## Services
| Service | Lot | Position | Depuis le centre |
|---|---|---|---|
| maison du maître | 2 `dernier_feu_tente_de_tarn` (Tente de la Veuve Tarn) | -9675, -9192 | -25, -42 |
| auberge, contrats | 3 `dernier_feu_marmite_commune` (La Marmite commune) | -9548, -9119 | +102, +31 |
| halle, marché | 4 `dernier_feu_etal_des_reliques` (Étal des Reliques) | -9596, -9202 | +54, -52 |
| coffre de ville | 4 `dernier_feu_etal_des_reliques` (Étal des Reliques) | -9596, -9202 | +54, -52 |
| guérisseur | 5 `dernier_feu_tente_des_blesses` (Tente des Blessés) | -9670, -9082 | -20, +68 |
| écurie du passeur | 6 `dernier_feu_piquet_des_montures` (Piquet des Montures) | -9517, -8893 | +133, +257 |
| poste de garde | 7 `dernier_feu_tour_de_guet` (Tour de Guet) | -9573, -9289 | +77, -139 |
| porte fermée | 8 `dernier_feu_forge_bachee` (La Forge bâchée) | -9934, -9167 | -284, -17 |

## Relief à préparer par Studio
- Aucun grand travail.
- Asseoir chaque maison à la hauteur `sol` du plan. Dénivelé le plus fort sous une maison : 7,7 studs ; 4 maisons dépassent 3 studs et demandent des pierres de calage sous les piquets.

## Arbres
- 85 arbres placés un par un dans `arbres` (x, z, lacet, échelle), aucun dans une vue à garder ni devant une porte.
- `arbre_tordu_a` : 28.
- `arbre_tordu_b` : 42.
- `arbre_tordu_c` : 14.
- `rocher_moyen_b` : 1.

## Ouvrages
- Palissade cassée : pieux et débris, largeur 30. Huit pièces déjà livrées (palissade_droite, palissade_brisee) au nord-ouest ; les trous restent, personne ne les bouche.

## Contrôle
- Centre : (-9650, -9150), sol à 81. Dans `plan.json`, `x`, `z` sont absolus ; `rx`, `rz` et `axe_rel` partent du centre.
- 61 bâtiments (attendu 50 à 110), 16 modèles ; le plus répété : `dernier_feu_yourte_grise`, 8 fois.
- 10 rues, 2044 studs ; 33 % sur deux directions (60 % serait une grille).
- Repères vus de la place, avec les bâtiments du plan, sans les arbres : Tour de Guet (160 studs), L'Épée plantée (350 studs), Tour de la Guilde (6,9 km), Cathédrale (flèche) (20,5 km).
- Refaire : `python tools/plans_villes/fabriquer.py dernier_feu`.
