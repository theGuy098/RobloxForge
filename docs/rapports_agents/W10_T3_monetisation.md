# W10_T3_monetisation : branchement de PurchaseService au profil et à la persistance (sans produit réel)

## 1. Fichiers

**Créés**
- `src/shared/logic/PurchaseFlow.lua` : décision pure d'un reçu (réponse Roblox, sauvegarde confirmée).
- `tests/PurchaseFlow.spec.lua` : 16 tests.
- `docs/monetisation_integration.md` : contrat, champs du profil, branchement, manques.
- `docs/rapports_agents/W10_T3_monetisation.md` : ce rapport.

**Modifiés**
- `src/server/services/PurchaseService.lua` : `handleReceipt` délègue la décision à `PurchaseFlow.run`. Contrat
  de `deps` changé : `load` peut rendre `nil`, `save` rend un booléen confirmé.
- `src/shared/logic/SeasonPass.lua` : ajout de `SeasonPass.serialize`, `SeasonPass.deserialize` et du type
  `SavedSeason`. Aucune fonction existante modifiée.
- `tests/SeasonPass.spec.lua` : ajout d'un bloc `sérialisation` (16 tests). Les 46 tests existants sont intacts.

**Non modifiés** : `Receipt.lua` et son test (rien d'indispensable à changer), `Entitlements.lua`,
`MonetisationData.lua`, `DataService.lua`, `init.server.lua`, `ServerConfig.lua`, `DataSchema.lua`.

## 2. Comportement

- **Décision (`PurchaseFlow.run`)** :
  - profil non chargé (`nil`) : `notYet`, sans lecture ni écriture ;
  - reçu déjà traité : `granted`, sans re-don ni sauvegarde ;
  - reçu accordé : `save` est appelé, et `granted` n'est renvoyé que si `save` renvoie exactement `true` ;
  - erreur de `save` (interceptée par pcall) ou retour non `true` : `notYet` ;
  - reçu inconnu, produit sans `productId`, passe de jeu, saison absente : `notYet`, `save` jamais appelé.
- **Service** : `PurchaseGranted` seulement si `granted`. Sinon `NotProcessedYet` et un `warn` avec la raison
  (sans identifiant de joueur).
- **Passe de saison** : `serialize` rend une table à clés textuelles (conforme à `DataSchema.season`). `deserialize`
  renvoie `nil` pour toute valeur mal formée : identifiant de saison, XP ou jour hors bornes, compteur journalier
  au-delà du plafond, clé de palier non canonique (`"05"`, `"5.0"`), valeur non `true`. Une source ou un palier
  retiré du catalogue est écarté sans erreur.

## 3. Lignes de branchement à faire par l'orchestrateur

Détail complet dans `docs/monetisation_integration.md`, sections 4 et 5.

**a) `src/shared/data/ServerConfig.lua`**, table `features`, ajouter (à `false`) :

```lua
monetisation = false, -- achats : à activer seulement après renseignement des productId et DataService.flush
```

**b) `src/server/init.server.lua`**, avec les autres `require` :

```lua
local PurchaseService = require(script.services.PurchaseService)
local Receipt = require(Shared.logic.Receipt)
```

`DataService` doit aussi être requis (`require(...persistence.DataService)`, chemin à vérifier dans ce fichier).

**c) `src/server/init.server.lua`**, après le chargement des profils. Ce n'est PAS `startFeature` (qui n'appelle
pas `start` avec `deps`). Le bloc complet est dans `docs/monetisation_integration.md`, section 4 c) :

```lua
if ServerConfig.features.monetisation then
	local ok, err = pcall(function()
		PurchaseService.start({ load = ..., save = ... }) -- fonctions complètes : voir docs/monetisation_integration.md
	end)
	if not ok then
		warn("[RobloxForge] PurchaseService : " .. tostring(err))
	end
end
```

Points non négociables dans `save` : écrire `data.monetisation`, appeler la sauvegarde durable, et **annuler**
l'écriture (`data.monetisation = previous`) si la confirmation échoue.

