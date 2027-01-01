# Branchement : gardes, geôle et tableaux des primes

Drapeau `gardes`, éteint. Il demande `crime` et `prison`. **`prison` ne s'allume jamais sans `gardes`** (sans lui,
les cellules sont des repères à 2 000 studs sans sol). `pvp`, `crime`, `prison` restent éteints.

## Lignes à ajouter (fichiers réservés)
- `ServerConfig.lua`, `features` : `gardes = false, -- gardes des villes, geôle et tableaux (demande crime et prison)`
- `init.server.lua`, **avant** les lignes `ServicesVilleService` (sinon ni murs de cellule ni panneau à la Tour) :
  `startFeature("gardes", "GardesService", function() return require(script.services.GardesService) end)`
- `FeatureFlags.spec.lua` : déclarer `gardes` comme les drapeaux voisins.
- Rien côté client, remotes ou textes. Entrées de menu `pvp` et « Justice » : elles existent déjà.

## Fichiers
Neufs : `server/services/GardesService.lua`, `shared/logic/Gardes.lua`, `shared/data/GardesData.lua`,
`shared/data/textes/Gardes.lua`, `tests/Gardes.spec.lua`, `tests/GardesSimulation.spec.lua`.
Modifiés : `PrisonService`, `CrimeService`, `PvpService`, `CrimeController`, `logic/Prison`.

## Bugs corrigés en passant
- Le temps hors ligne ne comptait pas dans la peine (champ `seenAt` jamais écrit).
- Quatre essais d'évasion abandonnés fermaient l'Égout à tous.
- Un évadé sortait sur un repère dans le ciel : avec `gardes`, il sort sur la terre, hors de Vigile-sur-Neige.

## Choix à confirmer par le créateur
- La peine court aussi hors ligne (15 min au plus) : se rendre puis partir 2 minutes suffit à être libre.

## Tests
`lune run tools/lune/run_tests --seulement Gardes GardesSimulation PvpService Prison Crime CrimeSimulation TextesEnDur`

## À voir dans Studio (rien n'y a été vu)
Gardes : tenue, marche sans animation (ils glissent), hauteur en pente, traversée des murs en poursuite. Geôle à
(9500, 2000, -16500) : arrivée avec le streaming, chevauchement avec le meuble `cellule_prison` si
`mobilierServices`. Sortie d'évasion (terrain à Vigile). Tableaux (Tour, et Val d'Aube à -190, 7056). Toast
« Halte ! » et panneau sur téléphone. Conservation de `seenAt` par la vraie sauvegarde.

## Pas fait
Évasion sans lieu jouable (les trois gestes restent des boutons du panneau). Gardes indifférents aux murs.
