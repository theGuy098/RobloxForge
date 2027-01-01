--!strict
-- Factions des villes, dites « bannières » (drapeau `factionsVilles`). Règles : logic/FactionsVilles. Plusieurs
-- serveurs écrivent : tout passe par UpdateAsync, les points sont groupés toutes les 60 s, le classement est un
-- OrderedDataStore par ville. Les faits du jeu arrivent par GameEvents (`receive`, qui n'attend jamais).
-- NON VÉRIFIÉ EN STUDIO.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClassData = require(Shared.data.ClassData)
local Data = require(Shared.data.FactionsVillesData)
local ServerConfig = require(Shared.data.ServerConfig)
local ServicesVilleData = require(Shared.data.ServicesVilleData)
local DataSchema = require(Shared.logic.DataSchema)
local Logic = require(Shared.logic.FactionsVilles)
local AntiCheatService = require(script.Parent.AntiCheatService)
local AuditLog = require(script.Parent.AuditLog)
local DataService = require(script.Parent.Parent.persistence.DataService)
local NomMagasin = require(script.Parent.Parent.persistence.NomMagasin)
local Piece = require(script.Parent.FactionsVillesPiece)
local PvpService = require(script.Parent.PvpService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)

export type Store = {
	get: (key: string) -> (boolean, any),
	update: (key: string, transform: (any) -> any) -> (boolean, any),
}
export type TopEntry = { userId: number, merit: number, name: string? }
export type Board = {
	set: (city: string, userId: number, merit: number) -> boolean,
	remove: (city: string, userId: number) -> boolean,
	top: (city: string, count: number) -> (boolean, { TopEntry }),
}
export type Deps = {
	store: Store?,
	board: Board?,
	now: (() -> number)?,
	nameOf: ((userId: number) -> string)?,
	grant: ((player: Player, ecus: number) -> ())?,
}

local INSIDE_RANGE = 80
local GRACE_SECONDS = 4
local COMBAT_SECONDS = 10

type Room = { level: number, model: any }
type Visit = { city: string, back: CFrame }
type Pending = { city: string, amount: number }

local FactionsVillesService = {}

local started = false
local store: Store
local board: Board
local clock: () -> number
local nameOf: (number) -> string
local grant: (Player, number) -> ()

-- Bannière connue d'un joueur présent (false : aucune). Évite d'écrire pour qui n'en a pas.
local known: { [number]: string | boolean } = {}
local pending: { [number]: Pending } = {}
-- Puissance accordée aux membres, pas encore écrite dans la ville.
local owed: { [string]: number } = {}
local docs: { [string]: { at: number, doc: any } } = {}
local tops: { [string]: { at: number, list: any } } = {}
local rooms: { [string]: Room } = {}
local visits: { [Player]: Visit } = {}
local busy: { [Player]: boolean } = {}
local hurtAt: { [Player]: number } = {}

local function cityKey(city: string): string
	return "f/" .. city
end

local function memberKey(userId: number): string
	return "m/" .. userId
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root == nil or (humanoid ~= nil and humanoid.Health <= 0) then
		return nil
	end
	return root :: BasePart
end

function FactionsVillesService.doorOf(city: string): Vector3
	local at = (ServicesVilleData.villes :: any)[city].coffre
	local offset = Data.doorOffset
	return Vector3.new(at[1] + offset.x, at[2] + offset.y, at[3] + offset.z)
end

local function cornerOf(city: string): Vector3
	local index = table.find(Data.order, city) :: number
	local base = Data.base
	return Vector3.new(base.x + (index - 1) * Data.spacing, base.y, base.z)
end

-- La visite en cours, oubliée si le joueur n'est plus dans la pièce.
local function visitOf(player: Player): Visit?
	local visit = visits[player]
	if visit == nil then
		return nil
	end
	local root = rootOf(player)
	local half = Data.roomSize / 2
	local center = cornerOf(visit.city) + Vector3.new(half, 0, half)
	if root == nil or (root.Position - center).Magnitude > INSIDE_RANGE then
		visits[player] = nil
		return nil
	end
	return visit
end

-- La ville dont le joueur est à la porte, ou dans l'étage.
local function hereOf(player: Player): string?
	local visit = visitOf(player)
	if visit ~= nil then
		return visit.city
	end
	local root = rootOf(player)
	if root == nil then
		return nil
	end
	for _, city in Data.order do
		local gap = root.Position - FactionsVillesService.doorOf(city)
		if gap.Magnitude <= Data.doorRange then
			return city
		end
	end
	return nil
end

-- Document d'une ville, gardé une minute : la liste des villes en demande onze.
local function cityDoc(city: string, fresh: boolean?): (boolean, any)
	local cached = docs[city]
	if not fresh and cached ~= nil and clock() - cached.at < Data.cacheSeconds then
		return true, cached.doc
	end
	local ok, doc = store.get(cityKey(city))
	if not ok then
		return cached ~= nil, cached and cached.doc
	end
	docs[city] = { at = clock(), doc = doc }
	return true, doc
end

local function topOf(city: string): { TopEntry }
	local cached = tops[city]
	if cached ~= nil and clock() - cached.at < Data.cacheSeconds then
		return cached.list
	end
	local ok, list = board.top(city, Data.topSearched)
	if not ok then
		return if cached ~= nil then cached.list else {}
	end
	tops[city] = { at = clock(), list = list }
	return list
end

local function memberDoc(userId: number): (boolean, any)
	local ok, doc = store.get(memberKey(userId))
	if ok then
		local city = type(doc) == "table" and doc.city
		known[userId] = city or false
	end
	return ok, doc
end

-- Ajoute actes et dons au membre (plafonds du jour), puis met le classement à jour.
local function credit(userId: number, city: string, acts: number, gifts: number): boolean
	local power, merit, changed = 0, 0, false
	local ok = store.update(memberKey(userId), function(raw: any): any
		local doc, granted, total = Logic.credit(raw, city, acts, gifts, clock())
		power, merit, changed = granted, total, doc ~= nil
		return doc
	end)
	if not ok then
		return false
	end
	if changed then
		board.set(city, userId, merit)
		if power > 0 then
			owed[city] = (owed[city] or 0) + power
		end
	end
	return true
end

local function flushCities()
	for city, amount in table.clone(owed) do
		owed[city] = nil
		local written: any = nil
		local ok = store.update(cityKey(city), function(raw: any): any
			written = Logic.addPower(raw, amount)
			return written
		end)
		if ok then
			docs[city] = { at = clock(), doc = written }
		else
			owed[city] = (owed[city] or 0) + amount
		end
	end
end

local function flushPlayer(userId: number)
	local entry = pending[userId]
	if entry == nil then
		return
	end
	pending[userId] = nil
	if not credit(userId, entry.city, entry.amount, 0) then
		local newer = pending[userId]
		if newer == nil then
			pending[userId] = entry
		elseif newer.city == entry.city then
			newer.amount += entry.amount
		end
	end
end

function FactionsVillesService.flushAll()
	for userId in table.clone(pending) do
		flushPlayer(userId)
	end
	flushCities()
end

-- Appelé par GameEvents avec un fait de jeu brut.
function FactionsVillesService.receive(player: Player, eventName: string, payload: any)
	if not started then
		return
	end
	local city = known[player.UserId]
	local amount = Logic.points(eventName, payload)
	if type(city) ~= "string" or amount <= 0 then
		return
	end
	local entry = pending[player.UserId]
	if entry == nil or entry.city ~= city then
		entry = { city = city, amount = 0 }
		pending[player.UserId] = entry
	end
	local current = entry :: Pending
	-- Au-delà du plafond du jour, inutile d'accumuler.
	current.amount = math.min(Data.powerPerDay, current.amount + amount)
end

------------------------------------------------------------------------------------------ Dons

-- Envoie le don en attente et range la réponse. Faux : sans réponse, il reste en attente.
local function send(player: Player, data: any): (boolean, string?)
	local op = Logic.pending(data)
	if op == nil then
		return true, nil
	end
	local outcome: Logic.Outcome? = nil
	local written: any = nil
	local ok = store.update(cityKey(op.city), function(raw: any): any
		local doc, result = Logic.applyGift(raw, op, player.UserId)
		outcome, written = result, doc
		return doc
	end)
	if not ok or outcome == nil or DataService.get(player) ~= data then
		return false, "en_attente"
	end
	local result = outcome :: Logic.Outcome
	if not Logic.settle(data, result, DataSchema.HOME_TOWN, ClassData.maxBooksPerPlayer) then
		return false, "sac_plein"
	end
	if written ~= nil then
		docs[op.city] = { at = clock(), doc = written }
	end
	if result.ok then
		credit(player.UserId, op.city, 0, Logic.giftMerit(op))
		tops[op.city] = nil
	end
	AuditLog.record("banniere_don", {
		userId = player.UserId,
		city = op.city,
		op = op.id,
		ok = result.ok,
		ecus = op.ecus,
		item = op.itemKey,
		quantity = op.quantity,
	})
	return result.ok, result.reason
end

local function replay(player: Player)
	local data: any = DataService.get(player)
	-- Rien ne part d'un profil pas encore écrit.
	if data == nil or Logic.pending(data) == nil or not DataService.flush(player) then
		return
	end
	if DataService.get(player) == data then
		send(player, data)
	end
end

local function donate(player: Player, key: string, quantity: number): string?
	local data: any = DataService.get(player)
	if data == nil then
		return "indisponible"
	end
	replay(player)
	local sure, doc = memberDoc(player.UserId)
	if not sure then
		return "indisponible"
	end
	local city = type(doc) == "table" and doc.city
	if not city then
		return "pas_membre"
	end
	if hereOf(player) ~= city then
		return "loin"
	end
	local op, refusal = Logic.begin(data, player.UserId, city, key, quantity, clock())
	if op == nil then
		return refusal
	end
	-- Rien ne part tant que l'intention n'est pas écrite dans le profil.
	if not DataService.flush(player) then
		if DataService.get(player) == data then
			Logic.undo(data, DataSchema.HOME_TOWN, ClassData.maxBooksPerPlayer)
		end
		return "sauvegarde"
	end
	if DataService.get(player) ~= data then
		return "indisponible"
	end
	local ok, reason = send(player, data)
	return if ok then nil else reason
end

------------------------------------------------------------------------------------------ Adhésion, solde, étage

local function move(player: Player, target: CFrame): boolean
	pcall(function()
		player:RequestStreamAroundAsync(target.Position, 64)
	end)
	local character = player.Character
	local root = rootOf(player)
	if Players:GetPlayerByUserId(player.UserId) ~= player or character == nil or root == nil then
		return false
	end
	AntiCheatService.grantGrace(player, GRACE_SECONDS)
	character:PivotTo(target)
	root.AssemblyLinearVelocity = Vector3.zero
	return true
end

local function showOut(player: Player)
	local visit = visits[player]
	visits[player] = nil
	if visit ~= nil then
		move(player, visit.back)
	end
end

local function closeIfEmpty(city: string)
	for player in table.clone(visits) do
		local visit = visitOf(player)
		if visit ~= nil and visit.city == city then
			return
		end
	end
	local room = rooms[city]
	if room ~= nil then
		room.model:Destroy()
		rooms[city] = nil
	end
end

local function roomFor(city: string, level: number): Room
	local room = rooms[city]
	if room == nil or room.level ~= level then
		if room ~= nil then
			room.model:Destroy()
		end
		room = { level = level, model = Piece.build(city, cornerOf(city), level) }
		rooms[city] = room
	end
	return room :: Room
end

-- Ferme les étages vides (mort, départ). Un niveau gagné se voit à la montée suivante dans une pièce neuve.
function FactionsVillesService.sweep()
	for city in table.clone(rooms) do
		closeIfEmpty(city)
	end
end

local function join(player: Player, city: string): string?
	if hereOf(player) ~= city then
		return "loin"
	end
	local reason: string? = nil
	local ok = store.update(memberKey(player.UserId), function(raw: any): any
		local doc, why = Logic.join(raw, city, clock())
		reason = why
		return doc
	end)
	if not ok then
		return "indisponible"
	end
	if reason == nil then
		known[player.UserId] = city
		pending[player.UserId] = nil
		AuditLog.record("banniere_rejointe", { userId = player.UserId, city = city })
	end
	return reason
end

local function leave(player: Player): string?
	local old: any = nil
	local reason: string? = nil
	local ok = store.update(memberKey(player.UserId), function(raw: any): any
		old = type(raw) == "table" and raw.city
		local doc, why = Logic.leave(raw, clock())
		reason = why
		return doc
	end)
	if not ok then
		return "indisponible"
	end
	if reason == nil then
		known[player.UserId] = false
		pending[player.UserId] = nil
		showOut(player)
		if old then
			board.remove(old, player.UserId)
			tops[old] = nil
		end
	end
	return reason
end

local function claim(player: Player): string?
	local sure, doc = memberDoc(player.UserId)
	if not sure or DataService.get(player) == nil then
		return "indisponible"
	end
	local city = type(doc) == "table" and doc.city
	if not city then
		return "pas_membre"
	end
	if hereOf(player) ~= city then
		return "loin"
	end
	local read, shared = cityDoc(city)
	if not read then
		return "indisponible"
	end
	local amount, reason = 0, nil :: string?
	local ok = store.update(memberKey(player.UserId), function(raw: any): any
		local written, ecus, why = Logic.claim(raw, city, Logic.level(shared), clock())
		amount, reason = ecus, why
		return written
	end)
	if not ok then
		-- Marqué ou non, on ne sait pas : rien n'est versé, jamais deux fois.
		return "indisponible"
	end
	if reason == nil and amount > 0 then
		grant(player, amount)
	end
	return reason
end

local function fighting(player: Player): boolean
	local character = player.Character
	if character ~= nil and character:GetAttribute("Sheathed") == false then
		return true
	end
	local at = hurtAt[player]
	return (at ~= nil and clock() - at < COMBAT_SECONDS) or PvpService.inCombat(player)
end

local function enter(player: Player): string?
	if visitOf(player) ~= nil then
		return nil
	end
	local sure, doc = memberDoc(player.UserId)
	if not sure then
		return "indisponible"
	end
	local city = type(doc) == "table" and doc.city
	if not city then
		return "pas_membre"
	end
	local data: any = DataService.get(player)
	local crime = data and data.crime
	if data == nil or (type(crime) == "table" and crime.state == "prison") then
		return "impossible"
	end
	if fighting(player) then
		return "combat"
	end
	if hereOf(player) ~= city then
		return "loin"
	end
	-- À la montée, le niveau est relu : un autre serveur a pu le faire gagner.
	local read, shared = cityDoc(city, true)
	if not read then
		return "indisponible"
	end
	local root = rootOf(player)
	if root == nil then
		return "impossible"
	end
	local back = root.CFrame
	roomFor(city, Logic.level(shared))
	local spot = cornerOf(city) + Vector3.new(Data.roomSize / 2, 4, Data.roomSize - 10)
	if not move(player, CFrame.new(spot)) then
		closeIfEmpty(city)
		return "impossible"
	end
	visits[player] = { city = city, back = back }
	return nil
end

------------------------------------------------------------------------------------------ Vue

local function view(player: Player): any
	local sure, raw = memberDoc(player.UserId)
	if not sure then
		return nil
	end
	local now = clock()
	local me = Logic.member(raw, now)
	local cities = {}
	for _, city in Data.order do
		local ok, doc = cityDoc(city)
		table.insert(cities, { id = city, level = if ok then Logic.level(doc) else 1 })
	end
	local data: any = DataService.get(player)
	local result: any = {
		city = me.city,
		here = hereOf(player),
		inside = visitOf(player) ~= nil,
		wait = math.ceil(Logic.wait(raw, now) / 86400),
		cities = cities,
		ecus = data and data.ecus or 0,
		materials = data and table.clone(data.materials or {}) or {},
		pendingGift = data ~= nil and Logic.pending(data) ~= nil,
	}
	local city = me.city
	if city == nil then
		return result
	end
	local _, doc = cityDoc(city)
	local level = Logic.level(doc)
	local list = topOf(city)
	local place: number? = nil
	local top = {}
	for index, entry in list do
		if entry.userId == player.UserId then
			place = index
		end
		if index <= Data.topShown then
			if entry.name == nil then
				entry.name = nameOf(entry.userId)
			end
			table.insert(top, {
				name = entry.name,
				merit = entry.merit,
				rank = Logic.rank(entry.merit, index),
				me = entry.userId == player.UserId,
			})
		end
	end
	local merit = me.merit[city] or 0
	local seats = Data.ranks[#Data.ranks].seats or 1
	result.own = {
		level = level,
		wealth = Logic.wealth(doc),
		power = type(doc) == "table" and doc.power or 0,
		merit = merit,
		rank = Logic.rank(merit, place),
		place = place,
		-- Mérite du dernier siège du conseil : ce qu'il faut dépasser.
		seat = list[seats] and list[seats].merit or 0,
		top = top,
		claimed = me.claimed == me.day,
		stipend = Data.levels[level].stipend,
		today = me.power,
	}
	return result
end

local function reply(player: Player, reason: string?): any
	local vue = view(player)
	if vue == nil then
		return { ok = false, reason = reason or "indisponible" }
	end
	return { ok = reason == nil, reason = reason, vue = vue }
end

-- Une seule action à la fois par joueur : le magasin et la sauvegarde font attendre.
local function alone(player: Player, run: () -> string?): any
	if busy[player] then
		return { ok = false, reason = "occupe" }
	end
	busy[player] = true
	local ok, result = pcall(function(): any
		return reply(player, run())
	end)
	busy[player] = nil
	if not ok then
		AuditLog.record(
			"banniere_erreur",
			{ userId = player.UserId, error = tostring(result) },
			"warn"
		)
		return { ok = false, reason = "indisponible" }
	end
	return result
end

-- Lit la bannière d'un joueur qui arrive et renvoie son don resté sans réponse.
function FactionsVillesService.welcome(player: Player)
	memberDoc(player.UserId)
	if not busy[player] then
		busy[player] = true
		pcall(replay, player)
		busy[player] = nil
	end
end

local function watch(player: Player)
	local function watchCharacter(character: Model)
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
	player.CharacterAdded:Connect(watchCharacter)
	if player.Character ~= nil then
		task.spawn(watchCharacter, player.Character)
	end
	task.spawn(function()
		local waited = 0
		while DataService.get(player) == nil and waited < 30 do
			waited += task.wait(1)
		end
		FactionsVillesService.welcome(player)
	end)
end

local function dataStore(): Store
	local remote = game:GetService("DataStoreService"):GetDataStore(NomMagasin(Data.storeName))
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

local function orderedBoard(): Board
	local service = game:GetService("DataStoreService")
	local function of(city: string): OrderedDataStore
		return service:GetOrderedDataStore(NomMagasin(Data.boardName), city)
	end
	return {
		set = function(city: string, userId: number, merit: number): boolean
			return (pcall(function()
				of(city):SetAsync(tostring(userId), merit)
			end))
		end,
		remove = function(city: string, userId: number): boolean
			return (pcall(function()
				of(city):RemoveAsync(tostring(userId))
			end))
		end,
		top = function(city: string, count: number): (boolean, { TopEntry })
			local list: { TopEntry } = {}
			local ok = pcall(function()
				for _, entry in of(city):GetSortedAsync(false, count):GetCurrentPage() do
					table.insert(
						list,
						{ userId = tonumber(entry.key) or 0, merit = entry.value :: number }
					)
				end
			end)
			return ok, list
		end,
	}
end

function FactionsVillesService.start(injected: Deps?)
	if started or (ServerConfig.features :: any).factionsVilles ~= true then
		return
	end
	started = true
	local deps: Deps = injected or {}
	store = deps.store or dataStore()
	board = deps.board or orderedBoard()
	clock = deps.now or function(): number
		return os.time()
	end
	nameOf = deps.nameOf
		or function(userId: number): string
			local ok, name = pcall(function(): string
				return Players:GetNameFromUserIdAsync(userId)
			end)
			return if ok then name else "?"
		end
	grant = deps.grant
		or function(player: Player, ecus: number)
			local ProgressionService = require(script.Parent.ProgressionService) :: any
			ProgressionService.grant(player, 0, ecus)
		end
	for _, city in Data.order do
		Piece.door(city, FactionsVillesService.doorOf(city))
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		local visit = visits[player]
		visits[player] = nil
		busy[player] = nil
		hurtAt[player] = nil
		flushPlayer(player.UserId)
		known[player.UserId] = nil
		if visit ~= nil then
			closeIfEmpty(visit.city)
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
	on("BanniereEtat", function(player: Player): string?
		flushPlayer(player.UserId)
		flushCities()
		return nil
	end)
	on("BanniereRejoindre", join)
	on("BanniereQuitter", leave)
	on("BanniereDonner", donate)
	on("BanniereSolde", claim)
	on("BanniereEntrer", enter)
	on("BanniereSortir", function(player: Player): string?
		local visit = visitOf(player)
		if visit ~= nil then
			showOut(player)
			closeIfEmpty(visit.city)
		end
		return nil
	end)
	game:BindToClose(FactionsVillesService.flushAll)
	task.spawn(function()
		while true do
			task.wait(Data.flushSeconds)
			FactionsVillesService.flushAll()
			FactionsVillesService.sweep()
		end
	end)
end

return FactionsVillesService
