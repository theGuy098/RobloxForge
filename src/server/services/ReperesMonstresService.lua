--!strict
-- Les monstres d'une région, posés d'après leurs repaires (shared/logic/ReperesMonstres) : placement par graine
-- sur le relief réel, traces visibles autour des repaires, corps et combat des monstres. Ce service marche seul,
-- sans WorldService : il crée les monstres, les inscrit à MonsterService (une seule boucle pour tous), fournit
-- les cibles du combat et verse les récompenses par les services existants (butin, expérience, faits de jeu).
-- Les monstres vont dans Workspace.Greybox, le seul dossier que le client regarde (visuels, combat, barre de boss).
-- Sortie du village : aucun monstre dans le village ni à moins de 150 studs du point d'arrivée.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Bestiary = require(Shared.data.Bestiary)
local BossScaling = require(Shared.logic.BossScaling)
local Carte = require(Shared.data.carte)
local CarteRelief = require(Shared.logic.CarteRelief)
local CombatConfig = require(Shared.data.CombatConfig)
local CombatsVal = require(Shared.logic.combat.CombatsVal)
local ContinentData = require(Shared.data.ContinentData)
local DungeonLedger = require(Shared.logic.DungeonLedger)
local Equilibrage = require(Shared.data.monstres.equilibrage)
local Reapparition = require(Shared.data.donjons.Reapparition)
local ReperesData = require(Shared.data.ReperesMonstresData)
local Routes = require(Shared.data.ReperesMonstresRoutes)
local Cote = require(Shared.data.ReperesMonstresCote)
local Retires = require(Shared.data.monstres.retires)
local ReperesMonstres = require(Shared.logic.ReperesMonstres)
local Activite = require(Shared.logic.ReperesMonstresActivite)
local ServerConfig = require(Shared.data.ServerConfig)
local GameClock = require(Shared.logic.GameClock)
local Veille = require(Shared.logic.MonsterAIVeille)
local Spawning = require(Shared.logic.Spawning)
local AuditLog = require(script.Parent.AuditLog)
local CombatService = require(script.Parent.CombatService)
local GameEvents = require(script.Parent.GameEvents)
local LootService = require(script.Parent.LootService)
local MonsterModelService = require(script.Parent.MonsterModelService)
local MonsterService = require(script.Parent.MonsterService)
local ProgressionService = require(script.Parent.ProgressionService)
local SuccesEnvois = require(script.Parent.SuccesEnvois)

type Monster = MonsterService.Monster

local FOLDER_MONSTERS = "Greybox" -- partagé avec les donjons : on n'y détruit que nos monstres
local FOLDER_TRACES = "TracesMonstres"
local REGLAGES = ReperesData.reglages
-- Modèles déjà posés dans la place : pour ces espèces, rien à télécharger.
local PLACE_TEMPLATES = "MonsterVisuals"
local TRACE_CELL = 128
local OBSTACLE_MIN_SIZE = 1.2 -- studs : en dessous, une pièce n'est pas un obstacle (herbe, fleurs)
local MIN_SPECIES_SIZE, MAX_SPECIES_SIZE = 2, 16

local ReperesMonstresService = {}

local monsters: { Monster } = {}
local reader: ReperesMonstres.Reader
local spawning = Spawning.new(Bestiary :: any, ContinentData :: any)
local random = Random.new()
local running = false
-- Change à chaque arrêt : les boucles d'un ancien démarrage s'arrêtent même si le service est relancé.
local generation = 0
-- Posés une seule fois, ils survivent à un arrêt.
local zonesPosees = false
local ciblesBranchees = false
local traceFolder: Folder? = nil
local repaires: { ReperesMonstres.Repaire } = {}
local ledgers: { [Monster]: DungeonLedger.Ledger } = {}

-- Repaires des routes (ReperesMonstresRoutes) : posés à l'approche, retirés au loin. Le nombre de monstres vivants
-- autour d'un joueur reste celui d'une région.
type Membre = {
	x: number,
	y: number,
	z: number,
	monster: Monster?,
	-- Abattu : pas de nouveau corps avant cet instant, même si le repaire a été retiré entre-temps.
	mortJusqu: number,
}
type Lointain = { repaire: ReperesMonstres.Repaire, membres: { Membre } }
local lointains: { Lointain } = {}
local membreDe: { [Monster]: Membre } = {}
local zonesRoutes: { [string]: boolean } = {}