**d) Passe de saison** : lecture `SeasonPass.deserialize(data.season)` (si `nil`, ne pas écraser) et écriture
`data.season = SeasonPass.serialize(state)`. Aucun service ne le fait encore dans ce lot.

**e) Passes de jeu** : appeler `PurchaseService.syncGamePasses(userId, state)` à la connexion, et sauvegarder
seulement si l'objet renvoyé n'est pas celui d'origine.

## 4. Champs du profil

| Champ | Lu | Écrit | Remarque |
|---|---|---|---|
| `monetisation` | `Receipt.deserialize` (par `load`) | `Receipt.serialize` (par `save`) | déjà présent dans `DataSchema` v7, `""` par défaut |
| `season` | `SeasonPass.deserialize` (à brancher) | `SeasonPass.serialize` (à brancher) | déjà présent dans `DataSchema` v7 ; `PlayerDefaults` ne contient ni l'un ni l'autre, les valeurs viennent du schéma |

Aucun autre champ n'est lu ou écrit.

## 5. Résultats des commandes

- `lune run tools/lune/run_tests PurchaseFlow` : **16 passés, 0 échoué** (nouveau)
- `lune run tools/lune/run_tests SeasonPass` : **62 passés, 0 échoué** (46 existants + 16 nouveaux)
- `lune run tools/lune/run_tests Receipt` : **30 passés, 0 échoué** (inchangé)
- `lune run tools/lune/run_tests Entitlements` : **26 passés, 0 échoué** (inchangé)
- `stylua` : formaté sur les 5 fichiers touchés.
- `selene` : 0 erreur, 0 avertissement sur les 5 fichiers.
- `luau-lsp analyze` : 0 erreur sur `SeasonPass.lua`, `PurchaseFlow.lua` et `PurchaseService.lua`. Sourcemap généré
  dans `/tmp/claude-0/s/968063736133/scratchpad/sourcemap_w10.json` ; `sourcemap.json` du dépôt non modifié.

## 6. Limites, points fragiles, à valider en Studio

1. **`DataService.flush` n'existe pas.** C'est le manque bloquant. `save` ne peut donc rien confirmer : aucun reçu
   n'est accordé tant que `flush` n'est pas écrit. C'est le comportement voulu. Le fichier `DataService.lua` n'est
   pas dans mon périmètre.
2. **Retour arrière de `save`** : la correction repose sur le code du branchement (annuler `data.monetisation`).
   `PurchaseService` ne peut pas le vérifier. À tester en Studio : une sauvegarde en échec, puis un rejeu.
3. **`PurchaseService` n'est pas testé par Lune** : il dépend de `MarketplaceService`, `game` et `task`. Il n'est
   vérifié que par luau-lsp et par relecture.
4. **Horloge** : `ownsGamePass` utilise encore `os.time()` directement, et non `deps.now`. Injecter l'horloge
   demanderait de changer la signature de `syncGamePasses`. Pas fait, car `syncGamePasses` n'est appelé nulle part.
5. **Joueur hors serveur** : `load` rend `nil`, donc `notYet`. Roblox rejouera le reçu. À vérifier en Studio.
6. **Mémoire bornée** : 200 PurchaseId. Justifié seulement parce que tous les produits sont des drapeaux idempotents
   (voir l'en-tête de `Receipt.lua`).
7. **Passe de saison non branchée** : aucun service n'appelle `addXp`, `claim` ni les récompenses. Les écus et
   cosmétiques ne sont pas appliqués.
8. **Aucun produit réel** : tous les `productId` sont `nil` dans `MonetisationData.lua`. Les tests installent des
   identifiants fictifs et les restaurent.
9. **Aucun avantage « payer pour gagner »** : rien dans ce lot ne touche aux statistiques de combat. Les produits
   restent `isPowerNeutral = true`, comme dans `docs/monetisation_ethique.md`.
