# Rapport W16_T4_modeles_monstres : chargement paresseux des modèles de monstres

## 1. Fichiers

Créés :
- `src/shared/logic/ModelLoadPlan.lua` (pur, décision de chargement et de déchargement)
- `tests/ModelLoadPlan.spec.lua` (31 tests)
- `tests/MonsterModelLoaderDemande.spec.lua` (12 tests)
- `docs/modeles_monstres_integration.md`
- `docs/rapports_agents/W16_T4_modeles_monstres.md` (ce fichier)

Modifiés :
- `src/server/services/MonsterModelService.lua` : réécrit en chargement à la demande (même `start()` et `isReady(zoneId)`, nouveau `definirActivite`, `cloneFor`)
- `src/shared/logic/MonsterModelLoader.lua` : ajouts `cleZone`, `cleFichier`, `demandes`, type `Demande`. Fonctions existantes inchangées.

Non modifiés : `tests/MonsterModelLoader.spec.lua` et `tests/MonsterModelQuadrupedes.spec.lua` (toujours verts, 25 et 16 tests).

## 2. Comportement

- **Plan** (`ModelLoadPlan.decide`) : classement par nombre de joueurs, puis modèle déjà chargé, puis LRU. Budget de 2 modèles, 30 Mo au total, 12 Mo par modèle. Anti-pompage : 120 s avant de recharger un modèle déchargé ou en échec. Budget ou horloge invalides : repli sûr, rien ne se charge.
- **Demandes** (`MonsterModelLoader.demandes`) : une zone demande son GLB ; un quadrupède demande le fichier découpé qui le contient (un seul chargement pour toutes ses espèces) ; les autres espèces demandent le GLB de leur zone.
- **Service** : planification toutes les 5 s. Chargement via `InsertService:LoadAsset` sous `pcall`, dans une tâche séparée, avec un délai de 20 s ; un chargement en retard est abandonné et détruit à son arrivée. Scripts retirés. Échec = `warn` et clé en délai, sans erreur visible.
- **Stratégie réseau** : les modèles sont rangés dans `ServerStorage.MonsterModelsCache` (jamais répliqué). `cloneFor(monstreId)` clone côté serveur le seul nœud demandé. Seul ce clone est répliqué, avec le monstre qui le porte. Sans modèle (`nil`), le monstre garde son apparence procédurale.
- **Non démarré** : le service ne se lance que via le drapeau `monsterModels`, absent de `ServerConfig` aujourd'hui.

## 3. Lignes de branchement à faire par l'orchestrateur

A. `src/shared/data/ServerConfig.lua`, dans `features`, après `lootTuning = false,` :
```lua
		-- Modèles 3D de monstres chargés à la demande (ModelLoadPlan). Désactivé tant que non validé en Studio.
		monsterModels = false,
```

B. `tests/FeatureFlags.spec.lua` : ajouter `"monsterModels",` dans `RISKY_FLAGS` (après `"lootTuning",`, vers la ligne 29) **et** dans `EXPECTED_FLAGS` (après `"lootTuning",`, vers la ligne 62). Sans cela, le test de drapeaux échoue dès la ligne A.

C. `src/server/init.server.lua`, dans le bloc des `startFeature`, par exemple après la dernière ligne `startFeature(...)` :
```lua
startFeature("monsterModels", "MonsterModelService", function()
	return require(script.services.MonsterModelService)
end)
```

D. Consommateurs (hors périmètre de cette tâche, sans effet tant que le drapeau est à `false`) : appeler `MonsterModelService.definirActivite({ zones = ..., especes = ... })` périodiquement depuis le code qui connaît les positions, et appeler `MonsterModelService.cloneFor(monstreId)` à l'apparition d'un monstre (repli procédural si `nil`).

## 4. Résultats des commandes

- `lune run tools/lune/run_tests MonsterModel` : MonsterModelLoader 25 passés, MonsterModelLoaderDemande 12 passés, MonsterModelQuadrupedes 16 passés. Total 53 passés, 0 échoué.
- `lune run tools/lune/run_tests ModelLoadPlan` : 31 passés, 0 échoué.
- `stylua --check` : OK sur les 5 fichiers Lua créés ou modifiés.
- `selene` : 0 erreur, 0 avertissement.
- `luau-lsp analyze` (ModelLoadPlan, MonsterModelLoader, MonsterModelService) : 0 erreur. Le sourcemap a été écrit dans le scratchpad (`/tmp/claude-0/s/968063736133/scratchpad/sourcemap.json`), pour ne pas toucher `sourcemap.json` suivi.

## 5. Limites, points fragiles, à valider en Studio

- Rien n'est testé en Studio. À valider : `InsertService:LoadAsset` sur les GLB de zone et les fichiers découpés (droits, assets publics) ; le nom des nœuds après import.
- `cloneFor` cherche un quadrupède par nom exact. Un nœud renommé par Roblox (encapsulation, suffixe) n'est pas trouvé, et le monstre reste procédural. Les zones passent par `findMonsterNode`, qui tolère `.001` et `_1`.
- Tailles : 10 Mo (zone) et 7 Mo (fichier) sont des estimations ; le budget de 30 Mo et les délais (20 s, 5 s, 120 s) sont à régler sur mobile.
- Une fois le drapeau activé, rien ne se charge sans appel à `definirActivite` : le branchement D est indispensable pour que le service serve à quelque chose.
- Les modèles chargés sont statiques : la pose de `shared/logic/monstres/Poses` ne s'applique qu'aux gabarits de `MonsterVisuals`.
- Le délai de chargement est géré côté Luau, mais `InsertService` ne peut pas être annulé : un appel en retard continue en arrière-plan jusqu'à son retour, puis son résultat est détruit.
