# Fiche lot 23 : économie

Périmètre : 28 fichiers du lot 23 (source : `docs/analyse/REGISTRE.csv`, lignes 609 à 636). Lecture en cours, fichier par fichier. Légende : **vu** = ligne lue dans le fichier ; **supposé** = non prouvé ici.

## 1. Une ligne par fichier

### Client
| Fichier | Ce qu'il fait vraiment | Appelé par | État |
|---|---|---|---|
| `src/client/controllers/TradeController.lua` | Contrôleur sans écran des échanges directs. Envoie `TradeRequest`, `TradeRespond`, `TradeOffer`, `TradeConfirm`, `TradeCancel` (l.81-109) et garde le dernier `TradeState` (l.39-64). Démarrage l.111 : écoute `TradeState`. Vu : l.5 dit « désactivé par défaut », flag `ServerConfig.features.trade`. | supposé : `init.client.lua` (à grep) | DORMANT (à vérifier) |
| `src/client/ui/pages/MarketPage.lua` | Page Marché (parchemin). Onglets Ventes, Achats, Inventaire, Annonces, Dépôt (l.27-33). Remotes : `GetMarketState` (l.101), `MarketTrade` (l.115, 697, 706, 628), `MarketCancel` (l.528), `MarketClaimEcus` (l.759), `MarketClaimGoods` (l.772). Écoute `MarketChanged` (l.879). Ouverture par `ProximityPromptService` `MarcheOuvrir` (l.864-866). Filtres imbriqués l.456-497. | `PageManager` ; prompt posé par `MarketService` l.617-623 | EN LIGNE (supposé : page enregistrée, à grep) |
| `src/client/ui/pages/ShopPage.lua` | Page Boutique d'un PNJ : onglets Acheter et Vendre (l.494-495). Remotes : `ShopOpen` (l.593), `ShopBuy` (l.108), `SellMaterial` (l.123). Limites personnelles du jour, renouvellement chronométré (l.454-477). Deux colonnes si largeur > 700 (l.35, 500). | `ShopPage.open(npcId)` appelée par le dialogue PNJ (supposé) | EN LIGNE (supposé) |

### Serveur
| Fichier | Ce qu'il fait vraiment | Appelé par | État |
|---|---|---|---|
| `src/server/services/MarketService.lua` | Marché entre joueurs côté serveur. Carnets en mémoire par ville (l.60-69). `request` (l.364-384) : purge, chargement, expiration, action, snapshot. Remotes enregistrés l.668-681 : `GetMarketState`, `MarketTrade`, `MarketCancel`, `MarketClaimEcus`, `MarketClaimGoods`. Bâtiment « MARCHÉ » construit en code (l.557-625), boucle d'expiration toutes les 60 s (l.683-689). Persistance : copie dans `data.market[ville]` (l.135-146). | `init.server.lua` (à grep) ; appelle `ForgeService`, `CraftingService`, `ClassService`, `ProgressionService` (l.328-331) | EN LIGNE (supposé) |
| `src/server/services/PurchaseService.lua` | Couche `MarketplaceService.ProcessReceipt` (l.176). Verrou par joueur (l.52-61), appel à `PurchaseFlow.run` (l.68), renvoie `PurchaseGranted` seulement après sauvegarde (l.77-87). Passes de jeu : `UserOwnsGamePassAsync`, cache 300 s (l.42, 113-135), synchro des passes (l.139-168). | `init` serveur (supposé : appel à `start(deps)`, à grep) | PRÊT À BRANCHER (supposé : aucune `productId` renseignée, l.15-16) |
| `src/server/services/ShopService.lua` | Boutiques PNJ côté serveur. `ShopOpen` l.186-195 (proximité `NpcService.isNearNpc` l.191), `ShopBuy` = `buy` l.115-183 : livraison d'abord (consommable l.150-151, matière `ForgeService.addMaterial` l.153, équipement `ForgeService.grantDrop` l.157-165), puis paiement l.167. Limite personnelle par jour l.137-141. Armes et armures : quantité forcée à 1 (l.142-144). | `init.server.lua` (supposé, à grep) ; `RemoteService.on` l.196 | EN LIGNE (supposé) |

