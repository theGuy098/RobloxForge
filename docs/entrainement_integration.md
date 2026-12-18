# Mannequin d'entraînement et mode spectateur : branchement

Ce document décrit ce que livre la tâche W14_T1 et ce qui reste à brancher. **Rien ne démarre seul** : le
drapeau `ServerConfig.features.training` est à `false`, et aucun fichier de démarrage n'appelle les services.

## Fichiers livrés

| Fichier | Rôle |
|---|---|
| `src/shared/logic/TrainingFlow.lua` | Règles pures : décision de spectate, fin de spectate, relevé envoyé, lecture côté client, cadence, position. |
| `tests/TrainingFlow.spec.lua` | 40 tests du module pur. |
| `src/shared/data/remotes/Training.lua` | Remotes : `TrainingStats`, `SpectateRequest`, `SpectateStop`, `SpectateState`. |
| `src/server/services/TrainingDummyService.lua` | Mannequin serveur : cible ancrée près de la ville de départ, dégâts comptés par joueur. |
| `src/server/services/SpectateService.lua` | Mode spectateur serveur : validation de la demande, arrêt automatique. |
| `src/client/controllers/TrainingController.lua` | Client sans interface : garde le dernier relevé et prévient les abonnés. |

Modules réutilisés et non modifiés : `logic/TrainingDummy.lua` (compteur de dégâts, déjà livré par W6_T2),
`logic/Spectate.lua` (ordre des joueurs et options de relance, déjà livré par W6_T2), `server/services/CombatService.lua`,
`server/services/PartyService.lua` (lecture seule), `server/remotes/RemoteService.lua`.

## Comment le mannequin reçoit les coups

Aucune modification de `CombatService`. Le mannequin est enregistré comme une cible par l'API existante
`CombatService.registerFoes(provider)`. Les attaques des joueurs (`CombatActionService`, `SkillService`) appellent
déjà `foe.damage(montant, joueur)` sur les cibles trouvées par `CombatService.foesNear` : le mannequin reçoit donc
les coups sans rien ajouter au code de combat.

- `alive()` renvoie toujours vrai : le mannequin ne meurt pas.
- `damage(montant, joueur)` appelle `TrainingDummyService.registerHit(joueur, montant, os.clock())`.
- Le mannequin n'appartient à aucune liste de monstres ni de boss. `MonsterService.onFoeHit` ignore une cible sans corps
  de monstre, donc aucune interruption d'attaque, aucun butin, aucune XP.
- Les dégâts sont comptés par joueur : un `TrainingDummy` (logique pure) par identifiant utilisateur.

## Relevés envoyés au client

`TrainingStats` (serveur vers client), au format de `TrainingFlow.statsPayload` :
`total`, `hits`, `maxHit`, `dps5`, `dps15`, `combatSeconds`, `barPercent`, et `report` (texte du bilan, présent seulement
à la fin d'un combat).

- Au premier coup, puis au plus une fois toutes les `TrainingFlow.PUSH_INTERVAL` secondes (0,5 s).
- Un bilan de combat part toujours, même hors cadence.
- Un combat s'arrête après `TrainingDummy.DEFAULTS.resetAfter` (8 s) sans coup : une boucle de 1 s, dans
  `TrainingDummyService`, envoie alors le bilan.
- Côté client, `TrainingFlow.readPayload` contrôle la forme ; un relevé mal formé est ignoré avec un avertissement.

## Mode spectateur

### Demande
`SpectateRequest(targetUserId)` (client vers serveur, 3 demandes de rafale, 0,5 par seconde ensuite).
Le serveur accepte si et seulement si, dans `TrainingFlow.canSpectate` :

1. l'identifiant est un entier valide, différent du sien ;
2. la cible est sur le serveur ;
3. le demandeur est mort (personnage absent ou vie nulle) ;
4. la cible est vivante ;
5. les deux joueurs ont le même identifiant de groupe (`PartyService.groupIdOf`) ;
6. la cible n'est pas en donjon privé.

Un refus renvoie `SpectateState` avec `active = false` et un code de raison
(`soi_meme`, `pas_mort`, `cible_morte`, `hors_groupe`, `donjon_prive`, `cible_introuvable`, `cible_invalide`).

### Arrêt
`SpectateStop` arrête à la demande. Un contrôle toutes les secondes arrête aussi le mode, avec la raison
(`relance`, `cible_deconnectee`, `cible_morte`, `hors_groupe`, `donjon_prive`). Chaque arrêt envoie `SpectateState`
avec `active = false`.

### Pourquoi pas de consentement hors groupe
Le cahier des charges parle d'une « cible consentante ». Aucun remote de consentement n'existe, et ajouter une
invitation de spectateur dépasse le périmètre de la tâche. Le mode est donc limité au groupe : c'est la
seule relation acceptée, et elle sert de consentement implicite.

### Donjon privé : point fragile
Aucun service de donjon ne publie encore son état. `SpectateService` lit l'attribut `InPrivateDungeon` sur le joueur
(`player:GetAttribute("InPrivateDungeon") == true`). Tant que rien ne le pose, aucun joueur n'est considéré en donjon privé.
Le service de donjon, quand il existe, doit poser cet attribut à l'entrée et le retirer à la sortie.

## Branchement à faire par l'orchestrateur

Ces lignes ne sont pas écrites par cette tâche. Dans l'ordre :

1. `src/shared/data/RemoteDefinitionsExtra.lua`, dans la table `builders`, après `require("./remotes/House") :: any,` :
   `require("./remotes/Training") :: any,`
2. `src/shared/data/ServerConfig.lua`, dans `features`, après `lootTuning = false,` :
   `training = false, -- mannequin d'entraînement et mode spectateur : à valider en Studio`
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

Dépendances à respecter :
- `SpectateService` lit `PartyService.groupIdOf`. Sans le drapeau `social`, aucun groupe n'existe : le spectateur est
  alors toujours refusé (échec fermé). Activer `training` sans `social` ne casse rien, mais le mode ne sert à rien.
- Le mannequin est posé sous `Workspace.World` s'il existe, sinon sous `Workspace`.

## Ce qui reste à valider en Studio

- Position du mannequin : `ContinentData.start` plus `startZone.towns[1]`, décalé de `TrainingFlow.OFFSET` (14 studs) ;
  hauteur calculée avec `TerrainService.sample` et `groundOffset`.
- Coups réels : vérifier qu'une attaque de compétence et une attaque de zone sur le mannequin font bien monter le total,
  et qu'un monstre voisin ne le touche pas.
- Aspect du libellé (`BillboardGui`, police `GothamBold`) et lisibilité sur mobile.
- Absence de butin et d'XP après plusieurs combats.

## Limites connues

- **Pas de caméra** : `SpectateState` arrive au client, mais aucun contrôleur ne déplace la caméra vers la cible.
  Le contrôleur caméra est hors périmètre ; `TrainingController` n'expose que le DPS.
- **Pas d'interface** : le relevé est disponible par `TrainingController.latest()` et `onUpdate`, sans écran.
- **Consentement** : voir ci-dessus, seul le groupe est accepté.
- **Donjon privé** : attribut non encore posé par le jeu.
- **Constantes de conception** : `PUSH_INTERVAL`, `OFFSET`, la cadence des remotes et le délai de fin de combat
  (8 s) sont des valeurs à ajuster en jeu.