local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Include
groundParams.FilterDescendantsInstances = { Workspace.Terrain }

local overlap = OverlapParams.new()
overlap.FilterType = Enum.RaycastFilterType.Exclude
overlap.FilterDescendantsInstances = { Workspace.Terrain }
overlap.MaxParts = 8

-- Un tronc, un rocher ou un mur occupe-t-il le disque ? (pièces solides assez grosses, hors personnages)
local function obstacle(
	x: number,
	z: number,
	radius: number,
	y: number?,
	ignorer: ((BasePart) -> boolean)?
): boolean
	local height = y or reader.sample(x, z)
	for _, part in Workspace:GetPartBoundsInRadius(Vector3.new(x, height + 3, z), radius, overlap) do
		if
			part.CanCollide
			and part.Size.Magnitude > OBSTACLE_MIN_SIZE
			and not (ignorer and ignorer(part))
		then
			if
				part:FindFirstAncestorOfClass("Model") == nil
				or not part:FindFirstAncestorWhichIsA("Humanoid")
			then
				return true
			end
		end
	end
	return false
end

-- Altitude réelle du terrain sous (x, z) ; nil dans l'eau ou le vide.
local function groundAt(x: number, y: number, z: number): number?
	local hit = Workspace:Raycast(Vector3.new(x, y + 80, z), Vector3.new(0, -240, 0), groundParams)
	if hit and hit.Material ~= Enum.Material.Water then
		return hit.Position.Y
	end
	return nil
end

local function refreshAttributes(monster: Monster)
	monster.part:SetAttribute("Health", math.max(0, monster.health))
	monster.part:SetAttribute("MaxHealth", monster.maxHealth)
end

local function setVisible(part: BasePart, visible: boolean)
	part.Transparency = if visible then 0 else 1
	part:SetAttribute("Dead", not visible)
end

-- Combats raccourcis et meute retenue (drapeau `combatsVal`, éteint).
local function combatsCourts(): boolean
	return (ServerConfig.features :: any).combatsVal == true
end

-- Corps d'un monstre : même contrat que les monstres du bestiaire (attributs lus par le client).
local function makeBody(spawn: any, level: number, ground: Vector3, yaw: number): Monster
	local species = spawn.species
	local main = species.colors[1]
	local scale = math.clamp(species.size, MIN_SPECIES_SIZE, MAX_SPECIES_SIZE)
	local size = Vector3.new(scale, scale * 0.8, scale)
	local part = Instance.new("Part")
	part.Name = species.id
	part:SetAttribute("Species", species.id)
	part.Size = size
	part.Color = Color3.fromRGB(main[1], main[2], main[3])
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CFrame = CFrame.new(ground + Vector3.new(0, size.Y / 2, 0)) * CFrame.Angles(0, yaw, 0)
	part:SetAttribute("Level", level)
	part:SetAttribute("Boss", spawn.boss == true)
	part:SetAttribute("Silhouette", species.silhouette)
	part:SetAttribute("DisplayName", species.name)
	-- Pas de BalanceTuningApply ici : les 8 espèces du Val sont réglées telles quelles (MonstresValSimulation) ;
	-- la table générée donnait 8 à 20 % de vie en plus à trois d'entre elles.
	local healthFactor = species.healthFactor
	if combatsCourts() then
		healthFactor = CombatsVal.facteurVie(healthFactor, Equilibrage.combatsVal)
	end
	local maxHealth = math.floor(
		ProgressionService.referenceDamage(level)
				* CombatConfig.killSecondsTarget
				/ CombatConfig.attackCooldown
				* healthFactor
			+ 0.5
	)
	local monster: Monster = {
		part = part,
		name = species.name,
		level = level,
		health = maxHealth,
		maxHealth = maxHealth,
		vfxId = species.id,
		body = MonsterService.newBody(part, spawn.boss == true, species.damageFactor),
	}
	refreshAttributes(monster)
	return monster
end

local regionOfSpecies: { [string]: string } = {}
for _, zone in Bestiary.zones :: any do
	for _, species in zone.species do
		regionOfSpecies[species.id] = zone.region
	end
end

local function gameHour(): number
	return GameClock.hour(
		ServerConfig.features.dayNightWeather,
		Workspace:GetServerTimeNow(),
		game:GetService("Lighting").ClockTime
	)
end

