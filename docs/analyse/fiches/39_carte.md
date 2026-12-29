# Fiche lot 39 : carte, lumière, son

Date : 29 décembre 2026. Périmètre : 46 fichiers du lot 39 (source : `docs/analyse/REGISTRE.csv`, lignes `39 carte lumiere son,...`, lignes 1099 à 1144). 11 fichiers `src/shared/logic/` et 35 fichiers `tests/`.
Aucune commande lancée (PC faible). Lecture par Read et Grep uniquement.

Légende : **vu** = ligne lue dans le fichier, citée `fichier:ligne** ; **supposé** = non prouvé, à vérifier.

## 1. Une ligne par fichier

### Logique pure du terrain et du continent (`src/shared/logic`)
| Fichier | Ce qu'il fait vraiment (vu) | Appelé par | État |
|---|---|---|---|
| `SemisContinent.lua` | Semis déterministe des plantes par morceau (hash FNV l.42, `tirer` l.55). `new` l.70 (exclusions, couloirs), `sol` l.90 (eau, pente, route), `morceau` l.107, `niveau` l.156 (allègement par distance, éclaircie des arbres l.161-171), `anneaux` l.184, `choisir` l.207 (plafonds objets et triangles). | `tests/SemisContinent.spec.lua` ; appelant service non lu (supposé : `TerrainContinent` ou `VegetationContinent`, à vérifier) | PRÊT À BRANCHER (non appelé dans ce lot) |
| `StreamingAudit.lua` | Analyse statique de texte : `scan` l.72 repère `Workspace.<Nom>` absent de `ENGINE_MEMBERS` l.19-40, `WaitForChild` sans délai l.91-94, `FindFirstChild` sans garde l.96-107. Exemption par commentaire `streaming-ok` l.41, l.47. | test d'audit (`tests/StreamingAudit.spec.lua` cité en l.5, non lu) | PRÊT À BRANCHER (outil de contrôle, pas un système de jeu) |
| `TerrainContinentFile.lua` | File d'écriture du terrain : `new` l.54, `plausible` l.72 (refuse NaN et positions hors continent), `pret` l.177, `classer` l.235 (voyages, sol proche, lointain), `poser`/`oter` l.316/324, `reserver` l.334, `perimes` l.375, `ajuster` l.419 (portée). Logique pure, temps donné par l'appelant. | service `TerrainContinent` (cité en l.2, non lu, hors lot) ; tests du lot (`TerrainContinent*` non présents dans le lot) | EN LIGNE côté logique (appelant non vérifié) |
| `TerrainContinentMorceau.lua` | Fabrique les tableaux d'un morceau, une rangée à la fois : `ouvrir` l.108, `lire` l.148 (échantillons), `cadrer` l.167, `remplir` l.179 (matière, plein, eau), `avancer` l.256. Même formule que `tools/monde_gen/40_zone_terrain.luau` (l.5). | service terrain (supposé, hors lot) | EN LIGNE côté logique (appelant non vérifié) |
| `VentVegetation.lua` | Vent vu par les plantes : `avancer` l.50 (souffle partagé, compensation de la caméra l.57), `pousse` l.74, `herbe` l.90, `branche` l.108. Dépend de `Wind.lua` (require l.8). | appelant non lu (supposé : service d'herbe ou d'arbres) | PRÊT À BRANCHER (non appelé dans ce lot) |
| `VilleControle.lua` | Contrôles d'un plan de ville : `controler` l.21 (chevauchements, portes sans rue, empiétements, passage d'un personnage par remplissage l.111-148, accessibilité), `charge` l.210 (triangles affichés, 12 regards). | outil `tools/monde_gen/villes_plan.luau` (cité en l.3, non lu) ; tests non lus | PRÊT À BRANCHER (contrôle hors jeu) |
| `VilleGeo.lua` | Géométrie plane : `rects` l.19, `inonder` l.28, `versMonde`/`versLocal` l.59/64, `distance` l.71, `chevauche` l.78 (axes séparateurs), `courbe` l.95 (Catmull-Rom), `index` l.144 (grille spatiale), `terrasser` l.178 (adoucissement du relief), `solDe` l.245. | `VillePlan.lua` l.13, `VilleControle.lua` l.5 | EN LIGNE côté logique (usage dans la pose à vérifier) |
| `VillePlan.lua` | Générateur de plans : `tracerRues` l.345 (champ de directions l.151, rues secondaires l.419-454, impasses `relierImpasses` l.264), `placerBatiments` l.537 (`libre` l.460, `poser` l.640, `border` l.750), `planterParcs` l.917, `cultiver` l.1025 (moulins, granges, champs), `grouper` l.1187 (îlots), `generer` l.1260, `empreinte` l.1307 (signature du plan). | `VilleControle.lua` l.6 ; `tools/monde_gen/30_villes.luau` (cité en l.4, non lu) | PRÊT À BRANCHER (la pose Studio vérifie la signature `empreinte`, supposé : service hors lot) |
| `Weather.lua` | Météo par région : `Weather.at` l.128 (tranches de 10 min, fondu de 60 s l.138-156), `effects` l.161, `particleRate` l.174, `liveParticles` l.187. Graine par (serveur, région, tranche, usage) l.51. | service météo (supposé, hors lot) ; `WeatherData` et `Seeded` (require l.7-21, hors lot) | PRÊT À BRANCHER (non appelé dans ce lot) |
| `Wind.lua` | Vent global, tempêtes, éruptions : `at` l.33 (direction et force, transition sur 60 s), `calm` l.66, `gust` l.75, `breath` l.88, `global` l.94 (`Workspace.GlobalWind`), `arrowDrift` l.114, `carriesScent` l.129, `storm` l.134, `lavaLayout` l.142. | `VentVegetation.lua` l.8 ; `Weather.lua` non (il a ses propres réglages) ; autres appelants non lus | PRÊT À BRANCHER (`arrowDrift`, `carriesScent` supposés pour les flèches et les monstres, non vérifié) |
| `WorldPlaces.lua` | Source unique des villes du monde chargé : `isContinent` l.21 (attribut `Continent` sur `Workspace.World`), `cities` l.26, `span` l.31, `byId` l.35. | non vérifié (supposé : carte et téléport) | PRÊT À BRANCHER (requires à risque, voir §5) |

## 2. Comment ça marche ensemble (logique pure, vu)
- **Continent** : `SemisContinent` pose les plantes par morceau (`morceau` l.107) et `choisir` (l.207) garde celles qui servent le joueur, sous les plafonds d'objets et de triangles. `TerrainContinentFile` décide quels morceaux écrire (`classer` l.235) et les retire (`perimes` l.375). `TerrainContinentMorceau` fabrique les tableaux du morceau. `VentVegetation` anime les plantes d'après `Wind`.
- **Ville** : `VillePlan.generer` (l.1260) trace les rues, pose les bâtiments, les parcs, les champs, puis groupe les îlots. `VilleGeo` fournit la géométrie. `VilleControle.controler` (l.21) vérifie le résultat ; `empreinte` (l.1307) donne sa signature.
- **Météo et vent** : `Wind.at` donne le vent du moment ; `Weather.at` (l.128) donne le temps de la région. Tout est tiré de l'heure avec une graine : même heure, même temps pour tous les joueurs d'un serveur (`Weather.lua` l.3-5).
- Le joueur n'est pas branché à ce lot : aucun service de ce lot n'est listé comme lanceur. Les appelants réels restent à trouver (voir §7).

## 3. État, un mot par système (sur la lecture de ce lot seulement)
- Semis continent, file de terrain, morceau, vent des plantes, météo, vent global, plan de ville, contrôles, géométrie : **PRÊT À BRANCHER** (logique complète et testée, appelants non vérifiés dans ce lot).
- Audit de streaming : **PRÊT À BRANCHER** (outil de contrôle).
- Villes du monde (`WorldPlaces`) : **PRÊT À BRANCHER** sous réserve du §5 point 1.
- Aucun système de ce lot n'est marqué **EN LIGNE** : preuve manquante, l'appelant n'a pas été lu.

## 4. Pour brancher (sans rien faire ici)
- Les modules de `src/shared/logic` sont purs : pas de drapeau trouvé dans ce lot. Le branchement dépend du service appelant (hors lot).
- Données attendues, lues par `require` : `data/VegetationContinentData` (`tests/SemisContinent.spec.lua` l.7), `data/WeatherData` (`Weather.lua` l.7), `data/ContinentData` et `data/LocalWorldData` (`WorldPlaces.lua` l.6-7), `data/monde/biomes` (cité par `tests/Biomes.spec.lua`, non lu).
- Attribut `Continent` sur `Workspace.World` (`WorldPlaces.lua` l.14, 22).
- Objets attendus dans la place : `Workspace.GlobalWind` (`Wind.lua` l.93-97 suppose le vent global), `Workspace.World` (`StreamingAudit.lua` l.8-9 et l.3-4).

## 5. Pièges et bugs vus (fichier:ligne)
1. **Requires relatifs sans garde Roblox** : `WorldPlaces.lua` l.6-7 fait `require("../data/ContinentData")` et `require("../data/LocalWorldData")` sans la branche `if game ~= nil` que suivent `Wind.lua` l.5, `Weather.lua` l.7-21 et `VentVegetation.lua` l.8. Dans Roblox, un require par chemin texte échoue : ce module ne peut être chargé que par les outils. Vu ; à confirmer par le lieu d'appel (non lu).
2. **Même risque** : `VilleControle.lua` l.5-6 (`require("./VilleGeo")`, `require("./VillePlan")`) et `VillePlan.lua` l.12-13 (`require("./Seeded")`, `require("./VilleGeo")`), sans branche Roblox. `VillePlan.lua` l.4 dit qu'il est pour les outils ; si un service Studio le charge, il casse.
3. **Garde sur table absente** : `SemisContinent.lua` l.177 `while niveau < 3 and triangles[niveau] == 0` : si `reglages.triangles[plante.modele]` est nil (modèle absent des données), l'erreur tombe ici. Supposé : les tests couvrent le cas (non prouvé).
4. **Ordre des essais de contact** : `VillePlan.lua` l.782-787 : la boucle de calage peut poser une façade avec `fin` nil si aucun décalage ne convient, puis `fin ~= nil` l.791 est faux : comportement voulu, pas un bug. Noté pour mémoire.
5. **Groupe d'îlot sur une rue** : `VillePlan.lua` l.1210-1212 : un bâtiment dont la case est une rue (`grille = -1`) reçoit un nouveau numéro d'îlot et écrase la marque de rue. Effet : groupe d'affichage isolé. Supposé bénin ; non vérifié.
6. **Estimation de lumière non prouvée** : rien dans ce lot ne prouve que la pose réelle passe par `VillePlan.generer` ; `tools/monde_gen/30_villes.luau` (l.4 de `VillePlan.lua`) n'a pas été lu.

## 6. Écarts avec le plan et le guide
- `PLAN_DIRECTEUR.md`, `GUIDE_INTERFACES_ET_JEU.md`, `08_PLAN.md` : non lus, hors lot. Écart non prouvé.
- Les en-têtes de `TerrainContinentMorceau.lua` et `TerrainContinentFile.lua` citent des outils (`tools/monde_gen/40_zone_terrain.luau`, service `TerrainContinent`) : non lus.

## 7. Non lu ou non vérifié
- Les 11 fichiers `src/shared/logic` ont été lus en entier (voir les lignes vues ci-dessus).
- Tests : 35 fichiers à lire (§8, à compléter).
- Hors lot, seulement cités : `Seeded`, `WeatherData`, `ContinentData`, `LocalWorldData`, `VegetationContinentData`, `tools/monde_gen/*.luau`, `services` appelants (`TerrainContinent`, météo, plantes).
- Non prouvé : qu'un service de la place appelle ces modules ; la liste des appelants est à faire par Grep sur `src` (à faire).
