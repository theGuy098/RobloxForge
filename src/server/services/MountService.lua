--!strict
-- Service des montures et du planeur côté serveur. Les règles sont dans shared/logic/MountFlow.lua
-- et Mounts.lua : ce service lit le personnage (position, sol, vie, contact avec le sol), applique
-- les décisions (attributs joueur lus par l'anti-triche, vitesse, vélocité du planeur) et répond aux
-- remotes. Le client n'envoie que des intentions ; aucune vitesse ni position ne vient de lui.
-- Désactivé par défaut : ServerConfig.features.mounts (voir docs/montures_integration.md).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MountFlow = require(Shared.logic.MountFlow)
local Mounts = require(Shared.logic.Mounts)
local MountData = require(Shared.data.MountData)
local Securite = require(Shared.logic.montures.Securite)
local Ecurie = require(Shared.logic.Ecurie)
local Crime = require(Shared.logic.Crime)
local ServerConfig = require(Shared.data.ServerConfig)
local DataService = require(script.Parent.Parent.persistence.DataService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)
local ProgressionService = require(script.Parent.ProgressionService)
local AuditLog = require(script.Parent.AuditLog)

-- Hauteur de repli du sol quand aucun sol n'est trouvé sous le personnage : le planeur tombe alors
-- hors de la carte, ce qui ne donne aucun atterrissage valide.
local VOID_Y = -500
-- Distance interrogée vers le bas pour trouver le sol. Au-delà, le personnage est considéré sans sol.
local GROUND_RAY_LENGTH = 1000
-- Vitesse horizontale (studs/s) au-delà de laquelle le joueur avance : seul un joueur qui avance use
-- l'endurance de sa monture. Proposition, à valider en Studio.
local MOVING_SPEED = 2
-- Intervalle minimal entre deux envois d'état (MountChanged) hors changement d'état.
local PUSH_INTERVAL = 0.5
-- Vitesse à pied, rendue à la descente (MovementController).
local FOOT_SPEED = MountData.WALK_SPEED
-- Hauteur libre nécessaire au-dessus de la racine pour appeler la monture, puis pour y rester.
local CEILING_SUMMON = 12
local CEILING_RIDE = 7
-- Le plafond doit être bas aussi longtemps avant de faire descendre : une arche se traverse.
local CEILING_SECONDS = 0.6
-- Intervalle de relecture de la possession (le profil peut arriver après le personnage).
local SYNC_SECONDS = 5
-- Intervalle de relevé des empêchements, pour le bouton à l'écran.
local BLOCKED_SECONDS = 0.5
-- Actions de combat qui font descendre (remote CombatIntent).
local ATTACKS = { attack = true, skill1 = true, skill2 = true, ultimate = true }

export type OwnershipReader = (player: Player, mountId: string) -> boolean

type Track = {
	flow: MountFlow.Flow,
	-- Secondes consécutives hors du sol, pour ouvrir le planeur (Glider exige 0,4 s).
	airTime: number,
	-- Vie vue au pas précédent : une baisse signale un coup qui annule une invocation.
	health: number,
	lastPushAt: number,
	-- Dernier coup reçu, dernière position vue, durée sous un plafond bas, dernière relecture.
	hurtAt: number,
	position: Vector3?,
	underCeiling: number,
	syncedAt: number,
	-- Ce qui empêche de monter en ce moment (le bouton à l'écran se cache), et son dernier relevé.
	blocked: string?,
	checkedAt: number,
}

local tracked: { [Player]: Track } = {}
-- Blocages ajoutés par d'autres services (donjon, prison, duel) : raison du refus ou nil.
local blockers: { (player: Player) -> string? } = {}
local started = false

-- Possession lue dans le profil : champ facultatif `mounts` (logic/Ecurie). Absent : aucune monture.
local ownershipReader: OwnershipReader = function(player: Player, mountId: string): boolean
	local data = DataService.get(player)
	if data == nil then
		return false
	end
	return Ecurie.possede(data :: any, mountId)
end

local MountService = {}

-- Remplace la lecture de possession (par exemple pour brancher un autre magasin de données).
function MountService.setOwnershipReader(reader: OwnershipReader)
	ownershipReader = reader
end

-- Contexte d'invocation lu depuis les attributs posés par les services de combat, de grotte et
-- de bâtiments : `InCombat`, `InCave`, `Indoors` (booléens). Absents : faux.
local function contextOf(player: Player): MountFlow.Context
	return {
		inCombat = player:GetAttribute("InCombat") == true,
		inCave = player:GetAttribute("InCave") == true,
		indoors = player:GetAttribute("Indoors") == true,
	}
end

-- Attribut modifié seulement s'il a changé. nil retire l'attribut.
local function setAttribute(player: Player, name: string, value: any)
	if player:GetAttribute(name) ~= value then
		player:SetAttribute(name, value)
	end
end

-- Personnage utilisable : humanoïde vivant et racine. nil sinon (chargement, mort en cours).
local function partsOf(player: Player): (Model?, Humanoid?, BasePart?)
	local character = player.Character
	if character == nil then
		return nil, nil, nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if humanoid == nil or humanoid.Health <= 0 or root == nil or not root:IsA("BasePart") then
		return nil, nil, nil
	end
	return character, humanoid, root
end

-- Ajoute un blocage : tant que `blocker` renvoie une raison, le joueur ne monte pas et descend.
function MountService.addBlocker(blocker: (player: Player) -> string?)
	table.insert(blockers, blocker)
end

local function blockedBy(player: Player): string?
	for _, blocker in blockers do
		local reason = blocker(player)
		if reason ~= nil then
			return reason
		end
	end
	return nil
end

-- Toit proche au-dessus de la tête. Seuls les objets solides comptent : le feuillage ne gêne pas.
local function ceilingWithin(character: Model, root: BasePart, height: number): boolean
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	-- Un autre joueur au-dessus n'est pas un toit.
	local characters: { Instance } = { character }
	for _, other in Players:GetPlayers() do
		if other.Character ~= nil and other.Character ~= character then
			table.insert(characters, other.Character)
		end
	end
	params.FilterDescendantsInstances = characters
	params.RespectCanCollide = true
	return workspace:Raycast(root.Position, Vector3.new(0, height, 0), params) ~= nil
end

local function situationOf(
	player: Player,
	track: Track,
	humanoid: Humanoid,
	root: BasePart,
	lowCeiling: boolean
): Securite.Situation
	local state = humanoid:GetState()
	return {
		dansEau = state == Enum.HumanoidStateType.Swimming
			or humanoid.FloorMaterial == Enum.Material.Water,
		plafondBas = lowCeiling,
		enCombat = player:GetAttribute("InCombat") == true
			or os.clock() - track.hurtAt < Securite.COMBAT_SECONDES,
		assis = humanoid.Sit or humanoid.PlatformStand,
		vitesseY = root.AssemblyLinearVelocity.Y,
	}
end

-- Refus propres au monde (eau, toit, combat, en l'air...), avant les règles de MountFlow.
local function refusalFor(player: Player, track: Track): string?
	local character, humanoid, root = partsOf(player)
	if character == nil or humanoid == nil or root == nil then
		return "no_character"
	end
	local low = ceilingWithin(character, root, CEILING_SUMMON)
	local situation = situationOf(player, track, humanoid, root, low)
	return blockedBy(player)
		or Securite.refus(situation, humanoid.FloorMaterial == Enum.Material.Air)
end

-- Attributs lus par l'anti-triche (contrat dans docs/anticheat_integration.md) :
--   `Mounted` : vitesse maximale de la monture montée (nombre), absent à pied ;
--   `Gliding` : vrai pendant un vol ouvert ;
--   `SpeedBoost` : multiplicateur accordé, 1 tant qu'aucun boost n'existe.
local function applyAttributes(player: Player, flow: MountFlow.Flow)
	local mount = Mounts.find(flow.mounts.mounted)
	setAttribute(player, "Mounted", if mount ~= nil then mount.maxSpeedStudsPerSecond else nil)
	setAttribute(player, "Gliding", flow.glider ~= nil and flow.glider.gliding)
	-- Lus par tous les clients : quelle monture afficher, et à quelle vitesse avance son cavalier.
	setAttribute(player, "MountId", if mount ~= nil then mount.id else nil)
	local pace = if mount ~= nil then MountFlow.mountSpeed(flow) else nil
	local previous = player:GetAttribute("MountPace")
	setAttribute(player, "MountPace", pace)
	if pace == nil and previous ~= nil then
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid ~= nil then
			humanoid.WalkSpeed = FOOT_SPEED
		end
	end
end

-- Envoie l'état des montures au client. Hors changement d'état, l'envoi est espacé de PUSH_INTERVAL.
local function pushState(player: Player, track: Track, force: boolean)
	local now = os.clock()
	if not force and now - track.lastPushAt < PUSH_INTERVAL then
		return
	end
	track.lastPushAt = now
	local flow = track.flow
	local owned: { string } = {}
	for _, mount in MountData.list do
		if flow.mounts.owned[mount.id] == true then
			table.insert(owned, mount.id)
		end
	end
	local mounted = Mounts.find(flow.mounts.mounted)
	local data: any = DataService.get(player)
	RemoteService.push(player, "MountChanged", {
		chosen = if data ~= nil then Ecurie.choisie(data) else nil,
		blocked = track.blocked,
		mounted = flow.mounts.mounted,
		summoning = if flow.summon ~= nil then flow.summon.mountId else nil,
		gliding = flow.glider ~= nil and flow.glider.gliding,
		endurance = if mounted ~= nil then Mounts.enduranceOf(flow.mounts, mounted) else 0,
		gliderEndurance = flow.gliderEndurance,
		owned = owned,
	})
end

-- Enregistre un nouvel état : possession relue, attributs posés, client prévenu.
local function commit(player: Player, track: Track, flow: MountFlow.Flow, force: boolean)
	track.flow = MountFlow.syncOwnership(flow, function(mountId: string)
		return ownershipReader(player, mountId)
	end)
	applyAttributes(player, track.flow)
	pushState(player, track, force)
end

-- Position, cap et sol sous le personnage, pour le planeur. Le sol est trouvé par un rayon vers le
-- bas, en excluant le personnage lui-même.
local function poseOf(character: Model, humanoid: Humanoid, root: BasePart): MountFlow.Pose
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	local hit = workspace:Raycast(root.Position, Vector3.new(0, -GROUND_RAY_LENGTH, 0), params)
	local groundY = VOID_Y
	if hit ~= nil then
		-- Le centre de la racine est à HipHeight + demi-hauteur au-dessus du sol, personnage debout.
		groundY = hit.Position.Y + humanoid.HipHeight + root.Size.Y / 2
	end
	local look = root.CFrame.LookVector
	return {
		x = root.Position.X,
		y = root.Position.Y,
		z = root.Position.Z,
		groundY = groundY,
		hx = look.X,
		hz = look.Z,
	}
end

local function onDied(player: Player)
	local track = tracked[player]
	if track ~= nil then
		commit(player, track, MountFlow.onDeath(track.flow), true)
	end
end

local function onCharacterAdded(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10)
	local track = tracked[player]
	if track == nil or humanoid == nil or not humanoid:IsA("Humanoid") then
		return
	end
	humanoid.Died:Connect(function()
		onDied(player)
	end)
	track.health = humanoid.Health
	track.airTime = 0
	track.hurtAt = -math.huge
	track.position = nil
	track.underCeiling = 0
	commit(player, track, MountFlow.onRespawn(track.flow), true)
end

local function trackPlayer(player: Player)
	local track: Track = {
		flow = MountFlow.new(),
		airTime = 0,
		health = 0,
		lastPushAt = -math.huge,
		hurtAt = -math.huge,
		position = nil,
		underCeiling = 0,
		syncedAt = -math.huge,
		blocked = nil,
		checkedAt = 0,
	}
	tracked[player] = track
	-- Le réglage de boost n'existe pas encore : 1 signifie « aucun boost » pour l'anti-triche.
	player:SetAttribute("SpeedBoost", 1)
	player.CharacterAdded:Connect(function(character: Model)
		onCharacterAdded(player, character)
	end)
	if player.Character ~= nil then
		task.spawn(onCharacterAdded, player, player.Character)
	end
end

-- Pas de simulation par joueur, une seule fois par image : endurance, vitesse de monture, planeur.
local function tick(dt: number)
	for player, track in tracked do
		local character, humanoid, root = partsOf(player)
		if character == nil or humanoid == nil or root == nil then
			continue
		end
		local flow = track.flow

		-- Coup reçu depuis le pas précédent (annule une invocation en cours).
		local tookDamage = humanoid.Health < track.health
		track.health = humanoid.Health
		if tookDamage then
			track.hurtAt = os.clock()
		end

		-- Possession : le profil peut être chargé après le personnage, ou changer en cours de jeu.
		if os.clock() - track.syncedAt >= SYNC_SECONDS then
			track.syncedAt = os.clock()
			local data: any = DataService.get(player)
			if data ~= nil then
				Ecurie.recompenses(data)
			end
			local synced = MountFlow.syncOwnership(flow, function(mountId: string)
				return ownershipReader(player, mountId)
			end)
			for _, mount in MountData.list do
				if synced.mounts.owned[mount.id] ~= flow.mounts.owned[mount.id] then
					flow = synced
					track.flow = flow
					pushState(player, track, true)
					break
				end
			end
		end

		-- Téléportation (carte, donjon, prison, dialogue) : la monture reste sur place.
		local position = root.Position
		local previous = track.position
		track.position = position
		if previous ~= nil then
			local d = position - previous
			if Securite.teleporte(d.X, d.Y, d.Z, dt) then
				flow = MountFlow.onTeleport(flow)
				track.flow = flow
				pushState(player, track, true)
			end
		end

		-- En selle : eau, toit, coup reçu, siège, grande chute ou blocage font descendre.
		if flow.mounts.mounted ~= nil then
			local low = ceilingWithin(character, root, CEILING_RIDE)
			track.underCeiling = if low then track.underCeiling + dt else 0
			local situation =
				situationOf(player, track, humanoid, root, track.underCeiling >= CEILING_SECONDS)
			if blockedBy(player) ~= nil or Securite.descente(situation) ~= nil then
				flow = (MountFlow.dismount(flow, os.clock()))
				track.flow = flow
				pushState(player, track, true)
			end
		end

		-- Empêchement courant, envoyé quand il change.
		if next(flow.mounts.owned) ~= nil and os.clock() - track.checkedAt >= BLOCKED_SECONDS then
			track.checkedAt = os.clock()
			local blocked = refusalFor(player, track)
			-- En l'air un instant : le bouton ne clignote pas à chaque saut.
			if blocked == "airborne" then
				blocked = track.blocked
			end
			if blocked ~= track.blocked then
				track.blocked = blocked
				track.flow = flow
				pushState(player, track, true)
			end
		end

		local status: string
		flow, status = MountFlow.stepSummon(flow, dt, tookDamage, contextOf(player))
		-- Les conditions doivent encore tenir au moment de monter.
		if status == "mounted" and refusalFor(player, track) ~= nil then
			flow = (MountFlow.dismount(flow, os.clock()))
			status = "cancelled"
		end

		-- Endurance et vitesse de la monture. Le serveur fixe la vitesse : le client ne la dicte pas.
		local horizontal =
			Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z)
		flow = MountFlow.stepMount(flow, dt, horizontal.Magnitude > MOVING_SPEED)
		if flow.mounts.mounted ~= nil then
			humanoid.WalkSpeed = MountFlow.mountSpeed(flow)
		end

		-- Temps en l'air, pour que l'ouverture du planeur respecte le délai de Glider.
		if humanoid.FloorMaterial == Enum.Material.Air then
			track.airTime += dt
		else
			track.airTime = 0
		end

		local landing: MountFlow.Landing? = nil
		if flow.glider ~= nil then
			local before = root.Position
			local pose = poseOf(character, humanoid, root)
			flow, landing = MountFlow.stepGlide(flow, dt, pose, 0)
			-- La vélocité amène le personnage à la position calculée par Glider pour ce pas.
			local glider = flow.glider
			if glider ~= nil then
				root.AssemblyLinearVelocity = Vector3.new(
					(glider.x - before.X) / dt,
					(glider.y - before.Y) / dt,
					(glider.z - before.Z) / dt
				)
			else
				root.AssemblyLinearVelocity = Vector3.zero
			end
		end
		if landing ~= nil and landing.fraction > 0 then
			-- Atterrissage dur : la fraction de Glider.landing est appliquée à la vie maximale.
			humanoid:TakeDamage(landing.fraction * humanoid.MaxHealth)
		end

		local stateChanged = status == "mounted" or status == "cancelled" or landing ~= nil
		track.flow = flow
		applyAttributes(player, flow)
		if stateChanged then
			pushState(player, track, true)
		elseif flow.mounts.mounted ~= nil or flow.glider ~= nil or flow.summon ~= nil then
			pushState(player, track, false)
		end
	end
end

-- Remotes : chaque réponse est { ok, reason? }. Le client ne reçoit que la raison du refus.
local function reply(ok: boolean, reason: string?): { ok: boolean, reason: string? }
	return { ok = ok, reason = reason }
end

-- Le joueur attaque : il met pied à terre et ne remonte pas tout de suite.
function MountService.onCombat(player: Player)
	local track = tracked[player]
	if track == nil then
		return
	end
	track.hurtAt = os.clock()
	if track.flow.mounts.mounted ~= nil or track.flow.summon ~= nil then
		commit(player, track, (MountFlow.dismount(track.flow, os.clock())), true)
	end
end

-- Donjon et prison : aucune monture, quand ces fonctions sont allumées.
local function addServiceBlockers()
	if ServerConfig.features.dungeons == true then
		local DungeonService = require(script.Parent.DungeonService) :: any
		MountService.addBlocker(function(player: Player): string?
			return if DungeonService.isInside(player) then "in_cave" else nil
		end)
	end
	if ServerConfig.features.crime == true then
		MountService.addBlocker(function(player: Player): string?
			local data = DataService.get(player)
			if data ~= nil and Crime.read(data).state == "prison" then
				return "in_prison"
			end
			return nil
		end)
	end
end

local function nearSeller(player: Player): boolean
	local _, _, root = partsOf(player)
	return root ~= nil and Ecurie.presDuDresseur(root.Position.X, root.Position.Z)
end

local function stable(player: Player, action: ((data: any) -> (boolean, string?))?): any
	local track = tracked[player]
	local data: any = DataService.get(player)
	if track == nil or data == nil then
		return { ok = false, reason = "not_ready" }
	end
	Ecurie.recompenses(data)
	local ok, reason = true, nil :: string?
	if action ~= nil then
		ok, reason = action(data)
	end
	commit(player, track, track.flow, true)
	return {
		ok = ok,
		reason = reason,
		view = Ecurie.vue(data, nearSeller(player)),
		blocked = track.blocked,
	}
end

function MountService.start()
	assert(not started, "MountService already started")
	started = true

	addServiceBlockers()
	RemoteService.observe("CombatIntent", function(player: Player, action: any)
		if ATTACKS[action] then
			MountService.onCombat(player)
		end
	end)
	RemoteService.on("EcurieEtat", function(player: Player)
		return stable(player, nil)
	end)
	RemoteService.on("EcurieChoisir", function(player: Player, mountId: string)
		return stable(player, function(data: any)
			local ok, reason = Ecurie.choisir(data, mountId)
			local track = tracked[player]
			-- Changer de monture en selle : on descend, le prochain appel amène la nouvelle.
			if ok and track ~= nil and track.flow.mounts.mounted ~= nil then
				track.flow = (MountFlow.dismount(track.flow, os.clock()))
			end
			return ok, reason
		end)
	end)
	RemoteService.on("EcurieAchat", function(player: Player, mountId: string)
		return stable(player, function(data: any)
			local ok, reason = Ecurie.acheter(data, mountId, nearSeller(player))
			if ok then
				AuditLog.record("mount_buy", { userId = player.UserId, mount = mountId })
				ProgressionService.pushInitial(player)
			end
			return ok, reason
		end)
	end)

	RemoteService.on("MountSummon", function(player: Player, mountId: string)
		local track = tracked[player]
		if track == nil then
			return reply(false, "not_ready")
		end
		local refusal = refusalFor(player, track)
		if refusal ~= nil then
			return reply(false, refusal)
		end
		local flow, reason =
			MountFlow.requestSummon(track.flow, mountId, contextOf(player), os.clock())
		commit(player, track, flow, true)
		return reply(reason == nil, reason)
	end)

	RemoteService.on("MountDismiss", function(player: Player)
		local track = tracked[player]
		if track == nil then
			return reply(false, "not_ready")
		end
		local flow, reason = MountFlow.dismount(track.flow, os.clock())
		commit(player, track, flow, true)
		return reply(reason == nil, reason)
	end)

	RemoteService.on("GliderToggle", function(player: Player)
		local track = tracked[player]
		local character, humanoid, root = partsOf(player)
		if track == nil or character == nil or humanoid == nil or root == nil then
			return reply(false, "no_character")
		end
		local pose = poseOf(character, humanoid, root)
		pose.airborne = track.airTime
		local flow, reason = MountFlow.toggleGlide(track.flow, pose)
		commit(player, track, flow, true)
		return reply(reason == nil, reason)
	end)

	for _, player in Players:GetPlayers() do
		trackPlayer(player)
	end
	Players.PlayerAdded:Connect(trackPlayer)
	Players.PlayerRemoving:Connect(function(player: Player)
		tracked[player] = nil
	end)
	RunService.Heartbeat:Connect(tick)
end

-- Téléportation signalée par un autre service (le pas de serveur les détecte aussi de lui-même).
function MountService.onTeleport(player: Player)
	local track = tracked[player]
	if track ~= nil then
		commit(player, track, MountFlow.onTeleport(track.flow), true)
	end
end

return MountService
