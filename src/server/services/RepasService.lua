--!strict
-- Cuisine et repas partagé côté serveur. Le client envoie des intentions ; ici on vérifie le lieu, le sac, les
-- places et l'horloge. Les règles sont dans shared/logic (Cuisine, CuisineSession, Repas), testées avec Lune.
-- Rien ne se passe tant que `start` n'est pas appelé avec le drapeau « cuisine » allumé
-- (voir docs/reprise/branchement/recolte.md).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CraftingData = require(Shared.data.CraftingData)
local CuisineData = require(Shared.data.CuisineData)
local ProgressionData = require(Shared.data.ProgressionData)
local CuisineSession = require(Shared.logic.CuisineSession)
local Progression = require(Shared.logic.Progression)
local Cuisine = require(Shared.logic.Cuisine)
local ServerConfig = require(Shared.data.ServerConfig)
local Repas = require(Shared.logic.Repas)
local AuditLog = require(script.Parent.AuditLog)
local GameEvents = require(script.Parent.GameEvents)
local TradeGel = require(script.Parent.TradeGel)
local ProgressionService = require(script.Parent.ProgressionService)
local DataService = require(script.Parent.Parent.persistence.DataService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)

export type Place = { id: string, kind: string, position: Vector3, village: boolean }
export type Deps = {
	-- Faits de jeu (quêtes) : par défaut GameEvents.emit. `prologue` écoute « objectUsed ».
	emit: ((player: Player, name: string, payload: any) -> ())?,
	-- Expérience du personnage : par défaut ProgressionService.grant.
	grantXp: ((player: Player, xp: number) -> ())?,
	-- État bénéfique (StatusData) pour la durée donnée : à brancher sur le service d'états quand il existe.
	applyStatus: ((player: Player, statusId: string, seconds: number) -> ())?,
	-- Tables et foyers : par défaut les parties étiquetées, puis CuisineData.places.
	places: (() -> { Place })?,
}

local RepasService = {}

local STEP_INTERVAL = 0.5
-- Écart de hauteur toléré entre le joueur et un foyer ou une table (studs).
local HEIGHT_TOLERANCE = 12
-- Délai laissé au personnage pour s'asseoir avant de contrôler qu'il l'est resté (secondes).
local SIT_GRACE = 1.5
-- Un convive qui s'éloigne de plus de cette distance de son siège est levé (studs).
local SEAT_DRIFT = 10
-- Les joueurs à cette distance d'une table reçoivent son état (studs).
local TABLE_SHOW = 60
-- Dernier élément de l'ouverture des phrases : un habitant par repas, au tour de rôle.
local VILLAGER_ORDER = CuisineData.villagers.ids

local deps: Deps = {}
local started = false
local running = false
local progression = Progression.new(ProgressionData.xp)

local sessions: { [Player]: CuisineSession.Session } = {}
local tables: { [string]: Repas.Table } = {}
local seatedAt: { [Player]: string } = {}
local station: { [Player]: string } = {}
local mealCounter = 0

local function now(): number
	return os.time()
end

local function clock(): number
	return os.clock()
end

local function sessionOf(player: Player): CuisineSession.Session
	local session = sessions[player]
	if session == nil then
		session = CuisineSession.new()
		sessions[player] = session
	end
	return session
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root ~= nil and root:IsA("BasePart") then root else nil
end

local function alive(player: Player): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0
end

local function profileOf(player: Player): CuisineSession.Profile?
	local data = DataService.get(player)
	if data == nil then
		return nil
	end
	local profile: any = data
	profile.collection = profile.collection or {}
	return profile :: CuisineSession.Profile
end

-- ---------------------------------------------------------------------------------------------------------------
-- Lieux

