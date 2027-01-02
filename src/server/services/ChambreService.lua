--!strict
-- La chambre de chaque joueur (drapeau `chambre`). Le serveur décide de tout ; les règles sont dans logic/Chambre.
-- Trois façons de tourner, selon ChambreData.placeId :
--   « ici »     placeId = 0 : la chambre est une pièce à part, loin sur ce serveur ;
--   « ville »   placeId rempli, serveur de jeu : la porte envoie vers un serveur privé de la seconde place ;
--   « chambre » placeId rempli, dans la seconde place : on construit la chambre du propriétaire de la réservation.
-- Le profil suit tout seul (ProfileStore) : il est sauvegardé avant le départ, rendu au départ du joueur et repris
-- par le serveur d'arrivée, qui attend son tour. Si la téléportation échoue, rien n'a bougé.
-- NON VÉRIFIÉ EN STUDIO.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ServerConfig = require(Shared.data.ServerConfig)
local ChambreData = require(Shared.data.ChambreData)
local HouseData = require(Shared.data.HouseData)
local Chambre = require(Shared.logic.Chambre)
local DeathFlow = require(Shared.logic.DeathFlow)
local AntiCheatService = require(script.Parent.AntiCheatService)
local AuditLog = require(script.Parent.AuditLog)
local BossConnusService = require(script.Parent.BossConnusService)
local ChambrePiece = require(script.Parent.ChambrePiece)
local DataService = require(script.Parent.Parent.persistence.DataService)
local NomMagasin = require(script.Parent.Parent.persistence.NomMagasin)
local PvpService = require(script.Parent.PvpService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)
local TradeGel = require(script.Parent.TradeGel)

