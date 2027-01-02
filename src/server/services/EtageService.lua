--!strict
-- Étage de guilde à la Tour (PD §17.3, drapeaux `etageGuilde` et `guildeJoueurs`). La disposition est dans le
-- document de la guilde, écrit par UpdateAsync (règles : logic/Etage) ; rien n'est gardé dans les profils. Ce service
-- décide des entrées, des invitations et des renvois. Il lit « p/<joueur> » mais ne l'écrit jamais.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EtageData = require(Shared.data.EtageData)
local GuildeData = require(Shared.data.GuildeJoueursData)
local HouseData = require(Shared.data.HouseData)
local ServerConfig = require(Shared.data.ServerConfig)
local Etage = require(Shared.logic.Etage)
local AntiCheatService = require(script.Parent.AntiCheatService)
local AuditLog = require(script.Parent.AuditLog)
local DataService = require(script.Parent.Parent.persistence.DataService)
local EtagePiece = require(script.Parent.EtagePiece)
local PvpService = require(script.Parent.PvpService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)
local NomMagasin = require(script.Parent.Parent.persistence.NomMagasin)

export type Store = {
	get: (key: string) -> (boolean, any),
	update: (key: string, transform: (any) -> any) -> (boolean, any),
}
export type Deps = { store: Store?, now: (() -> number)? }

-- Au-delà de cette distance du centre de sa pièce, un joueur est considéré comme parti (mort, téléportation).
local INSIDE_RANGE = 120
local GRACE_SECONDS = 4

type Room = { slot: number, corner: Vector3, model: any, plan: string }
type Visit = { guild: string, back: CFrame }

local store: Store
local clock: () -> number
local started = false

local rooms: { [string]: Room } = {}
local slots: { [number]: string } = {}
local visits: { [Player]: Visit } = {}
-- invites[guilde][invité] = membre qui invite
local invites: { [string]: { [number]: number } } = {}
local busy: { [Player]: boolean } = {}
local hurtAt: { [Player]: number } = {}

local EtageService = {}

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

local function centerOf(room: Room): Vector3
	local tier = HouseData.tiers[EtageData.tier]
	local half = HouseData.GRID / 2
	return room.corner + Vector3.new(tier.width * half, 0, tier.depth * half)
end

-- La visite en cours, oubliée si le joueur n'est plus dans la pièce.
local function visitOf(player: Player): Visit?
	local visit = visits[player]
	if visit == nil then
		return nil
	end
	local room = rooms[visit.guild]
	local root = rootOf(player)
	if room == nil or root == nil or (root.Position - centerOf(room)).Magnitude > INSIDE_RANGE then
		visits[player] = nil
		return nil
	end
	return visit
end

local function closeRoom(guild: string)
	local room = rooms[guild]
	if room ~= nil then
		room.model:Destroy()
		slots[room.slot] = nil
		rooms[guild] = nil
	end
end

local function closeIfEmpty(guild: string)
	for player in visits do
		local visit = visitOf(player)
		if visit ~= nil and visit.guild == guild then
			return
		end
	end
	closeRoom(guild)
end

-- Guilde du joueur lue dans le magasin : (réponse sûre, identifiant, document).
local function membership(userId: number): (boolean, string?, any)
	local ok, pointer = store.get("p/" .. userId)
	if not ok then
		return false, nil, nil
	end
	local id = pointer and pointer.g
	if id == nil then
		return true, nil, nil
	end
	local readOk, doc = store.get("g/" .. id)
	if not readOk then
		return false, nil, nil
	end
	if Etage.rank(doc, userId) == nil then
		return true, nil, nil
	end
	return true, id, doc
end

-- Une invitation vaut tant que celui qui l'a faite a toujours le droit d'inviter.
local function invited(guild: string, doc: any, userId: number): boolean
	local inviter = (invites[guild] or {})[userId]
	return inviter ~= nil and Etage.rights(doc, inviter).invite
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

