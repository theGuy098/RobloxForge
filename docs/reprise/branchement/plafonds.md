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
- Rien vu dans Studio . La reprise des écus par le service des contrats est testée (`ContratJoueur.spec`). Les refus de la boutique des marchands et les lignes de journal `reward_cut` n'ont pas de test.

## Tous les autres ajouts (vérifiés)
Refus avant tout mouvement, quand quelque chose est donné en échange :
- Échange (`InventoryTransfer`) : `too_much`, sauf pour qui donne plus d'écus qu'il n'en reçoit. Vérifié à la conclusion, qui écrit tout ou rien.
- Réparation par un joueur (`Repair.applyFor`) : `smith_wallet_full`. Dédommagement (`Crime.repair`) : `victim_wallet_full`.
- Artisanat (`Crafting`) : fabrication et achat `stack_full`, vente de matériaux `wallet_full`.
- Marchand (`ShopService`) : consommable ou matériau dont la pile déborderait, `inventory_full`.
- Fonte (`Melt`) : `stack_full` avant de détruire l'objet. Gemme retirée (`Enchanting.unsocket`, aucun appel serveur) : `stack_full`.
- Coffre de maison (`HouseFlow.withdraw`) : « sac plein ».

Récompense sans « dû » : coupée au plafond et notée (`reward_cut` au journal) :
- `ProgressionService.grant` (monstres, quêtes, jour, succès, guilde, habitants, coffres), `ForgeService.addMaterial`, butin (`LootService`).
- Consommables de quête (`RewardFlow.creditConsumables`) et de dialogue (`DialogueFlow`).
- Prime de chasse (`Bounty.claim`) : coupée, la coupe figure dans la ligne `bounty_claimed` du journal (`cut`).

Déjà bornés, rien changé : coffre de ville (`Coffres`), butin tombé à la mort (`DeathDrops`, reste au lot), coffre et projets de guilde (reste dû), dépôts, contrats, étals (ci-dessus). Les autres lignes `ecus` du serveur sont des retraits ou de l'affichage. L'outil d'essai `DebugGrantMaterials` coupe sans noter.

## Tests
`lune run tools/lune/run_tests PlafondsEnAttente` (23 ; les 9 des « autres ajouts » échouaient tous avant la correction).