local function kill(monster: Monster, player: Player)
	local at = monster.part.Position
	local fact = {
		target = monster.vfxId,
		species = monster.vfxId,
		region = regionOfSpecies[monster.vfxId],
		position = at,
		camp = monster.part.Name,
	}
	pcall(SuccesEnvois.monstre, fact, monster.part:GetAttribute("Rare") == true, gameHour)
	local winnerCount = 1
	-- `share` : part de l'expérience et des écus (1 pour un monstre ordinaire).
	local function reward(winner: Player, share: number)
		local xp, ecus = ProgressionService.rewardKill(winner, monster.level, share, monster.vfxId)
		AuditLog.record(
			"kill",
			{ userId = winner.UserId, monsterLevel = monster.level, xp = xp, ecus = ecus }
		)
		if monster.body.boss then
			local charge = { target = monster.vfxId, species = monster.vfxId, region = fact.region }
			pcall(
				SuccesEnvois.bossTue,
				ledgers[monster],
				monster.part,
				winner,
				player,
				winnerCount,
				charge
			)
			pcall(GameEvents.emit, winner, "bossKilled", charge)
			pcall(GameEvents.emit, winner, "kill", { target = monster.vfxId })
		else
			pcall(GameEvents.emit, winner, "monsterKilled", fact)
			local silhouette = monster.part:GetAttribute("Silhouette")
			LootService.monsterDrop(
				winner,
				monster.vfxId,
				if type(silhouette) == "string" then silhouette else "",
				monster.level,
				false
			)
		end
	end
	if monster.body.boss then
		-- Boss : un seul butin, partagé entre tous les participants encore là, au prorata des dégâts.
		local ledger = ledgers[monster]
		local present: { number } = {}
		local damage: { [number]: number } = {}
		for userId, entry in (if ledger then ledger.entries else {}) :: { [number]: any } do
			if Players:GetPlayerByUserId(userId) then
				table.insert(present, userId)
				damage[userId] = entry.damage
			end
		end
		table.sort(present)
		local shares = BossScaling.lootShare(present, damage)
		local winners: { LootService.Winner } = {}
		for _, userId in present do
			local winner = Players:GetPlayerByUserId(userId)
			if winner and shares[userId] then
				table.insert(winners, { player = winner, share = shares[userId] })
			end
		end
		if #winners == 0 then
			table.insert(winners, { player = player, share = 1 })
		end
		winnerCount = #winners
		for _, winner in winners do
			reward(winner.player, winner.share)
		end
		local loot = LootService.bossReward(monster.vfxId, monster.level)
		pcall(SuccesEnvois.butinDe, loot, monster.vfxId)
		LootService.sharedDrop(winners, "boss", loot)
		ledgers[monster] = nil
	else
		reward(player, if combatsCourts() then Equilibrage.combatsVal.experience else 1)
	end
	MonsterService.playDeath(monster)
	MonsterService.reset(monster)
	setVisible(monster.part, false)
	local membre = membreDe[monster]
	local delay = Reapparition.bosses[monster.vfxId]
	delay = if monster.body.boss then (delay or Reapparition.default) else REGLAGES.reapparition
	if membre then
		membre.mortJusqu = os.clock() + delay
	end
	MonsterService.respawnWhenUnseen(monster, delay, function()
		if membre and membre.monster ~= monster then
			return -- retiré avec son repaire : la pose en refera un
		end
		monster.health = monster.maxHealth
		setVisible(monster.part, true)
		refreshAttributes(monster)
	end)
end

local function damageMonster(monster: Monster, amount: number, player: Player)
	if monster.health <= 0 then
		return
	end
	local dealt = math.min(math.floor(amount + 0.5), monster.health)
	monster.health -= dealt
	if monster.body.boss then
		local ledger = ledgers[monster]
		if ledger == nil then
			ledger = DungeonLedger.new()
			ledgers[monster] = ledger
		end
		DungeonLedger.damage(ledger, player.UserId, dealt)
		pcall(SuccesEnvois.combat, ledger, monster.part, monster.vfxId, player)
	end
	refreshAttributes(monster)
	if monster.health <= 0 then
		kill(monster, player)
	else
		MonsterService.provoke(monster, player)
	end
end

