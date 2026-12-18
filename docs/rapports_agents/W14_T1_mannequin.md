# Rapport W14_T1_mannequin

Tâche : mannequin d'entraînement et mode spectateur, services serveur et client, drapeau désactivé.
Documentation d'intégration : `docs/entrainement_integration.md`.

## 1. Fichiers créés (aucun fichier existant modifié)

- `/home/user/RobloxForge/src/shared/logic/TrainingFlow.lua` (nouveau, pur)
- `/home/user/RobloxForge/tests/TrainingFlow.spec.lua` (nouveau, 40 tests)
- `/home/user/RobloxForge/src/shared/data/remotes/Training.lua` (nouveau)
- `/home/user/RobloxForge/src/server/services/TrainingDummyService.lua` (nouveau)
- `/home/user/RobloxForge/src/server/services/SpectateService.lua` (nouveau)
- `/home/user/RobloxForge/src/client/controllers/TrainingController.lua` (nouveau)
- `/home/user/RobloxForge/docs/entrainement_integration.md` (nouveau)
- `/home/user/RobloxForge/docs/rapports_agents/W14_T1_mannequin.md` (ce fichier)

Réutilisés sans modification : `logic/TrainingDummy.lua`, `logic/Spectate.lua` (W6_T2), `CombatService.lua`,
`PartyService.lua` (lecture seule), `RemoteService.lua`.

## 2. Comportement résumé

- **Mannequin** : une cible ancrée, étiquetée « Mannequin d'entraînement », posée à 14 studs de la première ville
  de départ. Elle est enregistrée via `CombatService.registerFoes`, l'API déjà utilisée par les mondes. Les attaques
  des joueurs la touchent par `foe.damage(montant, joueur)`. Elle ne meurt jamais et n'est liée à aucun butin, XP,
  monstre ni boss. CombatService n'est pas modifié.
- **Dégâts** : un `TrainingDummy` par joueur. Les relevés partent en `TrainingStats` au premier coup puis au plus
  toutes les 0,5 s. Le bilan d'un combat part à la réinitialisation (8 s sans coup), y compris pour un joueur inactif.
- **Spectateur** : `SpectateRequest(targetUserId)` n'est acceptée que si le demandeur est mort, la cible vivante,
  dans le même groupe (`PartyService.groupIdOf`), hors donjon privé. Sinon, `SpectateState` renvoie `active = false`
  et un code de raison. Le mode s'arrête seul (relance, cible morte, sortie du groupe, donjon privé, déconnexion),
  ou sur `SpectateStop`.
- **Client** : `TrainingController` garde le dernier relevé valide (`latest()`), prévient les abonnés (`onUpdate`)
  et ignore toute charge utile mal formée.
- **Sécurité** : les identifiants sont validés par `RemoteDefinitions` (entier, rafale limitée) et à nouveau par
  `TrainingFlow.isUserId`. Un échec ferme l'accès : sans groupe connu, le spectateur est refusé.

## 3. Lignes de branchement à faire par l'orchestrateur

Aucune de ces lignes n'est écrite. Les quatre fichiers ci-dessous ne sont pas possédés par cette tâche.

1. `src/shared/data/RemoteDefinitionsExtra.lua`, table `builders`, après `require("./remotes/House") :: any,` :
   ```
   require("./remotes/Training") :: any,
   ```
2. `src/shared/data/ServerConfig.lua`, table `features`, après `lootTuning = false,` :
   ```
   training = false, -- mannequin d'entraînement et mode spectateur : à valider en Studio
   ```
3. `src/server/init.server.lua`, après le bloc `startFeature("bossTelegraph", ...)` :
   ```lua
   startFeature("training", "TrainingDummyService", function()
   	return require(script.services.TrainingDummyService)
   end)
   startFeature("training", "SpectateService", function()
   	return require(script.services.SpectateService)
   end)
   ```
4. `src/client/init.client.lua`, après le bloc `startOptional("social", "SocialController", ...)` :
   ```lua
   startOptional("training", "TrainingController", function()
   	return require(script.controllers.TrainingController)
   end)
   ```

Le drapeau `training` reste à `false` : aucun service ne démarre sans ces lignes et sans le passage du drapeau à `true`.
Le mode spectateur n'a d'effet réel qu'avec le drapeau `social` actif (groupes).

## 4. Résultats des commandes

- `lune run tools/lune/run_tests TrainingFlow` : **40 passés, 0 échoué**.
- Suites existantes vérifiées en lecture, sans modification : `TrainingDummy` (28 passés), `Spectate` (32 passés).
- `stylua` sur les six fichiers de code et le spec : formatage appliqué, sans erreur.
- `selene` sur les six fichiers de code et le spec : **0 erreur, 0 avertissement, 0 erreur d'analyse**.
- `luau-lsp analyze` : aucune erreur dans les fichiers de cette tâche. Les erreurs signalées sur
  `CavePlan.lua` et `TerrainService.lua` ne sont pas dans mon périmètre. Le spec signale des `UnknownGlobal` sur
  `describe`, `it` et `expect` : c'est le même cas que les autres specs du dépôt (globales du harnais Lune).
- Sourcemap régénéré dans le scratchpad (`/tmp/claude-0/s/968063736133/scratchpad/w14/sourcemap.json`), pour ne pas
  modifier le `sourcemap.json` versionné.

## 5. Limites, points fragiles, à valider en Studio

- **Jamais exécuté dans Roblox.** Le chemin réel des coups (compétences, zones, DoT) reste à vérifier en Studio :
  `CombatActionService` et `SkillService` appellent bien `foe.damage(montant, joueur)`, mais le test de bout en bout
  n'a pas été fait.
- **Position et rendu** : hauteur calculée à partir de `TerrainService.sample` et `groundOffset`, libellé
  `BillboardGui`. À vérifier visuellement.
- **Caméra non livrée.** `SpectateState` arrive au client, mais aucun contrôleur ne déplace la caméra. Le module caméra
  est hors périmètre.
- **Consentement hors groupe non implémenté.** Le cahier des charges demandait « amis du groupe / cible consentante ».
  Sans remote de consentement, seul le groupe est accepté. C'est un refus par défaut, pas une fonctionnalité.
- **Donjon privé** : le service lit l'attribut `InPrivateDungeon` sur le joueur. Aucun service de donjon ne le pose
  aujourd'hui : la règle n'est donc active qu'après ce branchement.
- **Constantes de conception à régler en jeu** : `TrainingFlow.PUSH_INTERVAL` (0,5 s), `TrainingFlow.OFFSET` (14 studs),
  cadence des remotes (3 en rafale, 0,5/s), délai de fin de combat (8 s, hérité de `TrainingDummy`).
- **Pas de modification de `PartyService`** : la règle « même groupe » s'appuie sur `groupIdOf` seul, faute d'accesseur
  public aux membres. Cela suffit pour l'égalité d'appartenance.
- **Sans effet sans branchement** : aucun fichier n'appelle ces services ; le drapeau est coupé.
