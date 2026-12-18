# W4_T4_monetisation : monétisation éthique, reçus d'achat, passe de saison (suggestions #93 à #100)

## 1. Fichiers créés (tous nouveaux, aucun fichier existant modifié)

- `src/shared/data/MonetisationData.lua` : catalogue (10 produits, 10 cosmétiques, configuration de la saison). Données seules.
- `src/shared/logic/Entitlements.lua` : droits du joueur (drapeaux « possédé », bonus de confort, sérialisation).
- `src/shared/logic/Receipt.lua` : traitement idempotent des reçus, mémoire bornée de 200 PurchaseId, sérialisation.
- `src/shared/logic/SeasonPass.lua` : passe de saison (90 jours, 50 paliers, XP et plafonds journaliers, rattrapage, réclamations).
- `src/server/services/PurchaseService.lua` : couche Roblox (ProcessReceipt, verrou par joueur, UserOwnsGamePassAsync avec cache).
- `tests/Entitlements.spec.lua`, `tests/Receipt.spec.lua`, `tests/SeasonPass.spec.lua`.
- `docs/monetisation_ethique.md`, `docs/conformite_roblox.md`, ce rapport.

## 2. Comportement

- **Neutralité** : chaque produit est `isPowerNeutral = true`. Un test vérifie que les champs de `grants` appartiennent à une liste blanche (inventaire, sauvegarde de tenues, onglet, bannière, cosmétiques, passe) et qu'aucun champ de puissance n'y figure.
- **Reçus** : `Receipt.process(state, info, seasonId)` renvoie `granted`, `already`, `unknown` ou `retry`. Un PurchaseId déjà vu n'accorde jamais rien. Le service ne répond `PurchaseGranted` qu'après `save`. Toute erreur répond `NotProcessedYet`.
- **Passe** : addXp applique le plafond journalier par source ; claim refuse les paliers non atteints, les doublons et la piste premium sans achat ; la piste premium se réclame rétroactivement.

## 3. Lignes de branchement à faire par l'orchestrateur

**a) `src/server/init.server.lua`**, après les `require` des services, sans effet tant que le catalogue n'a pas de `productId` :

```lua
local PurchaseService = require(script.services.PurchaseService)
```

**b) `src/server/init.server.lua`**, une fois `DataService` initialisé (après le chargement des profils). Le champ `monetisation` est décrit au point c) :

```lua
local Receipt = require(Shared.logic.Receipt)
PurchaseService.start({
	load = function(userId: number)
		local player = Players:GetPlayerByUserId(userId)
		assert(player ~= nil, "joueur absent : reçu gardé pour plus tard")
		local data = DataService.get(player)
		assert(data ~= nil, "profil non chargé")
		return assert(Receipt.deserialize(data.monetisation or ""), "état d'achats illisible")
	end,
	save = function(userId: number, state)
		local player = Players:GetPlayerByUserId(userId)
		assert(player ~= nil, "joueur absent pendant la sauvegarde")
		local data = DataService.get(player)
		assert(data ~= nil, "profil non chargé")
		data.monetisation = Receipt.serialize(state)
		DataService.flush(player) -- voir point 5 : une écriture en mémoire ne suffit pas
	end,
})
```

**c) `src/shared/data/PlayerDefaults.lua`** : ajouter dans la table `PlayerDefaults` la valeur `monetisation = ""`. Une chaîne vide signifie joueur neuf (`Receipt.deserialize("")` rend un état vide).

**d) `src/shared/logic/DataSchema.lua`** : le champ `monetisation` nécessite une migration vers la version 7 (ajout de `monetisation = ""` aux profils existants). Ce fichier n'est pas le mien : l'orchestrateur ou l'agent propriétaire doit la prévoir.

**e) Ordre** : aucune ligne à ajouter dans `RemoteDefinitions.lua` ni `default.project.json` (les modules sont dans des dossiers déjà synchronisés).

## 4. Résultats des commandes

- `lune run tools/lune/run_tests Receipt` : **30 passés, 0 échoué**
- `lune run tools/lune/run_tests SeasonPass` : **46 passés, 0 échoué**
- `lune run tools/lune/run_tests Entitlements` : **26 passés, 0 échoué**
- Total des tests ajoutés : **102**, dont 20+ Receipt, 20+ SeasonPass, 15+ Entitlements, et le test de neutralité.
- `stylua` : formaté, sans changement restant.
- `selene` : 0 erreur, 0 avertissement sur les fichiers finaux.
- `luau-lsp` : 0 erreur sur les modules `src/`. Les avertissements `UnknownGlobal` sur `expect`, `it`, `describe` dans les specs sont identiques à ceux de `tests/Transaction.spec.lua` (convention du dépôt) et ne sont pas corrigés.
- Sourcemap généré dans le scratchpad, `sourcemap.json` non modifié.

## 5. Limites, points fragiles, à valider en Studio

1. **Persistance** : `DataService.flush` n'existe pas encore. Sans écriture durable (ProfileStore `Save`), `PurchaseGranted` peut être renvoyé pour un achat perdu si le serveur tombe. C'est le point le plus important à traiter avant toute vente.
2. **Joueur hors ligne** : le service renvoie `NotProcessedYet` quand le joueur n'est pas sur le serveur. Roblox rejouera le reçu plus tard. À vérifier en Studio sur un vrai achat.
3. **Passe de saison** : l'état `SeasonPass` (XP, paliers réclamés) n'a pas de sérialisation ni de champ de profil. Il faut ajouter `season` au profil, avec `serialize`/`deserialize` à écrire.
4. **Réclamation** : aucune récompense n'est appliquée automatiquement. Le service d'inventaire doit consommer `SeasonPass.claim` (récompense `ecus` ou `cosmetic`) et `Entitlements.grantCosmetic`.
5. **Mémoire bornée** : justifiée uniquement parce que tous les produits sont des drapeaux idempotents. Tout produit consommable devra revoir ce choix.
6. **Valeurs à décider** : prix, durée de saison, XP par palier, plafonds, date de début (`startUnix`, 1er janvier 2027 UTC), rattrapage de 50 % sur 14 jours. Tout est dans `MonetisationData.lua`.
7. **Identifiants** : tous les `productId` sont `nil`. Les tests installent des identifiants fictifs et les restaurent.
8. **Conformité** : `docs/conformite_roblox.md` ne cite aucune règle exacte. Chaque point est à vérifier sur la documentation officielle Roblox avant publication.
9. **Non testé** : `PurchaseService` (dépend de MarketplaceService et des services Roblox) n'est pas couvert par Lune. Il n'a été vérifié que par luau-lsp et par relecture.
