# Cinématiques : branchement (tâche W10_T5_cine)

Le contrôleur de cinématiques est livré **désactivé** : aucun démarrage automatique. Les lignes
ci-dessous sont à ajouter par l'orchestrateur, dans l'ordre. Rien n'a été vérifié en Studio.

## 1. Fichiers livrés

| Fichier | Rôle |
|---|---|
| `src/shared/logic/CinematicFlow.lua` | Règles pures : décision serveur, marquage « déjà vu », durée plafonnée, restitution caméra, nettoyage du contexte. |
| `tests/CinematicFlow.spec.lua` | 31 tests. |
| `src/shared/data/remotes/Cinematics.lua` | Remotes `CinematicPlay` (serveur vers client) et `CinematicSeen` (client vers serveur). |
| `src/server/services/CinematicService.lua` | `play(player, id, anchor?, yaw?, context?)` et `start()`. |
| `src/client/controllers/CinematicController.lua` | Écoute `CinematicPlay`, joue via `CinematicPlayer`, envoie `CinematicSeen`. |

## 2. Lignes à brancher

1. `src/shared/data/ServerConfig.lua`, dans `features` (après `social = false,`) :
   ```lua
   cinematics = false, -- cinématiques de ville et de boss : à valider en Studio avant activation
   ```
2. `src/shared/data/RemoteDefinitionsExtra.lua`, dans la liste `builders` (après `require("./remotes/BossPhases") :: any,`) :
   ```lua
   require("./remotes/Cinematics") :: any,
   ```
   Sans cette ligne, `CinematicPlay` n'est pas créé et `CinematicSeen` n'est pas reçu.
3. `src/server/init.server.lua`, après le bloc `startFeature("bossTelegraph", "BossPhaseService", ...)` :
   ```lua
   startFeature("cinematics", "CinematicService", function()
   	return require(script.services.CinematicService)
   end)
   ```
   (`RemoteService.start` est appelé plus haut : les handlers sont enregistrés après, ce qui est correct.)
4. `src/client/init.client.lua`, dans le bloc des `startOptional`, après le bloc `social` :
   ```lua
   startOptional("cinematics", "CinematicController", function()
   	return require(script.controllers.CinematicController)
   end)
   ```
5. Déclenchements (côté serveur, dans le code qui détecte l'entrée en ville ou l'approche d'un boss) :
   `CinematicService.play(player, "ville_<id>", centreVille, 0, { groupSize = ... })` sur `enterTown:<id>`,
   et `CinematicService.play(player, "boss_<id>", positionBoss, yawBoss, { inCombat = false, ... })` sur
   `bossAggro:<id>`, **avant** le passage en combat. Le centre vient de `ContinentData.cities`.

## 3. Points non résolus (à traiter avant activation)

- **Profil côté client** : `CinematicPlayer.setSeen(texte)` doit recevoir `profil.cinematicSeen` au chargement.
  `CinematicController` ne le fait pas (aucune source de profil côté client connue ici). Sans cela, le client
  peut rejouer une ville déjà vue (le serveur la refuse, mais l'envoi a lieu si `context.replay` est posé).
- **Invulnérabilité** : `playerInvulnerable = true` est une donnée. Personne ne l'applique encore. Le serveur
  doit la poser pendant la lecture (le client ne peut pas la garantir).
- **Mouvement réduit** : le lecteur lit l'attribut `ReducedMotion` du joueur et `GuiService.ReducedMotionEnabled`.
  Aucun code ne pose l'attribut : le réglage « Réduire les mouvements » (`settings.accessibility.reduceMotion`)
  n'atteint donc pas la cinématique. À brancher (un `SetAttribute("ReducedMotion", ...)` au chargement des réglages).
- **Musique** : `MusicController` doit lire `LocalPlayer:GetAttribute("CinematicDucking")`.
- **Libellé « Passer »** : en dur dans `CinematicPlayer.lua`, à déplacer dans `shared/data/Strings.lua`.
- **Tap long** : le bouton « Passer » est un simple clic (44 px), plus Espace et Entrée. Pas de tap long.
- **Fin de lecture** : `CinematicSeen` part à la fin, y compris si l'utilisateur a passé la cinématique.
  La fin est aussi signalée quand la mise en place échoue (rappel `onDone` appelé dans `abandon`) : une
  cinématique jamais affichée peut alors être marquée vue. Cas rare (caméra ou PlayerGui absent).
- **Ancre** : si le serveur n'envoie pas d'ancre, le client prend la racine du personnage, ce qui n'est pas
  le centre de la ville. Les appels serveur doivent toujours fournir l'ancre.
- **Cadrages** : hérités de `CinematicData` (non vérifiés en Studio), épithètes des boss à valider.
