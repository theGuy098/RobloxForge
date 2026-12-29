# Chargement paresseux des modèles de monstres

Suite de `docs/monstres_modeles.md` (chargement par zone) et de `docs/quadrupedes_integration.md` (fichiers découpés).
Cette étape décide quand charger un modèle, combien en garder en mémoire, et comment un monstre reçoit le sien.
Le service est branché sur le drapeau `monsterModels` (allumé par le profil `val_daube`) ; qui lui parle : section 8.

## 1. Stratégie

- **À la demande.** Un modèle n'est chargé que si des joueurs sont dans sa zone, ou s'approchent d'une espèce
  qui le demande. Il est déchargé dès que plus personne n'en a besoin.
- **Pas de réplication en bloc.** Les modèles chargés vivent dans `ServerStorage.MonsterModelsCache`, qui n'est jamais
  répliqué aux clients. Un GLB de zone pèse environ 10 Mo : la version précédente le rangeait dans `ReplicatedStorage`,
  où il partait à tous les joueurs, ce qui est trop lourd sur mobile.
- **Un seul monstre répliqué.** `MonsterModelService.cloneFor(monstreId)` clone côté serveur le seul nœud
  `Monstre_<id>` demandé. L'appelant parente ce clone là où le monstre apparaît. Seul ce monstre est répliqué.
- **Quadrupèdes par fichier.** Les 85 espèces tiennent dans 9 fichiers découpés. La clé de cache est le numéro d'asset
  du fichier : une espèce demande son fichier, et plusieurs espèces d'un même fichier partagent un seul chargement.
- **Repli silencieux.** Échec de `InsertService:LoadAsset`, réponse vide, délai dépassé, nœud absent : `cloneFor`
  renvoie `nil` et le monstre garde son apparence procédurale actuelle. Le joueur ne voit rien ; un `warn` part
  seulement dans les journaux serveur.
- **Jamais bloquant.** Le chargement tourne dans une tâche séparée (`task.spawn`) sous `pcall`, avec un délai maximal
  de 20 s. Un chargement qui dépasse le délai est abandonné. Si l'asset arrive plus tard, il est détruit à l'arrivée.
- **Scripts retirés.** Tout `Script` ou `LocalScript` d'un asset importé est détruit avant que le modèle soit rangé.

## 2. Plan de chargement (`ModelLoadPlan`, pur)

Fichier : `src/shared/logic/ModelLoadPlan.lua`. Fonctions `decide(demandes, etat, budget, maintenant)` et
`appliquer(etat, plan, maintenant)`. L'horloge est passée en paramètre. Aucune API Roblox.

Règles, dans l'ordre :

1. Un modèle de taille invalide, ou supérieure à `maxModeleMb`, est rejeté et n'est jamais chargé.
2. Classement : nombre de joueurs décroissant. À égalité, un modèle déjà chargé passe avant (évite les allers-retours),
   puis le plus récemment utilisé (LRU), puis la clé alphabétique (résultat déterministe).
3. On garde ce qui tient dans le budget (nombre de modèles et taille cumulée en Mo). Un modèle non chargé qui ne tient
   pas est reporté. Un modèle chargé qui ne tient plus est déchargé : le moins récemment utilisé tombe en premier.
4. Anti-pompage : un modèle déchargé ne se recharge pas avant `delaiReprise` secondes. Pendant ce délai, il ne prend
   pas de place dans le budget.
5. Cas dégradés : un budget invalide (négatif, NaN, infini) vaut 0, donc rien ne se charge. Une horloge invalide ne
   change rien à l'état.

Budget réglé dans `MonsterModelService` :

| Paramètre | Valeur | Rôle |
|-----------|-------:|------|
| `maxModeles` | 2 | modèles en mémoire serveur à la fois |
| `maxMb` | 30 | taille cumulée autorisée (estimation) |
| `maxModeleMb` | 12 | au-delà, un modèle n'est jamais chargé |
| `delaiReprise` | 120 s | délai avant de recharger un modèle déchargé ou en échec |

Tailles estimées : 10 Mo par GLB de zone (estimation de W3_T1), 7 Mo par fichier de quadrupèdes (60 Mo pour 9 fichiers).
Ce sont des estimations, à mesurer dans Studio.

## 3. Demandes (`MonsterModelLoader.demandes`, pur)

Entrée : `activite = { zones = { [zoneId] = joueurs }, especes = { [monstreId] = joueurs } }`.

- Une zone demande `zone:<zoneId>` (genre `zone`), si elle a un GLB.
- Une espèce quadrupède demande `fichier:<assetId>` (genre `fichier`), le fichier découpé qui la contient.
- Une autre espèce demande le GLB de sa zone (`zoneOf`).
- Les signalements d'une même clé s'additionnent. Un nombre non positif, NaN, infini, ou une zone ou un monstre inconnu,
  est ignoré. La liste est triée par clé.

Helpers : `cleZone(zoneId)`, `cleFichier(assetId)` (format `%.0f`, sans notation scientifique).

