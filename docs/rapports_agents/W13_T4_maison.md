# Rapport W13_T4_maison : maison et coffre (profil v8), serveur de maison, drapeau désactivé

## 1) Fichiers

Créés :
- `src/shared/logic/HouseFlow.lua` : actions pures (poser, retirer, déplacer, ranger, sortir).
- `src/shared/data/remotes/House.lua` : quatre remotes client vers serveur et `HouseState` (serveur vers client).
- `src/server/services/HouseService.lua` : remotes serveur, relecture du profil, écriture seulement en cas de succès.
- `src/client/controllers/HouseController.lua` : contrôleur client sans interface.
- `tests/HouseFlow.spec.lua` : 22 tests.
- `tests/DataExtensionHouse.spec.lua` : 26 tests (migration v7 vers v8, profil vide, bornes, réparation).
- `docs/maison_integration.md` : fonctionnement, remotes, règles serveur, ce qui reste à faire.
- `docs/rapports_agents/W13_T4_maison.md` : ce rapport.

Modifiés :
- `src/shared/logic/DataSchema.lua` : `CURRENT_VERSION` passe de 7 à 8 ; champs `house` et `storage` ;
  `houseDefaults()` (source unique, utilisée par `default` et la migration 8) ; migration `[8]` qui n'ajoute que les
  champs absents ; `LIMITS.houseText` (2048) et `LIMITS.storageEntries` (200) ; validation `invalid house` et
  `invalid storage` ; exports `DataSchema.houseDefaults` et `DataSchema.isHouse`.
- `src/shared/logic/DataHealth.lua` : `checkHouse` (non réparable) et `checkStorage` (quantité finie bornée,
  NaN ou infinie signalée, plus de 200 entrées signalées sans troncature).
- `tests/DataSchema.spec.lua` : assertions de version et d'étapes portées à 8 (migration v1 et v5 seules).
- `docs/profil_joueur.md` : version 8, ligne de migration 7 vers 8, section « Champs de la version 8 », réparation,
  liste des tests.

Non modifiés, volontairement : `src/shared/data/PlayerDefaults.lua` (les défauts v8 vivent dans `DataSchema`),
`tests/DataHealth.spec.lua` (les tests de réparation de maison sont dans `DataExtensionHouse.spec.lua`),
`src/shared/logic/HousePlan.lua`, `Storage.lua`, `HouseData.lua` (lus et réutilisés seulement).

## 2) Résumé du comportement

- **Profil v8** : `house` (texte `HousePlan.encode`, `"1"` = maison vide au niveau de base) et `storage`
  (quantité par objet, au plus 200 entrées). La migration 7 vers 8 n'ajoute que les champs absents.
  `"1"` est vérifié égal à `HousePlan.encode(HousePlan.empty(1))` par un test.
- **HouseFlow** (pur) : un portefeuille `{ layout, ecus, materials, storage }` entre, un nouveau sort, ou un refus
  avec sa raison. Le coût d'un meuble (écus et matériaux du sac) est débité par `Transaction` ; le plan est vérifié
  par `HousePlan.place` ; les deux conditions sont vérifiées avant toute écriture. Les transferts sac/coffre passent
  par `Storage` (capacité en emplacements, pile de 99) puis `Transaction.conserved`. Retirer un meuble ne rembourse
  rien ; déplacer ne coûte rien.
- **HouseService** (serveur) : relit `house` avec `HousePlan.decode`, applique `HouseFlow`, et écrit dans le profil
  seulement si l'action réussit. Pousse `HouseState` (`house`, `storage`, `error`) après chaque action.
- **Réparation** : `house` illisible est signalé et laissé tel quel (`validate` refuse le profil), pour ne pas
  perdre de meubles payés. Une quantité de coffre finie est ramenée dans les bornes (arrondi vers le bas, négatif
  à 0). NaN, infini, clé trop longue ou plus de 200 entrées sont signalés sans réparation.

## 3) Lignes de branchement (à faire par l'orchestrateur)

Aucune de ces lignes n'a été écrite : elles touchent des fichiers interdits. Le drapeau reste à `false`.

1. `src/shared/data/RemoteDefinitionsExtra.lua` : dans la table `builders`, après la ligne
   `require("./remotes/Dialogue") :: any,`, ajouter : `	require("./remotes/House") :: any,`
2. `src/shared/data/ServerConfig.lua` : dans `features`, ajouter une ligne :
   `house = false, -- maison personnelle et coffre : à valider en Studio`
3. `src/server/init.server.lua` : après le bloc `startFeature("bossTelegraph", "BossPhaseService", ...)`, ajouter :
   ```lua
   startFeature("house", "HouseService", function()
   	return require(script.services.HouseService)
   end)
   ```
4. `src/server/init.server.lua` : après la ligne `ChestService.pushInitial(player)` (vers la ligne 185), ajouter :
   ```lua
   if ServerConfig.features.house then
   	pcall(function()
   		require(script.services.HouseService).pushInitial(player)
   	end)
   end
   ```
5. `src/client/init.client.lua` : après la ligne
   `local ChestController = require(script.controllers.ChestController)` (vers la ligne 33), ajouter
   `local HouseController = require(script.controllers.HouseController)`, puis après la ligne `ChestController.start()`
   (vers la ligne 115) ajouter `HouseController.start()`.
