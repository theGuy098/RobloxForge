# Éveil au niveau 100 (inventaire/systemes n° 14) : branchement

Drapeau `eveil`, éteint. Éteint : le service ne démarre pas, aucun remote, aucun champ, combat identique.
Neufs : `data/EveilData`, `logic/Eveil`, `services/EveilService`, `ui/pages/EveilPage`, `data/remotes/Eveil`,
`data/textes/Eveil`, `tests/Eveil.spec`, `simulations/eveil.luau`, `tools/interface/{scene,controler}_eveil`.
Modifiés : `DataSchema` (champ facultatif `eveil`), `CombatService` (coups reçus des monstres),
`CombatActionService` (dégâts sur les monstres).

## Règles (chiffres INVENTÉS, dans `EveilData`)
| Épreuve | Armes | Monstres de niveau 95+ | Donjons de niveau 100+ |
|---|---|---|---|
| lame | épées, dagues, lances | 150 | 3 |
| choc | haches, masses, fléaux | 120 | 4 |
| trait | arcs, arbalètes | 200 | 2 |
| arcane | bâtons feu, givre, damnés | 150 | 3 |
| secours | bâtons de lumière | 60 | 5 |

Compte à partir du niveau 100, avec l'arme du groupe en main, seul ou en groupe. Puis une voie, définitive, par
épreuve : ardente (+3 % de dégâts, aura orange) ou gardienne (-3 % sur les coups reçus, aura bleue). Contre les
monstres seulement, jamais en combat entre joueurs. Le geste « salut de l'arme » est joué au moment du choix.

## Équilibre (`lune run simulations/eveil`, params.json lu seulement)
- Voie ardente : temps pour tuer environ 3 % plus court (5,2 s à 5,1 s ; boss 7,8 s à 7,6 s au niveau 100).
- Au niveau 100+, 3 % de dégâts valent environ 4 niveaux (un niveau donne +0,8 %, +0,5 % au niveau 200).
- Voie gardienne : à ces niveaux, le nombre de coups avant la mort du joueur de référence ne change pas.
- Se cumule avec la maîtrise d'arme (+2 % au plus).
- Temps d'épreuve estimé : 73 à 110 minutes (6 monstres par minute, 20 minutes par donjon).

## Lignes à ajouter (pilote)
- `ServerConfig.features` : `eveil = false,`
- `RemoteDefinitionsExtra` : `require("./remotes/Eveil") :: any,`
- `StringsExtra.packs` : `Eveil = optional("Eveil", "eveil"),`
- `init.server.lua` : `startFeature("eveil", "EveilService", function() return require(script.services.EveilService) end)`
- `GameEvents.emit`, à côté de la faction de ville (sans elle, **les donjons ne comptent jamais**) :
  `local eveil = serviceNamed("EveilService", "receive", "eveil")` puis `pcall(eveil.receive, player, eventName, payload)` s'il existe.
- `Hud.OPTIONAL_PAGES` : `eveil = function() return require(script.Parent.pages.EveilPage) end,`
- `MenuEntries` : SPECS `{ id = "eveil", key = "eveil_menu", shortcut = "Unknown", feature = "eveil" }` et sa place
  dans la roue (liste de `tests/HudMenuEntries.spec.lua` à compléter).
- `FeatureFlags.spec.lua` : `"eveil"` dans les deux listes.
- Pour que les donjons de niveau 100+ existent en jeu : `donjons`, `donjonsChapitres`, `donjonsFin`.

## Vérifié ici et non prouvé
Tests Eveil (logique, profil, service allumé et éteint), combat, profil : verts. Page dessinée hors Roblox à 640x360,
français et anglais : 0 faute. Jamais vu dans Studio : aura, geste, comptage réel en donjon. La part d'un donjon versée
en retard compte avec l'arme tenue à ce moment-là.
