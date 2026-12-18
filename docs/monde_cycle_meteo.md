# Cycle jour/nuit, météo par région et zones de danger

Suggestions #45 (cycle jour/nuit et météo par région) et #50 (zones de danger lisibles).
Logique pure dans `src/shared/logic/`, données dans `src/shared/data/`, application côté client dans
`src/client/controllers/AtmosphereController.lua`.

## Fichiers

| Fichier | Rôle |
|---|---|
| `src/shared/logic/DayNight.lua` | Heure de jeu depuis l'heure serveur, éclairage interpolé, phase du jour |
| `src/shared/logic/Weather.lua` | Météo déterministe par région, fondus, effets |
| `src/shared/data/WeatherData.lua` | États météo, poids par région, effets |
| `src/shared/logic/DangerZones.lua` | Bande de danger d'une zone pour un niveau de joueur |
| `src/client/controllers/AtmosphereController.lua` | Applique le tout à `Lighting`, à une `Atmosphere` et à un émetteur de particules |
| `tests/DayNight.spec.lua`, `tests/Weather.spec.lua`, `tests/DangerZones.spec.lua` | 25, 34 et 18 tests |

## Cycle jour/nuit

- Un jour de jeu dure **40 minutes réelles** (`DayNight.DEFAULT_CONFIG.cycleSeconds = 2400`).
- L'heure vient de `Workspace:GetServerTimeNow()` : tous les joueurs d'un serveur voient le même ciel.
- Images clés toutes les 6 heures : nuit (0 h), aube (6 h), jour (12 h), crépuscule (18 h), nuit (24 h).
  Le midi reprend les valeurs déjà en place dans `SceneryStyle`, donc le jour ne change pas.
- Interpolation en HSV (la teinte prend le plus court chemin) avec lissage de Hermite : pas de palier aux images clés.
- Plancher d'ambiance : aucune composante sous 45 ; luminosité de nuit ≥ 0,9. La nuit reste bleutée et lisible.

| Phase | Heures de jeu | Usage |
|---|---|---|
| aube | 5 h à 8 h | textes, sons |
| jour | 8 h à 17 h | |
| crépuscule | 17 h à 20 h | |
| nuit | 20 h à 5 h | `DayNight.isNight` (sons de nuit, `SfxController`) |

Les phases sont des intervalles nets ; l'éclairage, lui, est continu. À 17 h 00 la phase bascule, la couleur
est déjà proche de celle du crépuscule.

## Météo par région

Les « biomes » sont les **9 régions de Valdrenne** (`ContinentData.regions`), celles qui servent déjà au spawn
et au niveau des zones. `biomes.lua` (42 biomes) décrit un autre monde (Orrevane) et n'est pas utilisé ici.

| Région | États possibles (poids) |
|---|---|
| Rives | clair 40, nuageux 30, pluie 20, orage 5, brouillard 5 |
| Champs de Sel | clair 50, nuageux 30, pluie 10, brouillard 10 |
| Sylve Grise | brouillard 30, clair 25, nuageux 25, pluie 15, orage 5 |
| Brume-Noire | brouillard 40, pluie 25, nuageux 20, orage 10, clair 5 |
| Col Noir | neige 35, nuageux 25, clair 15, orage 10, brouillard 15 |
| Sablerune | clair 40, tempête de sable 30, nuageux 15, brouillard 15 |
| Cendres Vives | cendres 40, nuageux 20, clair 15, orage 15, brouillard 10 |
| Couronne Blanche | neige 40, nuageux 25, clair 20, brouillard 15 |
| Antique Couronne | clair 40, nuageux 30, pluie 15, brouillard 10, orage 5 |

### Règles de tirage

- Tranches de **10 minutes** de jeu. Chaque tranche tire son état avec une graine (région, tranche, graine du
  serveur) : même heure, même météo, et les tests Lune reproduisent le jeu.
- **Jamais deux états extrêmes de suite** (orage, tempête de sable, cendres). Si la tranche courante et la
  précédente tirent un extrême, la courante est remplacée par un état non extrême.
- **Fondu de 60 s** au début de chaque tranche : l'ancien état s'éteint jusqu'à 0 à mi-fondu, puis le nouveau
  monte. L'intensité est continue à la frontière, donc aucun saut.
- Intensité de 0,3 à 1 pour un état non clair ; le ciel clair n'a pas d'intensité.
- La graine est `game.JobId` : chaque serveur (« Éclat ») a sa propre météo.

