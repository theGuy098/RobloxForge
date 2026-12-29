# Fiche lot 24 : économie

Date : 29 décembre 2026. Périmètre : 24 fichiers du lot 24 (source : `docs/analyse/REGISTRE.csv`, lignes `24 economie,...`, filtre `^24 `). 9 sources dans `src/shared/logic/`, 15 tests dans `tests/`. Lecture : **vu** = ligne lue ; **supposé** = non prouvé. Aucune commande lancée (PC faible) : Read, Grep, Glob seulement.

## 1. Une ligne par fichier (sources)

| Fichier | Ce qu'il fait vraiment (vu) | Appelé par (vu) | État |
|---|---|---|---|
| `src/shared/logic/Receipt.lua` | Reçus d'achat pure : `process` l.101 (decisions granted/already/unknown/retry), `serialize` l.139, `deserialize` l.148. Mémoire FIFO 200 `MAX_REMEMBERED` l.38. | `init.server.lua:97,106,115` ; `PurchaseService.lua:31` | DORMANT : drapeau `monetisation = false` (`ServerConfig.lua:95`) |
| `src/shared/logic/SeasonPass.lua` | Passe de saison pure : `refresh` l.95 (repart à zéro à chaque saison), `addXp` l.123 (plafond journalier par source, majoration de rattrapage l.162), `claim` l.192, `status` l.243, `serialize` l.306, `deserialize` l.367. | `PurchaseService.lua:33` seulement | DORMANT (même drapeau que Receipt ; `PurchaseService` lancé seulement si `monetisation`) |
| `src/shared/logic/Shop.lua` | Stock des marchands : `profile` l.53, `offers` l.104 (offres fixes, spécialités, offres tournantes par jour), `bought` l.246, `record` l.260 (limites quotidiennes par joueur). Logique pure, données injectées. | `src/server/services/ShopService.lua:17` | EN LIGNE (`ShopService` est dans `PLAYER_SERVICES`, `ServerConfig.lua:167`) ; risque de chargement, voir §5 point 1 |
| `src/shared/logic/SinkCosts.lua` | Coût des réparations et frais de craft = base × multiplicateur de rareté, arrondi au supérieur (`scale` l.36). | aucun `require` dans `src/` (grep, vu) | DORMANT (aucun appelant) |
| `src/shared/logic/Storage.lua` | Coffre et sac vus comme un seul état plat : `transferOps` l.44, `transfer` l.83 (capacité en emplacements), `list` l.126, `deposit` l.158, `withdraw` l.169. | `HouseFlow.lua:15` (hors lot, non lu) | DORMANT ou à identifier : aucun `require` de `Storage` dans `init.server.lua` ni `ServerConfig.lua` (grep, vu) |
| `src/shared/logic/TradeFlow.lua` | Coordination des échanges : demandes (`request` l.241, `respond` l.286), cadence, plafond de valeur (`offer` l.333), `settle` l.397, `cancelFor` l.424, `sweep` l.449. | `src/server/services/TradeService.lua:19` | DORMANT : `trade = false` (`ServerConfig.lua:90`), et `TradeService` n'est dans aucune liste de services (grep, vu) |
| `src/shared/logic/TradeSession.lua` | Une session d'échange : `create` l.262, `setOffer` l.309, `lock` l.361, `unlock` l.402, `confirm` l.435, `cancel` l.476, `ops` l.502 (retraits puis ajouts), `settle` l.553. Expire après 60 s d'inactivité (l.66). | `TradeService.lua:20` ; `TradeFlow.lua:11-13` | DORMANT (comme TradeFlow) |
| `src/shared/logic/Transport.lua` | Poids porté, capacité par classe, surcharge (vitesse linéaire de 1 à `minSpeedMultiplier`) : `load` l.49, `capacity` l.64, `status` l.77, `acceptable` l.98. | `src/server/services/MarketService.lua:29` | DÉPASSÉ : `MarketService` n'est que dans le profil `ancien` (`ServerConfig.lua:278`), refusé à Orrevane |
| `src/shared/logic/npc/Marche.lua` | Marche et repos des PNJ : `random` l.57, `variation` l.77, `walkPose` l.145, `restPose` l.177, `foot` l.226, `compile` l.283, `sample` l.336, `pathTime` l.368, `planRounds` l.418. Déterministe, horloge serveur. | `NpcService.lua:33` (serveur) ; `NpcMarcheController.lua:17` (client) | EN LIGNE (`NpcService` est dans `PLAYER_SERVICES`, `ServerConfig.lua:166`) |

