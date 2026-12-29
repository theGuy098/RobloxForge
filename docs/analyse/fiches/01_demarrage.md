# Fiche lot 01 : démarrage

Lecteur : `lecteur-01` (Haiku 5.5). Périmètre : les 27 fichiers du lot 01 (registre `docs/analyse/REGISTRE.csv`). Lecture entière pour les 22 fichiers `entier`, structure pour les 5 tests. Aucun test lancé, aucune commande lourde.

## 1. Une ligne par fichier

| Fichier | Rôle réel (lu) | Appelé par | Appelle |
|---|---|---|---|
| `src/server/init.server.lua` | Démarre les services serveur selon `profile.services` et `features` (`startFeature` l.31, `service` l.37). Puis remotes (l.44), profils joueurs (l.303-320), stream autour du spawn (l.338-351). | moteur Roblox (Script) | `Demarrage`, `RemoteService`, `AuditLog`, `ServerConfig`, tous les services |
| `src/client/init.client.lua` | Démarre contrôleurs et UI côté client selon `profile.controllers` et `features` (`startOptional` l.42, `controller` l.49). Menu via `showMenu` (l.57), préchargement des feuilles (l.19-26), cycle jour/nuit (l.27-32). | moteur Roblox (LocalScript) | `Demarrage`, `ServerConfig`, `State`, `MainMenu`, `Cinematic`, `RemoteClient` |
| `src/server/remotes/RemoteService.lua` | Crée le dossier `ReplicatedStorage.Remotes` depuis `RemoteDefinitions.build` (l.162-182, filtre `Debug*` hors Studio l.173-175). Filtre chaque appel : garde, arguments, cadence, expulsion (l.67-116). | `init.server` l.44 | `RemoteGuard`, `RateLimiter`, `AuditLog`, `ServerConfig`, données |
| `src/server/services/GameEvents.lua` | Hub des faits de jeu : `emit` (l.113) calcule le plan (`GameEventMap.plan`), le passe à QuestService, StoryService (derrière drapeau) puis RewardService.notifyStat. `quest` (l.172) pour les évènements sans succès. | services de jeu (via pcall) | `GameEventMap`, `LocalZones`, `WorldEventFlow`, `WorldPlaces`, `ServerConfig` |
| `src/shared/logic/GameEventMap.lua` | Module pur : `plan` (l.339) convertit un fait en évènements de quête et succès ; `worldBossKill` (l.414) ; `arrivals` (l.381). | `GameEvents` | rien |
| `src/shared/logic/Demarrage.lua` | Lanceur protégé : `run` lance chaque module dans `spawn`, `pcall`, états `en_cours`/`demarre`/`erreur` (l.58-88). `each` appelle une fonction sur chaque module (l.104). | les deux init, tests | rien |
| `src/shared/data/ServerConfig.lua` | Réglages et drapeaux : 47 drapeaux éteints (l.64-121), 4 profils `balade`, `val_daube`, `ancien` (l.206-287), listes `PLAYER_SERVICES`/`PLAYER_CONTROLLERS` (l.153-196), `apply` (l.290-307), attribut `Profil` (l.311-316). | presque tous les modules | rien |
| `src/shared/data/RemoteDefinitions.lua` | Déclare les remotes du jeu (l.76-500) : nom, type, validateurs, cadence. Ajoute `RemoteDefinitionsExtra` (l.502). | `RemoteService` | `RemoteDefinitionsExtra`, validateurs |
| `src/shared/data/RemoteDefinitionsExtra.lua` | Liste 28 modules `data/remotes/*.lua` (l.15-45) qui chacun déclare ses remotes. | `RemoteDefinitions` | ces modules |
| `src/client/controllers/RemoteClient.lua` | Accès client : `invoke` (l.38), `fire` (l.53), `listen` (l.63). Cache du remote, délai 30 s, attente 5 s après absence (l.8-9, l.28-29). | nombreux contrôleurs | rien |
| `src/client/controllers/State.lua` | État client (`player`, `classes`, `forge`, `destiny`, `crafting`, `shop`). `start` (l.38-80) écoute 5 événements et lit 6 états au démarrage. `onChange` (l.25). | `init.client` (controller "State") | `RemoteClient` |
| `src/shared/data/ProjectStatus.lua` | Liste des phases (l.14-76). Lu seulement par `src/shared/logic/StatusReport.lua` l.4. Aucun profil ne le charge. | `StatusReport` (non lu dans ce lot) | rien |
| `src/shared/data/SystemLinks.lua` | Matrice des 25 systèmes avec `receives`/`gives` (l.10-35). Aucun `require` dans `src/` : lu seulement par les tests (registre : « charge par aucun profil »). | tests (`Liens.spec`, hors lot) | rien |
| `tools/demarrage/manifeste.luau` | Calcule la liste des modules à envoyer pour un profil, en suivant les `require` par regex (l.107-175), découpe les blocs `service/controller/startFeature` (l.179-211), retire les blocs éteints (l.223-243). | `lister`, `essai`, `tri.py`, `envoyer_code.py` | `ServerConfig`, `src/` |
| `tools/demarrage/essai.luau` | Démarre vraiment les deux init dans un Roblox simulé (`tools/interface/faux_roblox.luau`, hors lot), avec les seuls modules du manifeste. Retourne les problèmes. | `essayer`, `tests/DemarrageEssai` | `manifeste`, `faux_roblox` |
| `tools/demarrage/essayer.luau` | Lance `essai` pour `balade` et `val_daube` (ou un profil donné), code de sortie 1 si problème. | commande `lune run` | `essai` |
| `tools/demarrage/essayer_envoi.luau` | Joue les scripts `1_poser`, `2_verifier`, `3_activer`, `retirer` lus dans `.claude/envoi/<profil>/`. | commande `lune run` | `faux_roblox` |
| `tools/demarrage/controler_envoi.luau` | Vérifie que les lots compilent et que les tables découpées rendent les mêmes données ; écrit un `.rbxm` de secours. | commande `lune run` | `luau`, `roblox` (Lune) |
| `tools/demarrage/lister.luau` | Sort en JSON les modules d'un profil. | commande, `tri.py` | `manifeste` |
| `tools/demarrage/tri.py` | Réécrit `docs/refonte/TRI_CODE.md` (classement des modules de `src/`). | commande | `lister` via `lune` |
| `tests/Demarrage.spec.lua` | Test unitaire de `Demarrage` (3 cas). | runner de tests | `Demarrage` via `Loader` |
| `tests/DemarrageEssai.spec.lua` | Lance `essai` sur les deux profils ; vérifie absence de l'ancien monde et des mots secrets côté joueur. Ne tourne que sous Lune. | runner | `essai`, `manifeste` |
| `tests/FeatureFlags.spec.lua` | Liste exacte des 47 drapeaux, séparation risqué/sûr, contenu des profils. | runner | `ServerConfig` |
| `tests/WiringStatic.spec.lua` | Test statique du câblage : appelle `tools/lune/check_wiring.luau` (existe, hors lot). Ne tourne que sous Lune. | runner | `check_wiring` |
| `tests/GameEventMap.spec.lua` | Structure seule : 3 blocs (`plan`, `worldBossKill`, `arrivals`) et environ 40 `it`. | runner | `GameEventMap` |