local function listPlaces(): { Place }
	if deps.places ~= nil then
		return deps.places()
	end
	local found: { [string]: Place } = {}
	for _, kind in
		{
			{ tag = CuisineData.tableTag, name = "table", attr = "TableId" },
			{ tag = CuisineData.fireTag, name = "feu", attr = "StationId" },
		}
	do
		for _, part in CollectionService:GetTagged(kind.tag) do
			if part:IsA("BasePart") then
				local id = part:GetAttribute(kind.attr)
				local identifier = if type(id) == "string" then id else part.Name
				found[identifier] = {
					id = identifier,
					kind = kind.name,
					position = part.Position,
					village = part:GetAttribute("Village") == true,
				}
			end
		end
	end
	for _, place in CuisineData.places do
		if found[place.id] == nil then
			found[place.id] = {
				id = place.id,
				kind = place.kind,
				position = Vector3.new(place.x, place.y, place.z),
				village = place.village,
			}
		end
	end
	local list: { Place } = {}
	for _, place in found do
		table.insert(list, place)
	end
	return list
end

-- Sans partie étiquetée dans la place, pose un repère invisible à chaque lieu de CuisineData : le client y met son
-- invite (CuisineController), comme les postes du Val d'Aube.
local function postPlaces()
	local tags = { table = CuisineData.tableTag, feu = CuisineData.fireTag }
	local folder = Instance.new("Folder")
	folder.Name = "LieuxCuisine"
	folder.Parent = Workspace
	local present: { [string]: boolean } = {}
	for kind, tag in tags do
		for _, part in CollectionService:GetTagged(tag) do
			local id = part:GetAttribute(if kind == "table" then "TableId" else "StationId")
			present[if type(id) == "string" then id else part.Name] = true
		end
	end
	for _, place in CuisineData.places do
		if not present[place.id] then
			local part = Instance.new("Part")
			part.Name = place.id
			part.Size = Vector3.new(2, 1, 2)
			part.Position = Vector3.new(place.x, place.y, place.z)
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.Transparency = 1
			part:SetAttribute(if place.kind == "table" then "TableId" else "StationId", place.id)
			part:SetAttribute("Village", place.village)
			part.Parent = folder
			CollectionService:AddTag(part, tags[place.kind])
		end
	end
end

-- Lieu du genre demandé le plus proche du joueur, à portée de main.
local function nearest(player: Player, kind: string): Place?
	local root = rootOf(player)
	if root == nil then
		return nil
	end
	local reach = CuisineData.table.reach + CuisineData.table.reachTolerance
	local best: Place? = nil
	local bestDistance = math.huge
	for _, place in listPlaces() do
		if place.kind == kind then
			local delta = place.position - root.Position
			local flat = Vector3.new(delta.X, 0, delta.Z).Magnitude
			if flat <= reach and math.abs(delta.Y) <= HEIGHT_TOLERANCE and flat < bestDistance then
				best, bestDistance = place, flat
			end
		end
	end
	return best
end

local function placeById(id: string): Place?
	for _, place in listPlaces() do
		if place.id == id then
			return place
		end
	end
	return nil
end

local function tableOf(place: Place): Repas.Table
	local existing = tables[place.id]
	if existing == nil then
		existing = Repas.new(place.id, place.village)
		tables[place.id] = existing
	end
	return existing
end

-- ---------------------------------------------------------------------------------------------------------------
-- Envois au client

local function sound(player: Player, name: string, gesture: string?)
	RemoteService.push(
		player,
		"CuisineSon",
		{ name = CuisineData.sounds[name] or name, gesture = gesture }
	)
end

local function readyView(player: Player): { any }
	local list = {}
	for _, entry in CuisineSession.readyList(sessionOf(player), now()) do
		table.insert(list, { n = entry.n, dish = entry.dish })
	end
	return list
end

local function discovered(profile: CuisineSession.Profile): { string }
	local list = {}
	for _, dish in CuisineData.dishes do
		if profile.collection["plat_" .. dish.id] == true then
			table.insert(list, dish.id)
		end
	end
	return list
end

