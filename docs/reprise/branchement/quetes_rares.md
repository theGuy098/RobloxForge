# Branchement : quêtes rares (PD §12.1, §12.4) — drapeau `quetesRares`

Fichiers : `shared/logic/QueteRare.lua`, `server/histoire/QuetesRares.lua` (9 quêtes fr/en, serveur seul), `server/services/QueteRareService.lua`, `client/controllers/QueteRareController.lua`, `shared/data/remotes/QueteRare.lua`, `shared/data/textes/QueteRare.lua`, `tests/QueteRare.spec.lua`. Déjà fait : une ligne d'exception (fichier bilingue serveur) dans `tests/TextesEnDur.spec.lua`.

## Lignes à ajouter
1. `ServerConfig.lua`, `features` : `quetesRares = false,` (+ liste de `FeatureFlags.spec.lua`).
2. `RemoteDefinitionsExtra.lua`, `builders` : `require("./remotes/QueteRare") :: any,`
3. `StringsExtra.lua`, `packs` : `QueteRare = optional("QueteRare", "quetesRares"),`
4. `GameEvents.lua`, `QUEST_RECEIVERS` : `{ service = "QueteRareService", flag = "quetesRares" },`
5. `init.server.lua`, après le service `NpcService` :
   `startFeature("quetesRares", "QueteRareService", function() return require(script.services.QueteRareService) end)`
6. `init.client.lua`, à côté de `QuestController` :
   `startOptional("quetesRares", "QueteRareController", function() return require(script.controllers.QueteRareController) end)`

## Champ de profil (agent `sauvegarde`) — sans lui, aucune quête n'est proposée
`quetesRares = QueteRare.blank()` : `{ jours = {}, semaine = 0, derniere = 0, faites = {}, active = nil }`, à donner aux profils neufs ET anciens (migration, comme `[12]` ; numéro à coordonner).
Validation : `jours` liste d'au plus 14 entiers 0..LIMITS.day ; `semaine`, `derniere` entiers >= 0 ; `faites` : au plus 100 entrées, clé id (isId), valeur `{ jour = entier >= 0, issue = "commencee"|"reussie"|"ratee"|"expiree" }` ; `active` absent ou `{ id (isId), debut, fin entiers >= 0, index entier >= 1, count entier >= 0 }`.
`DataHealth` ne doit jamais remettre ce champ à blanc s'il existe (une quête déjà payée redeviendrait possible).

## Réglages et choix
`QueteRare.CONFIG` : 2 % par minute une fois les conditions réunies (lieu + moment + matériau sur soi, propres au joueur et à la semaine), 8 semaines de repos, chaque quête une seule fois par joueur. Budget : clé `semaine_<n>` du DataStore `QuetesRares_v1` (UpdateAsync), base = actifs réguliers de la semaine d'avant, ouvert au fil de la semaine. Magasin en panne : aucune attribution. Monde de la place seulement (rien sur le continent).

## À regarder dans Studio (accès aux API activé)
Mettre `chance = 1` le temps de l'essai, un profil avec 3 jours dans `jours`. Vérifier : deux fenêtres d'or lisibles sur téléphone, rappel en haut sans chevauchement (il prend la bande des bandeaux et pose `AvisVisible`), remise au PNJ, expiration après retour.

## Pas fait / non testé
Vol de quête [R37], ralenti et coupure du son à l'annonce, rumeur dite par les PNJ (ici une ligne aux joueurs du serveur), plans perdus et objets uniques, plafond légendaire [R44] (aucun livre légendaire n'est donné). Rien vu dans Studio ; DataStore réel non essayé ; chiffres non équilibrés.
