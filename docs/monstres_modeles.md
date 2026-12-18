# Modèles 3D des monstres : chargement par zone

Suggestion n° 88 (`docs/suggestions_version_finale.md`). Chargeur calqué sur celui des armures
(`docs/armures_meshpart.md`, section 9). Rien de cela n'a été vérifié dans Studio : tout ce qui suit est
testé en Lune (données réelles et cas limites), mais le chargement réel par `InsertService` reste à valider en jeu.

## 1. État des données

Neuf GLB de zone ont été envoyés sur Roblox (`art/export/monstres_model_ids.json`). Chacun contient
un nœud racine `Monstre_<id>` par monstre, avec ses pièces (`Monstre_<id>_corps`, `_detail`, `_sombre`…).

| Zone (région) | Monstres | Niveau minimal du Bestiaire |
|---|---|---|
| rives | 33 | 1 |
| champs_de_sel | 31 | 21 |
| sylve_grise | 32 | 40 |
| brume_noire | 33 | 60 |
| col_noir | 34 | 80 |
| sablerune | 33 | 105 |
| couronne_blanche | 33 | 130 |
| cendres_vives | 34 | 150 |
| antique_couronne | 34 | 170 |

Total : 297 monstres. Les trois sources concordent exactement : manifeste `art/export/monstres.json`,
en-têtes JSON des GLB (lus par le générateur) et identifiants de `src/shared/data/Bestiary.lua`
(297 espèces et boss, chacun dans la région de sa zone). Aucun monstre manquant, aucun nœud en trop.

Les identifiants de zone sont les noms de région (« rives », « champs_de_sel »…), pas les `zone_rives` du Bestiaire.

## 2. Fichiers

- `tools/monstres/gen_model_ids.py` : lit les assets, le manifeste et l'en-tête de chaque GLB, et écrit
  `src/shared/data/MonsterModelIds.lua`. Il refuse d'écrire si un asset est mal formé, si un monstre du
  manifeste n'est pas dans son GLB, ou si une zone n'a pas de GLB. Un nœud `Monstre_` absent du manifeste
  n'arrête pas la génération : il est signalé en avertissement.
  Relancer après tout changement de `art/export/monstres_model_ids.json` ou `monstres.json`.
  Le fichier généré n'est pas à éditer à la main.
- `src/shared/logic/MonsterModelLoader.lua` (pur) :
  - `zones()`, `assetFor(zoneId)`, `expectedNames(zoneId)` ;
  - `zoneOf(monsterId)` : zone d'un monstre du Bestiaire ;
  - `findMonsterNode(zoneId, monsterId, nomsPresents?)` : nom du nœud, insensible à la casse, aux espaces,
    aux suffixes « .001 » (Studio) et « _1 » (Blender) ; ne prend pas une pièce (« _corps ») pour le monstre ;
  - `plan(ids)` : zones à charger, sans doublon ni zone inconnue, par niveau minimal croissant du Bestiaire ;
  - `validate(ids?)` : renvoie `{ problems = {...} }`. Contrôle les assets, les monstres du Bestiaire absents
    de leur GLB, les nœuds du GLB absents du Bestiaire ou rangés dans la mauvaise zone, et les identifiants en double.
- `src/server/services/MonsterModelService.lua` : charge chaque zone avec `InsertService:LoadAsset`
  (3 tentatives au total, espacées de 2 s ; 3 chargements en parallèle au plus), détruit tout `Script`
  et `LocalScript` du modèle, et le range dans `ReplicatedStorage.MonsterModels.<zoneId>`.
  `ReplicatedStorage.MonsterVisuals` n'est jamais touché. Expose `start()` (idempotent) et `isReady(zoneId)`.
  Une zone déjà présente dans le dossier n'est pas rechargée. Les anomalies de données sont signalées au démarrage.
- `tests/MonsterModelLoader.spec.lua` : 25 tests. Résultat : 25 passés, 0 échoué (`lune run tools/lune/run_tests MonsterModelLoader`).

## 3. Quadrupèdes : ce qui manque vraiment

- `art/export/rigs/quadrupedes.glb` (60 Mo) est refusé par l'API d'upload. Ce fichier contient les
  quadrupèdes **articulés** (nœuds `Monstre_<id>__<Articulation>__<rôle>`, environ 2 970 nœuds) : 85 espèces,
  listées dans `art/export/rigs.json`. L'articulation sert à animer les membres dans Studio.
- Les 85 espèces sont déjà présentes dans les GLB de zone, mais **d'un seul tenant**, sans articulation ni
  animation (aucun `skin` ni `animation` dans ces fichiers). Aucun monstre n'est donc absent du chargement :
  ce qui manque, c'est la version articulée.
- Onze espèces ont déjà été découpées en fichiers séparés (`art/export/monstres_quadrupedes/index.json`,
  liste `traitees`) : rat_des_cales, loup_gris, mulot_meunier, sanglier_cuirasse, cerf_spectre,
  cerf_blanc_des_brumes, bouquetin_ferreux, chacal_vitreux, loup_blanc, salamandre, limier_de_marbre.
  Leur installation dans Studio n'est pas tracée dans ce document : à vérifier.
