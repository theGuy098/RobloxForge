# Reliques et paliers « new game plus » (endgame)

Tâche W19_T2 (suggestion 81, « Mode endgame »). Logique pure et données ; l'endgame reste **désactivé**.

## Où est quoi
| Rôle | Fichier |
|---|---|
| 24 reliques (6 par emplacement), paliers, bornes, drapeau `endgameEnabled = false` | `src/shared/data/RelicData.lua` |
| Équiper, retirer, changer de cycle, multiplicateurs, effets cumulés, sérialisation | `src/shared/logic/RelicFlow.lua` |
| Tests (44) | `tests/RelicFlow.spec.lua` |

## Règles
- **Emplacements** : quatre types (combat, exploration, artisanat, fortune). Une relique par type, donc quatre reliques équipées au maximum.
- **Palier** : chaque relique exige un cycle « new game plus » minimal (`requiredCycle`, de 1 à 5). Un cycle inférieur refuse l'équipement (`tier_locked`).
- **Cycles** : de 0 (partie standard) à 5. Ils ne reculent pas, donc une relique équipée reste valide une fois posée.
- **Multiplicateurs** (monstres, récompenses) : `1 + pas × cycle`, plafonnés (monstres ×2,0 ; récompenses ×1,75 au cycle 5). Un cycle hors bornes n'a pas de multiplicateur.
- **Effets** : chaque relique porte un seul effet, de montant entre 0 (exclu) et 0,25 (inclus). Deux reliques ne partagent jamais le même couple (type, montant).
- **Sauvegarde** : texte compact `c<cycle>:<id>,<id>` (ex. `c4:cendre_vive,rameau_guide`). Une sauvegarde altérée est refusée, jamais réparée.

## Codes d'erreur (stables, à traduire par l'interface)
`unknown_relic`, `already_equipped`, `tier_locked`, `slot_taken`, `not_equipped`, `invalid_cycle`, `cycle_backwards`, `malformed`.

## Pour brancher plus tard
1. Champ de profil `relics` : `{ cycle = number, equipped = { string } }`, ou directement la chaîne sérialisée.
2. Drapeau : `RelicData.endgameEnabled` doit passer à `true` seulement après branchement complet (profil, service, interface).
3. Textes : chaque relique référence `nameKey` (`relique.<id>`), à créer dans `Strings.lua`.

## Limites
- Rien de tout cela n'est branché : aucun service, aucune remote, aucune interface.
- Les valeurs d'équilibrage (paliers, pas, plafonds) sont des propositions, à valider par simulation.
- Non testé en Studio : seuls la logique pure (Lune), le typage strict (luau-lsp), le lint (selene) et le format (stylua) sont vérifiés.
