# Intégration de la monétisation (PurchaseService, profil, passe de saison)

> Statut : **branché dans les modules, désactivé**. Aucun produit n'est vendable : tous les `productId` de
> `src/shared/data/MonetisationData.lua` sont vides, et le drapeau `features.monetisation` (à ajouter, voir
> plus bas) reste à `false`. Rien n'est vendu tant que le créateur n'a pas renseigné ses identifiants.

## 1. Règle d'or

`PurchaseGranted` n'est renvoyé à Roblox que si **le don est inscrit ET la sauvegarde confirmée durable**.
Dans tous les autres cas, `NotProcessedYet` : Roblox rejoue le reçu plus tard, sans jamais accorder deux fois.

Cette règle est portée par `src/shared/logic/PurchaseFlow.lua` (logique pure, testée sous Lune). Le service
`src/server/services/PurchaseService.lua` ne fait que la couche Roblox : verrou par joueur, cache des passes
de jeu, et appel de `MarketplaceService.ProcessReceipt`.

## 2. Contrat de `PurchaseService.start(deps)`

```lua
deps = {
	load = (userId: number) -> Receipt.State?, -- nil si le profil n'est pas chargé sur ce serveur
	save = (userId: number, state: Receipt.State) -> boolean, -- true SEULEMENT si la sauvegarde est confirmée
	now = (() -> number)?, -- horloge, os.time() par défaut
}
```

- `load` renvoie `nil` (et non une erreur) si le joueur n'est pas sur ce serveur : le reçu reste en attente.
- `save` doit annuler sa propre écriture en mémoire si la confirmation échoue (voir section 4). Sinon, un rejeu
  du même reçu trouverait l'achat « déjà traité » et répondrait « livré » pour un achat perdu.
- `start` ne peut être appelé qu'une fois : Roblox n'accepte qu'un seul gestionnaire `ProcessReceipt`.

## 3. Champs du profil

Les deux champs existent déjà dans `src/shared/logic/DataSchema.lua` (version 7). Aucun changement de
`PlayerDefaults` n'est nécessaire.

| Champ | Lu par | Écrit par | Format |
|---|---|---|---|
| `monetisation` | `PurchaseService` via `Receipt.deserialize` | `PurchaseService` via `Receipt.serialize`, dans `save` | chaîne `p=<PurchaseId,...>\|v1;o=...;s=...;c=...` ; `""` = joueur neuf |
| `season` | (aucun service branché dans ce lot) | (aucun service branché dans ce lot) | table `{ seasonId, xp, day, dayXp, claimedFree, claimedPremium }` |

Le champ `season` est prêt à être utilisé :

- lecture : `local state = SeasonPass.deserialize(data.season)`. Si le résultat est `nil`, la sauvegarde est
  corrompue : **ne jamais la remplacer par `SeasonPass.empty()`**, ce qui effacerait des paliers réclamés.
  Il faut refuser ou signaler le profil, comme pour les autres champs invalides.
- écriture : `data.season = SeasonPass.serialize(state)`.
- les paliers réclamés sont indexés par texte (`"5"`), conformément à `DataSchema`.

`PurchaseService` ne touche pas à `season`, sauf pour lire le numéro de saison en cours.

## 4. Branchement dans `src/server/init.server.lua` (à faire par l'orchestrateur)

**a) Drapeau de service** dans `src/shared/data/ServerConfig.lua`, table `features` :

```lua
monetisation = false, -- achats : à activer seulement après renseignement des productId et DataService.flush
```

**b) `require`** avec les autres services :

```lua
local PurchaseService = require(script.services.PurchaseService)
```

**c) Démarrage**, une fois les profils chargés, protégé et derrière le drapeau. Ce n'est PAS `startFeature` :
ce helper appelle `start()` sans paramètre, or `PurchaseService.start` exige `deps`.