-- Ce qui est noté sur une réservation, lu par le serveur de la seconde place. Jamais donné aux joueurs.
export type Record = { owner: number, guests: { [string]: boolean }, place: number }
export type Deps = {
	now: (() -> number)?,
	placeId: number?, -- remplace ChambreData.placeId (essais)
	here: number?, -- place de ce serveur
	privateServerId: string?,
	reserve: ((placeId: number) -> (boolean, string?, string?))?, -- (ok, code d'accès, id du serveur privé)
	teleport: ((player: Player, placeId: number, code: string?, data: any) -> boolean)?,
	sourcePlace: ((player: Player) -> (number, any))?, -- (place d'origine, données de téléportation)
	save: ((key: string, record: Record) -> boolean)?,
	load: ((key: string) -> (boolean, Record?))?,
	-- Téléportation refusée après coup (TeleportInitFailed).
	onFail: ((run: (player: Player) -> ()) -> ())?,
}

type Room = { slot: number, corner: Vector3, model: any, key: string }
type Visit = { owner: Player, back: CFrame }

local INSIDE_RANGE = 130
local GRACE_SECONDS = 4

local ChambreService = {}

local started = false
local mode = "ici"
local clock: () -> number
local deps: Deps = {}
local placeId = 0

local rooms: { [Player]: Room } = {}
local slots: { [number]: Player } = {}
local visits: { [Player]: Visit } = {}
-- invites[propriétaire] = { [invité] = true } (numéros : ils survivent au départ vers la seconde place).
local invites: { [number]: { [number]: boolean } } = {}
local reservations: { [number]: { code: string, server: string, at: number } } = {}
local busy: { [Player]: boolean } = {}
local hurtAt: { [Player]: number } = {}
-- Seconde place : la réservation de ce serveur, et l'endroit d'où chacun est venu.
local here: Record? = nil

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root == nil or (humanoid ~= nil and humanoid.Health <= 0) then
		return nil
	end
	return root :: BasePart
end

local function present(player: Player): boolean
	return Players:GetPlayerByUserId(player.UserId) == player
end

local function notice(player: Player, kind: string, name: string?)
	RemoteService.push(player, "ChambreAvis", { kind = kind, name = name })
end

local function doorPosition(): Vector3
	local at = ChambreData.door
	return Vector3.new(at.x, at.y, at.z)
end

local function atDoor(root: BasePart): boolean
	local gap = root.Position - doorPosition()
	return math.sqrt(gap.X * gap.X + gap.Z * gap.Z) <= ChambreData.doorRange
end

local function move(player: Player, target: CFrame): boolean
	-- Avec StreamingEnabled, on attend que l'arrivée soit chargée ; cette attente peut être longue.
	pcall(function()
		player:RequestStreamAroundAsync(target.Position, 64)
	end)
	local character = player.Character
	local root = rootOf(player)
	if not present(player) or character == nil or root == nil then
		return false
	end
	AntiCheatService.grantGrace(player, GRACE_SECONDS)
	character:PivotTo(target)
	root.AssemblyLinearVelocity = Vector3.zero
	return true
end

local function fighting(player: Player): boolean
	local character = player.Character
	if character ~= nil and character:GetAttribute("Sheathed") == false then
		return true
	end
	local at = hurtAt[player]
	return (at ~= nil and clock() - at < ChambreData.combatSeconds) or PvpService.inCombat(player)
end

-- Peut-il s'en aller d'ici ? nil, ou le refus.
local function cannotLeave(player: Player): string?
	local data = DataService.get(player)
	local crime = data and data.crime
	if rootOf(player) == nil or data == nil then
		return "impossible"
	end
	if type(crime) == "table" and crime.state == "prison" then
		return "prison"
	end
	return if fighting(player) then "combat" else nil
end

local function trophiesOf(data: any): number
	local count = 0
	local ok, list = pcall(BossConnusService.list, data)
	if ok and type(list) == "table" then
		for _, row in list.bosses do
			if (row.kills or 0) > 0 then
				count += 1
			end
		end
	end
	return count
end

------------------------------------------------------------------------------------------ Pièces

local visitOf: (player: Player) -> Visit?
local refresh: (owner: Player) -> Room?

local function centerOf(room: Room): Vector3
	local widest = HouseData.tiers[#HouseData.tiers]
	return room.corner
		+ Vector3.new(widest.width * HouseData.GRID / 2, 0, widest.depth * HouseData.GRID / 2)
end

local function closeRoom(owner: Player)
	local room = rooms[owner]
	if room == nil then
		return
	end
	rooms[owner] = nil
	slots[room.slot] = nil
	room.model:Destroy()
end

local function closeIfEmpty(owner: Player)
	if rooms[owner] == nil then
		return
	end
	for player in table.clone(visits) do
		local visit = visitOf(player)
		if visit ~= nil and visit.owner == owner then
			return
		end
	end
	closeRoom(owner)
end

visitOf = function(player: Player): Visit?
	local visit = visits[player]
	if visit == nil then
		return nil
	end
	local room = rooms[visit.owner]
	local root = rootOf(player)
	if room == nil or root == nil or (root.Position - centerOf(room)).Magnitude > INSIDE_RANGE then
		visits[player] = nil
		return nil
	end
	return visit
end

-- La pièce du propriétaire, construite ou reconstruite si son profil a changé.
refresh = function(owner: Player): Room?
	local data = DataService.get(owner)
	local layout = data and Chambre.layout(data)
	if data == nil or layout == nil then
		return nil
	end
	local state = Chambre.ensure(data)
	local view = {
		plan = data.house,
		style = state.style or 1,
		trophies = trophiesOf(data),
		garden = layout.tier >= ChambreData.gardenLevel,
	}
	local key = `{view.plan}|{view.style}|{view.trophies}`
	local room = rooms[owner]
	if room ~= nil and room.key == key then
		return room
	end
	local slot = if room ~= nil then room.slot else nil
	if slot == nil then
		for candidate = 1, ChambreData.slots do
			if not slots[candidate] then
				slot = candidate
				break
			end
		end
	end
	if slot == nil then
		return nil
	end
	local base = ChambreData.base
	local corner = Vector3.new(base.x + (slot - 1) * ChambreData.slotSpacing, base.y, base.z)
	local model = ChambrePiece.build(corner, slot, view, {
		rest = function(player: Player)
			ChambreService.rest(player)
		end,
		garden = function(player: Player)
			ChambreService.garden(player)
		end,
	})
	if model == nil then
		return nil
	end
	if room ~= nil then
		room.model:Destroy()
	end
	local made = { slot = slot, corner = corner, model = model, key = key }
	slots[slot] = owner
	rooms[owner] = made
	return made
end

local function spawnPoint(owner: Player, room: Room): CFrame
	local data = DataService.get(owner)
	local layout = data and Chambre.layout(data)
	local tier = HouseData.tiers[if layout ~= nil then layout.tier else 1]
	local grid = HouseData.GRID
	return CFrame.new(
		room.corner + Vector3.new(tier.width * grid / 2, 4, (tier.depth - 2.5) * grid)
	)
end

-- Fait entrer `player` dans la pièce de `owner` sur ce serveur. nil, ou le refus.
local function bring(player: Player, owner: Player, back: CFrame): string?
	local room = refresh(owner)
	if room == nil then
		return "illisible"
	end
	local moved = move(player, spawnPoint(owner, room))
	if not moved or rooms[owner] == nil or not present(owner) then
		if moved then
			move(player, back)
		end
		closeIfEmpty(owner)
		return "impossible"
	end
	visits[player] = { owner = owner, back = back }
	return nil
end

------------------------------------------------------------------------------------------ Seconde place

local function record(owner: number): Record
	local guests: { [string]: boolean } = {}
	for id in invites[owner] or ({} :: { [number]: boolean }) do
		guests[tostring(id)] = true
	end
	return { owner = owner, guests = guests, place = deps.here :: number }
end

-- Réserve (ou retrouve) le serveur privé du propriétaire et le note. nil : échec.
local function reservation(owner: number): string?
	local known = reservations[owner]
	if known == nil or clock() - known.at > ChambreData.reservationSeconds / 2 then
		local ok, code, server = (deps.reserve :: any)(placeId)
		if not ok or code == nil or server == nil then
			return nil
		end
		known = { code = code, server = server, at = clock() }
		reservations[owner] = known
	end
	local current = known :: { code: string, server: string, at: number }
	return if (deps.save :: any)(current.server, record(owner)) then current.code else nil
end

-- Depuis la seconde place : retour là d'où l'on vient.
local function sendHome(player: Player): boolean
	local source = (deps.sourcePlace :: any)(player)
	local target = if here ~= nil then here.place else source
	if target == nil or target == 0 then
		player:Kick(ServerConfig.kickMessages.sessionEnded)
		return false
	end
	pcall(DataService.flush, player)
	local ok = (deps.teleport :: any)(player, target, nil, { chambre = "porte" })
	if not ok then
		notice(player, "retour_echec")
	end
	return ok
end

local function ownerHere(): Player?
	return if here ~= nil then Players:GetPlayerByUserId(here.owner) else nil
end

-- Arrivée (ou réapparition) dans la seconde place.
local function welcome(player: Player)
	local key = deps.privateServerId or ""
	local ok, found = false, nil
	if key ~= "" then
		ok, found = (deps.load :: any)(key)
	end
	if ok and found ~= nil then
		here = found
	end
	local current = here
	if current == nil then
		sendHome(player)
		return
	end
	local mine = player.UserId == current.owner
	if not mine and current.guests[tostring(player.UserId)] ~= true then
		sendHome(player)
		return
	end
	local owner = ownerHere()
	local waited = 0
	while
		present(player)
		and (owner == nil or DataService.get(owner :: Player) == nil)
		and waited < ChambreData.guestWaitSeconds
	do
		task.wait(1)
		waited += 1
		owner = ownerHere()
	end
	if not present(player) then
		return
	end
	if owner == nil or DataService.get(owner) == nil then
		sendHome(player)
		return
	end
	local root = player.Character and player.Character:WaitForChild("HumanoidRootPart", 10)
	if root == nil then
		return
	end
	local refusal = bring(player, owner, CFrame.new((root :: BasePart).Position))
	if refusal ~= nil then
		notice(player, "echec")
	end
end

------------------------------------------------------------------------------------------ Actions

local function view(player: Player): any
	local data = DataService.get(player)
	if data == nil then
		return nil
	end
	local visit = visitOf(player)
	local root = rootOf(player)
	local offers = {}
	for owner, list in invites do
		local who = Players:GetPlayerByUserId(owner)
		if list[player.UserId] and who ~= nil and who ~= player then
			table.insert(offers, { owner = owner, name = who.DisplayName })
		end
	end
	local others = {}
	local mine = invites[player.UserId] or {}
	for _, other in Players:GetPlayers() do
		if other ~= player then
			table.insert(others, {
				id = other.UserId,
				name = other.DisplayName,
				invited = mine[other.UserId] == true,
			})
		end
	end
	local result: any = {
		mode = mode,
		inside = visit ~= nil,
		own = visit ~= nil and visit.owner == player,
		near = root ~= nil and atDoor(root),
		invites = offers,
		players = others,
		max = ChambreData.maxItems,
		ecus = data.ecus,
		materials = table.clone(data.materials),
	}
	local layout = Chambre.layout(data)
	if layout == nil then
		return result
	end
	local state = Chambre.ensure(data)
	result.plan = data.house
	result.carton = table.clone(state.carton)
	result.style = state.style or 1
	result.gardenReady = layout.tier >= ChambreData.gardenLevel
		and (state.jardin or 0) < Chambre.day(clock())
	result.trophies = trophiesOf(data)
	return result
end

local function reply(player: Player, reason: string?): any
	local vue = view(player)
	if vue == nil then
		return { ok = false, reason = reason or "indisponible" }
	end
	return { ok = reason == nil, reason = reason, vue = vue }
end

-- Entrer chez soi (`ownerId` = 0) ou chez qui vous a invité.
local function enter(player: Player, ownerId: number): string?
	local own = ownerId == 0 or ownerId == player.UserId
	local owner = if own then player else Players:GetPlayerByUserId(ownerId)
	if owner == nil then
		return "absent"
	end
	if not own and not (invites[owner.UserId] or {})[player.UserId] then
		return "pas_invite"
	end
	if mode == "chambre" then
		return "impossible"
	end
	local visit = visitOf(player)
	if visit ~= nil then
		return if visit.owner == owner then nil else "impossible"
	end
	local refusal = cannotLeave(player)
	if refusal ~= nil then
		return refusal
	end
	local root = rootOf(player) :: BasePart
	if not atDoor(root) then
		return "loin"
	end
	if mode == "ici" then
		return bring(player, owner, root.CFrame)
	end
	local code = reservation(owner.UserId)
	if code == nil then
		return "teleport"
	end
	-- Sauvegarde avant le départ ; le profil n'est rendu qu'au départ réel du joueur.
	pcall(DataService.flush, player)
	if not present(player) or cannotLeave(player) ~= nil then
		return "impossible"
	end
	if not (deps.teleport :: any)(player, placeId, code, { chambre = "entree" }) then
		reservations[owner.UserId] = nil
		return "teleport"
	end
	AuditLog.record("chambre_depart", { userId = player.UserId, owner = owner.UserId })
	return nil
end

local function leave(player: Player): string?
	if mode == "chambre" then
		local refusal = if fighting(player) then "combat" else nil
		if refusal ~= nil then
			return refusal
		end
		return if sendHome(player) then nil else "teleport"
	end
	local visit = visitOf(player)
	if visit == nil then
		return nil
	end
	visits[player] = nil
	move(player, visit.back)
	closeIfEmpty(visit.owner)
	return nil
end

-- Renvoyer un invité présent dans la pièce.
local function showOut(guest: Player)
	local visit = visits[guest]
	visits[guest] = nil
	if visit == nil then
		return
	end
	notice(guest, "renvoi")
	if mode == "chambre" then
		sendHome(guest)
	else
		move(guest, visit.back)
		closeIfEmpty(visit.owner)
	end
end

-- Changer quelque chose : seulement chez soi, et dans sa chambre.
local function change(player: Player, action: Chambre.Action): string?
	local visit = visitOf(player)
	if visit == nil or visit.owner ~= player then
		return "chez_toi"
	end
	local data = DataService.get(player)
	if data == nil then
		return "indisponible"
	end
	local refusal = Chambre.apply(data, action, clock(), function(key: string): number
		if key == "ecus" then
			return TradeGel.frozenEcus(player)
		end
		return TradeGel.frozenQuantity(player, "material:" .. key)
	end)
	if refusal ~= nil then
		return refusal
	end
	AuditLog.record(
		"chambre_" .. action.kind,
		{ userId = player.UserId, item = action.id, value = action.value }
	)
	local room = refresh(player)
	-- La pièce a pu grandir ou changer : ceux qui y sont restent dedans.
	if action.kind == "upgrade" and room ~= nil then
		for guest, other in table.clone(visits) do
			if other.owner == player then
				move(guest, spawnPoint(player, room))
			end
		end
	end
	return nil
end

-- Se reposer : le retour après une mort se fait devant la porte, en ville.
function ChambreService.rest(player: Player): boolean
	local visit = visitOf(player)
	local data = DataService.get(player)
	if visit == nil or visit.owner ~= player or data == nil then
		return false
	end
	local at = ChambreData.door
	if not DeathFlow.setLastSafe(data, { x = at.x, y = at.y, z = at.z }, "Chambre") then
		return false
	end
	notice(player, "repos")
	return true
end

function ChambreService.garden(player: Player): boolean
	local refusal = change(player, { kind = "garden" })
	notice(player, if refusal == nil then "cueilli" else "deja_cueilli")
	return refusal == nil
end

local function invite(player: Player, targetId: number): string?
	local target = Players:GetPlayerByUserId(targetId)
	if target == nil or target == player then
		return "absent"
	end
	local list = invites[player.UserId] or {}
	invites[player.UserId] = list
	local already = list[targetId]
	list[targetId] = true
	local known = reservations[player.UserId]
	if known ~= nil then
		(deps.save :: any)(known.server, record(player.UserId))
	end
	if not already then
		notice(target, "invite", player.DisplayName)
	end
	return nil
end

local function expel(player: Player, targetId: number): string?
	if invites[player.UserId] ~= nil then
		invites[player.UserId][targetId] = nil
	end
	if mode == "chambre" and here ~= nil then
		here.guests[tostring(targetId)] = nil
		local key = deps.privateServerId or ""
		if key ~= "" then
			(deps.save :: any)(key, here)
		end
	end
	local known = reservations[player.UserId]
	if known ~= nil then
		(deps.save :: any)(known.server, record(player.UserId))
	end
	local target = Players:GetPlayerByUserId(targetId)
	if target ~= nil then
		local visit = visitOf(target)
		if visit ~= nil and visit.owner == player then
			showOut(target)
		end
	end
	return nil
end

-- Une seule action à la fois par joueur : le chargement et la réservation font attendre.
local function alone(player: Player, run: () -> string?): any
	if busy[player] then
		return { ok = false, reason = "generique" }
	end
	busy[player] = true
	local ok, result = pcall(function(): any
		return reply(player, run())
	end)
	busy[player] = nil
	if not ok then
		AuditLog.record(
			"chambre_erreur",
			{ userId = player.UserId, error = tostring(result) },
			"warn"
		)
		return { ok = false, reason = "indisponible" }
	end
	return result
end

local function watch(player: Player)
	local function character(model: Model)
		local humanoid = model:FindFirstChildOfClass("Humanoid")
			or model:WaitForChild("Humanoid", 10)
		if humanoid ~= nil and (humanoid :: any).HealthChanged ~= nil then
			local health = (humanoid :: Humanoid).Health;
			(humanoid :: Humanoid).HealthChanged:Connect(function(now: number)
				if now < health then
					hurtAt[player] = clock()
				end
				health = now
			end)
		end
		-- Seconde place : on réapparaît dans la chambre, pas sur le point d'apparition vide.
		if mode == "chambre" and visits[player] ~= nil then
			local visit = visits[player]
			visits[player] = nil
			task.wait(1)
			if present(player) and present(visit.owner) then
				bring(player, visit.owner, visit.back)
			end
		end
	end
	player.CharacterAdded:Connect(character)
	if player.Character ~= nil then
		task.spawn(character, player.Character)
	end
end

local function forget(player: Player)
	visits[player] = nil
	busy[player] = nil
	hurtAt[player] = nil
	for guest, visit in table.clone(visits) do
		if visit.owner == player then
			showOut(guest)
		end
	end
	closeRoom(player)
	-- Les invitations et la réservation suivent le propriétaire dans la seconde place : on les garde.
	if mode == "ici" then
		invites[player.UserId] = nil
		for _, list in invites do
			list[player.UserId] = nil
		end
	end
end

-- Arrivée d'un joueur dont le profil est chargé.
function ChambreService.arrived(player: Player)
	if mode == "chambre" then
		welcome(player)
	elseif mode == "ville" then
		local source, data = (deps.sourcePlace :: any)(player)
		if source == placeId and type(data) == "table" and data.chambre == "porte" then
			local character = player.Character or player.CharacterAdded:Wait()
			if character:WaitForChild("HumanoidRootPart", 10) ~= nil then
				move(player, CFrame.new(doorPosition() + Vector3.new(0, 1, -4)))
			end
		end
	end
end

local function robloxDeps(injected: Deps): Deps
	local function map(): any
		return game:GetService("MemoryStoreService"):GetHashMap(NomMagasin("Chambres_v1"))
	end
	return {
		now = injected.now,
		placeId = injected.placeId,
		here = injected.here or game.PlaceId,
		privateServerId = injected.privateServerId or game.PrivateServerId,
		reserve = injected.reserve or function(place: number): (boolean, string?, string?)
			local ok, code, server = pcall(function(): (string, string)
				return game:GetService("TeleportService"):ReserveServer(place)
			end)
			return ok, if ok then code else nil, if ok then server else nil
		end,
		teleport = injected.teleport
			or function(player: Player, place: number, code: string?, data: any): boolean
				return (
					pcall(function()
						local options: any = Instance.new("TeleportOptions")
						if code ~= nil then
							options.ReservedServerAccessCode = code
						end
						options:SetTeleportData(data)
						game:GetService("TeleportService"):TeleportAsync(place, { player }, options)
					end)
				)
			end,
		sourcePlace = injected.sourcePlace or function(player: Player): (number, any)
			local join = player:GetJoinData()
			return join.SourcePlaceId or 0, join.TeleportData
		end,
		save = injected.save or function(key: string, value: Record): boolean
			return (
				pcall(function()
					map():SetAsync(key, value, ChambreData.reservationSeconds)
				end)
			)
		end,
		onFail = injected.onFail
			or function(run: (player: Player) -> ())
				game:GetService("TeleportService").TeleportInitFailed:Connect(run)
			end,
		load = injected.load or function(key: string): (boolean, Record?)
			return pcall(function(): any
				return map():GetAsync(key)
			end)
		end,
	}
end

function ChambreService.start(injected: Deps?)
	local features = ServerConfig.features :: any
	if started or features.chambre ~= true then
		return
	end
	started = true
	local given: Deps = injected or {}
	placeId = given.placeId or ChambreData.placeId
	deps = if placeId == 0 then given else robloxDeps(given)
	mode = if placeId == 0 then "ici" elseif deps.here == placeId then "chambre" else "ville"
	clock = given.now or function(): number
		return os.time()
	end
	if mode ~= "chambre" then
		ChambrePiece.door(doorPosition())
	end
	if features.coffres == true then
		local CoffresService = require(script.Parent.CoffresService) :: any
		CoffresService.setLocator(function(player: Player): string?
			return if visitOf(player) ~= nil and visits[player].owner == player
				then ChambreData.door.town
				else nil
		end)
	end
	if mode ~= "ici" then
		(deps.onFail :: any)(function(player: Player)
			reservations[player.UserId] = nil
			notice(player, if mode == "ville" then "echec" else "retour_echec")
		end)
	end
	local PlayerService = require(script.Parent.PlayerService) :: any
	PlayerService.onReady(function(player: Player)
		task.spawn(ChambreService.arrived, player)
	end)
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerRemoving:Connect(forget)

	local function on(name: string, run: (player: Player, ...any) -> string?)
		RemoteService.on(name, function(player: Player, ...: any): any
			local args = table.pack(...)
			return alone(player, function(): string?
				return run(player, table.unpack(args, 1, args.n))
			end)
		end)
	end
	on("ChambreEtat", function(_: Player): string?
		return nil
	end)
	on("ChambreEntrer", enter)
	on("ChambreSortir", leave)
	on("ChambrePoser", function(player: Player, id: string, x: number, z: number, rot: number)
		return change(player, { kind = "place", id = id, x = x, z = z, rot = rot })
	end)
	on("ChambreRetirer", function(player: Player, id: string, x: number, z: number)
		return change(player, { kind = "remove", id = id, x = x, z = z })
	end)
	on("ChambreAmeliorer", function(player: Player, level: number)
		return change(player, { kind = "upgrade", value = level })
	end)
	on("ChambreStyle", function(player: Player, style: number)
		return change(player, { kind = "style", value = style })
	end)
	on("ChambreJardin", function(player: Player)
		return change(player, { kind = "garden" })
	end)
	on("ChambreInviter", invite)
	on("ChambreExpulser", expel)
end

return ChambreService