-- Raccompagne à l'ascenseur. La visite est oubliée avant toute attente.
local function showOut(player: Player, notice: boolean)
	local visit = visits[player]
	visits[player] = nil
	if visit == nil then
		return
	end
	move(player, visit.back)
	if notice then
		RemoteService.push(player, "EtageAvis", { kind = "expelled" })
	end
end

local function fighting(player: Player): boolean
	local character = player.Character
	-- CombatActionService sort l'arme au geste ou au coup reçu (même règle que PasseursService).
	if character ~= nil and character:GetAttribute("Sheathed") == false then
		return true
	end
	local at = hurtAt[player]
	return (at ~= nil and clock() - at < EtageData.combatSeconds) or PvpService.inCombat(player)
end

local function elevatorPosition(): Vector3
	local at = EtageData.elevator
	return Vector3.new(at.x, at.y, at.z)
end

local function atElevator(root: BasePart): boolean
	local gap = root.Position - elevatorPosition()
	return math.sqrt(gap.X * gap.X + gap.Z * gap.Z) <= EtageData.elevatorRange
end

local function roomFor(guild: string, doc: any): Room?
	local layout, _, plan = Etage.read(doc)
	if layout == nil then
		return nil
	end
	local room = rooms[guild]
	if room == nil then
		-- Aucune limite : la première zone libre ; au bout d'une rangée, on passe à la suivante.
		local slot = 1
		while slots[slot] ~= nil do
			slot += 1
		end
		local base = EtageData.base
		local column, row = (slot - 1) % EtageData.slots, (slot - 1) // EtageData.slots
		local spacing = EtageData.slotSpacing
		local corner = Vector3.new(base.x + column * spacing, base.y, base.z + row * spacing)
		local model = EtagePiece.build(corner, slot)
		slots[slot] = guild
		room = { slot = slot, corner = corner, model = model, plan = "" }
		rooms[guild] = room
	end
	if room ~= nil and room.plan ~= plan then
		room.plan = plan
		EtagePiece.furnish(room.model, room.corner, plan)
	end
	return room
end

local function view(player: Player): any
	local sure, id, doc = membership(player.UserId)
	if not sure then
		return nil
	end
	local visit = visitOf(player)
	local root = rootOf(player)
	local offers = {}
	for guild, list in invites do
		local inviter = list[player.UserId]
		if inviter ~= nil and guild ~= id then
			local who = Players:GetPlayerByUserId(inviter)
			table.insert(offers, { guild = guild, from = if who then who.DisplayName else "?" })
		end
	end
	local result: any = {
		guild = id,
		invites = offers,
		inside = visit ~= nil,
		own = visit ~= nil and visit.guild == id,
		near = root ~= nil and atElevator(root),
		max = EtageData.maxItems,
		players = {},
	}
	if id == nil then
		return result
	end
	local _, box, plan = Etage.read(doc)
	result.rights = Etage.rights(doc, player.UserId)
	result.plan = plan
	result.box = box
	result.ecus = (doc.bank or {}).ecus or 0
	result.materials = Etage.materials(doc)
	local mine = invites[id] or {}
	for _, other in Players:GetPlayers() do
		if other ~= player then
			table.insert(result.players, {
				id = other.UserId,
				name = other.DisplayName,
				member = Etage.rank(doc, other.UserId) ~= nil,
				invited = mine[other.UserId] ~= nil,
			})
		end
	end
	return result
end

local function reply(player: Player, reason: string?): any
	local vue = view(player)
	if vue == nil then
		return { ok = false, reason = reason or "indisponible" }
	end
	return { ok = reason == nil, reason = reason, vue = vue }
end

