# Cantelame

*Une ville posée comme un cadran solaire : sept rues, sept heures* Plan : `plan.png` ; données : `plan.json`. Proposition, rien n'est posé ni vu dans Roblox Studio.

## Pourquoi une ville ici
Un seul endroit, sur des kilomètres, où l'oued passe au pied d'une pente assez haute pour ne pas être avalé par les dunes. On a d'abord bâti la tour, pour que les caravanes sachent l'heure et la direction. Les rues ont suivi son ombre.

## L'arrivée
La tour se voit une heure avant la ville. On descend vers l'oued, on passe le pont, on paie l'eau à la porte. Puis tout se resserre : des ruelles de 6 studs, des voiles au-dessus de la tête, des portes basses d'où sort de l'air frais. La Rue de Midi débouche d'un coup sur le grand cadran vide, en pleine lumière.

## La place et sa fête
La Place du Cadran est un demi-cercle irrégulier au pied de la tour. Sept traits de cuivre y partent vers sept rues : quand l'ombre entre dans une rue, ses échoppes ouvrent et les autres ferment. À la **Nuit des Mirages**, on éteint toutes les lampes et la lentille de la tour projette des images sur les façades.

## Quartiers
- **L'Aube**, à l'ouest : porteurs, familles, cours à bassin. Le plus ancien.
- **Les Porteurs**, entre le pont et la place : caravansérail, citerne, comptoir. Le plus bruyant.
- **Les Verriers**, au nord-est, le long de la Rue de la Sieste : coupoles turquoise, fours, vue droite sur le Mont Ardent.
- **Le Soir**, à l'est, en montant : graveurs et colombiers.
- **La Ville Haute**, contre le rempart sud : maisons à moitié mangées par le sable, une porte que plus personne ne ferme.

## Matières et toits
Terre et grès couleur sable, bois de cèdre, cuivre, verre turquoise. Tous les toits sont des terrasses, où l'on vit le soir. Les murs sont gravés de lignes : ce qu'on ne veut pas oublier.

## La porte fermée
La Huitième Heure. Le cadran a huit traits pour sept rues. Le huitième suit une ruelle que l'ombre ne touche jamais et s'arrête contre une porte sans poignée.

## Chemins de l'histoire
- `c5_02` : la Citerne, au bout de la Rue de Midi. Les marches du bas sont neuves.
- `c5_03` : l'Atelier de Mina, au bord du cadran.
- `c5_05` : on part par la Porte des Dunes.
- `c5_08` : le Comptoir de l'Eau, puis la Citerne, dont le niveau dépend du choix.

## Lumière et habitants
Le jour, l'ombre guide. Le soir, une lampe de verre tous les 70 studs dans les rues des heures ; les ruelles n'ont que la lumière des portes et des bassins.

## Services
| Service | Lot | Position | Depuis le centre |
|---|---|---|---|
| poste de garde | 2 `porte_du_pont` (Porte du Pont) | -1662, 20200 | -162, -100 |
| halle, marché | 4 `souk_des_lentilles` (Souk des Lentilles) | -1574, 20397 | -74, +97 |
| coffre de ville | 4 `souk_des_lentilles` (Souk des Lentilles) | -1574, 20397 | -74, +97 |
| auberge, contrats | 5 `caravanserail_cantelame` (Caravansérail des Trois Soifs) | -1605, 20298 | -105, -2 |
| maison du maître | 6 `atelier_mina` (Atelier de Mina) | -1384, 20515 | +116, +215 |
| forge | 8 `forge_cantelame` (Forge du Demi-Jour) | -1270, 20346 | +230, +46 |
| écurie du passeur | 9 `parc_des_dromadaires` (Parc des dromadaires) | -1284, 20120 | +216, -180 |
| guérisseur | 10 `maison_des_ombres` (Maison des Ombres) | -1702, 20424 | -202, +124 |
| porte fermée | 12 `maison_de_la_huitieme_heure` (La Huitième Heure) | -1310, 20579 | +190, +279 |

## Relief à préparer par Studio
- Aplanir à 42 (sol actuel 37 à 48), talus 26. Sol du cadran, à plat : on déblaie 4 studs au sud, on remblaie 3 studs au nord.
- Aplanir à 46.6 (sol actuel 42 à 52), talus 26. Assise de Atelier de Mina.
- Asseoir chaque maison à la hauteur `sol` du plan. Dénivelé le plus fort sous une maison : 7,5 studs ; 37 maisons dépassent 3 studs et demandent une ou deux marches à la porte et un soubassement de grès.

## Arbres
- 139 arbres placés un par un dans `arbres` (x, z, lacet, échelle), aucun dans une vue à garder ni devant une porte.
- `cactus_candelabre` : 16.
- `cactus_raquettes` : 14.
- `palmier_bouquet` : 15.
- `palmier_droit` : 55.
- `palmier_mort` : 12.
- `palmier_penche` : 27.

## Ouvrages
- Traits du cadran : filets de cuivre dans le sol, largeur 1. Un par rue, du pied de la tour jusqu'au bout de la rue, chiffres gravés tous les 60 studs ; un huitième trait part vers le sud-est.
- Voiles d'ombre : toiles tendues de terrasse à terrasse, largeur 8. Sur deux tiers des ruelles, à 16 studs de haut ; brun, violet pâle, turquoise ; à fabriquer en trois longueurs.
- Rempart : mur de grès, largeur 9. Haut de 18, chemin de ronde de 7 ; ouvert côté oued ; pièces droites de 40, angles et trois tours à fabriquer.

## Contrôle
- Centre : (-1500, 20300), sol à 34. Dans `plan.json`, `x`, `z` sont absolus ; `rx`, `rz` et `axe_rel` partent du centre.
- 255 bâtiments (attendu 250 à 400), 27 modèles ; le plus répété : `cantelame_echoppe`, 28 fois.
- 81 rues, 11815 studs ; 23 % sur deux directions (60 % serait une grille).
- Repères vus de la place, avec les bâtiments du plan, sans les arbres : Tour de Midi (30 studs), Mont Ardent (19,7 km).
- Refaire : `python tools/plans_villes/fabriquer.py cantelame`.
