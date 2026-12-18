# Maison personnelle et coffre : intégration serveur (drapeau désactivé)

Ce document décrit le serveur de la maison et du coffre livré par la tâche W13_T4. Tout est écrit et testé sous
Lune, mais **rien n'est branché** : le drapeau `ServerConfig.features.house` doit rester à `false` jusqu'à un essai
en Studio. Les lignes exactes à ajouter dans les fichiers interdits sont dans
`docs/rapports_agents/W13_T4_maison.md`, section 3.

## Ce qui est livré

| Fichier | Rôle |
|---|---|
| `src/shared/logic/HouseFlow.lua` | Actions pures : poser, retirer, déplacer, ranger, sortir. Un portefeuille entre, un nouveau sort, ou un refus avec sa raison. |
| `src/shared/logic/DataSchema.lua` | Profil version 8 : champs `house` (plan) et `storage` (coffre). Migration 7 vers 8 qui n'ajoute que les champs absents. |
| `src/shared/logic/DataHealth.lua` | Inspection et réparation des deux nouveaux champs. |
| `src/shared/data/remotes/House.lua` | Quatre remotes client vers serveur et un remote d'état serveur vers client, bornés. |
| `src/server/services/HouseService.lua` | Remotes serveur : relit le profil, applique `HouseFlow`, n'écrit que si l'action réussit. |
| `src/client/controllers/HouseController.lua` | Client sans interface : reçoit l'état, envoie les intentions. |
| `docs/profil_joueur.md` | Référence du profil, section « Champs de la version 8 ». |

## Modèle de données

- `house` : texte `HousePlan.encode` (`niveau;index,x,z,rot;...`). `"1"` est la maison vide au niveau de base.
- `storage` : quantité par objet, au plus 200 entrées (un objet prend au moins un emplacement).
- `materials` : le sac, déjà existant. Les objets du coffre n'existent pas ailleurs : chaque objet n'est que
  dans le sac ou dans le coffre.

`HouseFlow` relit `materials` et `storage` dans un seul état plat `sac:<objet>` / `coffre:<objet>`, le format de
`Storage`, puis le sépare à nouveau. Un transfert est donc tout ou rien, et `Transaction.conserved` vérifie
qu'aucun objet n'apparaît ni ne disparaît.

## Remotes

| Remote | Sens | Arguments (bornés) | Réponse |
|---|---|---|---|
| `HousePlace` | client vers serveur | identifiant (1 à 64 car.), x, z (0 à 63), rotation (0 à 3) | `HouseState` |
| `HouseRemove` | client vers serveur | indice du meuble (1 à 60) | `HouseState` |
| `StorageDeposit` | client vers serveur | identifiant d'objet, quantité (1 à 99 999) | `HouseState` |
| `StorageWithdraw` | client vers serveur | identifiant d'objet, quantité (1 à 99 999) | `HouseState` |
| `HouseState` | serveur vers client | `{ house, storage, error? }` | (poussé après chaque action et à la connexion) |

`error` porte le motif du refus de la dernière action, absent si elle a réussi. Un refus ne change jamais le profil.

## Règles appliquées côté serveur

1. Le plan de maison est relu avec `HousePlan.decode`, qui valide chaque meuble. Un plan illisible refuse toute
   action (le profil n'est pas modifié).
2. Pose : `HousePlan.place` (pièce, porte, limites par catégorie, accessibilité des ancres) puis débit du coût
   (écus et matériaux du sac) par `Transaction`. Les deux conditions sont vérifiées avant toute écriture.
3. Retrait : aucun remboursement. Déplacement : aucun coût.
4. Dépôt et retrait : `Storage` avec la capacité du niveau de maison (emplacements de pile de 99), puis
   vérification de conservation. Retirer plus que le stock est refusé : aucune duplication possible.
5. Écriture : `house`, `ecus`, `materials` (en place) et `storage` (en place) ne sont réécrits qu'après succès.

## Ce qui reste à faire avant activation

- **Bloquant : `Storage.lua`** contient `require("./Transaction")`. Ce chemin relatif ne fonctionne pas dans Roblox
  (il marche sous Lune). `HouseFlow` requiert `Storage`, donc le serveur de maison ne se charge pas dans Studio tant
  que ce chemin n'est pas remplacé par le motif `if script ~= nil then require(script.Parent.Transaction) else ...`
  utilisé ailleurs. Le même problème existe dans `src/shared/data/combat/FxData.lua`, à traiter séparément.
- Brancher les lignes de la section 3 du rapport (remotes, drapeau, démarrage, poussée initiale, contrôleur).
- Contrôle de propriété et d'accès : aucune entrée dans la maison n'est encore gardée (pas de `HouseEnter`).
  Le serveur ne vérifie pas non plus la distance du joueur au plan.
- Le coût des meubles est provisoire (voir `docs/maison_atelier_poi.md`, section 9).
- Décision produit à valider : un plan de maison illisible bloque le joueur à la connexion (`validate` refuse le
  profil) au lieu d'être remis à vide, ce qui ferait perdre des meubles payés. Même raisonnement pour les quantités
  de coffre impossibles (NaN, infini).
- Rien n'a été vérifié en Studio : rejet des remotes, poussée à la connexion, et les effets visuels de la maison.
