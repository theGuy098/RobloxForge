# Revue anti-triche des services récents

Lecture du code, sans essai en Studio. Les types et la limite de fréquence sont assurés par construction : un remote
sans définition dans `data/remotes` n'est jamais appelable, et `RemoteGuard` contrôle arguments et cadence avant le
service. `tests/RevueAbus.spec.lua` le vérifie pour les modules récents.

| Service | Portée (vérifiée au serveur) | Gel d'échange | Attente entre vérifier et payer |
|---|---|---|---|
| Éveil | sans (choix de voie, aucun bien) | sans objet | non |
| Chefs-d'œuvre | aucune, comme la forge libre | oui | non (le numéro de série vient après) |
| Hospice | oui | oui | non |
| Chroniques, courrier, voyage, découvertes | lecture ou position serveur | aucun bien dépensé | sans objet |
| Informateurs | oui | oui (calculé après la recherche) | non |
| Lieux vivants | invites, distance revérifiée | aucun bien dépensé | non |
| Fêtes | oui pour l'achat | oui | non |
| Réserve et gravure | oui pour la Réserve, sans pour graver | oui | non |
| Enchères, contrats entre joueurs | ville | oui, lu au moment d'engager | biens sortis du sac avant toute attente |
| Boutiques louées | comptoir | **corrigé** | biens sortis du sac avant toute attente |
| Voyage libre | profil balade seulement (`voyageLibre`, éteint) | sans objet | revérifié après l'attente |
| Chambre | visite | oui | non |
| Étage | ascenseur | aucun bien du profil | non |
| Factions | ville | **manque sur le don** | biens sortis du sac avant toute attente |

## Corrigé

**Boutiques louées : gel lu trop tôt.** Le gel était noté avant `execute`, qui renvoie d'abord les envois en attente
(écriture partagée, le fil est suspendu). Un échange ouvert pendant cette attente n'était pas vu. `BoutiqueLouee`
appelle maintenant `port.gel` juste avant d'engager. Essai : `tests/RevueAbus.spec.lua`.

## À corriger par qui tient le fichier

**Factions, `BanniereDonner` (a3a5) : aucun contrôle de gel.** On peut donner des écus ou des matériaux déjà proposés
dans un échange. Pas de duplication possible (l'échange revérifie tout à la validation, puis échoue), mais la règle
n'est pas tenue. Correctif : passer à `FactionsVilles.begin` un `frozen(clé)` comme dans `Chambre.apply`, refuser avec
`en_echange` si `data.ecus - frozen("ecus") < quantity` ou si la quantité libre du matériau ne suffit pas ; dans
`donate`, le fournir avec `TradeGel.frozenEcus` et `TradeGel.frozenQuantity(player, key)`. Essai à ajouter avec le
correctif : don d'écus gelés refusé, profil inchangé.

Dans le même `donate`, `data` est pris avant `replay` et `memberDoc`, qui attendent : relire le profil après, avant
`Logic.begin`.

Chambre (a22c) : rien trouvé.

## Choix à faire, pas des failles de biens

- Chefs-d'œuvre : « ma pièce » se reconnaît au nom affiché du forgeron, que Roblox permet de changer et de
  partager. Quelqu'un qui prend ce nom peut consacrer une pièce achetée à l'autre, à ses frais. Un vrai correctif
  demande de noter l'identifiant du forgeron sur l'objet à la forge (les anciennes pièces resteraient au nom).
- Chefs-d'œuvre et gravure s'utilisent de n'importe où. Si on veut une forge ou un bibliothécaire, c'est une règle à
  ajouter.