### Données
| Fichier | Ce qu'il fait vraiment | Appelé par | État |
|---|---|---|---|
| `src/shared/data/MarketData.lua` | Données du marché (un marché par ville, taxes, transport). Non lu en détail : voir §7. | `Market`, `MarketService`, `MarketPage` | EN LIGNE (supposé) |
| `src/shared/data/MarketTownData.lua` | Marchés « refonte » : un par ville, identiques sur tous les serveurs (l.1-5). | supposé : `MarketTown` | DORMANT (supposé) |
| `src/shared/data/MarketStrings.lua` / `MarketStringsEn.lua` | Textes du marché, FR et EN, mêmes clés (EN l.2). | `MarketPage` (l.14) | EN LIGNE |
| `src/shared/data/ShopData.lua` | Profils de marchands (épicerie, apothicaire, cantine, armurier, tailleur, maroquinier, général : l.11-96), offres fixes et tournantes, mots-clés du nom (l.98-113), limites par jour (l.124-129). Fichier `--!nonstrict` (l.1). | `ShopService.lua:18` ; `Shop` (hors lot) | EN LIGNE (supposé) |
| `src/shared/data/ShopfrontData.lua` | Fichier généré par `tools/studio/gen_shopfront_data.py`, ne pas modifier à la main (l.1). | supposé : aucun appelant dans le lot | DÉPASSÉ (supposé, à vérifier) |
| `src/shared/data/ContratsData.lua` | Contrats de la Tour de la Guilde (plan §8.1, §18.1) : 5 à 15 min. | supposé : `Bounty` / `Contrats` hors lot | DORMANT (supposé) |
| `src/shared/data/MonetisationData.lua` | Catalogue de monétisation, données seules. Neuf produits (l.55-156) dont 4 passes (`gamePass`), 5 produits consommables (`developerProduct`) et 1 passe de saison. Les `productId` sont tous à `nil` (l.61-152). Dix cosmétiques (l.159-170). Saison : début 1er janvier 2027 (l.175), 50 paliers, 90 jours (l.176-177). Chaque produit déclare `isPowerNeutral = true`, testé selon l'en-tête (l.6, `tests/Entitlements.spec.lua`, hors lot). | `PurchaseService.lua:29, 142` ; `Entitlements.lua:12-14` | PRÊT À BRANCHER (ids vides) |
| `src/shared/data/NpcMarcheData.lua` | Animation de marche et repos des PNJ (huit poses l.26-112, rondes l.157-165, réactions l.225-239). **Ce n'est pas de l'économie** : données d'animation des PNJ, rangées ici par erreur (voir §5). Charge `NpcHabitantsLocaux` (l.18). | supposé : `shared/logic/npc/Marche.lua` (hors lot) | EN LIGNE (supposé) |
| `src/shared/data/SinkTuning.lua` | Réglages des puits d'écus liés à la rareté. | supposé : hors lot | PRÊT À BRANCHER (supposé) |
| `src/shared/data/remotes/Trade.lua` | Remotes des échanges, module « builder » pour `RemoteDefinitionsExtra` (l.1-3). | `RemoteDefinitionsExtra` (hors lot) | PRÊT À BRANCHER (supposé) |