```lua
if ServerConfig.features.monetisation then
	local ok, err = pcall(function()
		PurchaseService.start({
			load = function(userId: number)
				local player = Players:GetPlayerByUserId(userId)
				local data = if player ~= nil then DataService.get(player) else nil
				if data == nil then
					return nil -- profil non chargé : notYet, Roblox rejouera le reçu
				end
				return Receipt.deserialize(data.monetisation) -- nil si illisible : notYet
			end,
			save = function(userId: number, state): boolean
				local player = Players:GetPlayerByUserId(userId)
				local data = if player ~= nil then DataService.get(player) else nil
				if data == nil then
					return false
				end
				local previous = data.monetisation
				data.monetisation = Receipt.serialize(state)
				-- DataService.flush n'existe pas encore (voir section 5). Sans lui, aucune vente n'est possible.
				local flushOk, confirmed = pcall(DataService.flush, player)
				if flushOk and confirmed == true then
					return true
				end
				data.monetisation = previous -- annule l'écriture en mémoire : un rejeu doit pouvoir réussir
				return false
			end,
		})
	end)
	if not ok then
		warn("[RobloxForge] PurchaseService : " .. tostring(err))
	end
end
```

`Receipt` (`require(Shared.logic.Receipt)`) et `DataService` (`require(...persistence.DataService)`, chemin à
vérifier dans `init.server.lua`) doivent être requis en haut du fichier.

**d) Passes de jeu** : `PurchaseService.syncGamePasses(userId, state)` rend un nouvel état (ou le même objet si
rien ne change). À appeler à la connexion du joueur, puis à sauvegarder uniquement si l'objet a changé. Ce
n'est pas branché dans ce lot.

## 5. Manques à traiter avant toute vente

1. **`DataService.flush(player)` n'existe pas.** Il doit enregistrer le profil de façon durable (sauvegarde
   ProfileStore confirmée) et renvoyer `true` seulement si l'écriture est confirmée. Le fichier
   `src/server/persistence/DataService.lua` n'a pas été modifié : il n'appartient pas à cette tâche.
   Tant qu'il manque, `save` renvoie `false` et aucun reçu n'est accordé : c'est voulu.
2. **Branchement de `init.server.lua` et de `ServerConfig.features.monetisation`** : lignes données ci-dessus.
3. **Service de passe de saison** : rien ne consomme encore `SeasonPass.addXp` ni `SeasonPass.claim`, et la
   récompense n'est appliquée à aucun inventaire. Le service d'inventaire doit appeler
   `Entitlements.grantCosmetic` pour les cosmétiques et créditer les écus.
4. **Identifiants produits** : `productId` vide dans `MonetisationData.lua`. Les créer sur le Creator Hub, puis
   les renseigner. Ne jamais les inventer.
5. **Date de début de saison** : `MonetisationData.season.startUnix` est une valeur à décider. Tant qu'elle n'est
   pas validée, aucun passe ne peut être vendu.

## 6. À valider en Studio (non testable sous Lune)

- Un achat réel déclenche `ProcessReceipt`, et le reçu est accordé une seule fois, y compris après un rejeu.
- Un achat fait pendant que le joueur est hors du serveur reste en attente, puis est accordé à sa reconnexion.
- Le `PlayerId` du reçu correspond bien à un `Player` du serveur courant.
- `UserOwnsGamePassAsync` renvoie bien un booléen ; l'erreur réseau reste traitée comme « inconnu » (`nil`).

## 7. Garanties de test

- `tests/PurchaseFlow.spec.lua` : décision pure, dont sauvegarde confirmée, non confirmée, en erreur, rejeu, produit non
  configuré et passe de saison.
- `tests/SeasonPass.spec.lua` : sérialisation de la passe (aller-retour, bornes, clés canoniques, plafonds).
- `tests/Receipt.spec.lua` et `tests/Entitlements.spec.lua` : inchangés, toujours verts.
- `PurchaseService` lui-même n'est couvert ni par Lune ni par Studio dans ce lot : il dépend de
  `MarketplaceService` et de `game`.
