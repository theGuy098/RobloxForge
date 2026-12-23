# StreamingEnabled : correctifs prêts à coller (technique, cycle 2)

Contexte : le projet n'active pas StreamingEnabled aujourd'hui (mesuré : `false`). Ce document donne, dans l'ordre
de gravité, ce qui casserait le jeu et le correctif exact. Les fichiers marqués (technique) sont déjà corrigés ;
les autres appartiennent à un autre agent ou au pilote. Les réglages Workspace et `init.*` restent au pilote.

Rappel du moteur (guides `streaming.md` et `techniques.md`) : seules les `BasePart` et les `Model` qui en contiennent
se chargent par zone ; les `Folder` et leurs attributs sont toujours répliqués ; `GetChildren`, `GetDescendants`,
`Raycast` et `GetPartBounds*` ne voient que ce qui est chargé ; un instance sortie de la zone est remise à `nil` puis
revient, même objet, avec les valeurs du serveur (les modifications locales sont perdues).

## Réglages Workspace à poser (pilote, dans Studio : non scriptables)

Valeurs recommandées par la doc Roblox : `StreamingEnabled = true`, `StreamingMinRadius = 64`,
`StreamingTargetRadius = 1024`, `StreamOutBehavior = Opportunistic`, `StreamingIntegrityMode = PauseOutsideLoadedArea`,
`ModelStreamingBehavior = Improved`, `PredictiveStreamingMode = Enabled`, `EnableSLIMAvatars = Enabled`.
Mesuré ici : `ModelStreamingBehavior` et `EnableSLIMAvatars` ne se lisent pas par script dans cette version de Studio ;
les poser dans la fenêtre Propriétés. Une ville fait au plus 300 studs de diamètre : le rayon par défaut la couvre.
Test des cas limites : abaisser `StreamingTargetRadius` à 64 pendant les essais (la doc le demande).
Cette recommandation remplace celle de la première version de `docs/performance_mobile.md` (256 / 768).

## 1. Ce qui casserait le jeu

| Sujet | État mesuré | Action |
|---|---|---|
| Invites (ProximityPrompt) | Toutes créées côté serveur sur des pièces proches du joueur (Npc 748/831, Chest 130, Gather 121, Market 617, World 83, Greybox 145). Un prompt ne fonctionne que si sa pièce est chargée : c'est voulu (portée de 9 à 14 studs mesurée dans le serveur, contre un rayon minimal de 64 ; `NpcData.promptDistance` et `GatherData.promptDistance` non relevés). Les clients (`Hud.lua:391`, `MarketPage.lua:863`) ne lisent que le nom du prompt et `Parent` avec une garde. | Aucune. Coffre : voir 1.a. |
| PNJ | `NpcService.lua:622` met déjà chaque PNJ en `Atomic`. `NpcIdle`/`NpcMarche`/`NpcVoice` lisent `Workspace.Npcs` avec `FindFirstChild` et retirent les modèles sortis. | Aucune. |
| Monstres | Pièces posées directement dans `Workspace.Greybox` (pas des Models). `MonsterVisuals` retire le visuel quand `anchor.Parent == nil` (`:386`), `CombatController.monsters()`, `BossBar`, `MusicController` filtrent ce qui est chargé. Le serveur décide des coups. | Aucune. |
| Téléportation | `MapTeleportService:104` et `NpcService:467` appellent `RequestStreamAroundAsync` (bloquant) avant de relâcher le joueur ; le sol est vérifié par un rayon serveur, qui voit tout. `init.server.lua:288` le fait à chaque apparition. | Aucune au code. Poser `StreamingIntegrityMode = PauseOutsideLoadedArea` : c'est le filet si le client n'a pas fini. |
| Cinématique | `CinematicService.play` envoie l'ordre avec une ancre qui peut être loin du joueur (centre de ville, boss) : la caméra filmerait un décor absent. | 1.b |
| Intro du slime | `Cinematic.play` cherche `IntroSlime` d'un seul coup ; absent au premier instant, la cinématique est sautée. | 1.c |
| Minimap | `LocalTerrainSampler` lance 9 216 rayons clients : hors de la zone chargée, aucun terrain, donc la carte affiche de la mer. | 1.d (module et test faits) |
| Coffres | `ChestController` attendait `PrimaryPart` sans fin (corrigé, technique). Le modèle doit arriver d'un bloc. | 1.a |