### Logique pure (shared/logic)
| Fichier | Ce qu'il fait vraiment | Appelé par | État |
|---|---|---|---|
| `src/shared/logic/Market.lua` | Carnet d'une ville (`newBook` l.172, `post` l.382, `trade` l.347). Appariement par prix puis ancienneté (`list` l.236-253). Achat et vente immédiats (`buyNow` l.517, `sellNow` l.555), ordres (`createSellOrder` l.419, `createBuyOrder` l.473), `cancel` l.600, `expire` l.613, `claimEcus` l.631, `claimGoods` l.652. Taxe et frais : `rates` l.178-185 (réduction de classe, `cityRates` facultatif). Séquestre et conservation : `book.burned` et `book.claims`. | `MarketService.lua:40` ; `MarketTown.lua:143` ; `MarketPage.lua:21` | EN LIGNE |
| `src/shared/logic/MarketLedger.lua` | Pont entre carnet et profil : `count` l.43, `detail` l.59, `goods` l.74, `wallet` l.100, `apply` l.113 (écrit `data.materials`, `consumables`, `items`, `books`), `holdings` l.147, `restore` l.172, `remove` l.177. Objets portés ou d'histoire verrouillés : `isLocked` l.29-39. | `MarketService.lua:25` ; `MarketOutbox.lua` et `MarketDepot.lua` | EN LIGNE |
| `src/shared/logic/MarketDepot.lua` | Dépôt de ville dans le profil (`data.market[ville]`) : `take` l.82, `give` l.105, `deposit` l.114, `giveBack` l.138, `withdrawEcus` l.160, `withdrawGoods` l.173. Compte aussi `data.townStorage` (l.37-48, hors lot). | `MarketOutbox.lua:8` (require), `MarketOutbox.lua:111` (`MarketDepot.take`) ; `MarketService` ne le requiert pas (vérifié l.17-36) | DOUBLON (second écrivain de `data.market`, voir §5) |
| `src/shared/logic/MarketOutbox.lua` | Côté profil d'une opération : `begin` l.79 engage les biens dans `data.marketOutbox`, `undo` l.156, `settle` l.166 range le résultat. Numéros `joueur:seq` (l.136). | `MarketTown.lua` et `MarketDepot.lua` ; aucun appelant dans le lot | DORMANT (aucun appelant dans le lot) |
| `src/shared/logic/MarketTown.lua` | Document partagé d'une tranche : `shardOf` l.146, `docKey` l.154, `open` l.171, `apply` l.257 (idempotent par identifiant), `confirm` l.298, `search` l.344, `history` l.400. Pensé pour `UpdateAsync` (l.2-4). | `MarketOutbox.lua:9` ; aucun appelant dans le lot | DORMANT (aucun appelant dans le lot) |
| `src/shared/logic/Auction.lua` | Hôtel des ventes, pur et immuable. `list` l.234 (taxe d'annonce l.292-293, séquestre `escrow:<id>`), `buy` l.326 (taxe de vente l.369, historique borné l.399-411), `expire` l.429, `priceHistory` l.482, `search` l.506. Prix de référence obligatoire : `referencePrices` vide par défaut (l.98), donc tout `list` est refusé sans configuration (l.271-274). Ses taux (`0.02` l.85, `0.05` l.87) ne sont pas ceux de `docs/economie.md` (12 % et 2,5 %, cités l.82-83). | aucun appelant dans le lot (grep hors lot à faire) | DORMANT (doublon de `Market`, voir §5) |
| `src/shared/logic/Bounty.lua` | Chasseurs de primes (PD §14.3). `board` l.64 (tableau trié), `take` l.87 (contrat, 1 seul à la fois), `claim` l.131 (paie = acompte + saisie, plafonds l.164-174, `refusal` pair / level_gap / daily_count / daily_ecus). Requiert `Crime`, `Prison`, `CrimeData` (hors lot, l.6-10). | aucun appelant dans le lot (grep hors lot à faire) | DORMANT (supposé) |
| `src/shared/logic/EconomySim.lua` | Simulation déterministe (LCG l.42-46, pas de `math.random`) sur N joueurs et plusieurs jours : farm, quêtes, revente PNJ, taxes, réparations, boutique, réattribution. Tous les paramètres non tirés des données sont marqués `[HYPOTHESE]` (l.48-66). `run` l.242. | outil ou test (supposé, à grep dans `tools/`) | OUTIL |
| `src/shared/logic/Entitlements.lua` | Droits d'un joueur : drapeaux `owned`, `seasons`, `cosmetics` (l.16-20). `grant` l.94, `has` l.141, bonus de sac et de tenues l.173-180, sérialisation `v1;o=;s=;c=` l.217-277 (écarte les identifiants retirés du catalogue, l.227-228). Lit `MonetisationData` (l.12-14). | `PurchaseService.lua:30, 146-149` | PRÊT À BRANCHER (supposé : aucun produit vendable, voir `PurchaseService`) |
| `src/shared/logic/PurchaseFlow.lua` | Décision pure d'un reçu (`run` l.36-64) : `notYet` si profil absent (l.42-44), `already` donne `granted` sans sauvegarde (l.47-48), `granted` seulement si `save` renvoie `true` (l.60-63). Erreur de `save` interceptée par `pcall` (l.56-59). | `PurchaseService.lua:68` (`PurchaseFlow.run`) | PRÊT À BRANCHER (supposé) |

### Échanges directs côté serveur
| Fichier | Ce qu'il fait vraiment | Appelé par | État |
|---|---|---|---|
| `src/server/services/TradeService.lua` | Échanges directs côté serveur. Non lu : voir §7. | supposé : `init.server.lua` | DORMANT (supposé, flag `trade` à vérifier) |
| `src/shared/logic/TradeFlow.lua` | Règles d'échange (hors lot, cité par TradeService). | `TradeService` | hors lot |

### Lu dans ce passage (vu)
| Fichier | Ce qu'il fait vraiment | Appelé par | État |
|---|---|---|---|
| `src/shared/data/ContratsData.lua` | Données seules des contrats de la Tour de la Guilde : fentes, paliers, rythme, convoi (l.31-68), rôles (l.88), textes par type (l.90-146), lots de récolte (l.158-238) et d'artisanat (l.240-292). Aucune règle de logique. Aucun `require` dans le lot. | supposé : `textes/Guilde.lua`, `Bounty` ou service Guilde (hors lot) | DORMANT (aucun appelant dans le lot) |
| `src/shared/data/MarketData.lua` | Taux (l.45-48), durées, plafonds (l.49-55), classes de commerce (l.65-68), poids de transport (l.70-85). Les `[À VALIDER]` sont marqués l.50, 52, 62, 70. Liste des villes codée en dur l.34-43. | `Market.new(MarketData)` (`MarketService.lua:40`, `MarketService.lua:41`, `MarketPage.lua:21`) | EN LIGNE |
| `src/shared/data/MarketStrings.lua` | Textes FR du marché, clés de `texts` (l.4-83), `get` et `has` (l.87-100). | `MarketPage.lua:14` | EN LIGNE |
| `src/shared/data/MarketStringsEn.lua` | Textes EN, mêmes clés que la version FR (comparé l.5-84). Renvoie la table brute (l.86), pas `get`/`has`. | supposé : `Strings` ou loader de langue (hors lot) | EN LIGNE (supposé) |
| `src/shared/data/MarketTownData.lua` | Variante « refonte » : clone de `MarketData` (l.8), villes prises de `RegionMap.towns` (l.10-13), taux de l'Aurévalle (l.16-21), tranches, historique, orphelins (l.25-46). | supposé : aucun appelant dans le lot (`MarketService.lua:24` requiert `MarketData`, pas `MarketTownData`) | DORMANT (aucun `require` dans le lot) |

## 2. Comment ça marche ensemble (partiel)

**Marché (vu)** : le joueur est dans une ville (`cityOf`, `MarketService.lua:86-103`). Il ouvre la page via l'invite `MarcheOuvrir` (`MarketPage.lua:864-866`). La page appelle `GetMarketState` puis `MarketTrade` (`buyNow`, `sellNow`, `sell`, `buyOrder`) ou `MarketCancel`. `MarketService.request` (l.364-384) recharge, expire les ordres, puis exécute l'action dans le carnet `books[ville]`, applique le portefeuille (`MarketLedger.apply`), sauvegarde (`persist`), prévient les autres (`MarketChanged`, l.342) et journalise (`AuditLog.record`, l.438).

**Achat réel (vu)** : Roblox appelle `ProcessReceipt`, branché dans `PurchaseService.start` (l.176). Un verrou par joueur (l.52-61) appelle `PurchaseFlow.run` (l.68). Réponse « accordé » seulement si la sauvegarde est confirmée (l.77-79, docstring l.6-7).

**Boutique PNJ (vu)** : `ShopOpen`, `ShopBuy`, `SellMaterial` (`ShopPage.lua:108, 123, 593`). Le serveur de la boutique (`ShopService`) n'est pas lu.

**Échanges directs (vu côté client)** : `TradeController` envoie les intentions. Le serveur `TradeService` et la logique `TradeFlow` ne sont pas lus.

## 3. État (provisoire)
- Marché entre joueurs (`MarketService`, `MarketPage`, `Market`, `MarketLedger`) : EN LIGNE (supposé, à confirmer par grep sur `init.server.lua` et `init.client.lua`).
- Boutique PNJ (`ShopPage`) : EN LIGNE (supposé). `ShopService` non lu.
- Échanges directs (`TradeController`, `TradeService`) : DORMANT (supposé). Vu : `TradeController.lua:5` dit « désactivé par défaut ».
- Achats réels (`PurchaseService`, `PurchaseFlow`) : PRÊT À BRANCHER (supposé). Vu : `PurchaseService.lua:15-16` dit qu'aucun produit n'est vendable tant que les `productId` sont vides.
- Hôtel des ventes (`Auction`) : DORMANT (supposé), probable doublon de `Market`. Non lu.

## 4. Pour brancher (provisoire)
- Échanges : flag `ServerConfig.features.trade` (cité `TradeController.lua:5`, absent de la lecture) ; `TradeController.start()` côté client ; `TradeService` côté serveur ; remotes `shared/data/remotes/Trade.lua`.
- Achats : renseigner `productId` dans `MonetisationData` ; appeler `PurchaseService.start(deps)` une seule fois (`PurchaseService.lua:15`, l.171-179) ; `deps.load` et `deps.save` fournis par `DataService` (hors lot).

## 5. Pièges et bugs vus (fichier:ligne)
1. **Armures « bientôt » vident la liste** : `MarketPage.lua:172-173` renvoie `false` pour toute armure, alors que le chip « Armures (bientôt) » (l.468) est proposé. Résultat : l'option affiche une liste vide. Mineur, visible.
2. **Textes français en dur** dans `MarketPage.lua` : l.28-32 (onglets), l.412 (« Rechercher… »), l.433-434 (« Filtres »), l.511, 582, 644, 652 (« Aucune vente… »), l.523 (« écus »), l.552, 623 (« Acheter », « Vendre »), l.644. En anglais, ces textes restent français. Même constat pour `ShopPage.lua` à vérifier.
3. **Fiche Boutique : texte de la limite en dur** : `ShopPage.lua:354` et `:355` (clés `ui_boutique_epuise_jour`) : OK, mais la fonction `offerCard` (l.299-405, version non tactile) n'est plus appelée quand `TOUCH` est vrai : code mort sur téléphone (supposé, à vérifier : `TOUCH = PageManager.touch`, l.24).
4. **Passes : état recopié** : `PurchaseService.lua:167` reconstruit `{ purchases, entitlements }` et perd tout autre champ de `Receipt.State` s'il en a (supposé : `Receipt.State` hors lot).
5. **Verrou de reçus sans délai** : `PurchaseService.lua:53-55` attend en boucle `task.wait()` si le verrou est pris. Pas de délai maximal : une exception dans `handleReceipt` libère le verrou (l.99-100, pcall) donc pas de blocage. OK, noté pour mémoire.
6. **Expiration et sessions** : `MarketService.lua:347-361`, `expireAll` appelle `owners[id]` sans garde : si l'ordre a disparu entre les deux, `AuditLog.record` reçoit `nil` pour `userId`. Peu probable (même thread), à vérifier.
7. **Frais non rendus au départ** : `MarketService.lua:8-9` dit que les frais d'annonce ne sont pas rendus si le joueur quitte. C'est documenté : décision à confirmer par le créateur.
8. **Lots de récolte cités et jamais définis** : `ContratsData.lua:114, 115, 116, 121, 122` citent les lots `bois`, `cueillette`, `soins`, `champs`, `fruits`. Ils ne figurent ni dans `ContratsData.recolte` (l.158-238) ni dans la liste des lots de `ContratsData.lua` (l.161-236). Vu, à confirmer par le lecteur des textes (`textes/Guilde.lua`, hors lot).
9. **Deux listes de villes** : `MarketData.lua:34-43` (liste codée à la main) et `MarketTownData.lua:10-13` (prise de `RegionMap.towns`). `MarketService.lua:61` utilise `MarketData.cities`. Deux sources de vérité, à trancher.
10. **Marché refonte non branché** : `MarketTownData.lua` (taux de l'Aurévalle l.16-21, tranches l.25, historique l.31-32) n'est requis par aucun fichier du lot. `MarketService.lua:24` requiert `MarketData`. Doublon dormant.
11. **Clés de poids inconnues** : `MarketData.lua:77-83` écrit `material:lingot_fer`, `material:planche_cendre`, etc. Les identifiants de `ContratsData.lua:161-236` sont d'un autre format (`bois_bois_de_chene_des_rives`, `minerai_minerai_de_fer`). Les poids de transport ne s'appliquent peut-être à aucune marchandise réelle. Supposé : à vérifier avec `ItemStats.materialKey` (hors lot).
12. **Page Marché ignore l'avis de dépôt ailleurs** : `MarketService.lua:173-181` renvoie `elsewhere` (dépôts dans d'autres villes), mais `MarketPage.lua` ne le lit jamais (aucune occurrence du mot dans le fichier). La clé `elsewhere` de `MarketStrings.lua:9` n'est jamais affichée.
14. **Deux architectures de marché dans le même lot** : (a) `MarketService` + `Market` + `MarketLedger` : carnets en mémoire par serveur, recopiés dans `data.market` (`MarketService.lua:6-9`, `:135-146`) ; (b) `MarketOutbox` + `MarketTown` + `MarketDepot` : document partagé par `UpdateAsync` (`MarketTown.lua:2-4`), opérations en file dans `data.marketOutbox` (`MarketOutbox.lua:2-6`). Les deux écrivent `data.market`, mais `MarketService` ne requiert que (a). (b) n'a aucun appelant dans le lot. DOUBLON : à trancher avant tout branchement.
15. **Clés d'état jamais purgées** : `MarketOutbox.lua:179-180` remplit `state.open[docKey]` et `state.towns[op.town]`. Aucune ligne du lot ne les remet à `nil` (vérifié : `MarketOutbox.lua`, `MarketTown.lua` et `MarketDepot.lua` lus en entier). Croissance possible du profil. Supposé : à vérifier dans le code de confirmation hors lot.
16. **Vérifié sans bug** : `MarketOutbox.lua:108-131`. Les biens sont sortis du sac (`MarketDepot.take`, l.111) après le contrôle des écus (l.108). La vérification l.129 ne peut plus échouer après ce retrait.
17. **Doublon de `touch` côté page Boutique** : `ShopPage.lua:299-405` (`offerCard`, version non tactile) n'est appelée que si `TOUCH` est faux (l.300-302). Ce n'est pas un bug ; à noter si la version desktop est retirée.
18. **Quantité d'achat non bornée côté service (priorité haute)** : `ShopService.lua:115-141`. `count` vient du client (`ShopBuy`, l.196) et n'est contrôlé qu'par `math.min(count, left)` (l.141). Une valeur négative donne un total négatif (l.145) : `data.ecus -= total` ajoute des écus (l.167) et `data.consumables[ref]` peut devenir négatif (l.151). Un entier non positif ou non entier n'est refusé nulle part dans ce fichier. Supposé : le contrôle se trouve dans les validateurs de `RemoteService` (hors lot) ; à vérifier avant tout branchement.
19. **Gel d'échange non respecté par le marché et la boutique (priorité haute, si `trade` s'active)** : `TradeService.lua:455-461` expose `frozenQuantity`, et son commentaire (l.453-454) demande aux services qui vendent ou déposent de la retrancher. Vu : `MarketService.lua` (requires l.14-36) et `ShopService.lua` (requires l.6-28) n'appellent jamais `TradeService`. Un objet en cours d'échange peut donc être mis en annonce ou vendu.
20. **Garde de vie incomplète à l'acceptation** : `TradeService.lua:257` dit que les deux joueurs doivent être vivants, mais l.259 ne teste que le joueur qui accepte (`isAlive(player)`). Le contrôle périodique (l.406-413) rattrape l'échange une seconde plus tard. Mineur.
21. **Remboursement de frais inégal selon le chemin** : `Auction.lua:292-293` prélève la taxe d'annonce sans jamais la rendre, comme `Market.lua`. Pas de bug, mais `Auction` (taux 2 % et 5 %) et `Market` (taux 12 % et 2,5 %, `MarketData.lua:46`) ne suivent pas les mêmes règles. Décision à prendre avec le doublon.
22. **Bounty écrit sans transaction** : `Bounty.lua:183-185` change les écus des deux joueurs avant `Prison.jail` (l.185) et l'écriture du chasseur (l.193). Aucun appelant dans le lot ; à relire si le service Guilde est branché.
23. **Entitlements dépend du catalogue sans garde** : `Entitlements.lua:163, 195, 207` lisent `product.grants` sans vérifier qu'il existe. Tous les produits de `MonetisationData.lua` ont un `grants` (vu l.55-156), donc sûr pour l'instant.
24. **Rangement de données hors économie** : `NpcMarcheData.lua` (animation des PNJ) et `ShopfrontData.lua` (devantures, fichier généré, `--!nocheck`, l.1-2, vu l.1-30 seulement) n'ont rien d'économique. Ils sont dans le lot par erreur de classement.
25. **Quatre fichiers à `DORMANT` sans appelant dans le lot** : `Auction`, `Bounty`, `MarketTown`, `ContratsData`. Chacun est pur et testé selon ses en-têtes ; aucun ne peut tourner tant que son service n'est pas écrit (hors lot).
13. **Textes définis mais non utilisés** : `MarketStrings.lua` clés `tab_*` (l.13-16), `offer_*` (l.31-34), `buy_hint` (l.42), `sell_empty` (l.47), `local_notice` (l.11), entre autres. `MarketPage.lua` écrit ses libellés en dur (l.28-32). Les deux textes divergent, sans effet visible tant que la page reste en français.

