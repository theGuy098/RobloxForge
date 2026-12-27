# Selvent

*La caravane enroulée autour de son mât : la ville se défait en un matin* Plan : `plan.png` ; données : `plan.json`. Proposition, rien n'est posé ni vu dans Roblox Studio.

## Pourquoi une ville ici
Un puits profond, une herbe rase, une colline pour couper le vent : le camp s'est posé ici il y a trois saisons, et depuis le puits est à sec. La rivière coule tout près, mais elle vient des salines : les bêtes la boivent, pas les enfants. La ville attend de savoir si elle repart.

## L'arrivée
On voit le mât de très loin, puis les rubans qui bougent, puis seulement les tentes. La Route des Caravanes coupe la file trois fois : à chaque passage, les toits sont plus serrés et les feux plus vieux. La corne sonne deux coups depuis la tour pliante.

## La place et sa fête
Le Rond du Serment est une aire d'herbe battue autour du mât, sans un seul pavé. À la **Course des Mille**, les cavaliers partent du mât, remontent la file à l'envers entre deux haies de familles, sortent dans la plaine et finissent dans la rivière.

## Quartiers
- **La Longue File** : une seule rue, qui tourne deux fois et demie. Près du mât, les vieux clans ; au bout, les derniers arrivés, qui n'ont pas dételé.
- **Les cercles de clan** : un fer à cheval de yourtes ouvert sur la file, la yourte du chef au fond, un feu au milieu. Chaque clan a son métier et sa bande de couleur.
- **Les Dételés**, le long de la route du nord : chariots-maisons, bêtes à la corde.
- **La colline de la Khane**, tout au bout : la forge, trois voiles, et la vue sur tout le monde.

## Matières et toits
Feutre écru, laine noire, cuir, cordes, bois peint sur roues. Aucun mur de pierre, aucune fondation : tout se plie ou roule. Le seul rouge vif est celui des rubans.

## La porte fermée
Le chariot cousu. Sa toile n'a plus d'ouverture, on refait les coutures chaque année, et il part toujours le dernier. Personne ne dit ce qu'on y transporte ; les chevaux le tirent sans effort.

## Chemins de l'histoire
- `c4_01` : l'arrivée par la file, puis le puits à sec.
- `c4_02` : la forge du vent, au bout de la spirale.
- `c4_03` : le rond de dressage de Baïrek, côté rivière.
- `c4_05` : la danse autour du mât.
- `c4_07` : le serment, dans la grande yourte, face au Rond.

## Lumière et habitants
Des feux au sol, pas de lanternes hautes : un par clan, plus une lampe tous les 95 studs sur la file. La nuit, vue de la colline, la ville dessine sa spirale.

## Services
| Service | Lot | Position | Depuis le centre |
|---|---|---|---|
| maison du maître | 3 `forge_de_la_khane` (Forge de la Khane) | -14630, 11477 | +370, -273 |
| forge | 3 `forge_de_la_khane` (Forge de la Khane) | -14630, 11477 | +370, -273 |
| auberge, contrats | 4 `auberge_des_essieux` (Auberge des Essieux) | -15104, 11704 | -104, -46 |
| halle, marché | 5 `marche_sous_la_voile` (Marché sous la Voile) | -14875, 11843 | +125, +93 |
| coffre de ville | 5 `marche_sous_la_voile` (Marché sous la Voile) | -14875, 11843 | +125, +93 |
| écurie du passeur | 6 `haras_bairek` (Haras de Baïrek) | -15276, 11990 | -276, +240 |
| guérisseur | 7 `yourte_blanche` (Yourte blanche) | -14871, 11942 | +129, +192 |
| poste de garde | 8 `tour_de_guet_pliante` (Tour pliante) | -15009, 11327 | -9, -423 |
| porte fermée | 11 `chariot_cousu` (Le chariot cousu) | -15319, 11569 | -319, -181 |

## Relief à préparer par Studio
- Aucun grand travail.
- Asseoir chaque maison à la hauteur `sol` du plan. Dénivelé le plus fort sous une maison : 6,5 studs ; 91 maisons dépassent 3 studs et demandent un plancher de voyage sur cales, jamais de pierre.

## Arbres
- 131 arbres placés un par un dans `arbres` (x, z, lacet, échelle), aucun dans une vue à garder ni devant une porte.
- `Arbre_saule_tetard_02` : 13.
- `acacia_parasol_a` : 89.
- `acacia_parasol_d` : 29.

## Ouvrages
- Course des Mille : piste jalonnée de rubans, largeur 26. Départ au mât ; zone `piste` du plan ; l'arrivée se fait dans l'eau.
- Brise-vent : panneaux de feutre sur perches, largeur 6. À poser à l'ouest de chaque feu de clan, courbés, 60 studs de long et 16 de haut ; modèle à fabriquer.
- Escalier de l'Eau : descente à la rivière, largeur 12. Au bout du Chemin de l'Eau : on y mène les bêtes, l'eau est trop salée pour les gens.

## Contrôle
- Centre : (-15000, 11750), sol à 29. Dans `plan.json`, `x`, `z` sont absolus ; `rx`, `rz` et `axe_rel` partent du centre.
- 320 bâtiments (attendu 250 à 400), 28 modèles ; le plus répété : `selvent_chariot_maison`, 35 fois.
- 6 rues, 9586 studs ; 23 % sur deux directions (60 % serait une grille).
- Repères vus de la place, avec les bâtiments du plan, sans les arbres : Mât des Rubans (0 studs), Forge de la Khane (500 studs).
- Refaire : `python tools/plans_villes/fabriquer.py selvent`.
