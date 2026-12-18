# Rapport W19_T1_destin : panneau du destin, spécialisation par équipement et activité (drapeau désactivé)

## 1. Fichiers créés ou modifiés

Créés (aucun fichier existant modifié) :

- `src/shared/logic/DestinyBalance.lua` (logique pure, sans appel Roblox)
- `src/shared/data/DestinyTuning.lua` (données : paliers, plafonds, spécialisations, valeurs à valider)
- `tests/DestinyBalance.spec.lua` (35 tests)
- `docs/destin_equilibrage.md` (principe, valeurs proposées, points à décider)
- `docs/rapports_agents/W19_T1_destin.md` (ce rapport)

Non touchés : `DestinyService.lua`, `Destiny.lua`, `DestinyData.lua`, `Destiny.spec.lua`, `src/client/init.client.lua`,
`src/server/init.server.lua`, `default.project.json`, `RemoteDefinitions.lua`, `docs/journal.md`.

## 2. Comportement

**DestinyBalance (pur)**, fabriqué par `DestinyBalance.new(tuning)` :
- `effectivePoints(points)` : paliers 200 pts à 1, 400 à 0,5, 800 à 0,25 ; au-delà du dernier palier, aucun gain.
- `trackBonus(points)` : `effectivePoints * perEffectivePoint`, plafonné par `trackCap`.
- `compute(specId, activity?, equipment?)` : renvoie `{type -> valeur}` (les 4 types, même à zéro) ou `nil, raison`.
  - seules les branches et emplacements de la spécialisation comptent ; le reste est ignoré sans erreur ;
  - refus : `unknown_specialization`, `negative_points`, `invalid_input` (NaN, infini, non numérique), `unknown_quality` ;
  - pondération par type, puis plafond par type (`bonusCaps`) ; les tables d'entrée ne sont jamais modifiées.
- `specializationIds()` et `hasSpecialization(id)`.

**DestinyTuning (données)** : cinq spécialisations (guerrier, gardien, artisan, explorateur, marchand), bonus par
branche et par emplacement, multiplicateurs de rareté, plafonds. Toutes les valeurs sont des hypothèses marquées
« à valider par le créateur » dans le fichier.

## 3. Lignes de branchement (NON faites, à décider par l'orchestrateur)

Aucun branchement n'a été écrit. Pour brancher plus tard, dans `src/server/services/DestinyService.lua` :

1. Ajouter en tête, après `local DestinyData = require(...)` :
   `local DestinyBalance = require(Shared.logic.DestinyBalance)`
   `local DestinyTuning = require(Shared.data.DestinyTuning)`
   `local balance = DestinyBalance.new(DestinyTuning)`
2. Pour un joueur dont le profil contient une spécialisation `data.specialization` (champ à ajouter au schéma, non fait) :
   `local bonuses, reason = balance.compute(data.specialization, data.destiny, wornRarities)`
   où `data.destiny` contient les points de branche (XP de `Destiny.lua`, à confirmer) et `wornRarities`
   associe chaque emplacement porté à sa rareté (`{ arme = "rare", casque = "commun" }`).
3. Si `reason` est non nul, ne rien appliquer et journaliser la raison. Sinon, exposer `bonuses` à `ProgressionService` / `CombatService`
   derrière le drapeau désactivé.

Remarque : les bonus de `Destiny.lua` (niveaux, `bonus`) et ceux de `DestinyBalance` se chevauchent. Il faut choisir
lequel alimente les bonus réels avant tout branchement (voir `docs/destin_equilibrage.md`, section « Points à décider »).

## 4. Résultats des commandes

- `lune run tools/lune/run_tests DestinyBalance` : **35 passés, 0 échoué**.
- `lune run tools/lune/run_tests Destiny` (spec existant, non modifié) : 6 passés, 0 échoué.
- `stylua` : formaté sur les 3 fichiers Lua.
- `selene` : **0 erreur, 0 avertissement** sur les 3 fichiers.
- `luau-lsp analyze` : aucune erreur de type. Les seuls messages sont `UnknownGlobal` sur `expect`, `describe`, `it`,
  comme dans le spec existant `Destiny.spec.lua` (convention du dépôt pour les specs).

## 5. Limites et points fragiles

- Aucune valeur n'est mesurée : paliers, plafonds, poids et bonus par pièce sont des hypothèses. Équilibrage à valider en jeu.
- Deux systèmes de progression de destin coexistent (`Destiny.lua` et `DestinyBalance.lua`) ; c'est une décision de design.
- Le choix de spécialisation par le joueur n'a pas de champ de profil ; le schéma de sauvegarde n'a pas été touché.
- La rareté des pièces doit être retrouvée depuis l'identifiant d'objet par le service ; ce lien n'existe pas encore.
- Rien n'a été testé en Studio. Les tests Lune couvrent la logique pure uniquement.
