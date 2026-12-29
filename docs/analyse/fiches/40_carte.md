# Fiche lot 40 : tests carte, lumière, son

Date : 29 décembre 2026. Périmètre : 7 fichiers du lot 40, tous dans `tests/`. Source : `docs/analyse/REGISTRE.csv`, lignes 1145 à 1151 (préfixe `40 carte lumiere son`, lecture « structure »). Les 7 fichiers ont été lus en entier (Read). Aucune commande lancée : les tests ne sont ni exécutés ni mesurés. Les modules testés (`src/shared/logic`, `src/shared/data`) ne font pas partie du lot 40 : ils ne sont vus qu'à travers les appels des tests, et leur existence a été vérifiée par Glob.

Légende : **vu** = ligne lue dans le fichier de test ; **supposé** = non prouvé.

## 1. Une ligne par fichier

| Fichier | Ce qu'il teste vraiment (lignes) | Modules chargés (existence vérifiée par Glob) | État |
|---|---|---|---|
| `tests/Sfx.spec.lua` (172 l.) | Sons : tous viennent de Roblox (l.46-55) ; recettes d'arme, de compétence, de monstre, d'armure (l.65-123) ; volume, hauteur, plafond de voix, fondu, ambiance jour/nuit (l.126-169). | `data/SfxData`, `data/SkillData`, `data/Bestiary`, `data/WeaponCatalog` (`SfxData`, `WeaponCatalog`, `SkillData` trouvés ; `Bestiary` non cherché) | Test prêt. Module testé non lu. |
| `tests/StreamingAudit.spec.lua` (108 l.) | Détecteur de lectures de `Workspace` sans garde (l.16-66) ; balayage de `src/client` (l.69-106). | `logic/StreamingAudit` (trouvé) | Test prêt, mais le balayage de `src/client` est **désactivé dans Roblox** (voir §5). |
| `tests/TerrainContinent.spec.lua` (409 l.) | Terrain écrit autour des joueurs : zones sculptées jamais touchées (l.47-73), sol posé par autrui respecté (l.75-96), arrivée prête avant le reste (l.98-119), budget avec 1 à 10 cavaliers (l.121-161), raccord de voxels avec la carte (l.320-339), mer, grotte (l.341-365), places partagées aux voyages (l.368-407). | `logic/CarteRelief`, `logic/CarteSols`, `data/carte`, `data/TerrainContinentData`, `logic/TerrainContinentFile`, `logic/TerrainContinentMorceau` (tous trouvés sauf `data/carte` non cherché) | Test très complet. Le service serveur `src/server/services/TerrainContinent.lua` existe, non lu. |
| `tests/VentVegetation.spec.lua` (69 l.) | Vent partagé : rafales et calme sans saut (l.11-24) ; toutes les plantes poussées du même côté (l.27-38) ; pas de saut quand la caméra avance (l.39-50) ; la rafale avance sous le vent (l.51-66). | `logic/VentVegetation`, `logic/Wind` (trouvés) | Test prêt. |
| `tests/VillePlan.spec.lua` (80 l.) | Plans de ville sur les lieux de `VillePlanData` : pas de défaut d'urbanisme, nombre de bâtiments, budget de triangles 120 000 (l.25-40) ; déterminisme (l.42-45) ; détection d'un chevauchement et d'une porte sans rue (l.47-57) ; trois parvis plats (l.59-77). | `logic/VillePlan`, `logic/VilleControle`, `logic/VilleGeo`, `logic/ReliefLocal` (trouvés sauf `ReliefLocal` non cherché), `data/VillePlanData`, `data/VilleCatalogue` (non cherchés) | Test prêt. |
| `tests/Weather.spec.lua` (352 l.) | Météo par région (l.37-88), déterminisme et graine serveur (l.90-133), intensité et fondus (l.135-214), effets de visibilité et de vitesse (l.216-269), cohérence des données, poids qui font 100 (l.271-313), plafonds de particules (l.315-350). | `logic/Weather`, `data/WeatherData`, `data/ContinentData` (trouvés) | Test très complet. |
| `tests/WorldPlaces.spec.lua` (51 l.) | Villes du monde local (3, l.12-18), villes du continent (l.20-22), même ville dans deux mondes (l.24-28), attribut de mode continent (l.30-42), nom affiché pour chaque ville locale (l.44-48). | `logic/WorldPlaces`, `data/ContinentData`, `data/LocalWorldData`, `data/NpcData` (trouvés sauf `LocalWorldData`, `NpcData` non cherchés) | Test prêt. |

## 2. Comment ça marche ensemble

