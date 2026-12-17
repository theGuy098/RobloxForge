# Rapport W2_T1_equilibrage : simulation d'équilibrage du combat (suggestion #29)

## 1. Fichiers

Créés (aucun fichier existant modifié) :
- `src/shared/logic/BalanceSim.lua` : module pur de simulation (joueur, monstre, TTK, temps avant mort, anomalies, courbes).
- `tests/BalanceSim.spec.lua` : 30 tests.
- `tools/lune/equilibrage.luau` : script de rapport, lancé par `lune run tools/lune/equilibrage`.
- `docs/equilibrage.md` : rapport généré (tableaux, anomalies, recommandations, limites). Ne pas éditer à la main.
- `docs/rapports_agents/W2_T1_equilibrage.md` : ce rapport.

Effet de bord sans modification de source : `sourcemap.json` a été régénéré (fichier ignoré par git).

## 2. Comportement

- `BalanceSim.playerProfile(level, classId, weaponId?, armorTier?)` : répartition équilibrée des points, bonus de classe sur Force, avancements, facteur d'arme (`ItemStats.damageFactor`), cadence de l'arme (`CombatConfig.autoAttack`), PV du joueur. Erreurs explicites pour niveau invalide, classe, arme, espèce ou tenue inconnue.
- `BalanceSim.monsterProfile(speciesId, level?)`, `BalanceSim.referenceMonster(level, boss)`, `BalanceSim.attackFraction`.
- `BalanceSim.timeToKill(attacker, defender)` renvoie `{ideal, realistic}` (realistic = ideal / 0,6).
- `BalanceSim.timeToDie(monster, player)`.
- `BalanceSim.evaluate(level, classId, options?)` : monstre normal, boss de référence ou boss réel, anomalies du point.
- `BalanceSim.speciesAnomalies()` : espèces plus faibles que la référence 10 niveaux plus bas.
- `BalanceSim.monotonyAnomalies(classId)` : dps, vie de référence, XP requise et XP par monstre doivent croître.
- `BalanceSim.progressionAt`, `BalanceSim.classIds`, `BalanceSim.MAX_LEVEL` (199).

Reconstitutions inévitables (leurs originaux sont dans des services Roblox, documentées dans le module) : `referenceDamage` (ProgressionService) et la santé des monstres (WorldService, GreyboxService). Elles sont à déplacer dans la logique pure si on veut éviter la duplication.

## 3. Branchements à faire par l'orchestrateur

Aucun. Le module n'est consommé par aucun code d'exécution : il ne touche ni `init.server.lua`, ni `init.client.lua`, ni `default.project.json`, ni `RemoteDefinitions.lua`.

## 4. Résultats des commandes

- `lune run tools/lune/run_tests BalanceSim` : 30 passés, 0 échoué.
- `lune run tools/lune/equilibrage` : 0,03 s, rapport écrit, 91 anomalies.
- `stylua` appliqué ; `selene` : 0 erreur, 0 avertissement sur les trois fichiers.
- `luau-lsp analyze` sur `src/shared/logic/BalanceSim.lua` : aucune erreur. Les avertissements `UnknownGlobal` sur le spec viennent de `expect`/`describe`/`it`, comme pour les autres specs (`--!nocheck`).

## 5. Constats principaux (détail dans docs/equilibrage.md)

- Monstre normal : TTK réaliste entre 4,4 et 6,3 s selon la classe, conforme à la cible de 4 s du combat.
- Boss réels (niveau de zone + 20) : rapport temps avant mort / TTK entre 1,3 et 2,1, sous le seuil de 3. Aucun boss signalé comme non dangereux.
- Le boss de référence à facteur 1 (utilisé pour mesurer la sensibilité) donne un rapport de 2,9 à 4,2. Il ne représente pas un boss du jeu.
- 91 espèces normales sont plus faibles que la référence 10 niveaux plus bas (54 graves, 37 moyennes). Correction chiffrée au plus à +49 % de vie (feu_follet, niveau 89). Top 12 dans le rapport.
- Arme forgée de niveau 10 : facteur de dégâts 0,60 au niveau 100 et 0,34 au niveau 199. Les armes ne suivent pas le niveau du joueur (comportement de bridage voulu, à arbitrer).
- Courbes monotones : aucune anomalie.

## 6. Limites et points fragiles

- Sans Studio : latence, portée, esquives et gardes ne sont pas modélisées ; le TTK réaliste repose sur le facteur 0,6 imposé par la spécification.
- Temps avant mort : hypothèse d'une attaque de référence (M1 à 0,65, cadence 1,7 s), borne basse sans défense. À valider en jeu.
- Compétences actives non modélisées. Armure : aucune réduction chiffrée dans les données, le paramètre est accepté mais sans effet.
- Bestiary `curves.health` ne sert à aucun calcul de combat ; elle reste à 6 % près des PV appliqués. Deux sources qui dérivent : à supprimer ou à aligner (décision de l'orchestrateur).
- Aucun monstre élite dans le bestiaire : seuls les normaux et les boss sont évalués.
- Aucune donnée de jeu modifiée : les recommandations sont à arbitrer.
