# Fiche 02 : sauvegarde

Lot 02, lu par `lecteur-02` (Haiku 5.5), lecture seule. Chaque fichier cité a été ouvert. Les tests ont été lus par leurs titres (`structure`), sauf les points signalés. Référence : `07_ANALYSE.md` §2 et §4.

## 1. Une ligne par fichier

Services (`src/server/`)
- `persistence/DataService.lua` : charge, verrouille, migre, valide et libère le profil joueur via ProfileStore. Expose `loadAsync`, `get`, `release`, `flush`. Appelé par init.server.lua (get, flush), AdminService, PlayerService.
- `services/PlayerService.lua` : cycle de vie joueur. `onReady` après chargement, `onLeaving` au départ. Appelle DataService.loadAsync et DataService.release.
- `services/AuditLog.lua` : tampon circulaire de 500 entrées (`configure`, `record`, `recent`, `count`) plus sortie console. Utilisé par tout le lot.
- `services/AntiCheatService.lua` : Heartbeat unique, 0,25 s, lit positions et attributs, appelle AntiCheat. `ENFORCE = false` : observation seulement. `grantGrace` appelé par DungeonLocalHost, MapTeleportService, SafeTeleport.
- `services/ErrorTelemetryService.lua` : collecte les erreurs serveur (ScriptContext.Error) et client, persiste un résumé quotidien dans le DataStore `ErrorLog_v1`. Rien en Studio.
- `services/ServerCategoryService.lua` : catégorie (Cercle) du serveur, annuaire MemoryStore, redirection TeleportAsync. Branché sur `assess` par launcher.each.

Logique partagée (`src/shared/logic/`)
- `DataSchema.lua` : schéma versionné, valeurs par défaut, 11 migrations, validation. Version courante 11.
- `DataHealth.lua` : répare les valeurs impossibles avant validation (`inspect`, `repair`).
- `FlushPolicy.lua` : décide skip, write, wait ou refuse pour un flush ; comparaison de contenus.
- `SessionRegistry.lua` : verrou local par serveur (begin, activate, release).
- `ServerAssignment.lua` : indice de puissance, hystérésis de catégorie, choix serveur. Utilisé par ServerCategoryService seul.
- `AntiCheat.lua` : détecteur de mouvement pur, plafond de vitesse par joueur, garde de cadence.
- `ErrorLog.lua` : journal d'erreurs borné, dédoublonnage, débit 20 nouveaux messages par minute.
- `RateLimiter.lua` : seau à jetons. Utilisé par RemoteService.lua:184.
- `RemoteGuard.lua` : garde des remotes (existence, arité, validation, cadence). Utilisé par RemoteService.lua:184.
- `Transaction.lua` : opérations atomiques sur un état plat. Utilisé par init.server.lua:205 (ChantierService). Le registre dit « charge par aucun profil » : faux, voir §5.
- `Validators.lua` : validateurs d'arguments réseau. Utilisé par RemoteService.lua.

Données (`src/shared/data/`)
- `PlayerDefaults.lua` : valeurs de départ (niveau 1, 0 écu, catégorie « cendre », classes lues de ClassData). Lit ProgressionData.

Tests (`tests/`, lus par titres)
- `AntiCheat.spec.lua`, `DataExtension.spec.lua`, `DataExtensionHouse.spec.lua`, `DataExtensionDestiny.spec.lua`, `DataExtensionDialogue.spec.lua`, `DataHealth.spec.lua`, `DataSchema.spec.lua`, `ErrorLog.spec.lua`, `FlushPolicy.spec.lua`, `RateLimiter.spec.lua`, `RemoteGuard.spec.lua` : titres lus.
- `ServerAssignment.spec.lua` : titres lus jusqu'à la ligne 28 (sortie tronquée).
- `SessionRegistry.spec.lua`, `Transaction.spec.lua`, `Validators.spec.lua` : titres non lus (hors de ma passe). À relire.

## 2. Fonctionnement d'ensemble

Connexion : PlayerService.handleJoin (PlayerService.lua) lance `DataService.loadAsync` en tâche séparée. Le verrou local passe par `SessionRegistry.begin` (DataService.lua:84). Le verrou entre serveurs est pris par `store:StartSessionAsync` (DataService.lua:90). Si le joueur est parti pendant l'attente, la session est fermée (DataService.lua:103-107).

Chargement : `schema.migrate` (DataSchema.lua:1081) copie le profil brut, saute les versions jusqu'à 11, puis `DataHealth.repair` répare une copie (DataService.lua:115), puis `schema.validate` (DataService.lua:116). Un profil refusé est fermé sans écriture et le joueur est expulsé (DataService.lua:122-129). Si des migrations ou réparations ont eu lieu, le contenu du profil est remplacé (DataService.lua:131-133). Puis `OnReady` est émis, et ServerCategoryService.assess, pushInitial et les autres services démarrent (init.server.lua, bloc PlayerService).

Gameplay : les services lisent `DataService.get(player)` et modifient directement le profil. Les achats et échanges qui exigent une confirmation passent par `DataService.flush` (init.server.lua, bloc monétisation vers DataService.flush ; ChantierService via Transaction.apply).