- Restent 74 espèces à découper, listées ci-dessous (85 moins les 11 déjà découpées) :
  antilope_de_l_ergs, antilope_des_chenes, antilope_des_neiges, antilope_des_tourbieres, antilope_solaire,
  blaireau_scintillant, buffle_des_canyons, cerf_des_nenuphars, cerf_des_tombes, cerf_du_phare,
  chacal_des_brumes, chacal_des_fougeres, chat_des_marees, chat_incandescent, chevre_egaree, chevre_royale,
  crapaud_cristallin, crapaud_des_cendres, fennec_de_glace, gazelle_des_colonnes, grenouille_alpine,
  grenouille_des_neiges, herisson_des_digues, lemur_des_eboulis, lemur_des_marecages, lemur_des_tourbieres,
  lezard_des_canyons, lezard_des_mosaiques, lezard_du_magma, lion_de_braise, lion_de_cristal,
  lionne_de_la_couronne, loup_des_cimes, loup_rose, loutre_incandescente, lynx_des_congeres,
  mangouste_des_neiges, mangouste_salee, marmotte_blanche, marmotte_des_arenes, marmotte_des_ruines,
  mouflon_cristallin, mouflon_des_bassins, mouflon_des_dunes, ours_brumeux, ours_de_l_ecume,
  ours_des_fougeres, ours_des_igloos, pangolin_des_forges, pangolin_des_gorges, pangolin_enchante,
  panthere_des_chenes, rainette_cristalline, rainette_du_phare, rainette_perlee, rat_des_glaciers,
  rat_des_pics, renard_des_mosaiques, renard_flamboyant, renard_luisant, singe_des_recifs, singe_runique,
  tamanoir_alpin, tamanoir_des_marees, tamanoir_des_tombes, tapir_des_crateres, tapir_des_digues,
  tapir_fantomatique, taureau_des_mosaiques, taureau_des_racines, tigre_du_magma, tortue_des_catacombes,
  yack_blanc, yack_moussu.

Procédure proposée pour `quadrupedes.glb` :
1. Lire l'en-tête JSON (12 octets d'entête, puis chunk JSON) et grouper les nœuds `Monstre_<id>__<Articulation>__<rôle>`
   par espèce, comme le fait déjà `installer_rigs.luau`.
2. Exporter une espèce par fichier GLB (`art/export/monstres_quadrupedes/<id>.glb`, moins de 10 Mo) avec Blender
   headless (`tools/blender_headless`), en conservant les noms de nœuds.
3. Envoyer chaque fichier comme les autres assets, puis ajouter les identifiants au chargeur. Le chargement
   par zone reste la référence tant que les versions riggées ne sont pas branchées.

## 4. Branchement à faire par l'orchestrateur (non écrit ici)

1. `src/server/init.server.lua`, après la ligne `local ArmorModelService = require(script.services.ArmorModelService)` :
   `local MonsterModelService = require(script.services.MonsterModelService)`
2. `src/server/init.server.lua`, après la ligne `ArmorModelService.start()` :
   `MonsterModelService.start()`
3. `src/client/controllers/MonsterVisuals.lua` (fallback, en second après `MonsterVisuals`) :
   - ajouter en tête, avec les autres `require` : `local MonsterModelLoader = require(Shared.logic.MonsterModelLoader)` ;
   - dans `create(anchor)`, juste avant `local entry = Species[source]` (quand il n'y a pas de gabarit `MonsterVisuals`) :
     ```lua
     local zoneId = MonsterModelLoader.zoneOf(source)
     local dossierZones = ReplicatedStorage:FindFirstChild(MonsterModelLoader.dossier)
     local zone = if zoneId ~= nil and dossierZones ~= nil then dossierZones:FindFirstChild(zoneId) else nil
     local noeud = if zone ~= nil and zoneId ~= nil then zone:FindFirstChild(MonsterModelLoader.findMonsterNode(zoneId, source) or "") else nil
     if noeud ~= nil and noeud:IsA("Model") then
     	model = noeud:Clone()
     end
     ```
     puis garder le `if entry then MonsterBuilder.build(entry)` existant pour le cas `model == nil`.
     Si le nœud est un `MeshPart` (et non un `Model`), l'encapsuler dans un `Model` avant de le retourner.
   - Le dossier `MonsterModels` est créé par le serveur après le démarrage : le client doit le lire paresseusement
     (ici, dans `create`), ou attendre avec `WaitForChild` et un délai, pas à l'instant du `require`.

## 5. Limites et points à valider en Studio

- Non vérifié en Studio : `InsertService:LoadAsset` sur les GLB de zone ; le nom des nœuds après import (Roblox
  peut renommer, fusionner ou encapsuler les nœuds) ; l'échelle et l'orientation des modèles.
- Les assets ne sont chargeables que s'ils appartiennent au créateur du jeu ou sont publics.
- Le chargement n'a aucun effet tant que le branchement du point 4 n'est pas fait : `MonsterVisuals` n'utilise
  pas encore `ReplicatedStorage.MonsterModels`.
- Les monstres sont statiques dans ce chargement : la pose et l'animation (`shared/logic/monstres/Poses`) ne
  fonctionnent que sur les gabarits riggés de `MonsterVisuals`.
- `tools/studio/galerie_monstres.luau` vérifie `MonsterVisuals` seulement. Il faudra l'étendre pour `MonsterModels`.
