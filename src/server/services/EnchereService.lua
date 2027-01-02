--!strict
-- Hôtel des ventes côté serveur (PD §16.4). Les règles sont dans logic/Encheres ; ce service vérifie la ville,
-- sauvegarde le profil AVANT chaque écriture partagée, et reprend les opérations restées en route.
-- Un document DataStore par ville. Une panne du DataStore ne perd rien : l'engagement reste dans la boîte d'envoi du
-- profil, renvoyée plus tard. Un lot fini est réglé à la prochaine écriture du document (vendeur ou gagnant qui
-- revient, autre joueur qui mise). Drapeau : « encheres » (éteint).

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClassData = require(Shared.data.ClassData)
local CoffresData = require(Shared.data.CoffresData)
local MarketData = require(Shared.data.MarketData)
local ProgressionData = require(Shared.data.ProgressionData)
local ServerConfig = require(Shared.data.ServerConfig)
local ServicesVilleData = require(Shared.data.ServicesVilleData)
local Coffres = require(Shared.logic.Coffres)
local Encheres = require(Shared.logic.Encheres)
local MarketLedger = require(Shared.logic.MarketLedger)
local Stats = require(Shared.logic.Stats)
local StatsAuto = require(Shared.logic.StatsAuto)
local Transport = require(Shared.logic.Transport)
local AuditLog = require(script.Parent.AuditLog)
local ClassService = require(script.Parent.ClassService)
local CraftingService = require(script.Parent.CraftingService)
local DataService = require(script.Parent.Parent.persistence.DataService)
local ForgeService = require(script.Parent.ForgeService)
local PlayerService = require(script.Parent.PlayerService)
local ProgressionService = require(script.Parent.ProgressionService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)
local ServicesVilleService = require(script.Parent.ServicesVilleService)
local TradeGel = require(script.Parent.TradeGel)
-- Drapeau `courrier` : les ventes sont notées dans le document de la ville (lecture ailleurs).
local Courrier = require(Shared.logic.Courrier)
local InventoryTransfer = require(Shared.logic.InventoryTransfer)
local NomMagasin = require(script.Parent.Parent.persistence.NomMagasin)
local CourrierService = if (ServerConfig.features :: any).courrier == true
	then require(script.Parent.CourrierService)
	else nil

local STORE_NAME = "Encheres_v1"
local TAG = "EnchereVille"
local PROMPT_DZ = 9 -- à côté du coffre, du marché et des commandes
local VIEW_SECONDS = 20
local SWEEP_SECONDS = 60
local SHOWN = 60

local maxBooks = ClassData.maxBooksPerPlayer
local transport = Transport.new(MarketData)
local stats =
	Stats.new(ProgressionData.stats, ProgressionData.advancements, ProgressionData.economy)

local EnchereService = {}

local store: any = nil
local busy: { [Player]: boolean } = {}
local views: { [string]: { doc: any, at: number } } = {}

-- Magasin en mémoire : en Studio, les profils sont simulés, les contrats doivent l'être aussi.
local function memoryStore(): any
	local values: { [string]: any } = {}
	return {
		UpdateAsync = function(_, key: string, transform: (any) -> any): any
			values[key] = transform(values[key])
			return values[key]
		end,
		GetAsync = function(_, key: string): any
			return values[key]
		end,
	}
end

