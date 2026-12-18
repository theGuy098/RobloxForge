# Rapport W19_T2_reliques

## 1) Fichiers
- Créés : `src/shared/data/RelicData.lua`, `src/shared/logic/RelicFlow.lua`, `tests/RelicFlow.spec.lua`, `docs/reliques_endgame.md`, `docs/rapports_agents/W19_T2_reliques.md`.
- Modifiés : aucun fichier existant.

## 2) Comportement
- 24 reliques, six par emplacement (combat, exploration, artisanat, fortune), identifiants stables, `nameKey` `relique.<id>`, palier requis de 1 à 5, un effet borné (≤ 0,25), sans doublon (type, montant).
- `RelicFlow.new(RelicData)` : `emptyState`, `validate`, `equip`, `unequip`, `setCycle`, `multipliers`, `totalEffect`, `serialize`, `deserialize`. Chaque transition renvoie un nouvel état ou `nil` + code d'erreur stable.
- Paliers « new game plus » : cycles 0 à 5, ne reculant pas. Multiplicateurs monstres (pas 0,2, plafond 2,0) et récompenses (pas 0,15, plafond 1,75).
- Sauvegarde compacte `c<cycle>:<ids>`, relue en repassant chaque relique par `equip` (une sauvegarde altérée est refusée).

## 3) Lignes de branchement (aucune écrite, à faire par l'orchestrateur)
- Profil (tâche de profil) : ajouter le champ `relics` (`{ cycle = number, equipped = { string } }` ou chaîne sérialisée `c<cycle>:<ids>`), valeur par défaut `{ cycle = 0, equipped = {} }`.
- Drapeau : `RelicData.endgameEnabled` reste `false`. Ne le passer à `true` qu'après branchement du service et de l'interface.
- Textes : créer les clés `relique.<id>` dans `src/shared/data/Strings.lua` (24 entrées) lors du branchement.

## 4) Résultats des commandes
- `lune run tools/lune/run_tests RelicFlow` : **44 passés, 0 échoué**.
- Contrôle de la harnais : une mutation volontaire (24 → 25) est bien signalée en échec ; le fichier de mutation a été supprimé.
- `stylua` : formatté (rc 0). `selene` : 0 erreur, 0 avertissement. `rojo sourcemap` : OK. `luau-lsp analyze` sur `RelicData.lua` et `RelicFlow.lua` : 0 erreur.

## 5) Limites et points fragiles
- Aucun branchement : ni service, ni remote, ni interface, ni profil.
- Choix de conception à valider : `setCycle` refuse de reculer (`cycle_backwards`) ; les paliers de cycle sont proposés, pas issus d'une simulation ; les effets sont des montants relatifs génériques (le moteur de combat devra les interpréter).
- À valider en Studio (non fait) : aucune exécution en jeu, aucun test d'interface.
