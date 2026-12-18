# Rapport W9_T4_boss : phases de boss et télégraphes (service serveur, rendu client, drapeau)

## 1. Fichiers créés (aucun fichier existant modifié)

- `src/shared/logic/BossTelegraphPlan.lua` (pur)
- `tests/BossTelegraphPlan.spec.lua`
- `src/shared/data/remotes/BossPhases.lua` (remotes `BossPhaseChanged`, `BossTelegraph`)
- `src/server/services/BossPhaseService.lua`
- `src/client/controllers/BossTelegraphController.lua`
- `docs/boss_integration.md`
- `docs/rapports_agents/W9_T4_boss.md` (ce fichier)

Lus seulement, non modifiés : `src/server/services/MonsterService.lua`, `src/client/controllers/VfxPlayer.lua`,
`src/client/controllers/combat/CombatFx.lua`, `src/shared/logic/BossPhases.lua`, `src/shared/logic/Telegraph.lua`,
`src/shared/data/BossPhaseData.lua`, `src/client/controllers/QualitySafe.lua`.

## 2. Comportement

- **Identification d'un boss** : partie du dossier `Workspace.Greybox` avec l'attribut `Boss = true` (méthode
  de `BossBar` et `WorldService`). Identifiant : attribut `Species`, clé de `BossPhaseData.bosses`. PV :
  attributs `Health` et `MaxHealth`.
- **Service** (`BossPhaseService.start()`, idempotent) : tick de 0,25 s. Machine `BossPhases` par boss. Phases
  publiées par l'attribut `BossPhase` et par `BossPhaseChanged`. Enrage par `BossEnraged`. Aucune annonce
  pendant la transition (invulnérable). Annonce des compétences nommées toutes les 9 s divisées par la cadence
  de phase, en rotation déterministe. Annonce seulement si un joueur est à 150 studs au plus. Attribut
  `BossTelegraph` = nom de la compétence, vidé à la fin de la dernière zone. Signature toujours en `rouge`.
  Aucun dégât, aucune invocation : les évènements `summon` sont ignorés.
- **Plan** (`BossTelegraphPlan.build`) : compétence + phase + ancres (boss, cible, devant) + instant de départ →
  zones en coordonnées du monde. Préavis affiché = `max(windup, 0,9)` (`TELEGRAPH_MIN_TOUCH`), appliqué à
  l'affichage uniquement. Décalage `delay` par zone. Danger par phase (jaune, orange, rouge), ou imposé.
  Retourne `nil` et une raison si la compétence est invalide, sans lever d'erreur.
- **Contrôleur** (`BossTelegraphController.start()`, idempotent) : écoute les deux remotes dans une tâche séparée.
  Chaque zone est dessinée à son instant de départ, en parts minces, ancrées, sans collision ni requête, dans
  le dossier `Workspace.BossTelegraphs`. Hauteur du sol par raycast depuis 600 studs (y = 0 sans sol). Motifs :
  solid (Neon), striped (Neon transparent), dotted (ForceField). Nombre de tranches réduit par
  `QualitySafe.densityScale()` (plancher 0,25), plafond de 90 parts par zone. Chaque zone est retirée après sa
  fin. Un changement de phase retire les zones du boss. Tout rendu est protégé par `pcall`.

## 3. Lignes de branchement à faire par l'orchestrateur

Le branchement n'a pas été écrit. Aucune de ces lignes n'est active tant que le drapeau reste `false`.

1. **`src/shared/data/RemoteDefinitionsExtra.lua`**, dans la table `builders` (vers la ligne 16), ajouter après
   la ligne `-- require("./remotes/Exemple"),` :
   ```lua
   	require("./remotes/BossPhases"),
   ```
   Sans cette ligne, les remotes `BossPhaseChanged` et `BossTelegraph` n'existent pas et le service ne fait
   rien côté client.

2. **`src/shared/data/ServerConfig.lua`**, dans `features = { ... }`, après la ligne `audioMix = false, ...` :
   ```lua
   		bossTelegraph = false, -- annonces de phase et télégraphes des boss : à laisser désactivé tant que les compétences ne frappent pas
   ```

3. **`src/server/init.server.lua`**, après le bloc `local ErrorTelemetryService = optional(...)` (vers la ligne 27) :
   ```lua
   local BossPhaseService = optional("BossPhaseService", function()
   	return require(script.services.BossPhaseService)
   end)
   ```
   Puis, après la ligne `ServerCategoryService.start()` (vers la ligne 176) :
   ```lua
   if BossPhaseService and ServerConfig.features.bossTelegraph then
   	local ok, err = pcall(BossPhaseService.start)
   	if not ok then
   		warn("[RobloxForge] BossPhaseService : " .. tostring(err))
   	end
   end
   ```

4. **`src/client/init.client.lua`**, après le bloc `startOptional("audioMix", ...)` (vers la ligne 79) :
   ```lua
   startOptional("bossTelegraph", "BossTelegraphController", function()
   	return require(script.controllers.BossTelegraphController)
   end)
   ```

Optionnel, hors périmètre de cette tâche : `src/client/ui/BossBar.lua` peut écouter `BossPhaseChanged` pour afficher
le nom de la phase.

## 4. Résultats des commandes

- `lune run tools/lune/run_tests BossTelegraphPlan` : **22 passés, 0 échoué**.
- `stylua` sur les 5 fichiers Lua créés : formaté.
- `selene` sur les 5 fichiers Lua créés : **0 erreur, 0 avertissement**.
- `rojo sourcemap default.project.json -o sourcemap.json` : exécuté (fichier ignoré par git).
- `luau-lsp analyze` sur les 5 fichiers : **0 erreur de type**. Seules restent les remontées de globaux TestEZ
  (`describe`, `it`, `expect`) dans le spec, comme pour les autres specs du dépôt.
- Suite complète non lancée (consigne : filtre seulement).

## 5. Limites, points fragiles, à valider en Studio

- **Attaques non frappées.** Les compétences nommées n'ont pas encore de logique de frappe (le rapport W3_T3
  le signale déjà). Activer `bossTelegraph` avant cette logique affiche des zones qui ne font rien. Le drapeau
  doit rester à `false` jusqu'à ce qu'un service frappe ces zones.
- **Écart de plancher.** La consigne impose `TELEGRAPH_MIN_TOUCH = 0,9`. `Telegraph.minWindup` demande 1,15 s
  pour une attaque « lourd » sur tactile. Les compétences de `BossPhaseData` font 1,2 s et passent les deux
  règles ; un test vérifie `Telegraph.validate(..., true)` sur chaque compétence réelle. Le plancher de 0,9 s
  s'applique seulement à l'affichage.
- **Préavis inférieurs à 0,9 s.** Ils concernent les attaques génériques (`m1`, `charge`, `cone`), que ce
  service n'annonce pas. Non traité ici.
- **Identification.** Le dossier `Greybox` est la seule source. Si un boss vit ailleurs, il ne sera pas suivi.
- **Mort et réapparition.** Un boss mort est remis à la phase 1. Une réapparition sur le même modèle repart de
  zéro. Un nouveau modèle est suivi comme un nouveau boss.
- **Motifs.** La lisibilité du motif `dotted` (ForceField) et `striped` reste à valider sur écran.
- **Hauteur du sol.** Le rayon part de 600 studs : un relief plus haut ou un terrain absent donnent y = 0.
- **Performances.** Le balayage de `Greybox` tourne toutes les 0,25 s. Coût à mesurer avec beaucoup de monstres.
- **Non vérifié en Studio** : rendu des zones, précision au sol, lisibilité sur mobile, diffusion des remotes.
