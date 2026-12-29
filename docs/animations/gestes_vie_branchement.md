# Branchement des gestes de la vie (`gestesVie`, éteint)

Points 1 et 2 faits. Le reste est à faire avec les contrôleurs concernés, puis à voir dans Studio.
Lecteur : `src/client/controllers/GesteVieController.lua`. Sans `start()`, `jouer` renvoie false et ne fait rien :
les appels ci-dessous sont sans danger drapeau éteint. Dans chaque contrôleur client :
```lua
local GesteVieController = require(script.Parent.GesteVieController)
```

## 1. ServerConfig.lua, `features`, sous `emotes`
```lua
		gestesVie = false, -- récolte, cuisine, coffre, repos, marque : le corps fait le geste ; à voir en Studio
```
et `"gestesVie"` dans `tests/FeatureFlags.spec.lua`, aux deux listes où figure `"emotes"` (lignes 56 et 126). Hors profil balade.

## 2. src/client/init.client.lua, après le bloc `startOptional("emotes", ...)`
```lua
	startOptional("gestesVie", "GesteVieController", function()
		return require(script.controllers.GesteVieController)
	end)
```

## 3. GestureService.lua, dans `start`, après la boucle `for id in EmoteData.emotes do` (voisins ; il faut aussi `emotes`)
```lua
	for id in require(Shared.data.AnimVieData).gestes do
		known["vie_" .. id] = true
	end
```

## 4. RecolteController.lua
Dans `gather`, après `local duration: number = answer.duration` (le genre est l'attribut `GatherKind` de l'invite ; ici l'outil suffit) :
```lua
	local AnimVie = require(Shared.logic.AnimVie)
	GesteVieController.jouer(AnimVie.pourGisement(nil, answer.tool) or "cueillir", { duree = duration })
```
Verger et champignon ont le même outil (panier) : passer `prompt:GetAttribute("GatherKind")` à `gather` pour les distinguer.
Dans `press`, après `done = true`, et dans le `task.delay(duration + 1.5, ...)` : `GesteVieController.finir()`.
Pêche, dans `openFishing`, quand `PecheLancer` répond ok, avant `setFishPhase("attente")` :
```lua
				GesteVieController.jouer("pecher_lancer", { sansOutils = true })
```
et en tête de `onFishState`, après `local phase = payload.phase` (l'attente suit seule le lancer si on la demande 1,6 s après) :
```lua
	local AnimVieData = require(Shared.data.AnimVieData)
	local geste = AnimVieData.parPeche[phase]
	if geste ~= nil and phase ~= "attente" and GesteVieController.actuel() ~= geste then
		GesteVieController.jouer(geste, { sansOutils = true })
	elseif geste == nil then
		GesteVieController.finir()
	end
```
`sansOutils` parce que PecheService soude déjà une canne à la main. Mieux en Studio : retirer cette canne et enlever `sansOutils`.
`closeFishing` : `GesteVieController.finir()`.

## 5. CuisineController.lua (contrôle déjà prêt : `onGesture`), dans init.client après le démarrage de la cuisine
```lua
CuisineController.onGesture(function(id: string)
	GesteVieController.jouer(AnimVieData.parCuisine[id] or id, { duree = 8 })
end)
```
`duree` : idéalement `reply.seconds`. Les poses de `CuisineData.gestures` ne servent plus que d'identifiants.

## 6. AtelierController.lua, `repair`, dans `if reply ~= nil then`
```lua
		GesteVieController.jouer("reparer", { tours = 1 })
```

## 7. ChestController.lua, écouteur `ChestOpened`
Le couvercle s'ouvre aussitôt ; pour qu'il suive la main (choc à 0,78 s), remplacer `apply(model, true)` par :
```lua
				local ouvrir = function()
					apply(model, true)
				end
				if not GesteVieController.jouer("ouvrir_coffre", { surChoc = ouvrir }) then
					ouvrir()
				end
```
Attention : si le joueur marche avant le choc, `surChoc` ne vient pas ; `refreshAll` ouvre alors le coffre sous 5 s.
Ramasser : `GesteVieController.jouer("ramasser")` à la réception d'un butin pris au sol.

## 8. Ouverture (OuvertureController / OuvertureDecor ; fichiers non touchés)
- `effets.eclat_vient`, première ligne : `GesteVieController.jouer("eclat_attendre")`
- `effets.marque`, première ligne : `GesteVieController.jouer("eclat_fermer", { sansOutils = true })`
  Le geste dure 3,3 s, choc à 1,4 s. Pour qu'il suive la tenue de 1,4 s, le lancer plutôt à l'appui (bouton « fermer »,
  `presse` de l'indice), et `finir(nil, true)` si le joueur relâche. Drapeau `gestesVie` requis en plus de `ouverture`.

## 9. Mort et retour (demande deux changements hors de mon territoire)
- Serveur, à la création du personnage : `humanoid.BreakJointsOnDeath = false`, sinon le corps se défait.
- AnimPlayer.lua, `update`, la condition `if BLOCKED[state] or humanoid.Health <= 0 then` devient :
```lua
	local gisant = actor.action ~= nil and actor.action.tag == "vie_mort"
	if (BLOCKED[state] or humanoid.Health <= 0) and not gisant then
```
- Puis, au signal `Died` local (GesteVieController refuse un corps mort, on passe par AnimPlayer) :
```lua
AnimPlayer.play(character, AnimVie.clip("mort").complet, { tag = "vie_mort", hold = true, fade = 0.1 })
```
  À 2,65 s la marque tire, une seule fois : son, impulsion d'or (objet `lueur_mort`).
- Au retour, après `CharacterAdded` : `GesteVieController.jouer("revenir")`. RespawnTime d'au moins 4 s pour tout voir.
- Passage en terre sauvage : `GesteVieController.jouer("marque_pique")`.

## 10. Habitants (NpcMarcheController)
`AnimVie.pourHabitant(trade, activite)` donne le geste, nil garde la famille simple. Dans la boucle, à la place de
`NpcMarcheController.apply(walker.joints, NpcMarcheController.pose(walker, now))`, quand `walker.weight <= 0` :
```lua
local clip = AnimVie.clip(id) -- id = AnimVie.pourHabitant(walker.trade, activite)
local boucle = clip.boucle
for nom, r in AnimDef.sample(boucle, now % boucle.duration) do
	local joint = walker.joints[nom]
	if joint ~= nil then
		joint.Transform = CFrame.new(r[4] or 0, r[5] or 0, r[6] or 0)
			* CFrame.fromEulerAnglesYXZ(math.rad(r[1]), math.rad(r[2]), math.rad(r[3]))
	end
end
```
L'activité courante n'est pas un attribut du modèle aujourd'hui : NpcService devrait poser `Activity`. Les gestes à meuble
(puiser, laver, traire, scier) ne conviennent qu'à un habitant placé devant le sien.
