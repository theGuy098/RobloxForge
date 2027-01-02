# Branchement : amis des premières heures

Douze amis de plus (`src/server/amitie/AmitiePremieresHeures.lua`) : Mahaut, Bastien, Perrette, Rosamonde, Orian,
Isaure, Anselme, Aldéric, Sylvain, Armelle (Val d'Aube), Maëlis et Rédan (Hautépine). Total liables : 20.
Drapeau `amisPremieresHeures`, éteint : les 8 d'avant, rien ne change.

## Lignes à ajouter (`ServerConfig.lua`, réservé au pilote)
- table `features`, sous `reputation = false,` : `amisPremieresHeures = false, -- douze amis de plus (AmitiePremieresHeures)`
- profil `tranche`, liste `features`, après `"reputation",` : `"amisPremieresHeures",`

Ni remote, ni texte, ni démarrage à ajouter. Dépend de `reputation`, `habitantsVal` (Val) et `story` (Hautépine).

## Tests
`lune run tools/lune/run_tests --seulement AmisPremieresHeures ReputationService` puis `FeatureFlags`.

## Compte
`PLAN_DIRECTEUR` prévoit 40 grands rôles : 10 écrits désormais (8 + Maëlis, Rédan) ; les 10 villageois du Val sont en
plus. Aucun « sur 40 » n'est affiché au joueur. Osvin, Fenn et Brenn restent aux anciennes coordonnées : non retenus.

## Paliers 3 et 4 : réparés (drapeau `reputation`)
- La ville d'un fait vient de la position (`RegionMap.towns`), sinon de `lastPlace` ; avec `Workspace.World`, `lastPlace` seul.
- `aide` : remise à un habitant (`deliveryDone.target`) et `questCompleted.npc`.
- Actes nouveaux : `weaponForged` → `fine_work`, repas à `table_du_village` → `shared_fire`, `shopPurchase` → `trade`.
- Moments changés (scènes intactes) : Odile → `shared_fire` ; Jorna, Ulric, Nell, Gaspard → `monster`. Aucun service pour
  `worksite` ni `grave` ; aucune remise dans l'histoire ; aucune boutique à Brèchemoulin.
- Le palier 4 d'Haldren et d'Odile attend toujours la quête `c6_05`.

## Lignes à ajouter par le pilote (facultatives)
- `NpcService.lua`, `questCompleted` des quêtes secondaires : `{ kind = "side", zone = ..., npc = npcId }`.
- `ForgeGestesService.lua` (`forgee`) : `GameEvents.emit, player, "weaponForged", { rarity = item.rarity }`.
- `ForgeService.lua` (`ForgeFree`) : `GameEvents.emit, player, "weaponForged", { rarity = result.rarity }`.
Sans elles : pas d'`aide` par quête secondaire, et une arme commune compte comme du bel ouvrage.

## Dans Studio (rien n'y a été vu)
Parler à Mahaut : elle apparaît dans Liens. Offrir de l'orge. Parler à Maëlis puis Rédan à Hautépine.

## Non testé
La conversation réelle en jeu, la portée du cadeau sur un habitant qui a changé d'heure.
