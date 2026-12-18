# Cinématiques légères à caméra scriptée

Suggestion 59. Survol de 4 villes réelles et présentation des 12 boss réels, à caméra scriptée.
Logique pure testée sous Lune (75 tests). **Rien n'est branché** : les points d'intégration sont
listés en fin de document. Aucune vérification en Studio : les cadrages sont à régler à l'œil.

## 1. Modules

| Fichier | Rôle |
|---|---|
| `src/shared/logic/CameraPath.lua` | Trajectoires : points clés `{ t, pos, look, fov }`, spline Catmull-Rom, courbes `linear` / `easeInOut` / `easeOut`, plans coupés (`cut`), validation, placement autour d'un sujet. Pur. |
| `src/shared/logic/CinematicPlan.lua` | Règles : faut-il jouer, variante (complète, courte, à mouvement réduit), file bornée, minuteur de sécurité, sérialisation des « déjà vus ». Pur. |
| `src/shared/data/CinematicData.lua` | 16 cinématiques (4 villes, 12 boss) et réglages communs (`rules`). Données seules. |
| `src/client/controllers/CinematicPlayer.lua` | Lecteur client : caméra `Scriptable`, fondus, bouton « Passer », restitution de la caméra. |
| `tests/CameraPath.spec.lua` | 37 tests. |
| `tests/CinematicPlan.spec.lua` | 38 tests, dont la validation de toutes les données livrées. |

## 2. Cinématiques livrées

Villes (`kind = "town"`, déclencheur `enterTown:<id>`, survol de 6 à 8 s, titre = nom de la ville) :

| Identifiant | Ville | Durée |
|---|---|---|
| `ville_aureval` | Aureval (capitale) | 8 s |
| `ville_cruxmont` | Cruxmont | 6,5 s |
| `ville_vigile_sur_neige` | Vigile-sur-Neige | 6,5 s |
| `ville_cantelame` | Cantelame | 6 s |

Boss (`kind = "boss"`, déclencheur `bossAggro:<id>`, 4 à 6 s, titre « Nom — épithète ») : les 12 boss de
`BossPhaseData.order`, dans l'ordre du bestiaire. Les épithètes sont **proposées** et restent à valider
(voir section 6).

Chaque entrée porte : `id`, `kind`, `targetId`, `trigger`, `duration`, `path` (trajectoire relative au
sujet, qui fait face à -Z), `texts` (`{ at, hold, text }`), `ducking` (booléen), `skippable = true`,
`playerInvulnerable = true`.

## 3. Règles de lecture (`CinematicPlan`)

- **`shouldPlay(id, seen, context)`** : refusé pendant un combat, en groupe de plus d'un joueur sans accord
  (`groupAgreed`), et pour une ville déjà vue sauf `replay = true`. Un boss passe toujours.
- **Variantes** (`variantFor(id, seen, reducedMotion)`) :
  - réduction de mouvement : plan fixe sur le cadrage final, 3 s au plus, aucun balayage (`reduced`) ;
  - boss déjà présenté : version courte de 2 s, avec le titre affiché tôt (`short`) ;
  - sinon : version complète (`full`).
- **File** (`queue`, `finish`, `tick`) : une lecture à la fois, 4 requêtes au plus en attente. Un boss passe
  avant une ville. Une requête de priorité égale ne remplace jamais une autre ; un boss peut remplacer une
  ville en attente quand la file est pleine.
- **Minuteur de sécurité** : chaque lecture est arrêtée à 12 s + 1 s, même sans événement.
- **Déjà vus** : `markSeen`, `serialize` (identifiants triés, séparés par des virgules), `deserialize`
  (ignore les identifiants retirés des données).

## 4. Lecteur (`CinematicPlayer`)

- `play(id, anchorPosition, anchorYaw, onDone, context?)` retourne `"playing"`, `"queued"` ou `"refused"`.
  `anchorPosition` est un `Vector3` (centre de la ville, ou position du boss) ; `anchorYaw` en degrés.
- `skip()`, `isPlaying()`, `getSeen()` / `setSeen(text)` pour le profil du joueur.
- Passage : bouton « Passer » (44 px de haut au minimum), Espace ou Entrée. La lecture s'arrête aussi si le
  personnage quitte ou meurt.
- La caméra revient **toujours** à son `CameraType`, son `CFrame` et son `FieldOfView` d'origine, y compris en cas
  d'erreur (`pcall` à chaque étape de restitution). Le HUD est masqué pendant la lecture puis rétabli.
- Attributs posés sur le joueur pendant la lecture : `CinematicPlaying` (booléen) et `CinematicDucking`
  (demande de baisse de musique, selon `ducking`).

## 5. Limites et points fragiles

- **Rien n'a été vu en Studio.** Les trajectoires (`CinematicData`) sont des cadrages initiaux : à régler à l'œil,
  surtout la hauteur de caméra des villes (au-dessus de `y` de la ville) et la distance des plans serrés sur
  les boss (la taille réelle des modèles n'est pas lue ici).
- **L'état de `client/ui/Cinematic.lua` (intro du slime) n'est pas exposé.** Le lecteur détecte une intro en
  cours par la présence d'un `ScreenGui` nommé `Cinematic` dans `PlayerGui`. Fragile : exposer
  `Cinematic.isPlaying()` serait plus sûr. Ce fichier n'a pas été modifié.
- **Invulnérabilité** : `playerInvulnerable = true` est une donnée. Le client ne peut pas la faire respecter ;
  c'est au serveur de l'appliquer pendant la lecture (voir section 7).
- **Libellé « Passer »** : écrit en dur dans le lecteur, car `Strings.lua` n'est pas dans le périmètre de cette
  tâche. À déplacer dans `Strings` lors de l'intégration.
- **Nommage** : `CameraPath.length` renvoie une distance en studs (et non une durée) ;
  la durée est `CameraPath.duration`.
- Courbes et interpolation : Catmull-Rom uniforme par segment, extrémités prolongées par symétrie. Un plan coupé
  (`cut = true`) tient son point de départ jusqu'à l'instant du saut.

## 6. Épithètes à valider

Les épithètes des boss (« Roi des grèves », « Maître des moulins », etc.) sont des propositions rédigées pour
cette tâche, car aucune épithète n'existe dans les données. Elles sont à relire avant intégration.

## 7. Points d'intégration (non branchés, à faire par l'orchestrateur)

1. `src/client/init.client.lua` : `local CinematicPlayer = require(script.Parent.controllers.CinematicPlayer)`
   (à ajouter avec les autres contrôleurs). Au chargement du profil : `CinematicPlayer.setSeen(profil.cinematicSeen)`.
2. Déclencheurs : appeler `CinematicPlayer.play(id, ancre, yaw, nil, { inCombat, groupSize, groupAgreed })`
   sur `enterTown:<id>` (ancre = centre de la ville, `ContinentData.cities`) et sur `bossAggro:<id>` (ancre =
   position du boss, déclenché **avant** le passage en combat).
3. Serveur : appliquer `playerInvulnerable` pendant la lecture (le client ne peut pas le garantir seul).
4. `client/controllers/MusicController.lua` : lire l'attribut `CinematicDucking` du joueur pour baisser la musique.
5. `client/ui/Cinematic.lua` : exposer `isPlaying()` (facultatif, voir section 5).
6. Déplacer le libellé « Passer » dans `shared/data/Strings.lua`.