## 6. Écarts avec le plan et le guide
- Non vérifié : `PLAN_DIRECTEUR.md`, `GUIDE_INTERFACES_ET_JEU.md` (hors lot). Vu : `ContratsData.lua:2` et `MarketTownData.lua:2` citent « plan §8.1, §18.1 » et « PD §16.1 » : écart non prouvé.
- Vu : `MarketService.lua:64` dit que le monde local a « ses propres villes » ; `MarketService.lua:71-74` garde un mode unique `WorldPlaces.isContinent`. Cohérent, pas d'écart prouvé.

## 7. Non lu ou non vérifié
- **Lus en entier** : les 28 fichiers du lot, sauf `ShopfrontData.lua` (vu l.1-30 seulement : fichier généré de devantures, la suite est une liste de positions).
- **Hors lot, cités seulement** : `Shop`, `Receipt`, `SeasonPass`, `TradeFlow`, `TradeSession`, `Transport`, `Stats`, `DataService`, `AuditLog`, `ClassService`, `CraftingService`, `ForgeService`, `ProgressionService`, `RemoteService`, `NpcService`, `Crime`, `Prison`, `CrimeData`, `Spawning`, `init.server.lua`, `init.client.lua`, `ServerConfig.lua`, `tests/Entitlements.spec.lua`.
- **Non fait, à faire par le pilote** : grep des appels depuis `init.server.lua` et `init.client.lua` (confirme ou infirme tous les « supposé » de la colonne Appelé par) ; grep de `frozenQuantity`, `Auction.`, `Bounty.`, `EconomySim` hors lot ; contrôle des validateurs de `RemoteService` pour `ShopBuy` (piège 18).
- **Hors lot, cités seulement** : `Receipt`, `SeasonPass`, `TradeFlow`, `Transport`, `Stats`, `DataService`, `AuditLog`, `ClassService`, `CraftingService`, `ForgeService`, `ProgressionService`, `RemoteService`, `init.server.lua`, `init.client.lua`, `ServerConfig.lua`.
- **Non prouvé** : les appels depuis `init.server.lua` et `init.client.lua` (aucun grep fait encore) ; l'état réel du flag `trade` ; la présence des remotes `ShopOpen` et `ShopBuy` côté serveur.