6. `tools/lune/check_flags.luau` : dans la table `RISQUES`, ajouter `house = true,`.
7. `tests/FeatureFlags.spec.lua` : ajouter `"house"` à `RISKY_FLAGS` et à `EXPECTED_FLAGS`. Sans cela, ce test
   échoue dès que la ligne 2 est ajoutée (liste exhaustive).
8. `tests/ExtraRemotes.spec.lua` : ajouter `"House"` à `BUILDER_NAMES`, à la fin de la liste, après `"Dialogue"`.
   Sans cela, la vérification de cohérence des remotes n'inclut pas le nouveau builder.
9. **Obligatoire, fichier non possédé : `tests/DataExtension.spec.lua`** (2 échecs actuellement, voir section 4).
   Lignes à changer : `171` `expect(#steps).to.equal(1)` devient `2`, et l'étape `v7->v8` s'ajoute après `v6->v7`
   (`expect(steps[2]).to.equal("v7->v8")`) ; `176` `expect(result.schemaVersion).to.equal(7)` devient `8` ;
   `184` `expect(#steps).to.equal(7 - version)` devient `8 - version` ; `185` `"v6->v7"` devient `"v7->v8"` ;
   `186` `expect(result.schemaVersion).to.equal(7)` devient `8`.

Point bloquant à corriger avant d'activer le drapeau, dans un fichier non possédé :

10. `src/shared/logic/Storage.lua`, ligne 9 : `local Transaction = require("./Transaction")` ne fonctionne pas dans
    Roblox (le chemin relatif n'existe que sous Lune). Remplacer par :
    `local Transaction = if script ~= nil then require(script.Parent.Transaction) else (require :: any)("./Transaction")`
    Ce même problème existe dans `src/shared/data/combat/FxData.lua` (hors de cette tâche).

## 4) Résultats des commandes

Depuis `/home/user/RobloxForge`, avec `PATH=$PATH:~/bin` :

- `lune run tools/lune/run_tests HouseFlow` : **22 passés, 0 échoué** (nouveau).
- `lune run tools/lune/run_tests DataExtensionHouse` : **26 passés, 0 échoué** (nouveau).
- `lune run tools/lune/run_tests DataSchema` : **19 passés, 0 échoué**.
- `lune run tools/lune/run_tests DataHealth` : **23 passés, 0 échoué** (inchangé).
- `lune run tools/lune/run_tests DataExtension` : **37 passés, 2 échoués**. Les deux échecs viennent de l'assertion
  de version 7 dans `tests/DataExtension.spec.lua` (voir ligne 9 de la section 3), qui n'est pas dans ma liste.
  Ce n'est pas une régression du code : ces assertions doivent passer à la version 8.
- Voisins vérifiés verts : `HousePlan` 37, `Storage` 20, `ArmorEquip` 3, `IntegrationProgression` 21,
  `MarketLedger` 6, `Npc` 32 (+ NpcComposer 7, NpcLook 8, NpcSchedule 24), `RemoteGuard` 12, `RemotesAudit` 15,
  `ExtraRemotes` 19.
- `stylua` : fichiers formatés (les 9 fichiers possédés).
- `selene` : **0 erreur, 0 avertissement** sur les fichiers possédés.
- `luau-lsp analyze` : aucune erreur dans les fichiers de logique et de service. Les specs signalent `UnknownGlobal`
  pour `describe`, `it` et `expect`, comme les specs existants (convention du dépôt).
- `rojo sourcemap default.project.json -o sourcemap.json` : exécuté.

## 5) Limites, points fragiles, à valider en Studio

- **Rien n'a été testé en Studio.** Les tests tournent sous Lune. Points à valider : réception de `HouseState`,
  rejet des remotes invalides, poussée à la connexion, et migration d'un vrai profil v7 dans le DataStore.
- **Décision produit à valider** : un plan de maison illisible ou un coffre avec une quantité impossible bloque
  la connexion du joueur (`dataInvalid`, sans écriture), au lieu d'être remis à vide. Remettre à vide ferait
  perdre des meubles payés, et une quantité devinée pourrait créer des objets.
- **Pas de contrôle d'accès** : aucun `HouseEnter`, aucune propriété de maison, aucune distance au plan vérifiée.
  Seul le plan lui-même est contrôlé. Ces règles relèvent d'un chantier suivant.
- **Sac et coffre** : seul `materials` (le sac) est rangeable. Les objets uniques (`items`) et les consommables ne
  peuvent pas aller au coffre. Une décision de conception est à prendre si ce n'est pas le comportement voulu.
- **Pas de remboursement** au retrait d'un meuble : décision de conception à confirmer.
- **Coûts** : ceux de `HouseData.items` sont provisoires (voir `docs/maison_atelier_poi.md`, section 9).
- **Inventaire** : il n'existe pas d'API d'inventaire dédiée dans le dépôt pour les matériaux. `HouseService` lit
  et écrit directement `data.materials`, comme `LootService`. Si une API apparaît, la brancher ici.
- **`Storage.lua`** : `require("./Transaction")` casse le chargement dans Studio (voir section 3, point 10).
  Tant qu'il n'est pas corrigé, le drapeau `house` ne doit pas être activé.
- **Tests de réparation** : ceux de `DataHealth` pour la maison sont dans `DataExtensionHouse.spec.lua`, pas dans
  `DataHealth.spec.lua`. Les deux suites sont vertes.
