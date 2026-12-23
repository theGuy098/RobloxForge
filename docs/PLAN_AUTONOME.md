# Plan autonome : intégration des monstres, tests, corrections

Fichier de reprise lu au début de CHAQUE relance planifiée. Le mettre à jour à la fin de chaque session de travail (section « Journal »).
Langue : français. L'utilisateur est débutant et n'a PAS accès à son PC jusqu'au 2026-12-27.

## Objectif donné par l'utilisateur (2026-12-21)
1. Importer, placer et adapter tous les modèles 3D (38 monstres des fiches : `art/export/rigs_fiches/*.glb`) pour une vraie cohérence de jeu (échelle, rig, animations, style).
2. Revoir et tester de façon précise et exhaustive chaque fonctionnalité, interface, modèle 3D et système du jeu ; corriger incohérences et bugs.
3. Répéter sur plusieurs fenêtres de 5 h (6 relances prévues).

## Garde-fous (NE PAS enfreindre)
- **Ne jamais publier** la place ni utiliser « Sauvegarder sur Roblox » / « Publier » : la version cloud sert de sauvegarde. Les tests se font en Play dans Studio, non publié.
- Jamais d'Open Cloud pour republier la place (une publication a déjà écrasé la v93).
- Rojo : ne synchroniser QUE `sync_monstres.project.json` (le projet complet `default.project.json` supprimerait 11 modules de la place, le dossier local étant une ancienne version). Toujours lire le diff dans le panneau Rojo avant d'accepter : refuser toute ligne rouge (suppression).
- Ne jamais écrire de clé API dans un fichier. Aucune action destructrice (suppression) sans nécessité absolue.
- Stopper uniquement les processus lancés par soi-même.