Sauvegarde forcée : `DataService.flush` (DataService.lua:213). `FlushPolicy.decide` renvoie skip si le profil est identique à la dernière sauvegarde confirmée, wait si moins de 6 s depuis la dernière écriture forcée, sinon write. Avant d'écrire, `schema.validate` (DataService.lua:241). `saveAndConfirm` attend l'accusé OnAfterSave au contenu identique, 10 s au plus. Renvoie true uniquement si confirmé. Sauvegarde automatique et fermeture : gérées par ProfileStore.

Départ : `PlayerService.handleLeave` appelle les callbacks `onLeaving`, puis `DataService.release` (lastSeen, EndSession). `OnSessionEnd` retire le profil et libère le registre (DataService.lua:139-145).

Télémétrie : `ErrorLog.record` (dédoublonnage sur signature numérique normalisée), flush au plus toutes les 60 s via UpdateAsync (ErrorTelemetryService.lua).

## 3. État de chaque système

- Chargement, verrou, validation, flush : EN LIGNE. Branché par init.server.lua (flag ProgressionService) et testé.
- Schéma v11 et migrations 1 à 11 : EN LIGNE. Tests de migration présents.
- DataHealth : EN LIGNE, avec une limite de réparation (§5, bug 1).
- FlushPolicy, SessionRegistry : EN LIGNE, appelés seulement par DataService.
- ServerAssignment, ServerCategoryService : EN LIGNE sous condition. Le service est gaté par le nom dans le profil, et `assess` ne tourne que si ProgressionService est voulu. La redirection TeleportAsync est désactivée en Studio.
- AntiCheat, AntiCheatService : PRÊT, observation seule. `ENFORCE = false` (AntiCheatService.lua:27-30). Aucune sanction réelle tant que ce drapeau reste faux.
- ErrorLog, ErrorTelemetryService : EN LIGNE. Rien en Studio. Le résumé `ErrorTelemetryService.summary` (ErrorTelemetryService.lua:217) n'a aucun appelant : DORMANT.
- AuditLog : EN LIGNE. `AuditLog.recent` (AuditLog.lua:50) n'a aucun appelant trouvé par grep : DORMANT. `AuditLog.count` non recherché.
- RateLimiter, RemoteGuard, Validators : EN LIGNE via RemoteService.
- Transaction : EN LIGNE via ChantierService (init.server.lua:205). Le registre est faux sur ce point.
- PlayerDefaults : EN LIGNE.
- DOUBLON : aucun doublon trouvé dans ce lot. `AuditLog` et `ErrorLog` ne se recouvrent pas. `RateLimiter` est réutilisé, pas redéfini.

Appel à vérifier : `service()` dans init.server.lua (lignes 60, 297) appelle-t-il `start()` sur chaque module ? `AntiCheatService.start` et `ErrorTelemetryService.start` (ErrorTelemetryService.lua) ne sont appelés nulle part dans le lot. ServerCategoryService.start (ServerCategoryService.lua) non plus. Non vérifié : le helper service() n'a pas été ouvert.

## 4. Pour brancher

- Drapeau : ProgressionService (PlayerService et sauvegarde). Sans lui, aucune sauvegarde n'est lue ni écrite (init.server.lua, commentaire « balade »).
- Nom dans le profil : AntiCheatService, ErrorTelemetryService, ServerCategoryService (flags gatés par `service()`).
- Clé du store : `ServerConfig.storeName` et `ServerConfig.sessionKeyPrefix` (ServerConfig.lua, non lu). `ServerConfig.useLiveStoreInStudio` (DataService.lua:31) : à vérifier.
- Champs du profil : tous les champs listés dans DataSchema.PlayerData (lignes 46-179). Objets attendus : aucun en place.
- Textes : aucun dans ce lot (les messages de kick viennent de ServerConfig.kickMessages).
- Remotes : aucun défini ici. RemoteGuard reçoit ses définitions de RemoteDefinitions (hors lot).

## 5. Pièges et bugs vus