### 1.a ChestService.lua:124 : le coffre arrive d'un bloc (APPLIQUÉ, cycle 3, technique)

```lua
	local model = ChestBuilder.build(rarity)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- ChestController lit PrimaryPart et le couvercle à l'apparition
```

### 1.b CinematicService.lua (cinématiques) : charger la zone avant d'envoyer l'ordre

Ajouter en haut : `local PREFETCH_SECONDS = 4 -- attente maximale du chargement de la zone filmée (s)`. Dans
`CinematicService.play`, remplacer le bloc d'envoi (de `RemoteService.push(...)` à `return true, reason`) par :

```lua
	local payload = {
		id = id,
		anchor = position,
		yaw = if type(yaw) == "number" then yaw else 0,
		-- Contexte nettoyé : le client n'a pas à le voir sous une forme non prévue.
		context = CinematicFlow.parseContext(context),
	}
	CinematicFlow.markPending(pendingOf(player), id)
	task.spawn(function()
		-- Sous StreamingEnabled, la zone filmée peut être hors de portée : on la charge avant la caméra.
		pcall(function()
			player:RequestStreamAroundAsync(position, PREFETCH_SECONDS)
		end)
		if player.Parent ~= nil then
			RemoteService.push(player, "CinematicPlay", payload)
		end
	end)
	return true, reason
```

### 1.c ui/Cinematic.lua:193 (pages) : attendre le slime au lieu de l'exiger (APPLIQUÉ le 22 décembre)

Ajouter `local SLIME_WAIT_SECONDS = 5 -- attente du slime d'accueil sous streaming (s)` près de `WAIT_SECONDS` (ligne 31).
Dans `Cinematic.play`, remplacer les deux lignes `local camera = workspace.CurrentCamera` /
`local slime = if camera ~= nil then findSlime(workspace:FindFirstChild("Greybox")) else nil` (lignes 193-194) par
ce qui suit. `Greybox` est un dossier (toujours répliqué) ; seul `IntroSlime` (BasePart) peut manquer un instant. Le
bloc suivant du fichier (`if slime == nil or camera == nil then ... dismissSlime ... return`) reste tel quel :

```lua
	local camera = workspace.CurrentCamera
	local greybox = workspace:FindFirstChild("Greybox")
	local slime = if camera ~= nil then findSlime(greybox) else nil
	if slime == nil and camera ~= nil and greybox ~= nil then
		local late = greybox:WaitForChild(SLIME_NAME, SLIME_WAIT_SECONDS)
		slime = if late ~= nil and late:IsA("BasePart") then late else nil
	end
```

### 1.d ui/LocalTerrainSampler.lua : lire le relief cuit au lieu de lancer des rayons (APPLIQUÉ, cycle 3, technique)

Nouveaux fichiers (technique) : `src/shared/logic/LocalMapBake.lua` (+ `tests/LocalMapBake.spec.lua`, 4 tests) et
`tools/studio/relief_bake.luau`, qui pose `ReplicatedStorage.MapRelief` (StringValue JSON). À rejouer après toute
retouche du terrain. Dans `LocalTerrainSampler.lua` :