local function foes(): { CombatService.Foe }
	local list: { CombatService.Foe } = {}
	for _, monster in monsters do
		if monster.health > 0 then
			table.insert(list, {
				key = monster,
				part = monster.part :: BasePart,
				effects = monster.body.effects,
				alive = function(): boolean
					return monster.health > 0 and monster.part.Parent ~= nil
				end,
				damage = function(amount: number, player: Player)
					damageMonster(monster, amount, player)
				end,
				engaged = function(): boolean
					return MonsterService.isEngaged(monster)
				end,
			})
		end
	end
	return list
end

-- ---------------------------------------------------------------------------------------------------------
-- Traces : empreintes, griffures, os, nids, plumes, bave. Posées seulement autour des joueurs.

local TRACE_LOOK: { [string]: { color: Color3, material: Enum.Material } } = {
	empreintes = { color = Color3.fromRGB(58, 46, 36), material = Enum.Material.Mud },
	griffures = { color = Color3.fromRGB(40, 32, 26), material = Enum.Material.Slate },
	os = { color = Color3.fromRGB(226, 218, 196), material = Enum.Material.Limestone },
	nid = { color = Color3.fromRGB(112, 84, 52), material = Enum.Material.Wood },
	plumes = { color = Color3.fromRGB(32, 34, 44), material = Enum.Material.Fabric },
	bave = { color = Color3.fromRGB(120, 200, 120), material = Enum.Material.Glass },
	paille = { color = Color3.fromRGB(201, 179, 106), material = Enum.Material.Fabric },
	terrier = { color = Color3.fromRGB(34, 26, 20), material = Enum.Material.Ground },
}

local function flat(
	parent: Instance,
	look: any,
	size: Vector3,
	cframe: CFrame,
	shape: Enum.PartType?
)
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Size = size
	part.Color = look.color
	part.Material = look.material
	if shape then
		part.Shape = shape
	end
	part.CFrame = cframe
	part.Parent = parent
	return part
end

-- Construit une trace : un petit modèle de 1 à 6 pièces posées à plat sur le sol.
local function buildTrace(trace: ReperesMonstres.Trace): Model
	local model = Instance.new("Model")
	model.Name = trace.genre
	local look = TRACE_LOOK[trace.genre] or TRACE_LOOK.empreintes
	local origin = CFrame.new(trace.x, trace.y + 0.08, trace.z) * CFrame.Angles(0, trace.yaw, 0)
	local genre = trace.genre
	if genre == "empreintes" then
		for i = 0, 1 do
			flat(
				model,
				look,
				Vector3.new(0.18, 0.9, 0.7),
				origin * CFrame.new(i * 1.1 - 0.55, 0, i * 0.5) * CFrame.Angles(0, 0, math.rad(90)),
				Enum.PartType.Cylinder
			)
		end
	elseif genre == "griffures" then
		for i = -1, 1 do
			flat(
				model,
				look,
				Vector3.new(0.12, 0.05, 1.6),
				origin * CFrame.new(i * 0.35, 0, 0) * CFrame.Angles(0, math.rad(i * 6), 0)
			)
		end
	elseif genre == "os" then
		flat(model, look, Vector3.new(0.22, 0.22, 1.2), origin * CFrame.new(0, 0.1, 0))
		flat(
			model,
			look,
			Vector3.new(0.22, 0.22, 0.9),
			origin * CFrame.new(0.2, 0.2, 0.1) * CFrame.Angles(0, math.rad(70), 0)
		)
	elseif genre == "nid" then
		flat(
			model,
			look,
			Vector3.new(0.5, 2.2, 2.2),
			origin * CFrame.Angles(0, 0, math.rad(90)),
			Enum.PartType.Cylinder
		)
		for i = 1, 6 do
			local a = i / 6 * math.pi * 2
			flat(
				model,
				look,
				Vector3.new(0.18, 0.18, 1.4),
				origin
					* CFrame.new(math.cos(a) * 1.1, 0.25, math.sin(a) * 1.1)
					* CFrame.Angles(0, -a + math.rad(90), 0)
			)
		end
	elseif genre == "plumes" then
		flat(model, look, Vector3.new(0.12, 0.03, 0.9), origin)
		flat(
			model,
			look,
			Vector3.new(0.12, 0.03, 0.7),
			origin * CFrame.new(0.4, 0, 0.2) * CFrame.Angles(0, math.rad(40), 0)
		)
	elseif genre == "bave" then
		local part = flat(
			model,
			look,
			Vector3.new(0.05, 1.4, 1.1),
			origin * CFrame.Angles(0, 0, math.rad(90)),
			Enum.PartType.Cylinder
		)
		part.Transparency = 0.4
	elseif genre == "paille" then
		for i = 1, 3 do
			flat(
				model,
				look,
				Vector3.new(0.08, 0.04, 1.1),
				origin
					* CFrame.new(i * 0.25 - 0.5, 0, (i % 2) * 0.3)
					* CFrame.Angles(0, math.rad(i * 55), 0)
			)
		end
	else -- terrier
		flat(
			model,
			TRACE_LOOK.terrier,
			Vector3.new(0.12, 2.4, 2.4),
			origin * CFrame.Angles(0, 0, math.rad(90)),
			Enum.PartType.Cylinder
		)
	end
	return model
