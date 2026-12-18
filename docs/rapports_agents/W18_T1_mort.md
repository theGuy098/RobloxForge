# Rapport W18_T1_mort : pénalité de mort douce et durabilité (drapeau désactivé)

## 1. Fichiers créés ou modifiés

Créés (aucun fichier existant modifié) :

- `src/shared/logic/DeathFlow.lua` (logique pure)
- `tests/DeathFlow.spec.lua` (41 tests)
- `src/shared/data/remotes/Death.lua` (remote `DeathState`, serveur vers client)
- `src/client/controllers/DeathController.lua` (écoute sans interface)
- `src/server/services/DeathService.lua` (service serveur, démarrage non branché)
- `docs/mort_integration.md` (lignes de branchement détaillées)
- `docs/rapports_agents/W18_T1_mort.md` (ce rapport)

Non touchés : `src/client/init.client.lua`, `src/server/init.server.lua`, `default.project.json`,
`src/shared/data/RemoteDefinitions.lua`, `src/shared/data/RemoteDefinitionsExtra.lua`,
`src/shared/data/ServerConfig.lua`, `docs/journal.md`, `DeathPenalty.lua`, `Durability.lua`, le schéma de profil.

## 2. Comportement

**DeathFlow (pur)** :
- `planPenalty(level, ecus, historique, now, dernièrePénalité)` : anti-boucle (une pénalité par 5 s), puis
  `DeathPenalty.compute` avec le nombre de morts des 10 dernières minutes. Renvoie `(pénalité, nil)` ou
  `(nil, "cooldown" | "invalid_input")`.
- `recordDeath` / `recentDeaths` : historique borné à 20 entrées, fenêtre de 600 s, horodatages invalides ou futurs ignorés.
- `wearEquipment(objetsÉquipés, pct)` : perte de `pct` % de la durabilité maximum, plancher 0, aucun objet retiré,
  doublons de `uid` ignorés, entrées invalides ignorées.
- `addXpDebt` (plafond cumulé, une dette déjà haute n'est jamais réduite) et `payXpDebt` (la dette se rembourse
  avant l'XP normale, jamais de perte de niveau).
- `respawnPoint` (dernier point sûr, sinon repli, copie) et `summary` (nombres seulement).

**DeathService** : pour chaque `Humanoid.Died`, pénalité via `DeathFlow.planPenalty`, écriture via `deps.write`
(écus retirés, dette, durabilité par objet), tombe `DeathPenalty.graveReward` si des écus sont perdus, réapparition
au `CharacterAdded` suivant via `deps.respawn`, push `DeathState`, entrée `death_penalty` dans `AuditLog`.
Si l'écriture échoue, la mort n'est pas comptée. Les tables sont vidées au départ du joueur.
`DeathService.claimGrave(player)` rend les écus d'une tombe une seule fois.

Le service ne lit ni n'écrit le profil lui-même. Tout passe par `deps` (`read`, `write`, `respawn`, `spawnPoint`,
`now` optionnel), parce que le profil n'a pas de durabilité par objet ni de dette d'XP.

## 3. Lignes de branchement à faire par l'orchestrateur

Détail dans `docs/mort_integration.md`. Résumé :

1. `src/shared/data/ServerConfig.lua`, dans `features`, après `worldEvents = false,` : `death = false,`
2. `src/shared/data/RemoteDefinitionsExtra.lua`, dans `builders`, après `require("./remotes/WorldEvents") :: any,` :
   `require("./remotes/Death") :: any,`
3. `src/server/init.server.lua`, après le bloc `startFeature("worldEvents", "WorldEventService", ...)` : un bloc
   `startFeature("death", "DeathService", ...)` qui appelle `DeathService.start({ read, write, respawn, spawnPoint })`.
   Les trois fonctions doivent être réelles : `start` lève une erreur sinon. Pas de `nil` à laisser.
4. `src/client/init.client.lua`, après le bloc `startOptional("rewards", "RewardController", ...)` :
   `startOptional("death", "DeathController", function() return require(script.controllers.DeathController) end)`

## 4. Résultats des commandes

- `lune run tools/lune/run_tests DeathFlow` : **41 passés, 0 échoué**.
- `stylua` sur les 5 fichiers Lua : formatage appliqué.
- `selene` sur les 5 fichiers Lua : 0 erreur, 0 avertissement.
- `rojo sourcemap` : régénéré sans erreur.
- `luau-lsp analyze` sur les 5 fichiers : aucune erreur de type. Restent uniquement les `UnknownGlobal`
  pour `describe`, `it` et `expect` dans `tests/DeathFlow.spec.lua`. Les specs existantes (par exemple
  `tests/DeathPenalty.spec.lua`) produisent le même avertissement : c'est la globale TestEZ, non déclarée dans le
  jeu de définitions.

## 5. Limites, points fragiles, à valider en Studio

- **Durabilité par objet et dette d'XP absentes du profil.** Le schéma n'a ni `durability` par objet, ni `xpDebt`,
  ni `lastSafe`. Le service les reçoit par `deps` et ne modifie pas le schéma. Les champs à créer sont décrits dans
  `docs/mort_integration.md` (section « Champs de profil à créer »). Ajouter ces champs est une tâche de schéma à part.
- **Tombes en mémoire seulement.** Une tombe n'est pas persistée. Si le serveur ferme avant la récupération, les écus
  perdus sont perdus. C'est le seul cas de perte définitive. Une persistance de la tombe, ou un remboursement à
  l'arrêt, est à décider avant activation.
- **Pas de déclencheur physique de la tombe.** Aucun objet n'est créé dans le monde. Le ramassage
  (`claimGrave`) n'est appelé par rien pour l'instant.
- **Réapparition.** Elle dépend de `deps.respawn`, appelé au `CharacterAdded` suivant la mort. Le calage exact
  (délai de réapparition Roblox, chargement du personnage) n'a pas pu être vérifié sans Studio.
- **Zone de départ.** Elle reste un seuil de niveau (5 et moins), comme dans `DeathPenalty`. Aucune notion de zone.
- **Horloge.** `os.time` est en secondes entières : deux morts dans la même seconde comptent comme simultanées
  pour l'anti-boucle (cooldown de 5 s, comportement voulu).
- **Non testé en Studio.** Tout le pur est testé sous Lune. `DeathService` (événements `Died`, `CharacterAdded`,
  `GetPivot`, `WaitForChild`) n'a été ni exécuté ni testé sous Roblox. Le drapeau reste à `false`.