```lua
-- avec les autres require, en haut :
local HttpService = game:GetService("HttpService")
local LocalMapBake = require(Shared.logic.LocalMapBake)
local BAKE_NAME = "MapRelief" -- StringValue posé par tools/studio/relief_bake.luau

-- avant newSampler :
-- Relevé cuit dans Studio : remplit la grille d'un coup, sans rayon (seule voie sous StreamingEnabled).
local function readBake(grid: LocalMapGrid.Grid): (boolean, { [string]: { number } }, { number })
	local holder = ReplicatedStorage:FindFirstChild(BAKE_NAME)
	if holder == nil or not holder:IsA("StringValue") then
		return false, {}, {}
	end
	local ok, payload = pcall(function()
		return HttpService:JSONDecode(holder.Value)
	end)
	if not ok or not LocalMapBake.decode(payload, grid) then
		return false, {}, {}
	end
	return true, payload.colors, payload.water
end

-- dans newSampler, juste après les déclarations de `waterColor` et `colors` :
	local baked, bakedColors, bakedWater = readBake(grid)
	if baked then
		finished = true -- start() sort aussitôt, isReady() et progress() renvoient « prêt »
		colors = bakedColors
		waterColor = bakedWater
	end
```
Version appliquée : `readBake` renvoie `(réussi, couleurs, couleur de l'eau)` (le type `(a, b)?` n'est pas valide
en Luau), voir `src/client/ui/LocalTerrainSampler.lua`. Sans `MapRelief` (ou s'il ne correspond pas à la grille),
le comportement actuel par rayons reste le repli.

**Procédure MapRelief (à rejouer après CHAQUE changement de terrain)** : prendre le verrou Studio, lancer
`tools/studio/relief_bake.luau` avec `execute_luau` (Edit), rendre le verrou. L'objet vit dans le place, pas dans le
dépôt : Rojo ne l'efface pas (`ReplicatedStorage` n'a pas de `$path` dans `default.project.json`, donc
`ignoreUnknownInstances` vaut vrai par défaut), mais un `rojo build` du dépôt seul ne le contient pas. Ligne à
ajouter à la fin du script de « carte » qui retouche le terrain : `-- puis rejouer tools/studio/relief_bake.luau`.

## 2. Ce qui se dégraderait sans casser

### 2.a NightLightsController.lua (lumière) : `known` et `entries` grossissent, les lanternes revenues restent éteintes

Deux défauts mesurés à la relecture (le fichier ne suit plus que `Workspace.World`, le défaut subsiste) :
1. `entries` ne se purge que dans `applyAll`, appelé seulement quand le niveau de nuit change. Au plein jour ou à
   la pleine nuit il n'est pas appelé : les pièces sorties de la zone restent dans `entries`/`known` jusqu'au
   plafond `Data.MAX_PARTS = 600`, après quoi `consider` refuse toute nouvelle lanterne.
2. Une pièce qui revient du streaming est le même objet : `known[instance]` est vrai, `consider` sort aussitôt, et
   le serveur a réécrit sa couleur et son matériau : en pleine nuit la lanterne reste de jour.

Correctif (4 éditions) :
```lua
-- (1) type de known : retient l'entrée
local known: { [BasePart]: Entry } = {}

-- (2) dans consider : retirer `known[instance] = true` et l'inscrire après la création de l'entrée
	table.insert(entries, entry)
	known[instance] = entry

-- (3) nouvelle fonction, juste avant applyAll, et appel dans applyAll à la place de sa boucle de purge
local PURGE_EVERY_TICKS = 20 -- ticks entre deux purges des pièces sorties de la zone (5 s à 0,25 s par tick)
local function purge()
	for index = #entries, 1, -1 do
		local entry = entries[index]
		if entry.part.Parent == nil then
			known[entry.part] = nil
			table.remove(entries, index)
		end
	end
end
-- dans step(), après tickCount += 1 :
	if tickCount % PURGE_EVERY_TICKS == 0 then
		purge()
	end

-- (4) dans watch(), le début du gestionnaire DescendantAdded :
		world.DescendantAdded:Connect(function(instance)
			local existing = if instance:IsA("BasePart") then known[instance] else nil
			if existing ~= nil then
				-- Même pièce revenue du streaming : le serveur a remis ses réglages de jour, on réapplique le niveau.
				applyEntry(existing, appliedLevel)
				return
			end
			consider(instance)
			-- (la suite est inchangée)
```

### 2.b Autres scripts examinés : aucun changement

