# Rapport W19_T3_arene : duels et arène PvP optionnels (suggestion #80)

## 1. Fichiers créés (aucun fichier existant modifié)

- `src/shared/logic/DuelRules.lua` : règles pures des duels (consentement, cycle de vie, issue, dégâts PvP, anti-abus).
- `src/shared/data/ArenaConfig.lua` : durées, rayon, facteurs de dégâts et bornes. Toutes les valeurs sont des hypothèses.
- `tests/DuelRules.spec.lua` : 49 tests.
- `docs/pvp_optionnel.md` : conception, cycle d'un duel, risques, éléments à fournir au futur service.
- `docs/rapports_agents/W19_T3_arene.md` : ce rapport.

## 2. Comportement

- `DuelRules.propose(context, config?)` : refuse l'auto-défi, les identifiants invalides, un joueur en quête, en donjon, déjà en duel, mort ou déconnecté, le délai entre deux défis, la revanche trop rapprochée, un instant non fini. Renvoie une invitation avec le consentement du défieur.
- `DuelRules.accept(invite, userId, context)` : seule la cible peut accepter, avant l'échéance. Renvoie un duel en attente avec le consentement des deux joueurs.
- `DuelRules.start(duel, context, config?)` : refait les contrôles (consentement, disponibilité, présence dans l'arène) et démarre le duel pour `durationSeconds`.
- `DuelRules.resolve(duel, context)` : `nil` tant que le duel continue, sinon `{ winnerId, reason }`. Motifs : `health`, `out_of_arena`, `disconnected`, `timeout`, `draw`. Les PV sont comparées en pourcentage à l'échéance.
- `DuelRules.pvpDamage(pve, config?)` : dégâts PvE × facteur borné (défaut 0,6, bornes 0,3 à 1, plafond absolu 1). Dégâts négatifs ou non finis donnent 0.
- `DuelRules.pveRewards()` : `{ xp = 0, loot = false }`. Un duel ne rapporte rien côté PvE.
- `DuelRules.isInsideArena(distance, config?)`, `DuelRules.pairKey(a, b)`, `DuelRules.isInviteOpen(invite, now)`, `DuelRules.eligibility(state)`, `DuelRules.pvpFactor(config?)` : utilitaires.

Les fonctions acceptent une configuration optionnelle, pour que les tests n'empruntent pas les valeurs d'équilibrage.

## 3. LIGNES DE BRANCHEMENT

Aucune. Le module est pur et n'est appelé par aucun fichier d'initialisation. `tests/` est pris en compte automatiquement par `run_tests`. Le futur `DuelService` devra être branché plus tard, avec ses remotes dans `RemoteDefinitions.lua`. Ce lot n'y touche pas.

## 4. Résultats des commandes

- `lune run tools/lune/run_tests DuelRules` : 49 passés, 0 échoué.
- `stylua` appliqué aux 3 fichiers Lua.
- `selene` sur les 3 fichiers : 0 erreur, 0 avertissement.
- `luau-lsp analyze` sur `DuelRules.lua` et `ArenaConfig.lua` : aucune erreur. Sourcemap généré dans le scratchpad, pas dans le dépôt.

## 5. Limites, points fragiles, à valider en Studio

- Toutes les valeurs de `ArenaConfig.lua` (délais, durée, rayon, facteur) sont des hypothèses. Elles doivent être équilibrées en jeu.
- Aucun service ni remote : la position, les PV et la présence doivent venir du serveur. Le client ne doit jamais les fournir. `docs/pvp_optionnel.md` §6 liste ce que le futur service doit fournir.
- Le délai de sortie de l'arène est nul. Un joueur qui franchit le rayon à cause de la latence perd le duel. Une marge de grâce est à évaluer après mesure.
- Les délais de défi et de revanche doivent survivre à la déconnexion, sinon un joueur les contourne en se reconnectant. La règle est documentée mais pas encore appliquée.
- Le coup PvP doit passer par le chemin serveur de `CombatService.hitPlayer`, avec le facteur `pvpDamage`. Ce branchement n'est pas fait.
- Aucune vérification en Studio, sur mobile ou sous charge.