## 2. Comment ça marche ensemble

1. **Profil.** `ServerConfig.profile` vaut `balade` par défaut (`ServerConfig.lua:61`). L'attribut `Profil` sur `ReplicatedStorage.Shared` le remplace (`ServerConfig.lua:311-316`).
2. **Serveur.** `init.server.lua` lit `profile.services` (via `Demarrage.set`, l.23), crée le `AuditLog` (l.43), puis `RemoteService.start` (l.44) crée les remotes. Chaque service démarre dans son propre fil (l.24-29, `Demarrage.new`). Les profils joueurs (`PlayerService.onReady`, l.304-317) partent en dernier.
3. **Client.** `init.client.lua` lance les modules de diagnostic, langue et qualité (l.90-101), puis `State` et `Hud` (l.104-109), puis le menu (l.111-121 ; `MainMenu.show`, l.57-85), puis le reste derrière le menu. `startupDone` (l.307) indique la fin.
4. **Remote.** Le client appelle `RemoteClient.invoke/fire` ; `RemoteService.process` (l.92-116) vérifie la garde puis appelle le `handlers[name]` enregistré par `RemoteService.on`.
5. **Fait de jeu.** Un service appelle `pcall(GameEvents.emit, player, nom, charge)` après son action ; `GameEvents.emit` (l.113) transmet le plan aux quêtes (`QuestService.receive`, `StoryService.receive`) et aux succès (`RewardService.notifyStat`), chacun derrière son drapeau.
6. **Outils hors Studio.** `manifeste.luau` décrit le même démarrage que les init, `essai.luau` le joue, `tests/DemarrageEssai` le vérifie. Les règles de texte (`Strings`) et de secret sont testées dans `DemarrageEssai.spec.lua:53-65`.