end

local function streamTraces(folder: Folder, list: { ReperesMonstres.Trace })
	local index = Veille.new(TRACE_CELL)
	local items: { Veille.Item } = {}
	for _, trace in list do
		table.insert(items, { x = trace.x, z = trace.z, key = trace })
	end
	Veille.reconstruire(index, items)
	local shown: { [ReperesMonstres.Trace]: Model } = {}
	local mine = generation
	task.spawn(function()
		while running and mine == generation do
			local points: { Veille.Point } = {}
			for _, player in Players:GetPlayers() do
				local root = player.Character
					and player.Character:FindFirstChild("HumanoidRootPart")
				if root then
					local p = (root :: BasePart).Position
					table.insert(points, { x = p.X, z = p.Z })
				end
			end
			local wanted: { [ReperesMonstres.Trace]: boolean } = {}
			for _, key in Veille.proches(index, points, REGLAGES.traceMontre) do
				wanted[key :: ReperesMonstres.Trace] = true
			end
			for trace in wanted do
				if not shown[trace] then
					local ground = groundAt(trace.x, trace.y, trace.z)
					if ground then
						trace.y = ground
						local model = buildTrace(trace)
						model.Parent = folder
						shown[trace] = model
					end
				end
			end
			-- Retrait : au-delà de traceCache de tout joueur.
			local far = Veille.proches(index, points, REGLAGES.traceCache)
			local near: { [any]: boolean } = {}
			for _, key in far do
				near[key] = true
			end
			for trace, model in shown do
				if not near[trace] then
					model:Destroy()
					shown[trace] = nil
				end
			end
			task.wait(REGLAGES.tracePeriode)
		end
		for _, model in shown do
			model:Destroy()
		end
	end)
end

-- ---------------------------------------------------------------------------------------------------------
-- Modèles 3D (drapeau monsterModels) : on signale les espèces proches d'un joueur, puis on publie le modèle chargé.

local function joueursProches(): { Activite.Point }
	local points: { Activite.Point } = {}
	for _, player in Players:GetPlayers() do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root then
			local p = (root :: BasePart).Position
			table.insert(points, { x = p.X, z = p.Z })
		end
	end
	return points
end

local function signalerActivite()
	local liste: { Activite.Monstre } = {}
	for _, monster in monsters do
		local p = monster.part.Position
		table.insert(liste, { x = p.X, z = p.Z, espece = monster.vfxId })
	end
	local especes = Activite.especes(joueursProches(), liste, REGLAGES.modeleDistance)
	local gabarits = ReplicatedStorage:FindFirstChild(PLACE_TEMPLATES)
	for espece in especes do
		-- Le modèle de la place (articulé) reste préféré ; un modèle déjà publié n'a plus à être chargé.
		if
			(gabarits and gabarits:FindFirstChild(espece)) or MonsterModelService.publier(espece)
		then
			especes[espece] = nil
		end
	end
	MonsterModelService.definirActivite({ zones = {}, especes = especes })
end

local function streamModeles()
	local mine = generation
	task.spawn(function()
		while running and mine == generation do
			local ok, erreur = pcall(function(): any
				signalerActivite()
				return nil
			end)
			if not ok then
				warn(`[ReperesMonstresService] modèles : {tostring(erreur)}`)
			end
			task.wait(REGLAGES.modelePeriode)
		end
	end)
end

-- ---------------------------------------------------------------------------------------------------------
-- Repaires des routes.

-- Au moment de la pose, les monstres déjà là et les joueurs ne sont pas des obstacles.
local function vivant(part: BasePart): boolean
	if part:GetAttribute("Species") ~= nil then
		return true
	end
	local model = part:FindFirstAncestorOfClass("Model")
	return model ~= nil and model:FindFirstChildOfClass("Humanoid") ~= nil
