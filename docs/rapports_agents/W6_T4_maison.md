# Rapport W6_T4_maison : maison personnelle (suggestion 69) et points d'intérêt (suggestion 47)

## 1. Fichiers créés (aucun fichier existant modifié)

- `src/shared/data/HouseData.lua` : niveaux de maison (3), catégories et limites, catalogue de 33 meubles.
- `src/shared/logic/HousePlan.lua` : pose, retrait, déplacement, validation, sérialisation (pur).
- `tests/HousePlan.spec.lua` : 37 tests (catalogue inclus).
- `src/shared/logic/Storage.lua` : coffre personnel au-dessus de `Transaction` (pur).
- `tests/Storage.spec.lua` : 20 tests, dont une propriété sur 300 séquences déterministes.
- `src/shared/data/PoiExtraData.lua` : 22 points d'intérêt, zones réelles (centres des régions de `ContinentData`).
- `src/shared/logic/PoiExtra.lua` : placement déterministe par graine, contrôle de cohérence (pur).
- `tests/PoiExtra.spec.lua` : 18 tests.
- `docs/maison_atelier_poi.md` : plan de la maison (schéma ASCII), catalogue, règles, intégration, limites.
- `docs/rapports_agents/W6_T4_maison.md` : ce rapport.

Non touchés : `src/client/init.client.lua`, `src/server/init.server.lua`, `default.project.json`,
`src/shared/data/RemoteDefinitions.lua`, `docs/journal.md`, `src/shared/logic/Transaction.lua` (lu seulement),
`src/shared/logic/Durability.lua` et `Enchanting.lua` (lus seulement), `PoiData.lua`, `PoiPlan.lua`, `PoiBuilder.lua`,
`PoiService.lua`. Le `sourcemap.json` régénéré est ignoré par git.

## 2. Résumé du comportement

**Maison (HousePlan).** La maison de base fait 40 x 40 studs (20 x 20 cellules de 2 studs) ; deux agrandissements
donnent 20 x 28 puis 28 x 28 cellules. Les trois niveaux correspondent aux capacités de coffre 60, 120 et 200.
`place(layout, id, cell, rot)` renvoie un nouveau plan, ou `nil` et la raison. Il refuse : hors de la pièce,
chevauchement, recouvrement du seuil ou de la cellule devant la porte, meuble « mur » qui ne touche aucun bord,
dépassement de la limite de catégorie, maison pleine (60 meubles), et tout meuble ancre (établi, coffre) qui
deviendrait inaccessible depuis la porte (parcours en largeur). `remove`, `move`, `validate` (rejeu des poses)
complètent l'API. `encode` / `decode` produisent `niveau;index,x,z,rot;...` ; `decode` re-valide le plan lu.
Pour 60 meubles, le texte reste sous 2 Ko (testé). Aucune horloge, aucun hasard.

**Coffre (Storage).** Un état plat unique `sac:<objet>` / `coffre:<objet>` compatible avec `Transaction`.
`transferOps` renvoie les opérations ; `deposit`, `withdraw`, `transfer` les appliquent tout ou rien. Le coffre
compte des emplacements (pile de 99 objets identiques). `list` trie par rang injecté puis par identifiant.
Les refus (montant absurde, identifiant invalide, capacité dépassée) laissent l'état intact.

**Points d'intérêt (PoiExtra).** `place(zone, seed, count, isBlocked)` : positions déterministes dans un
rectangle, espacées de 160 studs, hors de `isBlocked(x, z)` fourni par l'appelant. Nombre plafonné à 50, essais
bornés. `problems(poiKinds, regions)` détecte doublons, collisions avec `PoiData`, types et régions inconnus,
zones décalées, niveaux et récompenses absurdes.

## 3. Lignes de branchement à faire par l'orchestrateur

Aucune ligne n'a été écrite dans un fichier interdit. Les lignes suivantes sont à ajouter plus tard, quand le
serveur de maison existera :

- `src/shared/data/RemoteDefinitions.lua` : déclarer `HouseEnter`, `HousePlace`, `HouseMove`, `HouseRemove`,
  `StorageMove` (client vers serveur) et `HouseState` (serveur vers client). Détail dans `docs/maison_atelier_poi.md`, section 8.
- `src/server/services/PoiService.lua` (plus tard) : `local PoiExtra = require(Shared.logic.PoiExtra)` et
  `local PoiExtraData = require(Shared.data.PoiExtraData)`, puis un appel à `PoiExtra.place` par entrée de
  `PoiExtraData.list`, avec `isBlocked` fourni par `ChestPlan`. Ne pas brancher avant la validation en Studio.
- Ordre des entrées de `HouseData.items` : ne jamais insérer au milieu (l'index sert de format de sauvegarde).

Aucune ligne n'est à ajouter à `default.project.json` : les nouveaux modules sont dans des dossiers déjà
synchronisés (`src/shared/logic`, `src/shared/data`).

## 4. Résultats des commandes

Depuis `/home/user/RobloxForge`, avec `PATH=$PATH:~/bin` :

- `lune run tools/lune/run_tests HousePlan` : **37 passés, 0 échoué**.
- `lune run tools/lune/run_tests Storage` : **20 passés, 0 échoué**.
- `lune run tools/lune/run_tests PoiExtra` : **18 passés, 0 échoué**.
- `stylua` sur les 8 fichiers : formatés.
- `selene` sur les 8 fichiers : **0 erreur, 0 avertissement** (après correction de deux avertissements dans les tests).
- `rojo sourcemap default.project.json -o sourcemap.json` : OK.
- `luau-lsp analyze` sur les 8 fichiers : **aucune erreur** ; seules restent les variables globales `describe`, `it`,
  `expect` des specs (le même avertissement que pour les autres specs du dépôt, dû au runner TestEZ).

## 5. Limites, points fragiles, à valider en Studio

- **Rien n'a été testé en Studio.** Les tests tournent sous Lune. Les APIs de réservation de serveur privé
  (`TeleportService:ReserveServer`, `TeleportToPrivateServer`) sont décrites mais pas appelées : à valider en Studio.
- **Interprétation de « 3 tiers d'agrandissement »** : lue comme trois niveaux (I, II, III), alignés sur 60, 120 et
  200 emplacements de coffre. Si le créateur attend quatre tailles, il faut ajouter un niveau dans `HouseData.tiers`.
- **Rotation des meubles « mur »** : seul le contact avec un bord est vérifié, pas l'orientation du dos. Le client
  devra choisir la rotation qui tourne le dos au mur.
- **Géométrie** : le plan ignore la hauteur du terrain et la vraie forme des modèles ; seule l'empreinte du catalogue compte.
- **Index dans la sérialisation** : ajouter un meuble au milieu de `HouseData.items` casse les sauvegardes existantes.
  La règle est écrite dans le module et dans la doc, mais rien ne la vérifie automatiquement.
- **Coûts** : provisoires. À équilibrer avec `docs/economie.md`. Les matériaux viennent de `MaterialData.lua` (vérifiés par test).
- **Trophée de boss** : la condition de déblocage n'est pas codée ici.
- **Propriété et niveau requis** : aucun contrôle côté logique pour les meubles ; c'est à brancher côté serveur.
- **Points d'intérêt** : `PoiExtra` n'est pas encore relié au monde. Le placement est pur, mais la construction des
  gardes et des coffres n'existe pas pour ces types : `PoiBuilder` ne sait construire que les quatre types de `PoiData`.
  Il faudra un chantier séparé pour les nouveaux types (tours, autels, sources).
- **Coffre** : le sac n'a pas de capacité dans ce module ; un plafond de sac devra être décidé.