## 2. Comment ça marche ensemble

- **Achat réel** (dormant) : `init.server.lua:93` ne démarre `PurchaseService` que si `monetisation` est vrai. `Receipt.process` décide ; le service sauvegarde `data.monetisation` (`init.server.lua:115`) puis seulement répond « accordé ». `SeasonPass` gère la piste premium et les paliers, via `PurchaseService`.
- **Boutiques PNJ** (en ligne) : **supposé** d'après les noms, `ShopService.lua` non lu : `ShopService` appelle `Shop.offers` avec le contexte (`ShopData`, consommables, matériaux, armes, armures). `Shop.bought` et `Shop.record` gardent la limite du jour par `npcId|offerId`. Le marchand existe via `NpcService`.
- **Marche des PNJ** (en ligne) : **supposé**, `NpcService.lua` et `NpcMarcheController.lua` non lus (seuls leurs `require` sont vus, `NpcService.lua:33`, `NpcMarcheController.lua:17`) : `NpcService` appelle `Marche.compile` (boucle de rondes) puis `Marche.sample(route, pathTime(now, ...))`. Le client `NpcMarcheController` refait le même calcul : pas d'échange réseau pour la position. `planRounds` choisit les rondes devant chaque poste, sans chevauchement.
- **Échange entre joueurs** (dormant) : `TradeService` (absent des profils) enchaîne `TradeFlow.request` → `respond` → `offer` / `lock` / `confirm` → `settle` → `Transaction.apply` (hors lot). Si l'application échoue, l'appelant garde l'ancien état et annule via `cancelFor`.
- **Coffre** (dormant) : `Storage.deposit` / `withdraw` créent deux opérations `Transaction` (retrait d'un côté, ajout de l'autre).

## 3. État, un seul mot par système
- Boutiques PNJ (`Shop`) : **EN LIGNE** (à confirmer, §5 point 1).
- PNJ qui marchent et se reposent (`Marche`) : **EN LIGNE**.
- Achats et passe de saison (`Receipt`, `SeasonPass`) : **PRÊT À BRANCHER** (drapeau `monetisation` éteint, productId à renseigner).
- Puits d'écus (`SinkCosts`) : **PRÊT À BRANCHER** (aucun appelant).
- Coffre (`Storage`) : **PRÊT À BRANCHER** ou **DOUBLON** de la future maison, à confirmer avec `HouseFlow` (hors lot).
- Échanges entre joueurs (`TradeFlow`, `TradeSession`) : **INCOMPLET** : `ServerConfig.lua:90` dit que `TradeService` attend des fonctions atomiques d'inventaire « non écrites ».
- Poids et capacité de transport (`Transport`) : **DÉPASSÉ**.

## 4. Pour brancher
- **Achats** : drapeau `monetisation` (`ServerConfig.lua:95`) après renseignement des productId dans `MonetisationData` (hors lot) ; `PurchaseService` (hors lot) ; ne pas consommer le reçu avant sauvegarde.
- **Échanges** : `trade = true` (`ServerConfig.lua:90`), `service("TradeService")` dans `init.server.lua`, ajouter au profil ; écrire les fonctions d'inventaire atomiques que `ServerConfig.lua:90` réclame. Remotes : hors lot. Plafond `maxValuePerSide` (`TradeFlow.lua:62`) marqué `[HYPOTHESE]` : à régler sur la simulation.
- **Coffre** : `Storage` ne sert que si `HouseFlow` est branché (hors lot).
- **Puits d'écus** : aucun appel. Il faut un appelant dans une réparation ou un craft.
- Champs de sauvegarde : `data.monetisation` (`init.server.lua:106,115`) ; le reste (`season`, coffre, échanges) : hors lot ou absent. Les échanges ne sont pas sauvegardés (états en mémoire, `TradeFlow.lua:231-235`).