### Effets

| État | Visibilité (plein effet) | Vitesse (plein effet) | Particules (intensité ≥ 0,25) |
|---|---|---|---|
| Ciel clair | 1 | 1 | aucune |
| Ciel couvert | 0,95 | 1 | aucune |
| Pluie | 0,90 | 0,96 | gouttes |
| Orage | 0,75 | 0,92 | gouttes |
| Brouillard | 0,60 | 0,95 | aucune |
| Neige | 0,80 | 0,90 | flocons |
| Tempête de sable | 0,50 | 0,85 | sable |
| Pluie de cendres | 0,70 | 0,95 | cendres |

`Weather.effects(state, intensity)` interpole depuis le ciel clair. La visibilité réduit `Lighting.FogEnd` et
ajoute de la brume à l'`Atmosphere`. La vitesse n'est **pas appliquée** côté client (voir Limites).

## Zones de danger

`DangerZones.assess(niveauJoueur, minZone, maxZone)` compare le niveau du joueur à la plage de la zone
(niveaux lus dans `Bestiary`, pas dans `WorldData`, qui ne les porte pas).

| Bande | Condition | Couleur | Icône | Avertissement |
|---|---|---|---|---|
| sûre (« Zone facile ») | joueur ≥ maximum + 5 | bleu (92, 168, 214) | `check` | non |
| adaptée | minimum − 2 ≤ joueur < maximum + 5 | vert (120, 190, 100) | `check` | non |
| risquée | minimum − 6 ≤ joueur < minimum − 2 | orange (232, 156, 56) | `warn1` | oui |
| mortelle | joueur < minimum − 6 | rouge (210, 64, 64) | `skull` | oui |

L'icône est un identifiant : l'interface choisit le dessin. La couleur n'est jamais seule : libellé et icône
suivent. Les niveaux non entiers sont ramenés à l'entier inférieur ; un niveau absurde compte comme 1.

## Intégration

Ces lignes ne sont **pas** écrites : elles reviennent à l'orchestrateur dans `src/client/init.client.lua`.

1. Avec les autres `require` de contrôleurs (près de la ligne 20) :
   `local AtmosphereController = require(script.controllers.AtmosphereController)`
2. Après `LightQualityController.start()` (ligne 66) :
   `AtmosphereController.start()`

`AtmosphereController.setEnabled(false)` désactive l'ambiance et rétablit l'éclairage d'origine.
`AtmosphereController.currentWeather()` renvoie `(état, intensité)` pour un bandeau ou une icône.

## Cohabitation avec l'existant

- `SceneryStyle` (serveur) fixe `ClockTime = 15.2` au démarrage : le client l'écrase localement, par joueur.
- `MenuLighting` : tant qu'un effet « Menu… » est dans `Lighting`, `AtmosphereController` ne touche à rien.
  Les valeurs d'origine sont mémorisées avant la première application.
- `LightQualityController` gère les `PostEffect` (rayons, bloom) : ce contrôleur ne les modifie pas.
- `SfxController` et `MapAnimController` lisent `Lighting.ClockTime` : ils suivent donc le nouveau cycle.
- En qualité « basse » (`QualiteEffets`), aucune particule de météo ; le ciel reste appliqué.

## Limites (à valider en Studio)

- **Non testé en Studio.** Les tests couvrent la logique pure (Lune). L'éclairage et les particules sont
  subjectifs : réglage à l'œil nécessaire (constantes de `DayNight.lua`, table `PARTICLES` de `AtmosphereController.lua`).
- `ParticleEmitter.Shape` (boîte) et sa taille de part : à vérifier. Sans cette forme, les particules sortent
  d'un point. Le pcall évite une erreur, mais pas le rendu.
- Texture `rbxasset://textures/particles/sparkles_main.dds` : reprise de `FinisherEffects`, à confirmer sur mobile.
- **Vitesse de déplacement** : la météo calcule `moveSpeed`, mais le déplacement est piloté par le serveur.
  Brancher `Humanoid.WalkSpeed` côté serveur est un autre chantier (le client ne doit pas décider de sa vitesse).
- Les poids par région sont un premier réglage ; ils restent à équilibrer une fois le monde joué.
- `AtmosphereController` garde une seule `Atmosphere`. Si `SceneryStyle` en crée une autre plus tard, la
  première trouvée est pilotée.