local function stateOf(player: Player): any
	local profile = profileOf(player)
	if profile == nil then
		return { ok = false }
	end
	local session = sessionOf(player)
	local feu = nearest(player, "feu")
	local buff = session.buff
	local active = if buff ~= nil and now() < buff.expiresAt then buff else nil
	local skill = profile.skills[CuisineData.activity]
	return {
		ok = true,
		discovered = discovered(profile),
		ready = readyView(player),
		skillLevel = if skill ~= nil then skill.level else 1,
		feu = if feu ~= nil then { id = feu.id, village = feu.village } else nil,
		table = if nearest(player, "table") ~= nil
			then (nearest(player, "table") :: Place).id
			else nil,
		basket = feu ~= nil
			and feu.village
			and now() - session.basketAt >= CuisineData.basketCooldown,
		cooking = if session.cooking ~= nil
			then {
				seconds = session.cooking.seconds,
				left = math.max(0, session.cooking.seconds - (now() - session.cooking.startedAt)),
				cuisson = session.cooking.selection.cuisson,
			}
			else nil,
		buff = if active ~= nil
			then { dish = active.dish, stats = active.stats, left = active.expiresAt - now() }
			else nil,
		seated = seatedAt[player],
	}
end

local function pushState(player: Player)
	RemoteService.push(player, "CuisineChanged", stateOf(player))
end

local function tableView(t: Repas.Table): any
	local dishes = {}
	for _, dish in t.dishes do
		table.insert(dishes, { id = dish.id, cook = dish.cook })
	end
	local seats = {}
	for _, seat in t.seats do
		table.insert(seats, { userId = seat.userId, index = seat.index })
	end
	return {
		id = t.id,
		phase = t.phase,
		left = if t.phase == "idle" then 0 else math.max(0, t.at - clock()),
		dishes = dishes,
		seats = seats,
		max = CuisineData.table.seats,
		village = t.village,
	}
end

local function pushTable(t: Repas.Table)
	local place = placeById(t.id)
	if place == nil then
		return
	end
	local view = tableView(t)
	for _, player in Players:GetPlayers() do
		local root = rootOf(player)
		local near = root ~= nil and (root.Position - place.position).Magnitude <= TABLE_SHOW
		if near or seatedAt[player] == t.id then
			RemoteService.push(player, "RepasTable", view)
		end
	end
end

-- ---------------------------------------------------------------------------------------------------------------
-- Sièges

local function seatCFrame(place: Place, index: number): CFrame
	local x, z = Repas.seatPosition(place.position.X, place.position.Z, index)
	local at = Vector3.new(x, place.position.Y + 3, z)
	return CFrame.lookAt(at, Vector3.new(place.position.X, at.Y, place.position.Z))
end

local function seatCharacter(player: Player, place: Place, index: number)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if character == nil or humanoid == nil then
		return
	end
	character:PivotTo(seatCFrame(place, index))
	humanoid.Sit = true
end