end

local function poser(lointain: Lointain, folder: Instance)
	local repaire = lointain.repaire
	local species = spawning.species(repaire.espece)
	if species == nil or Retires.refuse(species.id, repaire.id) then
		return
	end
	local now = os.clock()
	for _, membre in lointain.membres do
		if membre.monster or membre.mortJusqu > now then
			continue
		end
		-- Terrain pas encore écrit, eau, ou quelque chose a été bâti là : on retentera au prochain tour.
		local ground = groundAt(membre.x, membre.y, membre.z)
		if
			ground == nil or obstacle(membre.x, membre.z, ReperesData.degagement, ground, vivant)
		then
			continue
		end
		local stats = spawning.statsFor(repaire.espece, repaire.niveau)
		local spawn = {
			species = species,
			boss = false,
			level = repaire.niveau,
			health = stats and stats.health or 1,
		}
		local yaw = random:NextNumber(0, math.pi * 2)
		local monster =
			makeBody(spawn, repaire.niveau, Vector3.new(membre.x, ground, membre.z), yaw)
		monster.part:SetAttribute("Repaire", repaire.id)
		monster.part.Parent = folder
		membre.monster = monster
		membreDe[monster] = membre
		table.insert(monsters, monster)
	end
end

local function retirer(lointain: Lointain)
	for _, membre in lointain.membres do
		local monster = membre.monster
		if monster == nil then
			continue
		end
		membre.monster = nil
		membreDe[monster] = nil
		ledgers[monster] = nil
		MonsterService.reset(monster)
		monster.health = 0
		monster.part:Destroy()
		local index = table.find(monsters, monster)
		if index then
			table.remove(monsters, index)
		end
	end
end

local function tourLointains(folder: Instance)
	local points = joueursProches()
	for _, lointain in lointains do
		local proche = math.huge
		for _, p in points do
			local d = (p.x - lointain.repaire.x) ^ 2 + (p.z - lointain.repaire.z) ^ 2
			proche = math.min(proche, d)
		end
		if proche <= Routes.pose ^ 2 then
			poser(lointain, folder)
		elseif proche > Routes.retrait ^ 2 then
			retirer(lointain)
		end
	end
end

-- Calcule les repaires des zones allumées et prêtes. Rend leurs traces avec celles de la région.
local function preparerRoutes(graine: number, traces: { ReperesMonstres.Trace })
	for _, zone in Cote.avecRoutes() do
		local features = ServerConfig.features :: any
		if features[zone.drapeau] ~= true or not Routes.zonePrete(zone) then
			continue
		end
		local region = table.clone(zone) :: any
		region.especes = Routes.especesPretes(zone)
		-- MonsterService lit le comportement par espèce : on ajoute celles que le Val d'Aube ne connaît pas.
		for _, id in region.especes do
			if (ReperesData.especes :: any)[id] == nil then
				(ReperesData.especes :: any)[id] = (zone :: any).fiches[id]
			end
		end
		if not zonesRoutes[zone.id] then
			zonesRoutes[zone.id] = true
			for _, village in zone.villages do
				MonsterService.addSafeZone(village.x, village.z, village.r)
			end
		end
		local placed = ReperesMonstres.placer(
			region,
			reader,
			function(x: number, z: number, r: number): boolean
				return obstacle(x, z, r)
			end,
			graine
		)
		for _, repaire in placed do
			local membres: { Membre } = {}
			for _, m in repaire.membres do
				table.insert(membres, { x = m.x, y = m.y, z = m.z, mortJusqu = 0 })
			end
			table.insert(lointains, { repaire = repaire, membres = membres })
			table.insert(repaires, repaire)
			for _, trace in repaire.traces do
				table.insert(traces, trace)
			end
		end
	end
end

local function streamRoutes(folder: Instance)
	if #lointains == 0 then
		return
	end
	local mine = generation
	task.spawn(function()
		while running and mine == generation do
			local ok, erreur = pcall(function(): any
				tourLointains(folder)
				return nil
			end)
			if not ok then
				warn(`[ReperesMonstresService] routes : {tostring(erreur)}`)
			end
			task.wait(Routes.periode)
		end
	end)
end

-- ---------------------------------------------------------------------------------------------------------

export type Options = {
	region: string?,
	graine: number?,
}