## 3. État de chaque système

- **EN LIGNE** : `init.server`, `init.client`, `RemoteService`, `RemoteDefinitions(+Extra)`, `RemoteClient`, `State`, `Demarrage`, `ServerConfig`, `GameEvents`, `GameEventMap`, et tous les outils `tools/demarrage/*` (exécutables avec Lune).
- **PRÊT À BRANCHER (drapeau éteint)** dans les profils `balade` et `val_daube` : `settingsScreen` (l.71 config) n'a **aucun démarrage** dans `init.client.lua` (grep sur `src/` : seul un commentaire `SettingsModel.lua:3` le cite). Il est allumé dans la balade mais ne lance rien. `characterSheet` (l.100), `lootTuning` (l.103) : aucun `startOptional` dans `init.client` ni `startFeature` dans `init.server` (lus dans ce lot). `rifts` (l.89) et `trade` (l.90) : aucun démarrage dans les deux init. Ils restent éteints dans tous les profils.
- **DORMANT** : `cliffWalls` (l.65) n'est allumé que dans `ancien`. `ProjectStatus` : lu par `StatusReport.lua:4`, non lu dans ce lot ; aucun profil ne le charge (registre).
- **DOUBLON / À VÉRIFIER** : `SystemLinks.lua` n'a aucun lecteur dans `src/`. Seuls les tests le lisent (registre « charge par aucun profil »).

## 4. Pour brancher

- Drapeaux à allumer : voir `ServerConfig.lua` l.65-121. Un drapeau ajouté doit être ajouté aux trois endroits : `features` (l.64), la liste `EXPECTED_FLAGS` et `RISKY_FLAGS` de `tests/FeatureFlags.spec.lua` (l.23-124), sinon le test échoue.
- Lignes d'init : `init.server.lua` (un `startFeature(flag, nom, chargeur)` ou `service(nom, chargeur)` par module, l.79-300) ; `init.client.lua` (`startOptional`/`controller`, l.103-316).
- Remotes : déclarer dans `RemoteDefinitions.lua` ou dans `data/remotes/<Fonction>.lua` listé par `RemoteDefinitionsExtra.lua` (l.15-45). Le handler serveur : `RemoteService.on(nom, fonction)` (`RemoteService.lua:44`).
- Textes : `src/shared/data/Strings.lua`, `StringsEn.lua` et `textes/` (noms de pack dans `manifeste.luau:302`).
- Champ de sauvegarde : aucun dans ce lot ; `ServerConfig.storeName` (l.55) et `profile.storeName` (l.19 config).
- Objets attendus dans la place : `ReplicatedStorage.Shared` (modules), `ReplicatedStorage.Remotes` (créé par le serveur), `ServerScriptService.Server`, `StarterPlayer.StarterPlayerScripts.Client` (`essayer_envoi.luau:36-37`).

## 5. Pièges et bugs vus

Chaque point est un fait lu dans le fichier, sauf mention « à prouver ».

