# Rapport W3_T1_monstres_modeles : chargeur des modèles 3D de monstres (suggestion n° 88)

## 1. Fichiers créés (tous nouveaux, aucun fichier existant modifié)

- `tools/monstres/gen_model_ids.py`
- `src/shared/data/MonsterModelIds.lua` (généré par le script, puis formaté stylua)
- `src/shared/logic/MonsterModelLoader.lua`
- `tests/MonsterModelLoader.spec.lua`
- `src/server/services/MonsterModelService.lua`
- `docs/monstres_modeles.md`
- `docs/rapports_agents/W3_T1_monstres_modeles.md` (ce fichier)

Écart mineur avec 00_COMMUN : la commande `rojo sourcemap` a été écrite dans le scratchpad, pas dans le
`sourcemap.json` suivi à la racine (fichier hors de ma liste). Rien d'autre n'a été touché.

## 2. Comportement

- Les 9 GLB de zone (`art/export/monstres_model_ids.json`) couvrent les 297 monstres du manifeste
  `art/export/monstres.json`, de l'en-tête JSON des GLB et de `Bestiary.lua`. Cohérence vérifiée : aucun manquant,
  aucun nœud en trop.
- Les identifiants de zone sont les noms de région (`rives`, `champs_de_sel`…).
- Le générateur refuse d'écrire si un asset est mal formé, si un monstre du manifeste manque dans son GLB, ou si une zone n'a pas de GLB.
- `MonsterModelLoader` (pur) : `zones`, `assetFor`, `expectedNames`, `zoneOf`, `findMonsterNode`, `plan`, `validate`.
  Détails et contrats dans `docs/monstres_modeles.md`, section 2.
- `MonsterModelService` : charge les zones avec `InsertService:LoadAsset`, 3 tentatives au total, 3 chargements
  en parallèle au plus. Détruit les `Script` et `LocalScript`. Range chaque modèle dans
  `ReplicatedStorage.MonsterModels.<zoneId>`. `MonsterVisuals` n'est pas touché. Expose `start()` et `isReady(zoneId)`.

## 3. Lignes de branchement à faire par l'orchestrateur

1. `src/server/init.server.lua`, après `local ArmorModelService = require(script.services.ArmorModelService)` :
   `local MonsterModelService = require(script.services.MonsterModelService)`
2. `src/server/init.server.lua`, après `ArmorModelService.start()` :
   `MonsterModelService.start()`
3. `src/client/controllers/MonsterVisuals.lua` : ajouter `local MonsterModelLoader = require(Shared.logic.MonsterModelLoader)`
   en tête. Dans `create(anchor)`, avant `local entry = Species[source]`, ajouter un repli sur le modèle de zone
   (code complet dans `docs/monstres_modeles.md`, section 4). Le client doit lire `ReplicatedStorage.MonsterModels`
   paresseusement, car le serveur le remplit après le démarrage.

## 4. Résultats des commandes

- `lune run tools/lune/run_tests MonsterModelLoader` : 25 passés, 0 échoué.
- `stylua --check` sur mes 4 fichiers Lua : OK.
- `selene` sur mes fichiers Lua : 0 erreur, 0 avertissement.
- `luau-lsp analyze` sur les 3 fichiers `.lua` de production : aucune erreur. Deux erreurs de typage ont été
  corrigées pendant la mise au point (table hétérogène dans `validate`, repli `or {}` dans le service).
- `tools/monstres/gen_model_ids.py` : 9 zones et 297 monstres écrits, sans avertissement.

## 5. Limites, points fragiles, à valider en Studio

- Rien n'a été testé en Studio. À valider : le chargement réel par `InsertService:LoadAsset` (les assets doivent
  appartenir au créateur du jeu ou être publics) ; le nom des nœuds `Monstre_<id>` après import, car Roblox peut
  les renommer, les fusionner ou les encapsuler ; l'échelle et l'orientation.
- Tant que le branchement 3 n'est pas fait, le chargement n'a aucun effet visible.
- Quadrupèdes : `art/export/rigs/quadrupedes.glb` (60 Mo, refusé par l'API) contient les versions articulées de
  85 espèces. Les 85 sont déjà dans les GLB de zone, mais sans articulation. Onze sont déjà découpées
  (`art/export/monstres_quadrupedes/`). Les 74 autres sont listées dans `docs/monstres_modeles.md`, section 3.
- Les monstres chargés par zone sont statiques : la pose et l'animation (`shared/logic/monstres/Poses`) ne
  fonctionnent que sur les gabarits de `MonsterVisuals`.
- `tools/studio/galerie_monstres.luau` ne vérifie que `MonsterVisuals` : à étendre pour `MonsterModels`.
- `findMonsterNode` ne traite que les noms exacts après normalisation (casse, espaces, « .001 », « _1 »). Un renommage
  plus profond par Roblox ne serait pas reconnu : le service le journalise alors comme monstre absent.