-- Pose les repaires de la région et lance leurs monstres et leurs traces. Renvoie les repaires posés.
function ReperesMonstresService.start(options: Options?): { ReperesMonstres.Repaire }
	local opts: Options = options or ({} :: Options)
	local region = ReperesData.regions[opts.region or "val_d_aube"]
	assert(region ~= nil, "région inconnue")
	if running then
		return repaires
	end
	running = true
	reader = CarteRelief.new(Carte :: any) :: any

	if not zonesPosees then
		zonesPosees = true
		for _, village in region.villages do
			MonsterService.addSafeZone(village.x, village.z, village.r)
		end
		for _, arrival in region.arrivees do
			MonsterService.addSafeZone(
				arrival.x,
				arrival.z,
				math.max(arrival.r, ReperesData.arriveeLibre)
			)
		end
	end

	local placed = ReperesMonstres.placer(
		region,
		reader,
		function(x: number, z: number, r: number): boolean
			return obstacle(x, z, r)
		end,
		opts.graine or 4107
	)
	repaires = placed

	local existant = Workspace:FindFirstChild(FOLDER_MONSTERS)
	local folder: Instance = existant or Instance.new("Folder")
	folder.Name = FOLDER_MONSTERS
	local traces: { ReperesMonstres.Trace } = {}
	for _, repaire in placed do
		local level = repaire.niveau
		for _, member in repaire.membres do
			local ground = groundAt(member.x, member.y, member.z)
			local species = spawning.species(repaire.espece)
			if ground and species and not Retires.refuse(species.id, repaire.id) then
				local stats = spawning.statsFor(repaire.espece, level)
				local spawn = {
					species = species,
					boss = false,
					level = level,
					health = stats and stats.health or 1,
				}
				local yaw = random:NextNumber(0, math.pi * 2)
				local monster = makeBody(spawn, level, Vector3.new(member.x, ground, member.z), yaw)
				monster.part:SetAttribute("Repaire", repaire.id)
				monster.part.Parent = folder
				table.insert(monsters, monster)
			end
		end
		for _, trace in repaire.traces do
			table.insert(traces, trace)
		end
	end
	folder.Parent = Workspace

	local valPlaces = #placed
	if opts.region == nil then
		preparerRoutes(opts.graine or 4107, traces)
	end

	-- Sans gabarit dans la place, le client dessine un monstre de secours en Parts : le journal d'audit le dit.
	local gabarits = ReplicatedStorage:FindFirstChild(PLACE_TEMPLATES)
	local sansModele: { string } = {}
	for _, id in region.especes do
		if gabarits == nil or gabarits:FindFirstChild(id) == nil then
			table.insert(sansModele, id)
		end
	end
	for _, lointain in lointains do
		local id = lointain.repaire.espece
		if
			(gabarits == nil or gabarits:FindFirstChild(id) == nil)
			and not table.find(sansModele, id)
		then
			table.insert(sansModele, id)
		end
	end

	if not ciblesBranchees then
		ciblesBranchees = true
		CombatService.registerFoes(foes)
	end
	MonsterService.register(monsters, refreshAttributes)

	local marques = Instance.new("Folder")
	marques.Name = FOLDER_TRACES
	marques.Parent = Workspace
	traceFolder = marques
	streamTraces(marques, traces)
	streamRoutes(folder)
	if ServerConfig.features.monsterModels then
		streamModeles()
	end
	AuditLog.record("monstres_val_ready", {
		repaires = valPlaces,
		lointains = #lointains,
		monstres = #monsters,
		traces = #traces,
		sansModele = table.concat(sansModele, ","),
	})
	return placed
end

-- Arrête tout : monstres, traces et demandes de modèles. La liste reste la même table (MonsterService la garde).
function ReperesMonstresService.stop()
	if not running then
		return
	end
	running = false
	generation += 1
	for _, monster in monsters do
		MonsterService.reset(monster) -- annule l'attaque en cours et son marqueur au sol
		monster.health = 0 -- plus une cible ; une réapparition en attente est abandonnée avec le corps
		monster.part:Destroy()
	end
	table.clear(monsters)
	table.clear(ledgers)
	table.clear(lointains)
	table.clear(membreDe)
	repaires = {}
	if traceFolder then
		traceFolder:Destroy()
		traceFolder = nil
	end
	MonsterModelService.definirActivite({ zones = {}, especes = {} })
end

return ReperesMonstresService