-- Poser ou retirer : seulement à son propre étage ; tout le reste est jugé dans l'écriture du document.
local function change(player: Player, action: Etage.Action): string?
	local sure, id = membership(player.UserId)
	if not sure then
		return "indisponible"
	end
	if id == nil then
		return "pas_membre"
	end
	local visit = visitOf(player)
	if visit == nil or visit.guild ~= id then
		return "chez_toi"
	end
	local reason: string? = "dissoute"
	local written: any = nil
	local ok = store.update("g/" .. id, function(raw: any): any
		local doc, why = Etage.apply(raw, player.UserId, action, clock())
		reason, written = why, doc
		return doc
	end)
	if not ok then
		-- Écrit ou non, on ne sait pas : la relecture le dira, et un renvoi ne double rien.
		return "indisponible"
	end
	if written ~= nil then
		roomFor(id, written)
		AuditLog.record(
			"etage_" .. action.kind,
			{ userId = player.UserId, guild = id, item = action.id }
		)
	end
	return reason
end

local function enter(player: Player, wanted: string): string?
	local sure, mine, myDoc = membership(player.UserId)
	if not sure then
		return "indisponible"
	end
	local guild = if wanted == "" then mine else wanted
	if guild == nil then
		return "pas_membre"
	end
	local doc = myDoc
	if guild ~= mine then
		local ok, other = store.get("g/" .. guild)
		if not ok then
			return "indisponible"
		end
		doc = other
		if type(doc) ~= "table" or doc.dead then
			return "dissoute"
		end
		if not invited(guild, doc, player.UserId) then
			return "pas_invite"
		end
	end
	local visit = visitOf(player)
	if visit ~= nil then
		return if visit.guild == guild then nil else "impossible"
	end
	local root = rootOf(player)
	local data = DataService.get(player)
	local crime = data and data.crime
	if root == nil or data == nil or (type(crime) == "table" and crime.state == "prison") then
		return "impossible"
	end
	if fighting(player) then
		return "combat"
	end
	if not atElevator(root) then
		return "loin"
	end
	local room = roomFor(guild, doc)
	if room == nil then
		return "illisible"
	end
	local back = root.CFrame
	local tier = HouseData.tiers[EtageData.tier]
	local grid = HouseData.GRID
	local spot = room.corner + Vector3.new(tier.width * grid / 2, 4, (tier.depth - 2.5) * grid)
	local moved = move(player, CFrame.new(spot))
	if not moved or rooms[guild] ~= room then
		if moved then
			move(player, back)
		end
		closeIfEmpty(guild)
		return "impossible"
	end
	visits[player] = { guild = guild, back = back }
	return nil
end

-- Relit les étages ouverts : exclusion, dissolution, invitation retirée, meubles posés par un autre serveur.
function EtageService.sweep()
	for guild in table.clone(rooms) do
		local ok, doc = store.get("g/" .. guild)
		if not ok then
			continue
		end
		local gone = type(doc) ~= "table" or doc.dead == true
		if gone then
			invites[guild] = nil
		end
		for player, visit in table.clone(visits) do
			if visit.guild == guild then
				local welcome = not gone
					and (
						Etage.rank(doc, player.UserId) ~= nil
						or invited(guild, doc, player.UserId)
					)
				if not welcome then
					showOut(player, true)
				end
			end
		end
		if gone then
			closeRoom(guild)
		elseif rooms[guild] ~= nil then
			roomFor(guild, doc)
			closeIfEmpty(guild)
		end
	end
end

-- Une seule action à la fois par joueur : le magasin et le chargement font attendre.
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
			"etage_erreur",
			{ userId = player.UserId, error = tostring(result) },
			"warn"
		)
		return { ok = false, reason = "indisponible" }
	end
	return result
end

local function invite(player: Player, targetId: number): string?
	local sure, id, doc = membership(player.UserId)
	if not sure then
		return "indisponible"
	end
	if id == nil then
		return "pas_membre"
	end
	if not Etage.rights(doc, player.UserId).invite then
		return "rang"
	end
	local target = Players:GetPlayerByUserId(targetId)
	if target == nil or target == player or Etage.rank(doc, targetId) ~= nil then
		return "absent"
	end
	local list = invites[id] or {}
	invites[id] = list
	local already = list[targetId] ~= nil
	list[targetId] = player.UserId
	if not already then
		RemoteService.push(target :: Player, "EtageAvis", {
			kind = "invite",
			name = player.DisplayName,
		})
	end
	return nil