Tous les tests ont le même en-tête : `--!nocheck` (contrôle de types désactivé) et un chargeur `Loader.load(dossier, nom)` qui pointe vers `script.Parent.support.Loader` dans Roblox (vu : chaque fichier, ligne 2-4). Chaque test est une fonction renvoyée, avec `describe` / `it` / `expect`. Le lot couvre trois chaînes :
- **Terrain du continent** : `TerrainContinent.lua` (service) → `TerrainContinentFile` (file des morceaux à écrire, arrivées, départs) → `TerrainContinentMorceau` (voxels d'un morceau de 128 studs) ; `CarteRelief` lit la hauteur, `CarteSols` donne les matières. Le test `TerrainContinent.spec` est le seul du lot qui vérifie les trois ensemble.
- **Vent et végétation** : `Wind` (rafales, calme, vitesse de rafale) → `VentVegetation` (une valeur partagée par toutes les plantes). Le test vérifie la continuité, pas le rendu.
- **Ambiance et son** : `SfxData` (catalogue, limites de voix, fondus, ambiances jour/nuit), `Weather` (état par région et par tranche de temps, effets, particules), `WorldPlaces` (villes par mode). `StreamingAudit` est un outil qui vérifie la règle de streaming du décor.

## 3. État, un seul mot

Les tests eux-mêmes sont **EN LIGNE** comme fichiers (présents, syntaxe lue). Leur exécution n'est **pas prouvée** : aucune commande lancée, aucun résultat lu. Pour chaque module testé, l'état (branché ou non) vient du lot 35 et n'est pas établi ici.

## 4. Pour brancher

Rien à brancher dans ce lot : ce sont des tests. Les modules qu'ils couvrent doivent être branchés par leurs propres lots (lot 35 pour la carte et le son).

## 5. Pièges et bugs vus (fichier:ligne)

1. **Test silencieux dans Roblox** : `tests/StreamingAudit.spec.lua:71-73` fait `if game ~= nil then return end` avant le balayage de `src/client`. Dans Roblox, ce test ne vérifie donc rien et passe. Seul le détecteur (l.17-66) tourne. C'est vu, non corrigé.
2. **Données en dur** : `tests/TerrainContinent.spec.lua:193` (Port-de-Mareval, bornes en dur), l.100 (départ et arrivée en dur), `tests/WorldPlaces.spec.lua:25-26` (Brechemoulin, z = -720 et 48000 en dur), `tests/VillePlan.spec.lua:13` (budget 120 000 en commentaire « la moitié des 240 000 »). Un changement de données casse le test sans rien signaler d'autre.
3. **Titre qui raconte l'histoire** : `tests/Weather.spec.lua:337-338` s'appelle « le sable ancien (220 par seconde, 2 s) dépassait le plafond bas : il est maintenant réduit ». Le titre décrit une correction passée, pas une règle.
4. **Seuil de mesure non mesuré** : `tests/TerrainContinent.spec.lua:122` fixe un coût de 0,035 s par morceau, « large : la mesure de Studio est plus basse ». Le test vérifie donc une marge, pas la vraie durée. Mesure non faite ici.
5. **Seuils magiques** : `tests/TerrainContinent.spec.lua:113` (au plus 49 écritures), l.305-316 (plafonds 6000 et 8 écritures), `tests/Weather.spec.lua:188` et autres (`0.000001`, `0.01`). Acceptés par le test, non justifiés dans le fichier.
6. **Tests qui se relaient** : `tests/Weather.spec.lua:163-171` teste les états extrêmes sur 300 tranches seulement ; un état extrême nouveau n'est pas forcément couvert. Supposé.

## 6. Écarts avec le plan et le guide

Non vérifiés : `PLAN_DIRECTEUR.md` et `GUIDE_INTERFACES_ET_JEU.md` ne font pas partie de ce lot. Pas d'écart prouvé ici.

## 7. Non lu ou non vérifié

- Lu en entier : les 7 fichiers de `tests/` du lot 40.
- Non lus (existence seulement, ou pas même vérifiée) : `src/shared/logic/*` et `src/shared/data/*` cités plus haut (sauf le nom trouvé par Glob), `src/server/services/TerrainContinent.lua`, `support/Loader`, `data/Bestiary`, `data/carte`, `data/VillePlanData`, `data/VilleCatalogue`, `data/LocalWorldData`, `data/NpcData`, `logic/ReliefLocal`.
- Non prouvé : que les 7 tests passent aujourd'hui ; que `StreamingAudit` tourne dans Lune ; que les modules testés soient en ligne dans la place (c'est le lot 35).