1. Réparation qui peut casser la validation. DataHealth.lua:93-108 (repairedNumber) ramène un niveau impossible à 1 (DataHealth.lua:38-39, LEVEL) et un point impossible à 0. DataSchema.lua:1165 exige `total == expectedTotal` (points par niveau et points de départ). Une réparation de `level` ou `unspentPoints` seul peut donc faire échouer validate, et le joueur est alors refusé (DataService.lua:122-129). Le test DataHealth.spec.lua:206 (« sans contrainte de total ») montre que le cas est connu et non traité. À prouver : un test qui enchaîne repair puis validate sur un niveau NaN.
2. Migration 11, stockage personnel. DataSchema.lua:391-413 (moveStorage) range les quantités de `storage` dans `townStorage[val_daube].materials`. Or `storage` est documenté comme « identifiant d'objet -> nombre » (DataSchema.lua:140). HouseFlow.lua:62-85 lit et écrit `wallet.storage[item]`. Le transfert vers `materials` mélange des objets et des matériaux. À vérifier avec HouseFlow et HouseService avant d'y toucher.
3. Sauvegarde télémétrie au changement de jour. ErrorTelemetryService.lua:166-173 : sur bascule de jour, l'écriture de la veille est faite, puis `flushedCounts` reçoit les totaux du jour (ligne 150). Les erreurs survenues avant le premier flush du nouveau jour sont donc versées à la veille. Impact faible.
4. Profil vide. DataService.lua:131-133 ne remplace pas `profile.Data` si la migration renvoie le défaut sans étape ni réparation (cas de DataSchema.lua:1098). Faible : ProfileStore complète normalement le profil avec son modèle.
5. Verrou de flush. DataService.lua:222-236 : si après l'attente la décision reste « wait » (horloge reculée), le flush est refusé et journalisé, sans nouvelle tentative. Comportement voulu, à noter.
6. AntiCheat non appliqué. AntiCheatService.lua:27-30 (`ENFORCE = false`). Les snapbacks et kicks ne sont que journalisés (AntiCheatService.lua, branches snapback et kick).
7. AuditLog. AuditLog.lua : `table.remove(buffer, 1)` (à chaque entrée au-delà de 500) est O(n). Sans gravité ici.
8. Transaction, registre faux. Le registre (`lot 02`) indique « charge par aucun profil » pour Transaction.lua : init.server.lua:205 l'utilise. Corriger le registre.
9. ServerCategoryService, redirection. La redirection passe par une conversion (`(options :: any).ReservedServerAccessCode`, ServerCategoryService.lua, fonction redirect). Le commentaire dit que les types luau-lsp sont en retard. Sans effet connu.
10. DataService.lua:90 : `StartSessionAsync` n'est pas protégé par pcall. ProfileStore renvoie nil en cas d'échec ; à confirmer dans la version de ProfileStore (ServerPackages, non lu).
11. RemoteGuard : la cadence est consommée avant la vérification d'arité (RemoteGuard.lua:902-906). Intentionnel selon le commentaire de RemoteGuard.lua:902.

## 6. Écarts avec le plan

Non vérifiés : je n'ai pas lu PLAN_DIRECTEUR, GUIDE_INTERFACES_ET_JEU ni 08_PLAN.md (hors de mon lot). Ce qui suit vient du code seul :
- Le plan (et le registre) présentent AntiCheat comme un système finissant. Le code le laisse en observation (AntiCheatService.lua:27-30).
- Le registre présente Transaction comme inutilisée. Elle sert ChantierService.

## 7. Schéma : version actuelle et migrations

Version courante : 11 (DataSchema.lua:188, `CURRENT_VERSION`).

Migrations (DataSchema.lua:938-1079, dans `migrations[n]`) :
- 1 : prototype v0 (Level, Gold, LastSeen) vers forme v1.
- 2 : livres de classe et date de changement de classe.
- 3 : points de départ par stat.
- 4 : cinématique d'arrivée (introSeen).
- 5 : forge, matériaux, objets.
- 6 : artisanat, compétences, consommables.
- 7 : récompense quotidienne, tutoriel, quêtes, succès, réputation, monétisation, saison, réglages, pitié, maîtrise, cinématiques, patch.
- 8 : maison et coffre.
- 9 : récompenses de dialogue.
- 10 : spécialisation du destin.
- 11 : histoire, marque, factions, amitiés, coffres de ville, crime, maître, guilde, carnet ; déplacement de `storage` vers le Val d'Aube (voir §5, bug 2).

Pour une version 12 :
1. DataSchema.lua:188 : passer `CURRENT_VERSION` à 12.
2. Ajouter les nouveaux champs au type `PlayerData` (DataSchema.lua:46-179).
3. Ajouter une fonction `xxxDefaults()` (modèle : `worldDefaults`, DataSchema.lua:371) et l'appeler dans `default` (DataSchema.lua:885-935).
4. Ajouter `migrations[12]` (DataSchema.lua, après 1078), en ne remplissant que les champs absents, sur le modèle de 9 et 10.
5. Ajouter les bornes dans `DataSchema.LIMITS` (DataSchema.lua:198-268).
6. Ajouter la validation dans `validate` (DataSchema.lua:1127-1385), avant `return true`.
7. Ajouter la réparation dans DataHealth (`checkWorld`, DataHealth.lua:1100 ; ou `checkProfile`, DataHealth.lua:1231-1293) sans jamais remettre à zéro un acquis.
8. Tests : DataExtensionDestiny.spec.lua:36 vérifie « la version courante est 11 ». Il faudra le mettre à jour. Les tests de migration (DataExtension*.spec.lua) énumèrent les versions : à compléter.
9. Ne pas toucher PlayerDefaults ni le nom du store sans décision.

## 8. Ce qu'il faut prouver avant de modifier

- Bug 1 : test de repair puis validate sur un niveau NaN.
- Bug 2 : lire HouseFlow et HouseService sur `wallet.storage`.
- Appel à `start()` : ouvrir le helper `service()` dans init.server.lua.
- ServerConfig.useLiveStoreInStudio et storeName : lire ServerConfig.lua.
