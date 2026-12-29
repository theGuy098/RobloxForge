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

## Bloquant trouvé (hors territoire) : « ami » et « proche » sont inatteignables en jeu
- Le palier 3 demande une aide ou un moment, le palier 4 un moment.
- `aide` : aucun appelant ne passe de `pnj` à `ReputationService.signal`.
- Les 8 premiers attendent `fine_work`, `worksite`, `shared_fire`, `grave`, `trade` : aucun service ne les signale.
- Les 12 nouveaux attendent `quest`, `delivery`, `monster` (signalés), mais la ville vient de `data.lastPlace`, qui ne
  vaut jamais `val_daube` (absent de `WorldPlaces.cities`). Pour Hautépine, non vérifié (lieux aux anciennes coordonnées).
- Piste : dans `ReputationService.receive`, tirer la ville de la position réelle du joueur, puis signaler les actes manquants.

## Dans Studio (rien n'y a été vu)
Parler à Mahaut : elle apparaît dans Liens. Offrir de l'orge. Parler à Maëlis puis Rédan à Hautépine.

## Non testé
La conversation réelle en jeu, la portée du cadeau sur un habitant qui a changé d'heure.