- **B1. Doublon possible des succès « villes visitées ».** `GameEventMap.lua:146-150` (`placeReached` avec `first` et `town`) et `GameEventMap.lua:329-333` (`townVisited`) ajoutent tous deux `towns_visited`. `NpcService.lua:1121` émet `placeReached` et `NpcService.lua:1139` émet `townVisited` pour la même ville : si le payload de `placeReached` porte `town = true` (à vérifier dans `NpcService.lua:1121-1130`), le succès compte deux fois.
- **B2. Remote de créateur hors filtre debug.** `RemoteDefinitions.lua:387-394` (`ArsenalEquip`, « présent aussi en ligne ») n'est pas nommé `Debug*`, donc il est créé dans la place publiée. La seule garde est `LoadoutService.lua:803` (`canUseArsenal`, non lu dans ce lot). À vérifier : la fonction doit refuser tout joueur hors créateur.
- **B3. `getfenv` dans `controler_envoi.luau:52`.** `{ __index = getfenv() }` : la fonction n'existe pas dans Luau standard. Le même usage est dans `tools/lune/testez_lite.luau:131`, hors lot. À prouver en lançant l'outil (sans cela, la branche `chemin de fichier` de l'outil échoue à la première donnée transformée).
- **B4. Fin orpheline après `sansOption`.** `manifeste.luau:264` retire le bloc `if wanted.ProgressionService` mais laisse le `end` de `init.server.lua:320`. Effet : seulement sur le texte analysé, les `require` restent bien trouvés. Risque faible.
- **B5. Expression inutile.** `controler_envoi.luau:82` : `ici.Source = m.taille and source[m.chemin]`. Le `and` ne sert à rien ; sans effet.
- **B6. Commentaire périmé.** `ServerConfig.lua:262` dit que le profil `ancien` est « refusé dans la place Orrevane », mais aucun garde-fou n'est écrit dans `ServerConfig.lua:262-286` ni dans `init.server.lua:292-296`. Le refus n'est donc pas prouvé dans ce lot.
- **B7. Liste de remotes Debug côté serveur.** `init.server.lua:55-57` enregistre `DebugEcho` même hors Studio. Le remote n'est pas créé hors Studio (`RemoteService.lua:173-175`), le handler reste inutile.
- **B8. Drapeau mort dans les tests.** `FeatureFlags.spec.lua:23-64` garde `settingsScreen`, `footsteps`, `water` etc. comme « risqués ». Ce sont justement les drapeaux que la balade allume. Le test est cohérent, mais le commentaire `ServerConfig.lua:3` (« (proposition) ») n'a pas de suite visible.

## 6. Écarts avec le plan directeur et `GUIDE_INTERFACES_ET_JEU.md`

- Le plan (`07_ANALYSE.md` §4) demande une fiche par lot avec les objets attendus dans la place : elle est donnée en §4 ci-dessus.
- `ProjectStatus.lua` promet d'être affiché dans la console Studio au lancement (`l.2`). Aucun démarrage ne le lit dans ce lot : l'affichage est à vérifier dans `StatusReport.lua`.
- `ServerConfig.lua:14` dit que `ancien` charge l'ancien monde « hors de la place » : cohérent avec `tri.py:61`.
- `GUIDE_INTERFACES_ET_JEU.md` n'a pas été lu dans ce lot (hors périmètre, registre lot 01 non concerné). À vérifier par le pilote.

## 7. Fichiers hors lot cités mais non lus

`tools/interface/faux_roblox.luau`, `tools/lune/check_wiring.luau`, `tools/studio/envoyer_code.py`, `src/server/services/NpcService.lua` (l.1108-1140), `src/server/services/LoadoutService.lua` (l.798-813, lu partiellement), `src/shared/logic/StatusReport.lua`, `src/shared/logic/RemoteGuard.lua`, `src/shared/logic/RateLimiter.lua`, `tests/support/Loader.lua`. Dossier `.claude/envoi/` absent : `essayer_envoi` et `controler_envoi` ne peuvent pas tourner tant que `envoyer_code.py` ne l'a pas produit.