## 4. Service (`MonsterModelService`)

- `start()` : lance la planification toutes les 5 s. Sans effet si déjà lancé. Sans activité signalée, rien ne se charge.
- `definirActivite(activite)` : remplace l'activité connue. La table reçue est copiée. Une activité vide décharge tout
  au cycle suivant.
- `isReady(zoneId)` : vrai une fois le GLB de la zone chargé. Signature conservée.
- `cloneFor(monstreId)` : renvoie un clone du nœud du monstre, ou `nil`. Le clone n'est pas parenté.

Le service ne lève jamais d'erreur vers le reste du jeu : chaque cycle est dans un `pcall`.

## 5. Lignes de branchement (à faire par l'orchestrateur)

Le service reste non démarré tant que ces lignes ne sont pas écrites. Aucune n'est écrite ici.

**A. `src/shared/data/ServerConfig.lua`**, dans `features`, après la ligne `lootTuning = false,` :

```lua
		-- Modèles 3D de monstres chargés à la demande (ModelLoadPlan). Désactivé tant que non validé en Studio.
		monsterModels = false,
```

**B. `tests/FeatureFlags.spec.lua`** : le test compare la liste des drapeaux à ServerConfig. Sans cette ligne, il échoue.
Ajouter `"monsterModels",` :
- dans `RISKY_FLAGS`, après `"lootTuning",` (vers la ligne 29) ;
- dans `EXPECTED_FLAGS`, après `"lootTuning",` (vers la ligne 62).

**C. `src/server/init.server.lua`**, dans le bloc des `startFeature`, par exemple après la dernière ligne `startFeature(...)` :

```lua
startFeature("monsterModels", "MonsterModelService", function()
	return require(script.services.MonsterModelService)
end)
```

`startFeature` appelle `loader().start()` sous `pcall`, et le `require` est dans le même `pcall`. Un échec de chargement
du module reste donc signalé par `warn`, sans arrêter le serveur.

**D. Consommateurs (non faits ici, sans effet tant que le drapeau est à `false`).**
- Le code qui connaît la position des joueurs appelle `MonsterModelService.definirActivite({ zones = ..., especes = ... })`,
  par exemple toutes les 5 s, en comptant les joueurs par zone et par monstre proche.
- Le code qui fait apparaître un monstre (`MonsterService` ou l'équivalent serveur) appelle
  `MonsterModelService.cloneFor(monstreId)`. Si le résultat est `nil`, il garde l'apparence procédurale actuelle.
  Sinon il parente le clone là où le monstre apparaît, et le clone est répliqué avec lui.

## 6. Tests

- `tests/ModelLoadPlan.spec.lua` : 31 tests (classement, budget, taille, LRU, anti-pompage, horloge et budget invalides,
  déterminisme, `appliquer`, cycle complet).
- `tests/MonsterModelLoaderDemande.spec.lua` : 12 tests (clés de cache, demandes zone et quadrupède, cumul par fichier,
  valeurs invalides, tri).
- `tests/MonsterModelLoader.spec.lua` et `tests/MonsterModelQuadrupedes.spec.lua` : inchangés, toujours verts.

Commande : `lune run tools/lune/run_tests MonsterModel` puis `lune run tools/lune/run_tests ModelLoadPlan`.

## 7. Points à valider en Studio

- `InsertService:LoadAsset` sur les GLB de zone et les fichiers découpés : droits du créateur, ou assets publics.
- Les noms des nœuds après import. `cloneFor` cherche les quadrupèdes par nom exact : un nœud renommé par Roblox
  (encapsulation, suffixe) n'est pas trouvé et le monstre garde son apparence procédurale. Les zones passent par
  `findMonsterNode`, qui tolère `.001` et `_1`.
- Les tailles réelles en mémoire : les estimations de 10 et 7 Mo, et le budget de 30 Mo, sont à mesurer.
- Le délai de 20 s par chargement et la période de 5 s du plan : à régler sur une connexion mobile.
- Les modèles chargés sont statiques (pas de squelette ni d'animation) : la pose de `shared/logic/monstres/Poses`
  ne s'applique qu'aux gabarits de `MonsterVisuals`.

## 8. Chaîne branchée (Val d'Aube)

- `ReperesMonstresService` (drapeau `monstresVal`) pose les 8 espèces par repaires dans `Workspace.Greybox`.
- Si `monsterModels` est allumé, il signale toutes les 5 s les espèces à moins de 300 studs d'un joueur
  (`definirActivite`), puis publie le modèle chargé (`publier`) dans `ReplicatedStorage.MonsterModels.<id>`.
- Le client prend dans l'ordre : `ReplicatedStorage.MonsterVisuals.<id>` (la place), le modèle publié, les Parts.
  Une espèce présente dans `MonsterVisuals` n'est jamais téléchargée.
- Non testé dans Studio : `LoadAsset`, couleurs, taille et sens des modèles publiés.