end

local function expel(player: Player, targetId: number): string?
	local sure, id, doc = membership(player.UserId)
	if not sure then
		return "indisponible"
	end
	if id == nil then
		return "pas_membre"
	end
	if not Etage.rights(doc, player.UserId).invite then
		return "rang"
	end
	if invites[id] ~= nil then
		invites[id][targetId] = nil
	end
	-- Un membre ne se renvoie pas d'ici : c'est l'exclusion de la guilde.
	local target = Players:GetPlayerByUserId(targetId)
	if target ~= nil and Etage.rank(doc, targetId) == nil then
		local visit = visitOf(target)
		if visit ~= nil and visit.guild == id then
			showOut(target, true)
		end
	end
	return nil
end

local function watchHurt(player: Player)
	local function watch(character: Model)
		local humanoid = character:FindFirstChildOfClass("Humanoid")
			or character:WaitForChild("Humanoid", 10)
		if humanoid == nil or (humanoid :: any).HealthChanged == nil then
			return
		end
		local health = (humanoid :: Humanoid).Health;
		(humanoid :: Humanoid).HealthChanged:Connect(function(now: number)
			if now < health then
				hurtAt[player] = clock()
			end
			health = now
		end)
	end
	player.CharacterAdded:Connect(watch)
	if player.Character ~= nil then
		task.spawn(watch, player.Character)
	end
end

local function dataStore(): Store
	local remote = game:GetService("DataStoreService")
		:GetDataStore(NomMagasin(GuildeData.storeName))
	return {
		get = function(key: string): (boolean, any)
			return pcall(function(): any
				return (remote:GetAsync(key))
			end)
		end,
		update = function(key: string, transform: (any) -> any): (boolean, any)
			return pcall(function(): any
				return (remote:UpdateAsync(key, transform))
			end)
		end,
	}
end

function EtageService.start(injected: Deps?)
	local features = ServerConfig.features :: any
	if started or features.etageGuilde ~= true or features.guildeJoueurs ~= true then
		return
	end
	started = true
	local deps: Deps = injected or {}
	store = deps.store or dataStore()
	clock = deps.now or function(): number
		return os.time()
	end
	EtagePiece.elevator(elevatorPosition())
	Players.PlayerAdded:Connect(watchHurt)
	for _, player in Players:GetPlayers() do
		watchHurt(player)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		local visit = visits[player]
		visits[player] = nil
		busy[player] = nil
		hurtAt[player] = nil
		for _, list in invites do
			list[player.UserId] = nil
		end
		if visit ~= nil then
			closeIfEmpty(visit.guild)
		end
	end)
	local function on(name: string, run: (player: Player, ...any) -> string?)
		RemoteService.on(name, function(player: Player, ...: any): any
			local args = table.pack(...)
			return alone(player, function(): string?
				return run(player, table.unpack(args, 1, args.n))
			end)
		end)
	end
	on("EtageEtat", function(_: Player): string?
		return nil
	end)
	on("EtageEntrer", enter)
	on("EtageSortir", function(player: Player): string?
		local visit = visitOf(player)
		if visit ~= nil then
			showOut(player, false)
			closeIfEmpty(visit.guild)
		end
		return nil
	end)
	on("EtagePoser", function(player: Player, id: string, x: number, z: number, rot: number)
		return change(player, { kind = "place", id = id, x = x, z = z, rot = rot })
	end)
	on("EtageRetirer", function(player: Player, id: string, x: number, z: number)
		return change(player, { kind = "remove", id = id, x = x, z = z })
	end)
	on("EtageRendre", function(player: Player, id: string)
		return change(player, { kind = "refund", id = id })
	end)
	on("EtageInviter", invite)
	on("EtageExpulser", expel)
	task.spawn(function()
		while true do
			task.wait(EtageData.sweepSeconds)
			EtageService.sweep()
		end
	end)
end

return EtageService
