--!strict
-- Mort du personnage (serveur) : applique le prix décidé par logic/DeathFlow (PD §14.1) au profil, prévient
-- le joueur et le fait réapparaître au dernier endroit sûr. Aucun objet ne tombe face à un monstre.
--
-- Une mort ne se compte qu'une fois par personnage (`settle`), qu'elle soit annoncée par le combat, par le signal
-- `Died` ou par le départ du joueur : ni double peine, ni fuite par la déconnexion. Les objets tombés restent dans le
-- profil de la victime jusqu'au ramassage (DeathDrops) : un serveur qui s'arrête ne fait rien perdre.
--
-- `DeathService.start()` suffit : chaque dépendance a une valeur par défaut. Les tests peuvent les remplacer.

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Crime = require(Shared.logic.Crime)
local DeathDrops = require(Shared.logic.DeathDrops)
local DeathFlow = require(Shared.logic.DeathFlow)
local Progression = require(Shared.logic.Progression)
local Region = require(Shared.logic.Region)
local PlayerDefaults = require(Shared.data.PlayerDefaults)
local ProgressionData = require(Shared.data.ProgressionData)
local ServerConfig = require(Shared.data.ServerConfig)
local Strings = require(Shared.data.Strings)
local AuditLog = require(script.Parent.AuditLog)
local CombatService = require(script.Parent.CombatService)
local ForgeFeux = require(script.Parent.ForgeFeux)
local PlayerService = require(script.Parent.PlayerService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)
local SuccesEnvois = require(script.Parent.SuccesEnvois)

export type Position = DeathFlow.Position

export type Deps = {
	-- Profil vivant du joueur (modifié sur place), nil s'il n'est pas chargé.
	getData: ((player: Player) -> any)?,
	-- Appelé après une mort ou un ramassage, pour rafraîchir la fiche et le sac du joueur.
	onChanged: ((player: Player) -> ())?,
	-- Place le personnage réapparu au point donné.
	respawn: ((player: Player, position: Position) -> ())?,
	-- Horloge en secondes. Par défaut os.clock.
	now: (() -> number)?,
}

local DeathService = {}

-- Feu où l'on se repose (auberge, camp) : une pièce qui porte cette étiquette ; son nom sert de lieu.
DeathService.FIRE_TAG = "FeuDeRepos"
-- Sac d'objets tombés, pour le client.
DeathService.DROP_TAG = "ObjetsTombes"

local DUNGEONS = "DungeonService"
local FIRE_RADIUS = 14 -- studs
local WATCH_SECONDS = 2
-- Le geste de ramassage part du client : la distance est revérifiée ici, avec une marge de latence.
local PICKUP_RANGE = 10
local PICKUP_TOLERANCE = 6
-- Un tueur annoncé ou un coup mortel ne vaut que pour la mort qui suit aussitôt.
local KILLER_MEMORY_SECONDS = 10
-- « Tuer dix fois la même personne ne rapporte rien » : compté sur un jour, départs compris.
local REPEAT_MEMORY_SECONDS = 86400

local deps: Deps = {}
local started = false
-- Le serveur s'arrête : personne n'est puni pour cela.
local closing = false
local curve = Progression.new(ProgressionData.xp)
local rng = Random.new()

type Killer = { userId: number, level: number, at: number }
type Bag = { ownerId: number, lotId: string, part: BasePart }