## 5. Pièges et bugs vus (fichier:ligne)
1. **`Shop.lua:6-8`** : `require("./ItemStats")`, `require("./Seeded")`, `require("./Smithing")`. Les autres fichiers de logique utilisent le motif `if script ~= nil then require(script.Parent.X) else require("./X")` (`Receipt.lua:18-23`, `Storage.lua:9-11`). Dans Roblox, un `require` de chaîne échoue. Vu : `tests/support/Loader.lua:9` charge les modules par instance Roblox, donc ce chemin texte ne sert qu'en dehors de Roblox. `ShopService` charge `Shop` (`ServerConfig.lua:167`). **Supposé** : `ShopService` échoue au démarrage dans la place. À vérifier en Studio.
2. **Réglages d'échange non transmis** : `TradeFlow.lua:317` appelle `TradeSession.create(...)` sans configuration. La session prend donc les valeurs par défaut (`TradeSession.lua:287, 302` : délai de 60 s). `TradeSession.create` sait recevoir une configuration (`TradeSession.lua:268`, testé par `TradeSession.spec.lua:439`). Un délai passé à `TradeFlow.new` n'a donc aucun effet. Le plafond de valeur, lui, est bien vérifié (`TradeFlow.lua:348`).
3. **Montant non vérifié dans `Storage.lua`** : `transferOps` (`Storage.lua:56-59`) et `transfer` (`Storage.lua:83-122`) ne contrôlent pas `amount`. Le test `Storage.spec.lua:67` (« refuse un montant nul, négatif ou fractionnaire ») prouve que la protection existe ailleurs, sans doute dans `Transaction.apply` (hors lot, non lu).
4. **Revalidation facultative** : `TradeSession.settle` (`TradeSession.lua:566`) ne revérifie les inventaires que si on les passe. `TradeFlow.settle` (`TradeFlow.lua:397-407`) les transmet. Tout autre appelant (`TradeService`) doit le faire.
5. **Plafond FIFO des reçus** (`Receipt.lua:7-9, 127-129`) : après 200 achats, un très vieux reçu rejoué serait accordé à nouveau. Sans danger tant que tous les produits sont des drapeaux. Le commentaire l.8-9 le dit lui-même : à revoir avant tout produit consommable.
6. **Division par zéro possible** : `Marche.lua:301` (`math.rad(turnRate)` à 0 → durée infinie) ; `Marche.lua:158` (deux clés au même `time` → division par zéro) ; `Transport.lua:84` (`maxLoadRatio = 1` → division par zéro). Dépend des données (`NpcMarcheData`, `MarketData`, hors lot).
7. **Chemins de chargement non uniformes** : `TradeFlow.lua:11-13`, `Storage.lua:9-11` et `SinkCosts.lua:7-14` ont trois formes différentes pour le même besoin.
8. **Marchandise inconnue = erreur** (`Transport.lua:53-57`) : volontaire (commentaire l.48). Une seule donnée fausse fait planter `load`, donc `status` et `acceptable`.
9. **`Shop.pick` sans garde** : `Shop.lua:48-50` et `:185` (`pick(ctx.categories, rng)`) : une liste vide donne un index invalide.
10. **Écart connu, puits sans appelant** : `SinkEconomy.spec.lua:81` (« l'écart documenté à 65 % de puits »), `:97` (« reste loin de la cible »), cible basse 0,60 (`:20`). Les puits de `SinkCosts` (§1) sont donc à la fois sans appelant et insuffisants selon le rapport de simulation (`docs/simulation_economie.md`, non lu ici).

## 6. Écarts avec le plan et le guide
- Non lus ici : `docs/refonte/PLAN_DIRECTEUR.md`, `GUIDE_INTERFACES_ET_JEU.md`, `08_PLAN.md`. Écart avec le plan non vérifié.
- `TradeSession.lua` (en-tête l.16) renvoie aux clés de `Auction` : `src/shared/logic/Auction.lua` existe mais n'est pas dans le lot 24. Non lu.

## 7. Non lu ou non vérifié
- Les 9 sources sont lues en entier.
- Tests : lus en mode `structure` (titres avec Grep, en-têtes et `require`). Aucun corps de test lu : ce qui est dit en §8 vient des titres et des en-têtes.
- Modules testés par des tests de ce lot, mais **hors lot** (confirmé dans `REGISTRE.csv`, lot 23) : `Auction`, `Bounty`, `EconomySim`, `Entitlements`, `Market`, `MarketLedger`, `PurchaseFlow`. Ces tests sont dans le lot 24, leur module dans le 23. Autres tests liés hors lot : `tests/MarketLedgerEquipe.spec.lua` (lot 18), `tests/IntegrationEconomie.spec.lua` (lot 58).
- Hors lot, cités seulement : `Entitlements.lua`, `Transaction.lua`, `Auction.lua`, `Seeded.lua`, `ItemStats.lua`, `Smithing.lua`, `Locale`, `MonetisationData.lua`, `SinkTuning.lua`, `MarketData.lua`, `NpcMarcheData.lua`, `ShopData.lua`, `PurchaseService.lua`, `TradeService.lua`, `ShopService.lua`, `NpcService.lua`, `MarketService.lua`, `HouseFlow.lua`, `PurchaseFlow.lua`. Lus seulement : `ServerConfig.lua` (l.84-95, 150-168, 262-283), `init.server.lua` (l.90-120), grep des appels.

## 8. Les 15 tests (lecture de structure, titres et en-têtes)
Nombre de cas = titres `it(` comptés à la main, à ±1 près (un titre sur deux lignes compte une fois). Le module testé est dans le lot 24 sauf mention.

| Fichier de test | Module testé | Cas | Ce que les titres affirment |
|---|---|---|---|
| `tests/Receipt.spec.lua` | `Receipt` | ~30 | accord, idempotence, mémoire de 200 (l.150), refus par type, sérialisation |
| `tests/SeasonPass.spec.lua` | `SeasonPass` | ~62 | saison de 90 jours (l.62), plafond journalier par source, rattrapage de 14 jours (l.193), claim refusé pour une saison passée (l.291) |
| `tests/Shop.spec.lua` | `Shop` | 7 | au moins 5 offres (l.43), même stock par jour (l.61), limites renouvelées chaque jour (l.104) |
| `tests/SinkCosts.spec.lua` | `SinkCosts` | ~20 | multiplicateurs 1, 2, 4, 8 ; arrondi au supérieur ; entrées invalides |
| `tests/SinkEconomy.spec.lua` | `SinkCosts` + `EquipmentData` | 6 | rapport de simulation ; écart documenté de 65 % (l.81) |
| `tests/Storage.spec.lua` | `Storage` (+ `Transaction`, hors lot) | ~20 | dépôt, retrait, plafond d'emplacements, conservation des quantités |
| `tests/TradeFlow.spec.lua` | `TradeFlow` | ~55 | demandes et cadence, double acceptation, verrous, annulation, balayage à 60 s (l.523) |
| `tests/TradeSession.spec.lua` | `TradeSession` | ~43 | création, offres, verrous, expiration à 59 s puis 60 s (l.392, 403), opérations symétriques (l.449) |

Modules du lot 23, tests dans le lot 24 (vus dans `REGISTRE.csv`) :

| Fichier de test | Module testé (lot 23) | Cas | Ce que les titres affirment |
|---|---|---|---|
| `tests/Auction.spec.lua` | `Auction` | ~60 | taxe de 2 %, plafond de 50 fois la référence, achat partiel, expiration |
| `tests/Bounty.spec.lua` | `Bounty` | 11 | prime payée une fois, pas de compte double |
| `tests/EconomySim.spec.lua` | `EconomySim` | ~30 | graine déterministe, masse monétaire jamais négative |
| `tests/Entitlements.spec.lua` | `Entitlements` | ~26 | aucune puissance dans les droits, idempotence |
| `tests/Market.spec.lua` | `Market` + `Transport` | ~33 | taxes 12 % et 2,5 %, appariement, 3000 opérations aléatoires, transport |
| `tests/MarketLedger.spec.lua` | `MarketLedger` | 6 | retrait du profil, dépôt persistant |
| `tests/PurchaseFlow.spec.lua` | `PurchaseFlow` | 16 | profil non chargé, pas de double don |

**Ce que les tests révèlent** (vu) : `TradeSession.spec.lua:439` teste un délai personnalisé, donc `TradeSession` le supporte, mais aucun titre de `TradeFlow.spec.lua` ne le traverse (§5 point 2). `Storage.spec.lua:67` couvre les montants invalides (§5 point 3). `SinkEconomy.spec.lua` documente un écart connu : la pièce qui ferme l'économie n'est pas branchée (§5 point 10).

**Pour brancher ce lot** (rappel) : `trade = true` et `service("TradeService")` ; drapeau `monetisation` après `MonetisationData` ; un appelant pour `SinkCosts`. Rien de cela n'est fait ici.
