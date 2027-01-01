# Relecture argent et objets : contrats, quêtes rares, chantiers, Fêlure

Rien à brancher de plus. Tests : `tests/RelectureArgent2.spec.lua` (les 5 cas échouaient avant correction).

## Corrigé
1. Quête rare : échéance franchie entre le retrait des matériaux et la remise au PNJ = matériaux pris, quête expirée
   (`QueteRareService.followUp`, une seule heure pour les deux).
2. Quête rare : départ pendant l'inscription hebdomadaire, ou réponse perdue, = même actif compté deux fois, budget gonflé
   (`QueteRareService.check`, marqué avant l'écriture ; une écriture ratée compte en moins).
3. Chantier : matière proposée à un échange donnée quand même (`ChantierService.give`, refus `in_trade`).
   Pas de double possible (l'échange revérifie, `TradeSession` checkBoth), mais l'échange échouait.
4. Contrats : objet marqué lié ou payé livrable (`ContratJoueur.matches`). Préventif : aucun code ne pose ces marques.

## Vérifié, rien à corriger
- Contrats, attente et départ : profil sauvegardé avant l'envoi, relu après chaque attente (`ContratJoueurService`
  commit, send, confirmLater). Réponse perdue, rejeu, deux serveurs, transform rappelé : numéros d'opération
  (`ContratJoueur.apply`), tests « avant / après », « un seul paie », simulation de `ContratJoueur.spec`.
- Montants : `MarketDepot.isCount` et validateurs des remotes. Équipé, histoire : `MarketDepot.take`. Échange : `begin`.
  Sac plein : `restore` et `withdraw` (reste au dépôt). Expiration : `expire` (`<=`) avant toute livraison.
- Quêtes : récompense et fermeture sans attente (`apply`, `pay`) ; place reperdue et non doublée si départ (`attribute`).
- Chantier : don sans attente (`Chantier.donate`, `Transaction.apply`) ; rejeu d'écriture écarté (`WorldState.apply`).
- Fêlure : un éclat une fois, place vérifiée avant, rendu si le don échoue (`Rift.harvest`), sans attente.

## Limites non corrigées (réglage ou conception)
- Fêlure : les 4 éclats sont PAR SERVEUR ; changer de serveur (ou redémarrage) en redonne 4, jusqu'à 99 au sac.
- Chantier : le total des autres serveurs arrive avec quelques minutes de retard ; près de la fin, des dons en trop sont pris.
- Chantier : une caisse suit le joueur même après un voyage rapide ; pas d'écran du sac rafraîchi après un don.
- Quêtes rares : la remise prend les matériaux même proposés à un échange (comme les quêtes normales) ; l'échange échoue.
- Contrats : écus au-delà d'un milliard mis au dépôt, sans bouton pour les retirer.
- Jamais lancé dans Studio, vrai DataStore non essayé.
