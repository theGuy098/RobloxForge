# Boss de monde posés dans le monde — drapeau `bossDeMonde`, éteint

Avant : les trois boss étaient seulement annoncés (`worldEvents`). Ces espèces pouvaient sortir au hasard dans
la nature, comme boss de zone. Éteint : rien ne change.

## Lignes du pilote
- `ServerConfig.lua`, `features` : `bossDeMonde = false,` (+ les deux listes de `FeatureFlags.spec.lua`).
- `StringsExtra.lua`, `packs` : `BossDeMonde = optional("BossDeMonde", "bossDeMonde"),`
- `DataSchema.lua` (`sauvegarde`) : champ facultatif `bossDeMonde = { [id] = début de l'apparition payée }`.
- Aucun `init`, aucun remote : `WorldService` démarre tout.
- Pour essayer : `bossDeMonde`, `bossTelegraph`, `terrainContinent` (les trois, sinon rien) et `worldEvents`
  (le bandeau d'annonce).

## Ce qui se passe
| Boss | Niveau | Lieu (x, z) | Corps |
|---|---|---|---|
| Vieux Crabe-Roi | 20 | Val d'Aube (-6170, 5450) | son modèle |
| Meunier Fendu | 60 | Steppes d'Ocre (-13660, 8730) | son modèle |
| Cerf Blanc des Brumes | 40 | Marches Sylvestres (240, -13540) | `cerf_du_phare` agrandi (son ancien modèle est interdit tant que `cerf_lunaire` n'est pas prêt) |

- Apparaît à l'heure de `WorldEventFlow` (un toutes les trois heures environ par boss), part à la fin de la
  fenêtre de 25 min, ou 3 s après sa mort. Il ne repousse pas.
- Attaques nommées de `BossPhaseData`, zones au sol, jouées par `BossMondeCombat` : vie pour un joueur = 150 s
  de frappe, renforcé à chaque combattant (`BossScaling`, jusqu'à 10).
- Récompense : ceux qui ont fait au moins 5 % des dégâts et sont là, 3 fois un monstre du niveau à partager,
  plus son butin. Une seule fois par joueur et par apparition, même en changeant de serveur.
- Allumé, ces trois espèces ne sortent plus au hasard dans la nature.
- `BossPhaseService` ignore les boss déjà joués par `BossMondeCombat` (sinon zones annoncées deux fois).

## Tests
`BossDeMonde` 6/6 (heure, corps, vie, paie unique, disparition, lieux sur le relief). `BossMondeCombat` 10/10,
`BossMondeServeur` 12/12, `BossPhases` 42/42, `DungeonService` 20/20.

## À regarder dans Studio, non testé
Rien n'a été vu : les trois lieux (décor posé, arbres, pente), le modèle affiché et sa taille, les zones sur
le sol, le corps d'emprunt du Cerf. Durée du combat non simulée. Chiffres à régler. Le bandeau d'annonce nomme
encore les zones de l'ancien continent.

## Fichiers
Neufs : `shared/data/BossDeMondeData`, `shared/data/textes/BossDeMonde`, `server/services/BossDeMonde`,
`tests/BossDeMonde.spec`. Modifiés : `server/services/WorldService`, `server/services/BossPhaseService`.
