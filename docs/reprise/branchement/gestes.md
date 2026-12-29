# Branchement : gestes de la vie et petits animaux (agent `gestes`)

**`gestesVie` et `fauneAmbiance` peuvent entrer dans `tranche`** (testés hors Studio, jamais vus dans le jeu).

## Lignes du pilote
- `ServerConfig.lua`, `profiles.tranche.features`, après `"objets3D",` : `"gestesVie",` et `"fauneAmbiance",`.
- `ServerConfig.lua`, commentaire de `fauneAmbiance` : « petits animaux d'ambiance ; une espèce sans modèle installé ne paraît pas ».
- Rien d'autre : `init.client.lua` et la liste des drapeaux sont déjà prêts. `emotes` (déjà dans `tranche`) sert à montrer les gestes aux voisins.
- Facultatif, pour les gestes assis à table (manger, s'asseoir) : `AnimPlayer.lua`, `update`. Sans cette ligne, le corps reste simplement assis.
```lua
	local attable = state == Enum.HumanoidStateType.Seated
		and action ~= nil and action.tag == "vie" and action.def.priority == "Movement"
	if (BLOCKED[state] and not attable) or humanoid.Health <= 0 then
```

## Ce qui est branché (drapeau `gestesVie`)
| Action | Geste | Où |
|---|---|---|
| Récolter | miner, couper, faucille, cueillir, verger selon le gisement ; tours entiers sur la durée de la jauge ; le corps se tourne vers le gisement | `RecolteController.gather` |
| Pêcher | lancer puis attendre ; ferrer puis tirer ; montrer la prise ; casse et fuite rendent le corps | `RecolteController.fishGesture` |
| Cuisiner | remuer ou griller toute la cuisson, poser le plat | `CuisineController.bodyGesture` |
| Coffre de ville | ouvrir le coffre (`coffres` n'est pas dans `tranche`) | `CoffrePage` |

- Un seul outil : celui soudé par le serveur est caché chez ce client tant que la scène montre le sien, puis rendu.
- Coup, mort, chute, saut, eau, siège, marche, annulation : outil et corps rendus, voisins prévenus. En combat ou en marchant : version courte, avec l'outil du serveur.
- `docs/animations/gestes_vie_branchement.md` : points 1 à 5 faits. Restent, hors de ce territoire : 6 (atelier), 7 (coffres du monde, absents de `tranche`), 8 (ouverture), 9 (mort), 10 (habitants). Il n'y a pas encore d'action « se reposer » dans le jeu : seule l'émote « assis » existe.

## `fauneAmbiance`
- Modèles : `lot_01`, `lot_02`, `lot_05` (cerf, lapin, renard, mouton, perdrix), identifiants déjà dans `FauneModelIds`. **À faire dans Studio : lancer `tools/studio/installer_faune.luau`** ; sans cela aucun animal terrestre ne paraît, seulement des poissons (volumes sous l'eau).
- Foulées, galop de fuite, tête qui broute ou guette : moteur des monstres. Coût : 10 animaux au plus hors poissons, 3 groupes animés, 600 à 1 600 triangles chacun, sans ombre.
- Le héron est retiré du décor : son modèle n'a qu'une pose de vol, il serait couché sur la rive. Il lui faut un modèle debout.

## Tests
`lune run tools/lune/run_tests --seulement GesteVieClient`, `FauneClient`, `AnimVie`, `FauneAmbiance`.

## À regarder dans Studio
Distance entre l'outil et le vrai gisement ; canne du serveur bien cachée ; animaux posés au sol, sens de la marche ; ce que voit un second joueur.