## Outils et accès
- Studio instance : place Orrevane (placeId 137621574860810), outils MCP `mcp__Roblox_Studio__*` (list_roblox_studios pour l'id). Le panneau Rojo se pilote avec `user_mouse_input` + `plugin_gui_id = edit_user_Rojo.rbxm_Rojo 7.7.1` (coordonnées lues via `execute_luau` dans `PluginGuiService`). Computer use peut être bloqué (« desktop shell frontmost ») : préférer les outils Studio.
- Serveur Rojo : `rojo serve sync_monstres.project.json` (port 34872) depuis `C:\Users\Utilisateur\Documents\RobloxForge`. Le relancer s'il ne tourne plus.
- Docs : `docs/REPRISE_SESSION_LOCALE.md` (contexte), `docs/rigs_fiches.md`, `docs/modeles_monstres_integration.md`, `docs/guide_validation_studio.md`.
- Dépôt local sans commit ; `gh` non connecté (le clone du dépôt complet est impossible sans connexion GitHub).

## État au 2026-12-21 12:55 (local)
- FAIT : fichiers de l'archive copiés dans le projet (sauvegarde des 21 fichiers remplacés : `backups/avant_reprise_zip_20261221/`).
- FAIT : sync Rojo restreinte acceptée ; `poses.Bipede` et `data.monstres.rigs_fiches` (38 entrées) présents dans Studio, `require` OK.
- À FAIRE (ordre) : (1) importer les 38 GLB (3D Importer ; sinon `InsertService:LoadAsset` avec les ids de `art/export/monstres_fiches_model_ids.json`, drapeau `ServerConfig.features.monsterModels`) ; (2) créer les modèles riggés dans `ReplicatedStorage.MonsterVisuals.<id>` (Racine = PrimaryPart, un Motor6D par articulation, adapter `tools/studio/installer_rigs.luau` pour lire `rigs_fiches.lua`, repère Blender->jeu `Vector3.new(-x, z, y)`) ; (3) harmoniser échelles/styles ; (4) tests Play de tous les systèmes, interfaces, animations ; (5) corriger ; (6) intégration au bestiaire (proposer d'abord une répartition par zone/niveau : l'utilisateur est absent, choisir un défaut raisonnable et le consigner ici).

## Journal (ajouter en bas, plus récent en dernier)
- 2026-12-21 12:55 : état ci-dessus. Prochaine relance prévue à 16:31 locale.
- 2026-12-21 13:05 : ENVOI DES GLB RIGGÉS (Open Cloud via `open_cloud_invoke`, POST /assets/v1/assets avec body `{"request":{"assetType":"Model","displayName":"RigFiche_<id>","description":"...","creationContext":{"creator":{"userId":"3490173567"}}}}` + files fileContent, puis GET /assets/v1/operations/<id>). Numéros d'asset reçus : `art/export/rigs_fiches/assets_ids.json` (12 sur 38 faits, mis à jour au fil de l eau : relire le fichier). Reste à envoyer : tous les autres `art/export/rigs_fiches/<id>.glb` absents de ce fichier. `baleine_harpe` échoue (erreur inconnue) : voir `echecs_envoi.txt`. NE PAS fusionner les GLB avec Blender (rejetés). Envoyer par lots de 6 en parallèle. Un test inséré dans Studio (`workspace.RigFiche_golem_pierre_bleu`, asset 89944518918475) montre : maillages `Monstre_<id>__<Art>__<role>_Node/Monstre_...`, couleurs perdues (gris), échelle 1 m = 1 stud (donc à multiplier par 1/0.28 = 3.57), isPackage=true.
- COULEURS : `src/shared/data/monstres/rigs_fiches_couleurs.lua` (généré) = rôle -> {r,g,b,matériau,transparence} par monstre ; à appliquer sur les MeshParts importés par rôle (dernier segment du nom après `__`).
- INSTALLATEUR : adapter la logique de `tools/studio/installer_rigs.luau` (lignes 5884-6249, générique) : RIGS[id] = {p = pivots, m = parties} depuis `rigs_fiches` ; squelette selon le morphotype depuis le module `data.monstres.squelettes` (pas le SQUELETTE quadrupède codé en dur) ; `habiller` doit utiliser rigs_fiches_couleurs au lieu de l'ancien modèle ; pas d'« ancien » modèle obligatoire.
- 2026-12-21 13:20 : ENVOI TERMINÉ. Les 38 GLB riggés sont des assets Model approuvés ; ids dans `art/export/rigs_fiches/assets_ids.json` (`baleine_harpe` a réussi au 2e essai). L'asset de test 89944518918475 (golem) est le même que celui de l'id golem_pierre_bleu. 4 GLB groupés (échec Blender) n'ont pas créé d'assets. NE PLUS rien envoyer sauf correction d'un rig.
- PROCHAINE ÉTAPE : insérer les 38 assets (insert_asset ou `InsertService:LoadAsset` depuis execute_luau en Edit), déposer chaque import dans `ServerStorage.ImportsFiches` (jamais dans Workspace), puis écrire/exécuter l'installateur adapté (voir note INSTALLATEUR) qui produit `ReplicatedStorage.MonsterVisuals.<id>` (Racine + Motor6D + soudures, couleurs par rôle, échelle 1/0.28).
- 2026-12-21 (soir) : 38/38 installés dans ReplicatedStorage.MonsterVisuals (installateur `InstallateurRigsFiches`, à lancer sur une COPIE fraîche du module : `Clone()` dans ServerStorage puis `require`, sinon Studio garde l'ancienne version en cache). `Installateur.attribuer()` copie chaque fiche sous le nom de son espèce du bestiaire (`rigs_fiches_attribution.lua`). Poses : 38/38 valides (articulations absentes ignorées par conception).
- BUG CORRIGÉ DANS STUDIO (non sauvegardé) : paires ModuleScript + Dossier de même nom (`data.monstres.styles`, `data.combat.fx.classes`) -> enfants déplacés dans le ModuleScript. À refaire si Studio est rouvert depuis le cloud.
- La carte n'existe pas dans cette version du lieu (Terrain vide, seulement Greybox/slimes) : tester les monstres en posant des Parts avec l'attribut Species dans Workspace.Greybox (le client crée le visuel).
- INCIDENT : Studio (PID 10128) s'est figé (Responding=False, CPU stable) après avoir posé 38 Parts-test en Play depuis execute_luau (Server) -> MCP en timeout. Si toujours figé à la reprise : le fermer (rien de précieux non reproductible dedans), rouvrir le lieu depuis le cloud, relancer Rojo (sync_monstres.project.json), refaire : correctif styles/classes, installerTout, attribuer, puis tester par PETITS lots (5 monstres), pas 38 d'un coup.
- 2026-12-21 13:40 : Studio figé fermé (autorisé par l'utilisateur) ; lieu rouvert (Studio a restauré la session non sauvegardée : 76 modèles, styles/classes réparés). Correctif client `MonsterVisuals` (dt négatif -> math.clamp(pause,0,PAUSE_MAX)). Versions cloud 99 et 100 enregistrées, puis PUBLICATION demandée par l'utilisateur via `AssetService:SavePlaceAsync()` (sans erreur, non confirmée par API). Test Play : 4 monstres des fiches s'affichent (client OK). Reste : tests visuels par petits lots, revue complète, intégration réelle en zones (la carte existe : écran-titre avec décor).

## MISE A JOUR 2026-12-21 (soir) : monde restauré
- Le monde (Workspace.World, terrain, villes, végétation, lumière) manquait dans la place. Régénéré depuis l'ancienne version (zips dans Documents/RobloxForge_ancienne_version) avec les scripts `tools/monde_gen/*.lua` (ServerStorage.WorldGen, projet Rojo `worldgen.project.json`, graines fixes). Sauvegardé en version 103+ de la place.
- Vérifié en Play : village d'Auréval, PNJ, forge, HUD, minimap, loups violets cristal en combat.
- RESTE A FAIRE : (1) 66 anciens monstres et 324 armes (WeaponVisuals) perdus avec l'ancienne place : sources dans `RobloxForge_ancienne_version/p1/art/export/armes/*.glb` et `art/blender/monsters.py` ; 259 espèces du catalogue sur 297 n'ont pas de modèle (retombent sur la forme grise). (2) Tester Port-de-Mareval, Brèchemoulin, interfaces (forge, marchand, bibliothécaire). (3) Lots de monstres 4 à 8 non capturés. (4) Publication manuelle depuis Studio (Fichier > Publier).
- Équilibrage : les loups du camp sont niveau 12 et tuent un niveau 1 en secondes.

## Relance 1/6 (2026-12-21)
- Studio ouvert (Orrevane), Rojo `sync_monstres.project.json` actif sur 34872. Aucune publication, aucune sync faite.
- VÉRIFIÉ : `MonsterVisuals` = 76 modèles, tous avec PrimaryPart, Motor6D présents (1 à 20 selon morphotype), aucune MeshPart grise ; hauteurs 1,5 à 7,4 studs (cohérent). Play : `Species` -> modèle créé par le client dans `Workspace.MonsterVisuals` (loup_des_cimes, golem_pierre_bleu, corbeau_turquoise, fleur_carnivore OK).
- PIÈGE DE TEST : un Part-test avec Transparency >= 0,5 est traité « mort » par le client (aucun visuel). Utiliser Transparency 0.
- BUGS/INCOHÉRENCES REPÉRÉS (non corrigés) : (a) ArmorModelService : ~150 armures sans MeshPart `<id>__<Os>__<rôle>` (modèles d'armures perdus, Parts d'origine gardées) ; (b) « modèle d'arme introuvable : epees_001 » (WeaponVisuals perdu) ; (c) `rbxassetid://203785492` : type d'asset incorrect ; (d) EditableImage non activé dans les paramètres de sécurité de l'expérience (à activer manuellement, ne pas le faire seul) ; (e) plugin robloxstudio-mcp : ConnectFail localhost:58741 (sans impact jeu).
- RESTE : tests visuels par lots de 5 (captures), animations par morphotype, intégration au bestiaire par zone/niveau (défaut : par biome de `rigs_fiches_attribution.lua`), réimport des armes/armures depuis `RobloxForge_ancienne_version`, tests Port-de-Mareval/Brèchemoulin/interfaces, équilibrage loups niv. 12.

## MISE A JOUR 2026-12-21 (fin de journée) : fusion GitHub + version actuelle

- **Source de vérité locale = `Documents/RobloxForge`** (fusionné). Le dépôt GitHub `theGuy098/RobloxForge` (privé) est cloné dans `Documents/RobloxForge_git` (branches `main` et `phase-0/setup`, 1 commit).
- La place Studio « Orrevane » était **en retard** sur GitHub (Shared 213/401 modules, Server 29/68, Client 60/116). `src/` a été remplacé par celui de GitHub (573 fichiers), plus 4 modules propres à la session : `rigs_fiches_assets`, `rigs_fiches_attribution`, `rigs_fiches_couleurs`, `InstallateurRigsFiches`, plus le correctif `math.clamp(pause, 0, PAUSE_MAX)` dans `MonsterVisuals`. Ancien `src/` sauvegardé dans `backups/src_avant_fusion_2026-12-21/`.
- Contenu GitHub copié sans écraser : `art`, `assets_src`, `docs`, `docs_studio`, `tools`, `tests`, `simulations`.
- Synchronisation Studio via **`fusion.project.json`** (tous les nœuds en `$ignoreUnknownInstances`, rien n'est supprimé). Ne PAS utiliser `default.project.json` ni lancer un Rojo qui supprime.
- **Piège Rojo** : après une synchro, `data.monstres.styles` et `data.combat.fx.classes` redeviennent « ModuleScript + Folder frère » et cassent le jeu (`could not resolve child component`). Fusionner les enfants du Folder dans le ModuleScript puis détruire le Folder (script Luau fait en session).
- **Armes restaurées** : 12 GLB (`art/export/armes/*.glb`) envoyés en Model via Open Cloud ; ids dans `art/export/armes_model_ids.json` ; `ReplicatedStorage.WeaponVisuals/<categorie>/` rempli (324 modèles, 100 % du catalogue trouvés). Test Play : `epees_001` équipée en `FromBlender=true`.
- Place sauvegardée (Team Create) : version 105 (fusion) puis nouvelle sauvegarde après les armes.
- Reste à faire : modèles d'armures `ArmorVisuals` (108 `.glb` dans `art/armor/glb`, ids dans `art/armor/model_ids.json`, le LoadAsset réussit mais les noms de MeshPart ne correspondent pas : voir `docs/armures_meshpart.md`) ; activer `ServerConfig.features.monsterModels` (chargement paresseux des GLB de zone, assets déjà envoyés) après validation ; `Workspace.World` a été regénéré par `tools/monde_gen`, pas restauré à la main ; publication manuelle (Fichier > Publier) à faire par l'utilisateur.

## MISE A JOUR 2026-12-21 (soir, 2) : armures, monstres, couleurs

- **Armures** : les 108 maillages se chargent bien (ArmorVisuals = 108 modèles valides). Cause de l'échec : l'import GLB range chaque MeshPart dans un sous-modèle `<nom>_Node`. Correctif dans `src/server/services/ArmorModelService.lua` (remonte les MeshPart au premier niveau avant la validation).
- **Rojo** : `styles.lua`+`styles/` et `classes.lua`+`classes/` convertis en `styles/init.lua` et `classes/init.lua` (ils créaient un ModuleScript et un Folder homonymes, source de `could not resolve child component`). `Poses.lua` + `poses/` (casse différente) restent tels quels : ce sont deux noms distincts pour Roblox.
- **Monstres** : MonsterVisuals passe de 76 à 335 modèles : les 9 GLB de zone (`MonsterModelIds.lua`, assets déjà sur le compte) ont été chargés et rangés sous l'id d'espèce (259 nouveaux), couleurs du bestiaire appliquées. 297 espèces sur 334 ont un modèle ; les 37 restantes sont la faune d'ambiance (`faune_*`) + `chauve_souris_geode`, qui gardent le constructeur par Parts.
- Les 38 monstres riggés gardent la priorité sur leur nom d'espèce.
- **Rejouer l'installation sans mémoire de session** : `tools/studio/restaurer_visuels.luau` (armes + monstres + couleurs).
- **Base « version d'il y a une semaine »** : comparaison faite (ancien `src/` local, zip « ancienne version », GitHub). Rien ne manque dans la fusion : 0 fichier perdu. Seuls `InventoryPage` et `WorkshopPage` étaient plus longs dans l'ancienne version, mais GitHub contient leurs refontes (poupée d'équipement, icônes, boutique séparée) : on garde GitHub.
- Place sauvegardée : version 111.

## MISE A JOUR 2026-12-21 (soir, 3) : slime, HUD mobile, skins d'armes, armures colorées

- **Slime d'intro** : `src/shared/logic/monstres/SlimeIntroModel.lua` (modèle procédural), disparition après la cinématique (`Cinematic.dismissSlime`, adieu en fondu). Testé en Play.
- **HUD** : minimap mobile à 50 % en haut à droite (`Minimap.lua`), barre d'XP fine (4 px, sans texte), vie/énergie à 70 % de la hauteur (`StatusBar.lua`), titre de zone mobile descendu à y=146 (`ZoneTitle.lua`). Non testé en Play (Play bloqué en fin de session).
- **Skins d'armes** : 3 par arme (Origine / Thème du nom / Animation = couleur des effets M1 et compétences de la catégorie). Données générées par `tools/gen_weapon_skins.py` → `src/shared/data/WeaponSkins.lua` ; `src/shared/logic/WeaponSkin.lua` les applique ; `LoadoutService` lit l'attribut joueur `WeaponSkin` (1 par défaut). Le skin 1 est cuit dans les 324 modèles de `WeaponVisuals`. Il reste à faire : l'écran/remote pour choisir le skin.
- **Armures** : les 108 GLB arrivaient gris ; `ArmorBuilder.recolor` (appelé par `ArmorModelService`) applique couleurs et matières du thème. Vérifié en Edit sur 4 pièces.
- **Modèles encore gris** : 102 pièces de monstres colorées ; script `tools/studio/colorer_modeles_gris.luau`.
- Place sauvegardée : version 118.

## MISE A JOUR 2026-12-21 (nuit) : lots d'assets 3D (assets3d_01..09)

- Les 9 zips (1 920 fichiers) sont extraits dans `assets_src/lot_assets3d_2026-12-21/`. Comparaison par hash avec `art/` : **aucun fichier nouveau**, 1 605 identiques, 315 versions plus récentes (carte/archi_b, mobilier, ruines_bataille, cotes, fantastique, tropical, monstres, rigs) copiées dans `art/` (183 fichiers réellement différents).
- Les 697 modèles de `art/export/carte` n'étaient pas dans le jeu (la végétation était en formes simples). Fusionnés par domaine en 29 lots GLB (`art/blender/carte/bundle_domaines.py` → `art/export/carte_lots/`), envoyés via Open Cloud (29 assets Model approuvés), ids dans `art/export/carte_lots_model_ids.json` et `src/shared/data/CarteModelIds.lua`.
- `tools/studio/installer_carte.luau` charge les lots dans `ReplicatedStorage.CarteVisuals/<domaine>/<modèle>` (à plat, ancrés, pivot au sol, couleurs/matières d'après `src/shared/data/CarteCouleurs.lua` généré des manifestes). 697 modèles, 2 883 MeshPart, 0 gris.
- `tools/monde_gen/04_vegetation_carte.luau` remplace la végétation en formes simples de `Workspace.World.Vegetation` par de vrais arbres, buissons, rochers (1 arbre sur 3 conservé : pas de streaming, modèles lourds). À relancer après `03_vegetation`.
- Pas encore placés dans le monde : bâtiments (archi_a/b), mobilier, ruines, côtes, biomes froid/tropical/volcan (la carte de 42 biomes n'est pas construite dans Studio, seul le monde 3072 existe).