local lastPenaltyAt: { [number]: number } = {}
local pendingRespawn: { [number]: Position } = {}
local killers: { [number]: Killer } = {}
local kills: { [string]: { count: number, at: number } } = {}
-- Personnages dont la mort est déjà comptée.
local counted: { [Model]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local bags: { [string]: Bag } = {}

local contested: ((player: Player) -> (number?, number?))? = nil

local function currentTime(): number
	local now = deps.now
	return if now then now() else os.clock()
end

local function dataOf(player: Player): any
	local getData = deps.getData
	return getData and getData(player)
end

local function changed(player: Player)
	if deps.onChanged then
		local ok, err = (pcall :: any)(deps.onChanged, player)
		if not ok then
			AuditLog.record(
				"death_refresh_error",
				{ userId = player.UserId, error = tostring(err) },
				"warn"
			)
		end
	end
end

-- Un donjon ne fait payer qu'une mort par partie (DungeonService.deathCounts). Le service est cherché par son nom : il
-- n'est dans la place que si le drapeau `dungeons` est allumé. S'il est absent ou en panne, la mort a son prix normal.
local function spared(player: Player, character: Model): boolean
	if not ServerConfig.features.dungeons then
		return false
	end
	local ok, counts = pcall(function(): any
		local module = script.Parent:FindFirstChild(DUNGEONS)
		return (require :: any)(module).deathCounts(player, character)
	end)
	if not ok then
		AuditLog.record(
			"death_dungeon_error",
			{ userId = player.UserId, error = tostring(counts) },
			"warn"
		)
	end
	return ok and counts == false
end

local reportListeners: { (player: Player, cause: string) -> () } = {}

-- Prévient après une mort comptée (HospiceService). Un abonné qui échoue ne gêne ni la peine ni les autres.
function DeathService.onReport(callback: (player: Player, cause: string) -> ())
	table.insert(reportListeners, callback)
end

-- PvpService : dernier agresseur (identifiant, niveau) d'un joueur encore en plein combat. Se jeter dans le vide ou
-- se réinitialiser pour échapper à son adversaire compte comme une mort de sa main.
function DeathService.setContested(lookup: (player: Player) -> (number?, number?))
	contested = lookup
end

function DeathService.isStarted(): boolean
	return started
end

-- À appeler par le combat entre joueurs quand `killer` blesse mortellement `victim`, avant `settle`.
function DeathService.reportPlayerKill(victim: Player, killerUserId: number, killerLevel: number)
	killers[victim.UserId] = { userId = killerUserId, level = killerLevel, at = currentTime() }
end

-- Retient le dernier endroit sûr du joueur (auberge, camp, village).
function DeathService.rest(player: Player, position: Vector3, place: string?): boolean
	local data = dataOf(player)
	if data == nil then
		return false
	end
	return DeathFlow.setLastSafe(data, { x = position.X, y = position.Y, z = position.Z }, place)
end

local function positionOf(character: Model): Position
	local origin = character:GetPivot().Position
	return { x = origin.X, y = origin.Y, z = origin.Z }
end

-- Objets tombés -------------------------------------------------------------

local function removeBag(lotId: string)
	local bag = bags[lotId]
	bags[lotId] = nil
	if bag and bag.part.Parent ~= nil then
		bag.part:Destroy()
	end
end

-- Ramassage. Renvoie (vrai, nil) ou (faux, raison) : gone, reserved, self, dead, too_far, no_room, prison.
function DeathService.pickUp(taker: Player, lotId: string): (boolean, string?)
	local bag = bags[lotId]
	if bag == nil then
		return false, "gone"
	end
	local owner = Players:GetPlayerByUserId(bag.ownerId)
	local ownerData = owner and dataOf(owner)
	local takerData = dataOf(taker)
	if owner == nil or ownerData == nil then
		removeBag(lotId)
		return false, "gone"
	end
	local character = taker.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if takerData == nil or humanoid == nil or humanoid.Health <= 0 or root == nil then
		return false, "dead"
	end
	if Crime.read(takerData).state == "prison" then
		return false, "prison"
	end
	local distance = ((root :: BasePart).Position - bag.part.Position).Magnitude
	if distance ~= distance or distance > PICKUP_RANGE + PICKUP_TOLERANCE then
		return false, "too_far"
	end
	local lot = DeathDrops.lots(ownerData)[lotId]
	local allowed, reason = DeathDrops.canTake(lot, bag.ownerId, taker.UserId, os.time())
	if not allowed then
		return false, reason
	end
	local moved, left = DeathDrops.take(ownerData, lotId, takerData)
	if left == 0 then
		removeBag(lotId)
	end
	AuditLog.record("death_drop_taken", {
		owner = bag.ownerId,
		taker = taker.UserId,
		moved = moved,
		left = left,
	})
	if moved == 0 then
		return false, "no_room"
	end
	changed(taker)
	return true, nil
end

local function showBag(ownerId: number, lot: DeathDrops.Lot, where: Position)
	local part = Instance.new("Part")
	part.Name = "ObjetsTombes"
	part.Size = Vector3.new(1.6, 1.2, 1.6)
	part.Color = Color3.fromRGB(96, 70, 44)
	part.Material = Enum.Material.Fabric
	part.Anchored = true
	part.CanCollide = false
	part.Position = Vector3.new(where.x, where.y - 2, where.z)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = Strings.get("crime_objets_tombes")
	prompt.ActionText = Strings.get("crime_ramasser")
	prompt.HoldDuration = 0.8
	prompt.MaxActivationDistance = PICKUP_RANGE
	prompt.RequiresLineOfSight = false
	prompt.Parent = part
	prompt.Triggered:Connect(function(taker: Player)
		DeathService.pickUp(taker, lot.id)
	end)
	CollectionService:AddTag(part, DeathService.DROP_TAG)
	part.Parent = Workspace
	bags[lot.id] = { ownerId = ownerId, lotId = lot.id, part = part }
end

-- La victime s'en va : ce qui est tombé va au tueur s'il est là, sinon lui revient. Rien n'attend un absent.
local function closeLots(ownerId: number, ownerData: any)
	for lotId, lot in DeathDrops.lots(ownerData) do
		local killer = if closing then nil else Players:GetPlayerByUserId(lot.killer)
		local killerData = killer and dataOf(killer)
		if killer and killerData and killer.UserId ~= ownerId then
			local moved = DeathDrops.take(ownerData, lotId, killerData)
			if moved > 0 then
				changed(killer)
			end
		end
		DeathDrops.giveBack(ownerData, lotId)
		removeBag(lotId)
	end
end

-- Le prix --------------------------------------------------------------------

local function repeatsOf(
	killerId: number,
	victimId: number,
	now: number
): { count: number, at: number }
	local key = string.format("%.0f>%.0f", killerId, victimId)
	local entry = kills[key]
	if entry == nil or now - entry.at > REPEAT_MEMORY_SECONDS then
		entry = { count = 0, at = now }
		kills[key] = entry
	end
	return entry
end

-- Applique une mort à un profil. Renvoie nil si rien n'a été écrit.
local function charge(
	userId: number,
	data: any,
	cause: string,
	killer: Killer?
): (DeathFlow.Report?, DeathDrops.Lot?)
	local now = currentTime()
	local allowed, reason = DeathFlow.canPenalize(lastPenaltyAt[userId], now)
	if not allowed then
		AuditLog.record("death_penalty_skipped", { userId = userId, reason = reason }, "info")
		return nil, nil
	end
	local repeats = killer and repeatsOf(killer.userId, userId, now)
	local report, refusal = DeathFlow.apply(data, {
		cause = cause,
		killerLevel = killer and killer.level,
		previousKills = repeats and repeats.count,
		rng = function()
			return rng:NextNumber()
		end,
	}, {
		xpRequired = curve.xpRequired,
		stats = PlayerDefaults,
		usure = function(item: any): number
			return ForgeFeux.effetsDe(item).usure
		end,
	})
	if report == nil then
		AuditLog.record("death_penalty_refused", { userId = userId, reason = refusal }, "warn")
		return nil, nil
	end
	-- Aucun appel ci-dessus ni ici ne suspend : les objets quittent le sac et entrent dans le lot d'un seul geste.
	local lot = if killer
		then DeathDrops.open(
			data,
			HttpService:GenerateGUID(false),
			killer.userId,
			report.dropped,
			os.time()
		)
		else nil
	lastPenaltyAt[userId] = now
	if repeats then
		repeats.count += 1
		repeats.at = now
	end
	AuditLog.record("death_penalty", {
		userId = userId,
		cause = report.cause,
		killer = killer and killer.userId,
		level = report.level,
		xpLost = report.xpLost,
		levelsLost = report.levelsLost,
		damagedItems = report.damagedItems,
		droppedItems = #report.dropped,
	})
	return report, lot
end

-- De quoi est-il mort ? Le coup mortel d'un monstre l'emporte sur le combat en cours.
local function causeOf(player: Player): (string, Killer?)
	local userId = player.UserId
	local now = currentTime()
	local reported = killers[userId]
	killers[userId] = nil
	if reported ~= nil and now - reported.at <= KILLER_MEMORY_SECONDS then
		return "player", reported
	end
	local blow = CombatService.lastBlow(player)
	local recent = blow ~= nil and os.clock() - blow.at <= KILLER_MEMORY_SECONDS
	if recent and blow and blow.kind == "monster" and blow.lethal then
		return "monster", nil
	end
	if contested then
		local ok, killerId, level = (pcall :: any)(contested, player)
		if ok and type(killerId) == "number" and type(level) == "number" then
			return "player", { userId = killerId, level = level, at = now }
		end
	end
	return if recent then "monster" else "environment", nil
end

local function respawnPosition(player: Player, data: any): Position?
	local safe = DeathFlow.respawnPoint(data.lastSafe, nil :: any)
	if safe ~= nil then
		return safe
	end
	-- Sans feu de repos : le point de la dernière ville (RespawnService), sinon celui du lieu.
	local anchor: Instance? = player.RespawnLocation
	if anchor == nil then
		anchor = Workspace:FindFirstChildWhichIsA("SpawnLocation", true)
	end
	if anchor == nil then
		return nil
	end
	local top = (anchor :: BasePart).Position
	return { x = top.X, y = top.Y + 4, z = top.Z }
end

-- Compte la mort de ce personnage, une seule fois. Sans effet si le joueur est vivant ou déjà compté.
function DeathService.settle(player: Player, character: Model): DeathFlow.Report?
	if not started or closing or counted[character] then
		return nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid ~= nil and humanoid.Health > 0 then
		return nil
	end
	local data = dataOf(player)
	if data == nil then
		AuditLog.record("death_no_profile", { userId = player.UserId }, "warn")
		return nil
	end
	counted[character] = true
	pendingRespawn[player.UserId] = respawnPosition(player, data) :: any
	local cause, killer = causeOf(player)
	if spared(player, character) then
		AuditLog.record("death_spared", { userId = player.UserId })
		return nil
	end
	local where = positionOf(character)
	local report, lot = charge(player.UserId, data, cause, killer)
	if report == nil then
		return nil
	end
	if lot then
		showBag(player.UserId, lot, where)
	end
	changed(player)
	pcall(SuccesEnvois.mort, player, report.cause)
	for _, callback in reportListeners do
		pcall(callback, player, report.cause)
	end
	RemoteService.push(player, "DeathState", {
		cause = report.cause,
		xpLost = report.xpLost,
		levelsLost = report.levelsLost,
		durabilityLossPct = report.durabilityLossPct,
		damagedItems = report.damagedItems,
		brokenItems = report.brokenItems,
		droppedItems = #report.dropped,
	})
	return report
end

-- Le corps d'un joueur parti en plein combat vient de tomber (PvpService). `data` : son profil encore ouvert. Le butin
-- va droit au tueur : le profil se ferme aussitôt après.
function DeathService.settleBody(
	userId: number,
	data: any,
	killerId: number,
	killerLevel: number
): DeathFlow.Report?
	if not started or closing then
		return nil
	end
	local report = charge(
		userId,
		data,
		"player",
		{ userId = killerId, level = killerLevel, at = currentTime() }
	)
	closeLots(userId, data)
	return report
end

-- Cycle de vie -----------------------------------------------------------------

local function onCharacterAdded(player: Player, character: Model)
	local userId = player.UserId
	local point = pendingRespawn[userId]
	pendingRespawn[userId] = nil

	local humanoid = character:WaitForChild("Humanoid", 10)
	if humanoid == nil or not humanoid:IsA("Humanoid") then
		return
	end
	humanoid.Died:Connect(function()
		local ok, err = (pcall :: any)(DeathService.settle, player, character)
		if not ok then
			AuditLog.record("death_error", { userId = userId, error = tostring(err) }, "warn")
		end
	end)
	if point ~= nil then
		local goal: Position = point
		-- Après la pose par Roblox au SpawnLocation.
		task.defer(function()
			local ok, err = (pcall :: any)(function()
				local respawn = deps.respawn
				if respawn then
					respawn(player, goal)
				else
					character:PivotTo(CFrame.new(goal.x, goal.y, goal.z))
				end
			end)
			if not ok then
				AuditLog.record("respawn_error", { userId = userId, error = tostring(err) }, "warn")
			end
		end)
	end
end

local function watch(player: Player)
	player.CharacterAdded:Connect(function(character: Model)
		task.spawn(onCharacterAdded, player, character)
	end)
	local existing = player.Character
	if existing ~= nil then
		task.spawn(onCharacterAdded, player, existing)
	end
end

-- Avant la fermeture du profil : une mort pas encore comptée l'est ici, et les objets tombés trouvent leur place.
local function onLeaving(player: Player)
	local userId = player.UserId
	local character = player.Character
	local data = dataOf(player)
	if data ~= nil then
		if character ~= nil then
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			if humanoid ~= nil and humanoid.Health <= 0 then
				DeathService.settle(player, character)
			end
		end
		closeLots(userId, data)
	end
	pendingRespawn[userId] = nil
	killers[userId] = nil
end

-- Un lot encore ouvert à la connexion vient d'un serveur qui s'est arrêté : tout revient à la victime.
local function onReady(player: Player, data: any)
	local returned = DeathDrops.giveBack(data)
	if returned > 0 then
		AuditLog.record("death_drops_returned", { userId = player.UserId, goods = returned })
		changed(player)
	end
end

local function watchFires(player: Player, fires: { Instance })
	local data = dataOf(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if data == nil or root == nil or humanoid == nil or humanoid.Health <= 0 then
		return
	end
	local here = (root :: BasePart).Position
	for _, fire in fires do
		if fire:IsA("BasePart") and (fire.Position - here).Magnitude <= FIRE_RADIUS then
			DeathService.rest(player, here, string.sub(fire.Name, 1, 64))
			return
		end
	end
	-- Une autre ville visitée depuis : son point de retour vaut mieux qu'un feu lointain.
	local safe = data.lastSafe
	local town = Region.townAt(here.X, here.Z)
	if type(safe) == "table" and town ~= nil then
		local before = Region.townAt(safe.x, safe.z)
		if before == nil or before.id ~= town.id then
			data.lastSafe = nil
		end
	end
end

local function step()
	-- La liste des feux est la même pour tous : demandée une fois par tour, pas une fois par joueur.
	local fires = CollectionService:GetTagged(DeathService.FIRE_TAG)
	for _, player in Players:GetPlayers() do
		watchFires(player, fires)
	end
	local now = os.time()
	for lotId, bag in table.clone(bags) do
		local owner = Players:GetPlayerByUserId(bag.ownerId)
		local data = owner and dataOf(owner)
		local lot = data and DeathDrops.lots(data)[lotId]
		if owner == nil or lot == nil then
			removeBag(lotId)
		elseif now - lot.at >= DeathDrops.LIFETIME_SECONDS then
			DeathDrops.giveBack(data, lotId)
			removeBag(lotId)
			changed(owner)
		end
	end
	local clock = currentTime()
	for key, entry in kills do
		if clock - entry.at > REPEAT_MEMORY_SECONDS then
			kills[key] = nil
		end
	end
	for userId, at in lastPenaltyAt do
		if clock - at > DeathFlow.COOLDOWN_SECONDS then
			lastPenaltyAt[userId] = nil
		end
	end
end

local function defaults()
	local DataService = require(script.Parent.Parent.persistence.DataService)
	deps.getData = DataService.get
	if deps.onChanged == nil then
		local CraftingService = require(script.Parent.CraftingService)
		local ForgeService = require(script.Parent.ForgeService)
		local ProgressionService = require(script.Parent.ProgressionService)
		deps.onChanged = function(player: Player)
			ProgressionService.pushInitial(player)
			ForgeService.pushInitial(player)
			CraftingService.pushInitial(player)
		end
	end
end

function DeathService.start(injected: Deps?)
	if started then
		return
	end
	deps = if injected then table.clone(injected) else {}
	if deps.getData == nil then
		defaults()
	end
	started = true

	Players.PlayerAdded:Connect(watch)
	PlayerService.onReady(onReady)
	PlayerService.onLeaving(onLeaving)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	game:BindToClose(function()
		closing = true
		for _, player in Players:GetPlayers() do
			local data = dataOf(player)
			if data ~= nil then
				pcall(DeathDrops.giveBack, data)
			end
		end
	end)
	task.spawn(function()
		while started do
			task.wait(WATCH_SECONDS)
			local ok, err = (pcall :: any)(step)
			if not ok then
				AuditLog.record("death_watch_error", { error = tostring(err) }, "warn")
			end
		end
	end)
	AuditLog.record("death_ready", { cooldown = DeathFlow.COOLDOWN_SECONDS })
end

return DeathService
