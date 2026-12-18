# Rapport W3_T2_economie_echanges (suggestions #61, #62, #63)

## 1. Fichiers créés (aucun fichier existant modifié)
- `src/shared/logic/Auction.lua` : hôtel des ventes pur et immuable.
- `tests/Auction.spec.lua` : 60 tests.
- `src/shared/logic/TradeSession.lua` : échange direct entre deux joueurs.
- `tests/TradeSession.spec.lua` : 43 tests.
- `src/shared/logic/EconomySim.lua` : simulation économique déterministe (LCG pur).
- `tests/EconomySim.spec.lua` : 30 tests.
- `tools/lune/simulation_economie.luau` : lance 3 scénarios et écrit le rapport.
- `docs/simulation_economie.md` : généré par l'outil (tableaux, analyse, réglages).
- `docs/rapports_agents/W3_T2_economie_echanges.md` : ce rapport.

## 2. Comportement
- **Auction** : `list`, `buy`, `expire`, `priceHistory`, `search`. Chaque opération renvoie un nouvel état et une liste `transfers` au format de `Transaction.apply`. Les clés de compte sont `ecus:<id>`, `goods:<id>|<itemKey>` et `escrow:<annonce>`. Un refus renvoie l'état d'origine. Anti-abus : prix dans [référence / 50 ; référence × 50], quantité entière, objets uniques vendus à l'unité, plafond d'annonces actives, plafond de valeur. Taxe de mise en vente 2 %, taxe de vente 5 %, arrondi moitié vers le haut, plancher de 1 écu. Historique borné à 50 ventes par objet.
- **TradeSession** : `create`, `setOffer`, `lock`, `unlock`, `confirm`, `cancel`, `ops`, `settle`, `log`. Cycle open → locked → confirmed → done, ou cancelled. Une modification réelle d'offre rouvre les verrous. Expiration à 60 s d'inactivité. `ops` place tous les retraits avant tous les ajouts, pour qu'un donneur doive posséder son offre avant l'échange. `settle` vérifie l'expiration et renvoie les opérations.
- **EconomySim** : `run(config, seed)` renvoie `(rapport, nil)` ou `(nil, raison)`. `uniforms(seed, n)` expose le générateur. Identité de conservation : masse finale = départ + sources − puits.

## 3. Lignes de branchement pour l'orchestrateur
Aucune. Les modules sont purs et ne sont référencés par aucun fichier du jeu. Les specs sont découvertes automatiquement par `tools/lune/run_tests`. Aucun service ni remote n'a été ajouté (hors de ma liste de fichiers).

## 4. Résultats des commandes
- `lune run tools/lune/run_tests Auction` : 60 passés, 0 échoué.
- `lune run tools/lune/run_tests TradeSession` : 43 passés, 0 échoué.
- `lune run tools/lune/run_tests EconomySim` : 30 passés, 0 échoué.
- `stylua` sur mes 7 fichiers : formaté.
- `selene` sur mes 7 fichiers : 0 erreur, 0 avertissement.
- `luau-lsp analyze` sur mes 3 modules : 0 erreur.
- Le sourcemap Rojo a été généré dans `/tmp/claude-0/s/968063736133/scratchpad/sourcemap.json` au lieu de `sourcemap.json` du dépôt, qui ne fait pas partie de ma liste.
- `lune run tools/lune/simulation_economie` : exécution en 0,08 s, sous la limite des 60 s.

## 5. Limites, points fragiles, à valider
- **Décision de design à prendre** : avec les hypothèses actuelles, le ratio puits/sources de base vaut 30,8 %, très en dessous de la cible de 60 à 70 % (docs/economie.md §7). Atteindre 65 % demanderait un taux total de taxe d'environ 146 %, impossible en pratique. Les taxes seules ne suffisent donc pas : il faut un puits hors marché (environ 604 écus par joueur et par jour).
- **Incohérence de taux** : les défauts d'`Auction` (2 % et 5 %) suivent la consigne de la tâche. Ils diffèrent de `docs/economie.md` §6 (12 % et 2,5 %). L'arbitrage est à faire, le service doit passer sa configuration.
- **Hypothèses non validées** : parts de marchandises (30 %), boutique (20 %), réparations (10 %), profils de joueurs et revente PNJ. Elles pilotent le résultat, comme l'indique le rapport.
- Le modèle n'a pas d'élasticité : le volume de marchandises ne réagit pas aux taxes.
- Aucun test en Studio : tout est vérifié sous Lune uniquement.
- Les services qui brancheraient `Auction` et `TradeSession` (remotes, persistance, atomicité côté serveur) restent à écrire.
