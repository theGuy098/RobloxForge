# Plafonds des dépôts et des écus dus

Aucune ligne à brancher, aucun drapeau neuf, prix et taxes inchangés. Règle : un chargement ramène les écus à `LIMITS.counter` (1 000 000 000), donc rien n'est versé au-delà ; le reste **reste dû**.

## Écus
- `MarketDepot` (`giveBack`, `withdrawEcus`) : verse jusqu'au plafond, le reste va ou reste au dépôt (`wallet_full` si rien ne tient). Une pile de sac pleine reste aussi au dépôt.
- `Market.claimEcus` : retrait partiel. **C'est le marché en service** : ce défaut existait hors drapeau.
- Étals : vente ou engagement rendu en trop attendent dans `boutiques.depot[ville].ecus`, versés dès qu'il y a de la place (`collectEcus`, à l'envoi et à la reprise d'objets).
- Contrats : les écus mis au dépôt n'étaient **jamais** reversés. `collectEcus` les verse (y compris à la reprise par le service).
- Guilde : un retrait (ou un dépôt refusé) qui ne tient pas reste dans `guildOutbox` et repart plus tard.

## Listes
- Étals : `BoutiquesData.maxDepot` = 100 marchandises ; au-delà, vente, achat, retrait de lot et fermeture refusés (`depot_full`). Les lots d'un loyer échu arrivent toujours.
- Marché : 100 marchandises par joueur et par ville ; au-delà, achat, ordre d'achat et mise en vente refusés. Annulation et échéance rendent toujours.
- Contrats (commande refusée à 20) et guilde (4 opérations) étaient déjà bornés : prouvé par test.
- `DataSchema` ne refuse plus un profil pour la longueur ou la taille de ces listes ; `DataHealth` signale au-delà de 2 Mo, sans rien retirer.

## Limites (à dire)
- Taille : pire dépôt d'étal + 2 000 objets énormes au sac = 2 754 870 octets sur 4 194 304. Avec en plus les 8 dépôts de marché pleins d'objets énormes, on approcherait 4 Mo : théorique, non testé.
- Pas couvert : `InventoryTransfer` (échange) accepte une bourse jusqu'à 2^53, et `Repair`, `Crime`, `Bounty` ajoutent des écus sans plafond ; au-delà de 1 milliard, le surplus est perdu au chargement.
- Rien vu dans Studio ; pas de test du service des contrats pour la reprise des écus (logique seule).

## Tests
`lune run tools/lune/run_tests PlafondsEnAttente` (14 ; 12 des 13 premiers échouaient avant la correction, celui du dépôt des contrats est une simple preuve).
