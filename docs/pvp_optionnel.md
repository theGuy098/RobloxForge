# PvP optionnel : duels et arène (suggestion #80)

Statut : règles pures livrées, service non branché. Aucune valeur n'a été validée en jeu ni dans Studio.

## 1. Principes

- **Optionnel.** Le PvP n'est jamais imposé. Un joueur qui ne défie pas et n'est pas défié ne voit aucun effet.
- **Isolé du PvE.** Un duel ne rapporte ni XP ni butin PvE (`DuelRules.pveRewards()`). Les dégâts PvP sont un facteur borné des dégâts PvE, réglé séparément (`ArenaConfig`).
- **Consentement mutuel.** Le défieur consent en envoyant l'invitation, la cible en acceptant. Sans les deux, le duel ne démarre pas.
- **Pas de duel pendant une quête ou un donjon.** Un joueur en quête, en donjon, déjà en duel, mort ou déconnecté ne peut ni défier ni être défié.

## 2. Fichiers

- `src/shared/logic/DuelRules.lua` : règles pures, aucun appel Roblox. Les instants, la présence et les points de vie sont fournis par l'appelant.
- `src/shared/data/ArenaConfig.lua` : durées, rayon, facteurs. Toutes les valeurs sont des hypothèses.
- `tests/DuelRules.spec.lua` : 49 tests.

## 3. Cycle d'un duel

1. `DuelRules.propose(context)` : vérifie l'identité, la disponibilité des deux joueurs, le délai entre deux défis et le délai de revanche entre la même paire. Renvoie une invitation expirant après `inviteSeconds`.
2. `DuelRules.accept(invite, userId, context)` : seule la cible peut accepter, avant l'échéance. Renvoie un duel en attente, avec le consentement des deux joueurs.
3. `DuelRules.start(duel, context, config?)` : refait tous les contrôles (consentement, disponibilité, présence dans l'arène) et démarre le duel pour `durationSeconds`.
4. `DuelRules.resolve(duel, context)` : à chaque tick serveur, renvoie `nil` tant que le duel continue, sinon `{ winnerId, reason }`.

Motifs de fin, dans l'ordre de priorité pour un perdant : `health` (PV à 0 ou non fini), `out_of_arena` (hors du rayon), `disconnected`. Si les deux perdent au même instant, le résultat est un match nul (`winnerId = nil`, `reason = "draw"`). À l'échéance, la plus grande part de PV l'emporte ; à égalité, c'est un nul. Les parts de PV sont comparées en pourcentage, car deux joueurs de niveaux différents n'ont pas la même barre de vie.

## 4. Dégâts PvP

`DuelRules.pvpDamage(pveDamage)` = dégâts PvE × facteur. Le facteur est borné par `pvpDamageFactorMin` et `pvpDamageFactorMax`, et par un plafond absolu de 1 : un duel ne peut jamais être plus violent que le PvE, même si la configuration l'autorise. Un facteur non fini tombe sur le minimum. Des dégâts négatifs ou non finis donnent 0.

## 5. Anti-abus

- Défi contre soi-même : refusé.
- Délai entre deux défis du même joueur (`challengeCooldownSeconds`) : refusé. Un horodatage incohérent est refusé aussi.
- Revanche immédiate contre le même adversaire (`rematchCooldownSeconds`, clé de paire `DuelRules.pairKey`) : refusée.
- Duel pendant une quête ou un donjon, ou alors que l'un des deux est déjà en duel : refusé.
- Invitation expirée : refusée à l'acceptation.
- Instant non fini : refusé partout.

## 6. Ce que le futur DuelService doit fournir

- Une source de vérité serveur pour `inQuest`, `inDungeon`, `inDuel`, `connected`, `health`, `maxHealth` et `inArena`. Le client ne doit jamais envoyer ces valeurs.
- Le calcul de `inArena` : `DuelRules.isInsideArena(distance)` avec la distance au centre de l'arène, mesurée côté serveur.
- Une horloge serveur (`os.clock()` ou équivalent) passée en `now`. Aucun instant ne vient du client.
- Une table de `lastChallengeAt` par UserId et de `lastPairDuelEndedAt` par `pairKey`. Ces entrées ne doivent PAS être effacées à la déconnexion : sinon un joueur contourne le délai en se reconnectant. Elles peuvent être purgées une fois le délai le plus long écoulé.
- Les remotes de défi, d'acceptation et de fin de duel, déclarées dans `RemoteDefinitions.lua` avec validation d'entrée (identifiants entiers, pas de rafale).
- Application des dégâts PvP par le même chemin que `CombatService.hitPlayer`, en remplaçant le coup PvE par `pvpDamage`, sans gain d'XP ni de butin.
- Journal d'audit (`AuditLog.record`) pour chaque défi, acceptation, début et fin de duel.

## 7. Risques

- **Triche.** La position et les PV viennent du client s'ils ne sont pas revalidés. Le détecteur anti-triche (`AntiCheat.lua`) ne couvre que la vitesse et les téléportations. Il faut revalider côté serveur la distance à l'arène et la portée des coups.
- **Lag.** Un joueur qui franchit le rayon à cause d'une latence perd le duel. Une marge de sortie (délai de grâce avant `out_of_arena`) est à envisager après mesure en jeu. Elle n'est pas dans les règles actuelles, qui appliquent la défaite immédiatement.
- **Mobile.** Le défi et l'acceptation doivent se faire en un seul geste, avec une fenêtre d'invitation lisible. Les 30 s d'invitation sont une hypothèse.
- **Abus de revanche.** Le délai de revanche et les récompenses nulles limitent le farm, mais ne l'empêchent pas entre deux comptes.
- **Équilibrage.** Facteur de dégâts, durée, rayon et délais sont à régler séparément du PvE, en jeu uniquement.

## 8. Hypothèses à valider

Toutes les valeurs de `src/shared/data/ArenaConfig.lua` : `inviteSeconds`, `challengeCooldownSeconds`, `rematchCooldownSeconds`, `durationSeconds`, `arenaRadius`, `pvpDamageFactor` et ses bornes.