-- Écrit le document d'une ville. Faux si le DataStore n'a pas répondu (l'écriture a pu passer quand même).
local function update(town: string, transform: (any) -> any): boolean
	local ok, result = pcall(function()
		return store:UpdateAsync(town, transform)
	end)
	if ok and result ~= nil then
		views[town] = { doc = Encheres.open(result), at = os.clock() }
		return true
	end
	AuditLog.record("auction_store_failed", { town = town, error = tostring(result) }, "warn")
	return false
end

-- Document d'une ville pour affichage, relu au plus toutes les VIEW_SECONDS. Nil si rien n'a jamais pu être lu.
local function read(town: string, fresh: boolean?): any
	local view = views[town]
	if view ~= nil and not fresh and os.clock() - view.at < VIEW_SECONDS then
		return view.doc
	end
	local ok, raw = pcall(function()
		return store:GetAsync(town)
	end)
	if not ok then
		return view and view.doc
	end
	local doc = Encheres.open(raw)
	views[town] = { doc = doc, at = os.clock() }
	return doc
end

local function idOf(player: Player): string
	return tostring(player.UserId)
end

local function mail(player: Player, town: string, doc: any)
	if CourrierService ~= nil and doc ~= nil and doc.courrier ~= nil then
		CourrierService.relever(player, "encheres:" .. town, doc.courrier[idOf(player)])
	end
end

local function townOf(player: Player): string?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid == nil or humanoid.Health <= 0 or root == nil then
		return nil
	end
	local position = (root :: BasePart).Position
	return Coffres.townAt(CoffresData.towns, position.X, position.Z)
end

local function roomFor(data: any, itemKey: string): number
	local bonus = Transport.statBonus(
		StatsAuto.stats(data).Force,
		stats.maxPointsPerStat(data.level),
		MarketData.transport.maxStatBonus
	)
	return transport.acceptable(MarketLedger.goods(data), itemKey, data.classId, bonus)
end

local function frozenOf(player: Player): Encheres.Frozen
	return {
		ecus = TradeGel.frozenEcus(player),
		quantity = function(itemKey: string): number
			return TradeGel.frozenQuantity(player, itemKey)
		end,
	}
end

-- Ce que le joueur peut mettre en vente : matériaux, consommables, objets et livres libres.
local function sellable(player: Player, data: any): { { [string]: any } }
	local out = {}
	local function add(key: string, detail: any)
		local count = MarketLedger.count(data, key) - TradeGel.frozenQuantity(player, key)
		if count > 0 and InventoryTransfer.refusal(data, key, 1) == nil and #out < SHOWN * 4 then
			table.insert(out, { itemKey = key, count = math.min(count, 999), detail = detail })
		end
	end
	for id in data.materials do
		add("material:" .. id, nil)
	end
	for id in data.consumables do
		add("consumable:" .. id, nil)
	end
	for uid, item in data.items do
		add("item:" .. uid, item)
	end
	for uid, book in data.books do
		add("book:" .. uid, book)
	end
	table.sort(out, function(a: any, b: any): boolean
		return a.itemKey < b.itemKey
	end)
	return out
end

local function snapshot(player: Player, data: any): { [string]: any }
	local town = townOf(player)
	if town == nil then
		return { inTown = false }
	end
	local doc = read(town)
	if doc == nil then
		return { inTown = true, town = town, offline = true, ecus = data.ecus }
	end
	local now = os.time()
	local me = idOf(player)
	local lots = {}
	local all = Encheres.list(doc, now)
	-- Les miens et ceux où je mène d'abord : ils restent visibles même dans une salle pleine.
	for _, mine in { true, false } do
		for _, lot in all do
			if (lot.owner == me or lot.bidder == me) == mine and #lots < SHOWN then
				table.insert(lots, {
					id = lot.id,
					itemKey = lot.itemKey,
					quantity = lot.quantity,
					detail = lot.detail,
					price = if lot.bidder == nil then lot.start else lot.bid,
					hasBid = lot.bidder ~= nil,
					minimum = Encheres.minimum(lot),
					expiresIn = lot.expiresAt - now,
					mine = lot.owner == me,
					leading = lot.bidder == me,
				})
			end
		end
	end
	local depot = {}
	local held = Encheres.state(data).depot[town]
	if held ~= nil then
		for itemKey, count in held.goods do
			table.insert(depot, {
				itemKey = itemKey,
				count = count,
				detail = held.details[itemKey],
				-- 999 au plus par envoi : la borne du remote EnchereRetirer.
				room = math.min(count, 999, roomFor(data, itemKey)),
			})
		end
	end
	table.sort(depot, function(a: any, b: any): boolean
		return a.itemKey < b.itemKey
	end)
	return {
		inTown = true,
		town = town,
		ecus = data.ecus,
		vip = data.vip.active and data.vip.expiresAt > now,
		lots = lots,
		goods = sellable(player, data),
		depot = depot,
		pending = #Encheres.pending(data),
	}
end

local function refreshPages(player: Player)
	ProgressionService.pushInitial(player)
	ForgeService.pushInitial(player)
	CraftingService.pushInitial(player)
	ClassService.pushInitial(player)
end

-- Une fois le profil sauvegardé sans ces opérations, leur résultat peut quitter le document.
local function confirmLater(player: Player, data: any, town: string)
	task.spawn(function()
		local floor = Encheres.floor(data)
		if DataService.get(player) == data and DataService.flush(player) then
			update(town, function(raw: any): any
				return Encheres.confirm(raw, idOf(player), floor, os.time())
			end)
		end
	end)
end

-- Envoie une opération déjà sauvegardée. Sans réponse, elle reste dans le profil et repartira telle quelle.
local function send(player: Player, data: any, op: Encheres.Op): (boolean, string?, any)
	local outcome: Encheres.Outcome? = nil
	local transform = function(raw: any): any
		local doc, result = Encheres.apply(raw, op, os.time())
		outcome = result
		return doc
	end
	if CourrierService ~= nil then
		transform = Courrier.envelopper(transform, function(before: any, after: any)
			return Courrier.encheresFinies(before, after, op.town)
		end, os.time)
	end
	local sent = update(op.town, transform)
	if sent then
		mail(player, op.town, views[op.town].doc)
	end
	local result = outcome
	if not sent or result == nil or DataService.get(player) ~= data then
		return false, "pending", nil
	end
	if Encheres.settle(data, op.id, result, maxBooks) then
		AuditLog.record("auction_" .. op.kind, {
			userId = player.UserId,
			town = op.town,
			op = op.id,
			ok = result.ok,
			reason = result.reason,
			fee = result.fee,
			paid = result.claim.ecus,
		})
		refreshPages(player)
		confirmLater(player, data, op.town)
	end
	return result.ok, result.reason, result
end

-- Engage, sauvegarde, puis envoie. Une sauvegarde non confirmée défait tout : rien n'est parti.
local function commit(player: Player, data: any, request: Encheres.Request): (boolean, string?, any)
	local op, refusal = Encheres.begin(data, idOf(player), request, frozenOf(player), os.time())
	if op == nil then
		return false, refusal, nil
	end
	local saved = DataService.flush(player)
	if DataService.get(player) ~= data then
		return false, "pending", nil
	end
	if not saved then
		Encheres.undo(data, op.id, maxBooks)
		refreshPages(player)
		return false, "save_failed", nil
	end
	return send(player, data, op)
end

-- Un seul travail à la fois par joueur : les écritures suspendent le fil.
local function locked(player: Player, work: () -> (boolean, string?)): (boolean, string?)
	busy[player] = true
	local done, ok, reason = pcall(work)
	busy[player] = nil
	if not done then
		AuditLog.record("auction_error", { userId = player.UserId, error = tostring(ok) }, "warn")
		return false, "autre"
	end
	return ok, reason
end

-- Reprend les opérations en route, puis ramasse ce que les villes doivent au joueur (même après une absence).
local function resume(player: Player)
	local data = DataService.get(player)
	if data == nil or busy[player] then
		return
	end
	local before = data.ecus
	local news = false
	locked(player, function(): (boolean, string?)
		local pending = Encheres.pending(data)
		if #pending > 0 then
			if not DataService.flush(player) or DataService.get(player) ~= data then
				return false, "pending"
			end
			for _, op in pending do
				local _, reason = send(player, data, op)
				if reason == "pending" then
					return false, reason
				end
			end
		end
		local state = (data :: any).encheres
		if state == nil then
			return true, nil
		end
		if Encheres.collectEcus(data) then
			refreshPages(player)
		end
		local towns = {}
		for town in state.towns do
			table.insert(towns, town)
		end
		for _, town in towns do
			local doc = read(town)
			if DataService.get(player) ~= data then
				return false, "pending"
			end
			if doc ~= nil and Encheres.owes(doc, idOf(player), os.time()) then
				local ok, _, outcome = commit(player, data, { kind = "collect", town = town })
				if ok and outcome ~= nil then
					news = news or outcome.claim.ecus > 0 or next(outcome.claim.goods) ~= nil
				end
			end
		end
		return true, nil
	end)
	if news and DataService.get(player) == data then
		RemoteService.push(player, "EnchereNouvelle", { ecus = math.max(0, data.ecus - before) })
	end
end

-- Une demande du joueur : profil chargé, ville affichée = ville où il se tient.
local function act(player: Player, town: string, work: (data: any) -> (boolean, string?, any)): any
	local data = DataService.get(player)
	if data == nil then
		return nil
	end
	if busy[player] then
		return { ok = false, reason = "busy", state = snapshot(player, data) }
	end
	if townOf(player) ~= town then
		return { ok = false, reason = "not_here", state = snapshot(player, data) }
	end
	local ok, reason = locked(player, function(): (boolean, string?)
		local success, why = work(data)
		return success, why
	end)
	if DataService.get(player) ~= data then
		return nil
	end
	return {
		ok = ok,
		reason = reason,
		state = snapshot(player, data),
	}
end

local function vip(data: any): boolean
	return data.vip.active and data.vip.expiresAt > os.time()
end

local function sell(
	player: Player,
	town: string,
	itemKey: string,
	quantity: number,
	price: number,
	duration: number
): any
	return act(player, town, function(data)
		return commit(player, data, {
			kind = "sell",
			town = town,
			itemKey = itemKey,
			quantity = quantity,
			price = price,
			duration = duration,
			vip = vip(data),
		})
	end)
end

local function bid(player: Player, town: string, lotId: string, amount: number): any
	return act(player, town, function(data)
		-- Refus d'avance, sur un document relu : rien n'est engagé pour une mise perdue d'avance.
		local doc = read(town, true)
		local lot = doc and doc.lots[lotId]
		if lot == nil or lot.expiresAt <= os.time() then
			return false, "gone", nil
		end
		if lot.owner == idOf(player) then
			return false, "own_lot", nil
		end
		if amount < Encheres.minimum(lot) then
			return false, "outbid", nil
		end
		return commit(player, data, { kind = "bid", town = town, lotId = lotId, price = amount })
	end)
end

local function cancel(player: Player, town: string, lotId: string): any
	return act(player, town, function(data)
		return commit(player, data, { kind = "cancel", town = town, lotId = lotId })
	end)
end

-- Du dépôt de l'hôtel des ventes vers le sac : tout est dans le même profil.
local function withdraw(player: Player, town: string, itemKey: string, quantity: number): any
	return act(player, town, function(data)
		local ok, reason =
			Encheres.withdraw(data, town, itemKey, quantity, roomFor(data, itemKey), maxBooks)
		if ok then
			AuditLog.record(
				"auction_withdraw",
				{ userId = player.UserId, town = town, item = itemKey, quantity = quantity }
			)
			refreshPages(player)
		end
		return ok, reason, nil
	end)
end

function EnchereService.start()
	if (ServerConfig.features :: any).encheres ~= true then
		return
	end
	if RunService:IsStudio() and not ServerConfig.useLiveStoreInStudio then
		store = memoryStore()
	else
		store = DataStoreService:GetDataStore(NomMagasin(STORE_NAME))
	end
	for cityId, ville in ServicesVilleData.villes do
		local at = ville.coffre
		ServicesVilleService.poser(TAG, cityId, at[1], at[2], at[3] + PROMPT_DZ)
	end
	if CourrierService ~= nil then
		CourrierService.inscrire(function(player: Player)
			local data: any = DataService.get(player)
			local state = data and data.encheres
			local towns: { [string]: any } = state and state.towns or {}
			for town in table.clone(towns) do
				mail(player, town, read(town))
			end
		end)
	end
	RemoteService.on("EncheresEtat", function(player: Player): any
		resume(player)
		local data = DataService.get(player)
		return if data ~= nil then snapshot(player, data) else nil
	end)
	RemoteService.on("EnchereVendre", sell)
	RemoteService.on("EnchereMiser", bid)
	RemoteService.on("EnchereAnnuler", cancel)
	RemoteService.on("EnchereRetirer", withdraw)
	PlayerService.onReady(function(player: Player)
		task.spawn(resume, player)
	end)
	task.spawn(function()
		while true do
			task.wait(SWEEP_SECONDS)
			for _, player in Players:GetPlayers() do
				task.spawn(resume, player)
			end
		end
	end)
end

return EnchereService