local function standCharacter(player: Player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid ~= nil then
		humanoid.Sit = false
	end
end

local function emit(player: Player, name: string, payload: any)
	if deps.emit ~= nil then
		deps.emit(player, name, payload)
	else
		pcall(GameEvents.emit, player, name, payload)
	end
end

local function grantXp(player: Player, xp: number)
	if xp <= 0 then
		return
	end
	if deps.grantXp ~= nil then
		deps.grantXp(player, xp)
	else
		pcall(ProgressionService.grant, player, xp, 0)
	end
end

-- Un convive quitte sa place (de lui-même, par déconnexion, ou à la fin du repas).
local function release(player: Player, keepStanding: boolean?)
	seatedAt[player] = nil
	if keepStanding ~= true then
		standCharacter(player)
	end
end

local function userOf(userId: number): Player?
	return Players:GetPlayerByUserId(userId)
end

local function villagerLine(): string
	mealCounter += 1
	local who = VILLAGER_ORDER[((mealCounter - 1) % #VILLAGER_ORDER) + 1]
	local lines = CuisineData.villagerLines[who] or 1
	local index = ((mealCounter - 1) // #VILLAGER_ORDER) % lines + 1
	return `cuisine_hab_{who}_{index}`
end

local function clearBuff(player: Player)
	for _, stat in CuisineData.effects do
		player:SetAttribute("Repas" .. stat, nil)
	end
end

-- Ce que le repas apporte tout de suite : la vie revient, et le bonus est posé sur le joueur en attributs
-- « RepasForce »... (fractions), que seul le serveur écrit. Ils sont sur le joueur, pas sur le personnage : une
-- réapparition les garde. Un nouveau repas les remplace tous (aucun cumul).
local function nourish(player: Player, buff: CuisineSession.Buff)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid ~= nil and humanoid.Health > 0 then
		humanoid.Health = humanoid.MaxHealth
	end
	clearBuff(player)
	for _, entry in Cuisine.effects(buff.stats) do
		player:SetAttribute("Repas" .. entry.stat, entry.amount)
	end
	task.delay(buff.expiresAt - buff.startedAt, function()
		local session = sessions[player]
		if session ~= nil and session.buff == buff then
			session.buff = nil
		end
		if session == nil or session.buff == nil then
			clearBuff(player)
		end
	end)
end

-- Applique ce que la table vient de décider.
local function handle(t: Repas.Table, events: { Repas.Event })
	local place = placeById(t.id)
	for _, event in events do
		if event.kind == "meal" then
			local line = if event.villagers ~= nil and #event.villagers > 0
				then villagerLine()
				else nil
			for _, userId in t.guests do
				local player = userOf(userId)
				if player ~= nil then
					sound(player, "manger", "manger")
					RemoteService.push(player, "RepasMeal", {
						stage = "start",
						line = line,
						bonus = event.bonus,
						villagers = event.villagers,
					})
				end
			end
		elseif event.kind == "served" and event.served ~= nil then
			for _, served in event.served do
				local player = userOf(served.userId)
				if player ~= nil and alive(player) then
					local buff = CuisineSession.eat(sessionOf(player), served, now())
					nourish(player, buff)
					if (ServerConfig.features :: any).fetesSaison == true then
						(require :: any)(script.Parent.FetesService).fait(player, "cuisine")
					end
					if buff.statusId ~= nil and deps.applyStatus ~= nil then
						deps.applyStatus(player, buff.statusId, buff.expiresAt - buff.startedAt)
					end
					local target = CuisineData.story.ateAt[t.id]
					if target ~= nil then
						emit(player, "objectUsed", { target = target })
					end
					AuditLog.record("repas_pris", {
						userId = player.UserId,
						table = t.id,
						dish = buff.dish,
						guests = event.bonus and event.bonus.guests,
					})
					sound(player, "fin")
					RemoteService.push(player, "RepasMeal", {
						stage = "end",
						dish = buff.dish,
						bonus = event.bonus,
						duration = buff.expiresAt - buff.startedAt,
						stats = buff.stats,
					})
					pushState(player)
				end
			end
		elseif event.kind == "stood" and event.userId ~= nil then
			local player = userOf(event.userId)
			if player ~= nil and seatedAt[player] == t.id then
				release(player)
				sound(player, "lever")
				pushState(player)
			end
		elseif event.kind == "seated" and event.userId ~= nil and place ~= nil then
			local player = userOf(event.userId)
			if player ~= nil then
				seatedAt[player] = t.id
				seatCharacter(player, place, event.index or 1)
				sound(player, "asseoir", "assis")
			end
		end
	end
	pushTable(t)
end

-- ---------------------------------------------------------------------------------------------------------------
-- Intentions du joueur

local REFUSAL = {
	missing_ingredients = "cuisine_refus_ingredients",
	skill_too_low = "cuisine_refus_niveau",
	already_cooking = "cuisine_refus_deja_cuit",
	basket_wait = "cuisine_refus_panier",
	too_early = "cuisine_refus_trop_tot",
	full = "cuisine_refus_table_pleine",
	meal_started = "cuisine_refus_repas_commence",
	table_full_of_dishes = "cuisine_refus_plats_pleine",
	already_seated = "cuisine_refus_deja_assis",
	elsewhere = "cuisine_refus_ailleurs",
	too_far = "cuisine_refus_loin",
	nothing_ready = "cuisine_refus_rien_pret",
	dead = "cuisine_refus_mort",
	ready_full = "cuisine_refus_prets_pleins",
	in_trade = "cuisine_refus_echange",
}

local function refuse(reason: string): any
	return { ok = false, reason = reason, text = REFUSAL[reason] }
end

local function begin(
	player: Player,
	base: string,
	garniture: string,
	cuisson: string,
	touche: string,
	useBasket: boolean
): any
	local profile = profileOf(player)
	if profile == nil then
		return nil
	end
	if not alive(player) or seatedAt[player] ~= nil then
		return refuse("dead")
	end
	local feu = nearest(player, "feu")
	if feu == nil then
		return refuse("too_far")
	end
	local ok, reason, seconds = CuisineSession.begin(
		sessionOf(player),
		profile,
		{ base = base, garniture = garniture, cuisson = cuisson, touche = touche },
		useBasket,
		feu.village,
		now()
	)
	if not ok then
		return refuse(reason or "invalid")
	end
	station[player] = feu.id
	sound(player, cuisson, CuisineData.cookGesture[cuisson])
	pushState(player)
	return { ok = true, seconds = seconds, gesture = CuisineData.cookGesture[cuisson] }
end

local function finish(player: Player): any
	local profile = profileOf(player)
	if profile == nil then
		return nil
	end
	local level = (profile :: any).level
	local ok, reason, finished = CuisineSession.finish(
		sessionOf(player),
		profile,
		now(),
		CraftingData,
		progression.xpPerMinute(if type(level) == "number" then level else 1),
		function(key: string): number
			return TradeGel.frozenQuantity(player, "material:" .. key)
		end
	)
	if not ok or finished == nil then
		pushState(player)
		return refuse(reason or "invalid")
	end
	grantXp(player, finished.xp)
	local target = CuisineData.story.cookedAt[station[player] or ""]
	if target ~= nil then
		emit(player, "objectUsed", { target = target })
	end
	AuditLog.record(
		"plat_cuisine",
		{ userId = player.UserId, dish = finished.ready.dish, new = finished.new, xp = finished.xp }
	)
	sound(player, if finished.new then "decouverte" else "dresser")
	pushState(player)
	return {
		ok = true,
		dish = finished.ready.dish,
		n = finished.ready.n,
		new = finished.new,
		levels = finished.levels,
	}
end

local function place(player: Player, n: number): any
	local spot = nearest(player, "table")
	if spot == nil then
		return refuse("too_far")
	end
	if not alive(player) then
		return refuse("dead")
	end
	local session = sessionOf(player)
	local entry = CuisineSession.take(session, n, now())
	if entry == nil then
		return refuse("nothing_ready")
	end
	local t = tableOf(spot)
	local result = table.clone(entry.result)
	result.region = CuisineData.region
	local ok, reason, events = Repas.place(t, player.UserId, entry.dish, result, clock())
	if not ok then
		CuisineSession.putBack(session, entry)
		return refuse(reason or "invalid")
	end
	sound(player, "poser_plat", "poser_plat")
	handle(t, events)
	pushState(player)
	return { ok = true }
end

local function sit(player: Player): any
	local spot = nearest(player, "table")
	if spot == nil then
		return refuse("too_far")
	end
	if not alive(player) then
		return refuse("dead")
	end
	local current = seatedAt[player]
	if current ~= nil then
		return refuse(if current == spot.id then "already_seated" else "elsewhere")
	end
	local t = tableOf(spot)
	local ok, reason, events = Repas.sit(t, player.UserId, clock())
	if not ok then
		return refuse(reason or "invalid")
	end
	handle(t, events)
	return { ok = true, seat = (Repas.seatOf(t, player.UserId) or { index = 0 }).index }
end

local function standUp(player: Player): any
	local id = seatedAt[player]
	local t = if id ~= nil then tables[id] else nil
	if t == nil then
		return { ok = true }
	end
	local events = Repas.leave(t, player.UserId, clock())
	-- Le joueur lui-même est déjà levé : on ne rejoue pas l'événement pour lui.
	seatedAt[player] = nil
	standCharacter(player)
	handle(t, events)
	pushState(player)
	return { ok = true }
end

local function serve(player: Player): any
	local id = seatedAt[player]
	local t = if id ~= nil then tables[id] else nil
	if t == nil then
		return refuse("too_far")
	end
	local ok, events = Repas.hurry(t, player.UserId, clock())
	if not ok then
		return refuse("meal_started")
	end
	handle(t, events)
	return { ok = true }
end

-- ---------------------------------------------------------------------------------------------------------------
-- Horloge des tables

-- Quelqu'un d'assis qui bouge, meurt ou se lève sans le dire : sa place est libérée, la table continue.
local function checkSeated(player: Player, id: string)
	local t = tables[id]
	local seat = if t ~= nil then Repas.seatOf(t, player.UserId) else nil
	if t == nil or seat == nil then
		seatedAt[player] = nil
		return
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = rootOf(player)
	local spot = placeById(id)
	local gone = humanoid == nil or humanoid.Health <= 0 or root == nil or spot == nil
	if not gone and clock() - seat.since > SIT_GRACE then
		local home = seatCFrame(spot :: Place, seat.index).Position
		gone = not (humanoid :: Humanoid).Sit
			or ((root :: BasePart).Position - home).Magnitude > SEAT_DRIFT
	end
	if gone then
		local events = Repas.leave(t, player.UserId, clock())
		release(player, true)
		handle(t, events)
	end
end

-- Effet « Regeneration » du repas : un peu de vie à chaque pas, jamais à un mort.
local function regenerate(player: Player)
	local amount = tonumber(player:GetAttribute("RepasRegeneration"))
	if amount == nil or not alive(player) then
		return
	end
	local humanoid = (player.Character :: Model):FindFirstChildOfClass("Humanoid") :: Humanoid
	local gain = humanoid.MaxHealth * amount * STEP_INTERVAL / CuisineData.regenPeriod
	humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + gain)
end

local function tick()
	for player in sessions do
		regenerate(player)
	end
	for player, id in seatedAt do
		checkSeated(player, id)
	end
	for _, t in tables do
		if t.phase ~= "idle" or #t.seats > 0 or #t.dishes > 0 then
			local events = Repas.step(t, clock())
			if #events > 0 then
				handle(t, events)
			end
		end
	end
end

function RepasService.bonusOf(player: Player): { [string]: number }
	local session = sessions[player]
	return if session ~= nil then CuisineSession.bonus(session, now()) else {}
end

-- États bénéfiques du repas en cours (pour le service d'états) : liste d'identifiants StatusData.
function RepasService.statusOf(player: Player): { string }
	local session = sessions[player]
	local buff = if session ~= nil then session.buff else nil
	if buff ~= nil and now() < buff.expiresAt and buff.statusId ~= nil then
		return { buff.statusId }
	end
	return {}
end

function RepasService.forget(player: Player)
	local id = seatedAt[player]
	local t = if id ~= nil then tables[id] else nil
	if t ~= nil then
		local events = Repas.leave(t, player.UserId, clock())
		seatedAt[player] = nil
		handle(t, events)
	end
	seatedAt[player] = nil
	sessions[player] = nil
	station[player] = nil
	clearBuff(player)
end

function RepasService.start(injected: Deps?)
	if started or (ServerConfig :: any).features.cuisine ~= true then
		return
	end
	started = true
	deps = injected or {}
	if deps.places == nil then
		postPlaces()
	end
	RemoteService.on("CuisineEtat", function(player: Player): any
		return stateOf(player)
	end)
	RemoteService.on(
		"CuisineCommencer",
		function(
			player: Player,
			base: string,
			garniture: string,
			cuisson: string,
			touche: string,
			basket: boolean
		): any
			return begin(player, base, garniture, cuisson, touche, basket)
		end
	)
	RemoteService.on("CuisineFinir", function(player: Player): any
		return finish(player)
	end)
	RemoteService.on("RepasPoser", function(player: Player, n: number): any
		return place(player, n)
	end)
	RemoteService.on("RepasAsseoir", function(player: Player): any
		return sit(player)
	end)
	RemoteService.on("RepasLever", function(player: Player): any
		return standUp(player)
	end)
	RemoteService.on("RepasServir", function(player: Player): any
		return serve(player)
	end)
	Players.PlayerRemoving:Connect(RepasService.forget)
	running = true
	task.spawn(function()
		while running do
			task.wait(STEP_INTERVAL)
			local ok, message = pcall(function(): any
				tick()
				return nil
			end)
			if not ok then
				warn("[RepasService] " .. tostring(message))
			end
		end
	end)
end

function RepasService.stop()
	running = false
end

return RepasService
