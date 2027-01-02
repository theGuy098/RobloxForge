# Relecture argent et objets : guildes de joueurs et boutiques louées

Rien à brancher de plus. Tests : `tests/RelectureArgent.spec.lua` (les 4 échouaient avant correction).

## Trois défauts corrigés
1. Étals : « e01 » ou « e004 » créaient un étal de plus, invisible (loyer perdu, document qui grossit). `BoutiqueLouee.rent`.
2. Coffre de guilde, sac au plafond d'objets : l'objet partait dans `data.market`, que `MarketService.persist` réécrit
   (MarketService.lua, objet perdu). Il reste maintenant dans `data.guildOutbox` jusqu'à ce qu'il y ait de la place.
3. Guilde : une intention pouvait partir sans profil sauvegardé (`replay`), d'où un double après une panne.

## Vérifié, rien à corriger
- Profil relu après chaque attente : BoutiqueLouee.send (`port.data()`), GuildeJoueursService.send (`get ~= data`).
- Écriture réussie, réponse perdue ; message rejoué ; deux serveurs : numéros d'opération (BoutiqueLouee.apply,
  GuildeJoueurs.apply), tests « avant / après », « ne vend qu'une fois », « deux serveurs retirent ».
- Transform rappelé : chaque variable de sortie est réécrite à chaque appel ; le faux magasin des étals l'appelle deux fois.
- Négatif, NaN, infini, décimal : `MarketDepot.isCount` + validateurs des remotes.
- Autre joueur : propriétaire comparé (`not_owner`), rang relu dans le document au moment d'écrire (Guild.withdraw).
- Porté, histoire : `MarketDepot.take` ; lié, payé, porté au coffre : `InventoryTransfer.refusal` ; échange : TradeGel.

## Limites non corrigées (rares ou de réglage)
- Étals : objets « liés » ou « payés » non refusés (comme au marché ; aucun code ne pose ces marques aujourd'hui).
- Étals : le gel d'échange est lu avant le renvoi des opérations en attente ; au pire l'échange échoue, sans double.
- Étals : une écriture par ville tenue toutes les 5 min et à chaque ouverture de page, même sans vente. À surveiller.
- 4 Mo : document de guilde borné (100 membres, 120 cases) ; les lots jamais réclamés d'une ville s'accumulent sans
  plafond (environ 1 Ko par abandon : des milliers avant de gêner).
- Écus au-delà d'un milliard par une vente : non borné (comme au marché).
- Jamais lancé dans Studio. `WiringStatic` reste rouge tant que les remotes de six livraisons ne sont pas branchées.