`MapAnimController`, `BridgeAnimator` (balayage par tag, les entrées sorties sont libérées au rafraîchissement),
`VegetationController` (rayons et `GetPartBoundsInRadius` autour de la caméra), `AmbientParticlesController:257`,
`CaveAmbienceController:68`, `MusicController`, `SfxController` (`fires` se purge sur `Parent == nil`, `:297`).
Non examinés à la main (le test statique ne vérifie que `Workspace`) : HouseController, MountController,
DeathController, WorldEventController, TrainingController.

## 3. SLIM contre LOD1

Voir `docs/performance_mobile.md` (section « SLIM ou LOD1 ») et le rapport du cycle 2.

## 4. Démarrage du client (`init.client.lua`, pilote)

Mesure faite par lecture du code (pas de Play : durées non mesurées). `init.client.lua` fait, dans l'ordre :
1. 30 `require` de premier niveau, qui compilent 37 fichiers et environ 11 700 lignes avant la première image
   (les plus gros : CombatHud 2 227 lignes sur 5 fichiers, CombatController 1 895, Minimap 1 456, MouseLockController
   1 051). Les modules partagés (`Shared`) s'y ajoutent.
2. Dans `task.spawn` : Diagnostic, Langue, puis `RemoteClient.invoke("GetServerInfo")` **bloquant** (il attend le dossier
   `Remotes` jusqu'à 30 s, `RemoteClient.lua:8`, puis un aller-retour réseau) alors qu'il ne sert qu'à un `print`.
3. Qualité, surcouche de diagnostic, puis 25 contrôleurs optionnels (28 fichiers, environ 4 960 lignes de plus) chargés
   l'un après l'autre.
4. 22 `.start()` d'interface et de jeu.
5. **En dernier** : `MainMenu.show`. Le joueur ne voit donc le menu qu'après tout le reste.

Ce qui peut attendre (le menu est un écran où le joueur reste plusieurs secondes : le chargement continue derrière) :
- tout de suite en tâche de fond : `GetServerInfo` ;
- après l'affichage du menu, par tranches d'un démarrage par image : Sfx, Musique, Atmosphère, NightLights, AudioMix,
  Footsteps, Preload, MapAnim, Cinématiques, LiveOps, Social, Classements, WorldEvent, Mounts, House, Training, Death,
  KeyBind, Quest, Reward, TutorialHint ;
- jusqu'au premier combat : BossBar, BossTelegraph, FinisherPlayer, CombatHud, SkillBar, ArmorSkillBar.
À garder avant le menu : Diagnostic, Langue, Qualité, `State.start`, `Hud.start`, `MainMenu.show`.

Correctif proposé (pilote) : réunir les démarrages différés dans une liste exécutée après `MainMenu.show`, et ne lancer la
cinématique d'intro qu'une fois la liste terminée :
```lua
local startupDone = false
-- ... démarrages d'avant le menu inchangés (sans GetServerInfo, sans la liste différée) ...
task.spawn(function()
	local ok, info = RemoteClient.invoke("GetServerInfo")
	if ok then
		print(string.format("[RobloxForge] connecté : %d/%d joueurs sur ce serveur", info.players, info.maxPlayers))
	end
end)
MainMenu.show(function()
	task.spawn(function()
		while not startupDone do
			task.wait()
		end
		-- ... corps actuel du callback (cinématique d'intro ou dismissSlime) ...
	end)
end)
task.spawn(function()
	for _, start in deferredStarts do -- liste de fonctions : startOptional(...) et .start() ci-dessus
		task.wait() -- une image entre deux démarrages : le menu reste fluide
		pcall(start)
	end
	startupDone = true
end)
```
Risque : un contrôleur démarre après l'affichage du menu ; ceux qui lisent `State.player` ou les remotes doivent déjà
tolérer l'absence (ils le font aujourd'hui puisque `State.start` est asynchrone). À tester sur téléphone : temps jusqu'au
menu, temps jusqu'au premier mouvement du personnage.
