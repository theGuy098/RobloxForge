--!strict
-- Boutiques louées côté serveur (PD §16.4, module ShopRentalService). Les règles, l'envoi et les pannes sont dans
-- shared/logic/BoutiqueLouee ; ce service fournit le DataStore, la position, le filtre des noms et le profil.
-- Drapeau `boutiquesLouees`, éteint : `start` ne fait rien.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BoutiquesData = require(Shared.data.BoutiquesData)
local ClassData = require(Shared.data.ClassData)
local MarketData = require(Shared.data.MarketData)
local ProgressionData = require(Shared.data.ProgressionData)
local ServerConfig = require(Shared.data.ServerConfig)
local ServicesVilleData = require(Shared.data.ServicesVilleData)
local Textes = require(Shared.data.textes.Boutiques)
local BoutiqueLouee = require(Shared.logic.BoutiqueLouee)
local MarketLedger = require(Shared.logic.MarketLedger)
local Stats = require(Shared.logic.Stats)
local StatsAuto = require(Shared.logic.StatsAuto)
local Transport = require(Shared.logic.Transport)
local AuditLog = require(script.Parent.AuditLog)
local ClassService = require(script.Parent.ClassService)
local CraftingService = require(script.Parent.CraftingService)
local DataService = require(script.Parent.Parent.persistence.DataService)
local ForgeService = require(script.Parent.ForgeService)
local ProgressionService = require(script.Parent.ProgressionService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)
local ServicesVilleService = require(script.Parent.ServicesVilleService)
local TradeGel = require(script.Parent.TradeGel)
-- Drapeau `courrier` : les ventes faites à l'étal sont notées dans le document de la ville (lecture ailleurs).
local Courrier = require(Shared.logic.Courrier)
local NomMagasin = require(script.Parent.Parent.persistence.NomMagasin)
local CourrierService = if (ServerConfig.features :: any).courrier == true
	then require(script.Parent.CourrierService)
	else nil

-- Une ville lue il y a moins de ce délai (s) est montrée telle quelle.
local VIEW_SECONDS = 10
-- Période de reprise : opérations en attente et argent des ventes, joueur connecté.
local SWEEP_SECONDS = 300

local transport = Transport.new(MarketData)
local stats =
	Stats.new(ProgressionData.stats, ProgressionData.advancements, ProgressionData.economy)

local busy: { [Player]: boolean } = {}
local cache: { [string]: { at: number, doc: any } } = {}
local store: any = nil
local started = false

local BoutiqueLoueeService = {}

local function dataStore(): any
	if store == nil then
		store = DataStoreService:GetDataStore(NomMagasin(BoutiquesData.store))
	end
	return store
end

local function portOf(player: Player): BoutiqueLouee.Port
	return {
		data = function(): any
			return DataService.get(player)
		end,
		now = os.time,
		gel = function(request: any)
			request.frozenEcus = TradeGel.frozenEcus(player)
			if request.kind == "stock" then
				request.frozenQuantity = TradeGel.frozenQuantity(player, request.itemKey)
			end
		end,
		flush = function()
			return DataService.flush(player)
		end,
		update = function(town, transform)
			local me = tostring(player.UserId)
			if CourrierService ~= nil then
				transform = Courrier.envelopper(transform, function(before: any, after: any)
					return Courrier.ventesEtal(before, after, me, town, os.time())
				end, os.time)
			end
			local ok, result = pcall(function()
				return (dataStore():UpdateAsync(town, transform))
			end)
			if ok then
				cache[town] = { at = os.clock(), doc = result }
				if CourrierService ~= nil and result ~= nil and result.courrier ~= nil then
					CourrierService.relever(player, "etal:" .. town, result.courrier[me])
				end
			else
				AuditLog.record(
					"boutique_store_failed",
					{ town = town, error = tostring(result) },
					"warn"
				)
			end
			return ok
		end,
	}
end

-- Document de la ville, en lecture : les loyers échus sont appliqués à une copie pour l'affichage.
local function read(town: string): any
	local entry = cache[town]
	if entry == nil or os.clock() - entry.at > VIEW_SECONDS then
		local ok, raw = pcall(function()
			return (dataStore():GetAsync(town))
		end)
		if not ok then
			return nil
		end
		entry = { at = os.clock(), doc = raw }
		cache[town] = entry
	end
	local doc = BoutiqueLouee.open((entry :: any).doc)
	BoutiqueLouee.expire(doc, os.time())
	return doc
end

-- Ville dont le comptoir des étals est à portée, d'après la position côté serveur.
local function townOf(player: Player): string?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid == nil or humanoid.Health <= 0 or root == nil then
		return nil
	end
	local position = (root :: BasePart).Position
	for town in BoutiquesData.villes do
		local ville = ServicesVilleData.villes[town]
		if ville ~= nil then
			local x = ville.coffre[1] + BoutiquesData.offsetX
			local z = ville.coffre[3] + BoutiquesData.offsetZ
			if (position.X - x) ^ 2 + (position.Z - z) ^ 2 <= BoutiquesData.reach ^ 2 then
				return town
			end
		end
	end
	return nil
end

local function room(data: any, itemKey: string): number
	local bonus = Transport.statBonus(
		StatsAuto.stats(data).Force,
		stats.maxPointsPerStat(data.level),
		MarketData.transport.maxStatBonus
	)
	return transport.acceptable(MarketLedger.goods(data), itemKey, data.classId, bonus)
end

local function view(player: Player, town: string): any
	local doc = read(town)
	local data = DataService.get(player)
	if doc == nil or data == nil then
		return nil
	end
	local me = tostring(player.UserId)
	local now = os.time()
	local stalls = {}
	for index, id in BoutiqueLouee.stallIds(town) do
		local stall = doc.stalls[id]
		table.insert(stalls, {
			id = id,
			index = index,
			rent = BoutiqueLouee.rent(town, id),
			taken = stall ~= nil,
			mine = stall ~= nil and stall.owner == me,
			name = stall and stall.name,
			days = stall and math.max(0, math.ceil((stall.paidUntil - now) / 86400)),
			listings = stall and stall.listings,
		})
	end
	local bag = {}
	for itemKey, count in MarketLedger.goods(data, true) do
		table.insert(
			bag,
			{ itemKey = itemKey, count = count, detail = MarketLedger.detail(data, itemKey) }
		)
	end
	table.sort(bag, function(a, b)
		return a.itemKey < b.itemKey
	end)
	local depot = {}
	local held = BoutiqueLouee.state(data).depot[town]
	if held ~= nil then
		for itemKey, count in held.goods do
			table.insert(depot, {
				itemKey = itemKey,
				count = count,
				detail = held.details[itemKey],
				acceptable = math.min(count, room(data, itemKey)),
			})
		end
	end
	table.sort(depot, function(a, b)
		return a.itemKey < b.itemKey
	end)
	return {
		town = town,
		ecus = data.ecus,
		slots = BoutiquesData.slots,
		tax = math.floor(BoutiquesData.saleTax * 100 + 0.5),
		stalls = stalls,
		bag = bag,
		depot = depot,
	}
end

-- L'inventaire ou les écus ont changé : les autres pages doivent le voir.
local function pushInventory(player: Player)
	if DataService.get(player) ~= nil then
		ProgressionService.pushInitial(player)
		ForgeService.pushInitial(player)
		CraftingService.pushInitial(player)
		ClassService.pushInitial(player)
	end
end

-- Une seule opération à la fois par joueur : les appels suspendent.
local function exclusive(player: Player, action: () -> any): any
	if busy[player] then
		return { ok = false, reason = "busy" }
	end
	busy[player] = true
	local ok, result = pcall(action)
	busy[player] = nil
	if not ok then
		AuditLog.record(
			"boutique_failed",
			{ userId = player.UserId, error = tostring(result) },
			"warn"
		)
		return { ok = false, reason = "generic" }
	end
	return result
end

local function filtered(player: Player, text: string): string?
	local ok, result = pcall(function()
		return TextService:FilterStringAsync(text, player.UserId)
			:GetNonChatStringForBroadcastAsync()
	end)
	return if ok then result else nil
end

local function act(player: Player, request: any): any
	return exclusive(player, function()
		local town = townOf(player)
		local data = DataService.get(player)
		if data == nil then
			return nil
		elseif town == nil then
			return { ok = false, reason = "not_in_city" }
		end
		request.town = town
		request.vip = data.vip.active and data.vip.expiresAt > os.time()
		if request.name ~= nil then
			request.name = filtered(player, request.name)
			if request.name == nil then
				return { ok = false, reason = "filter_unavailable", vue = view(player, town) }
			end
		end
		local ok, reason = BoutiqueLouee.execute(
			portOf(player),
			tostring(player.UserId),
			request,
			ClassData.maxBooksPerPlayer
		)
		AuditLog.record("boutique_" .. request.kind, {
			userId = player.UserId,
			city = town,
			stall = request.stall,
			item = request.itemKey,
			quantity = request.quantity,
			unitPrice = request.unitPrice,
			ok = ok,
			reason = reason,
		})
		-- Achat ou retrait : les objets passent du dépôt au sac tant que le poids le permet.
		if
			ok and (request.kind == "buy" or request.kind == "unstock" or request.kind == "close")
		then
			local fresh = DataService.get(player)
			local held = fresh and BoutiqueLouee.state(fresh).depot[town]
			if fresh ~= nil and held ~= nil then
				for itemKey, quantity in table.clone(held.goods) do
					local taken = math.min(quantity, room(fresh, itemKey))
					if taken > 0 then
						BoutiqueLouee.withdraw(
							fresh,
							town,
							itemKey,
							taken,
							taken,
							ClassData.maxBooksPerPlayer
						)
					end
				end
			end
		end
		pushInventory(player)
		return { ok = ok, reason = reason, vue = view(player, town) }
	end)
end

-- Renvoie ce qui attend et encaisse les ventes faites pendant l'absence, dans toutes les villes du joueur.
local function catchUp(player: Player)
	exclusive(player, function()
		local data = DataService.get(player)
		if data == nil then
			return nil
		end
		if (data :: any).boutiques == nil then
			return nil
		end
		local port, me = portOf(player), tostring(player.UserId)
		local before = data.ecus
		BoutiqueLouee.send(port, me, ClassData.maxBooksPerPlayer)
		for town in table.clone(BoutiqueLouee.state(data).towns) do
			local fresh = DataService.get(player)
			if fresh == nil then
				return nil
			end
			BoutiqueLouee.execute(
				port,
				me,
				{ kind = "sweep", town = town },
				ClassData.maxBooksPerPlayer
			)
		end
		local after = DataService.get(player)
		if after ~= nil and after.ecus ~= before then
			pushInventory(player)
		end
		return nil
	end)
end

local function placeCounters()
	for town in BoutiquesData.villes do
		local ville = ServicesVilleData.villes[town]
		if ville ~= nil then
			local at = ville.coffre
			local anchor = ServicesVilleService.poser(
				"ComptoirEtals",
				town,
				at[1] + BoutiquesData.offsetX,
				at[2],
				at[3] + BoutiquesData.offsetZ
			)
			local prompt = Instance.new("ProximityPrompt")
			prompt.Name = "BoutiqueOuvrir"
			prompt.ActionText = Textes.fr.boutique_ouvrir
			prompt.ObjectText = Textes.fr.boutique_objet
			prompt.MaxActivationDistance = 9
			prompt.RequiresLineOfSight = false
			prompt.Parent = anchor
		end
	end
end

local function watch(player: Player)
	task.spawn(function()
		while player.Parent == Players and DataService.get(player) == nil do
			task.wait(1)
		end
		while player.Parent == Players do
			catchUp(player)
			task.wait(SWEEP_SECONDS)
		end
	end)
end

function BoutiqueLoueeService.start()
	local features = ServerConfig.features :: any
	local profile = (ServerConfig.profiles :: any)[ServerConfig.profile]
	-- Les comptoirs sont posés sur la carte réelle seulement.
	if
		started
		or features.boutiquesLouees ~= true
		or (profile ~= nil and profile.oldWorld == true)
	then
		return
	end
	started = true
	task.spawn(placeCounters)
	if CourrierService ~= nil then
		CourrierService.inscrire(function(player: Player)
			local data: any = DataService.get(player)
			local towns: { [string]: any } = data and data.boutiques and data.boutiques.towns or {}
			for town in table.clone(towns) do
				local doc = read(town)
				local journal = doc and doc.courrier
				if journal ~= nil then
					CourrierService.relever(
						player,
						"etal:" .. town,
						journal[tostring(player.UserId)]
					)
				end
			end
		end)
	end

	RemoteService.on("BoutiqueEtat", function(player: Player): any
		local town = townOf(player)
		if town == nil then
			return { ok = false, reason = "not_in_city" }
		end
		catchUp(player)
		local vue = view(player, town)
		return { ok = vue ~= nil, reason = if vue == nil then "unavailable" else nil, vue = vue }
	end)
	RemoteService.on("BoutiqueLouer", function(player: Player, stall: string, name: string): any
		return act(player, { kind = "rent", stall = stall, name = name })
	end)
	RemoteService.on("BoutiquePayer", function(player: Player, stall: string): any
		return act(player, { kind = "pay", stall = stall })
	end)
	RemoteService.on(
		"BoutiqueDeposer",
		function(
			player: Player,
			stall: string,
			itemKey: string,
			quantity: number,
			price: number
		): any
			return act(player, {
				kind = "stock",
				stall = stall,
				itemKey = itemKey,
				quantity = quantity,
				unitPrice = price,
			})
		end
	)
	RemoteService.on(
		"BoutiqueRetirer",
		function(player: Player, stall: string, listing: string): any
			return act(player, { kind = "unstock", stall = stall, listing = listing })
		end
	)
	RemoteService.on(
		"BoutiqueAcheter",
		function(
			player: Player,
			stall: string,
			listing: string,
			quantity: number,
			price: number
		): any
			return act(player, {
				kind = "buy",
				stall = stall,
				listing = listing,
				quantity = quantity,
				unitPrice = price,
			})
		end
	)
	RemoteService.on("BoutiqueFermer", function(player: Player, stall: string): any
		return act(player, { kind = "close", stall = stall })
	end)
	RemoteService.on("BoutiqueRenommer", function(player: Player, stall: string, name: string): any
		return act(player, { kind = "rename", stall = stall, name = name })
	end)
	RemoteService.on(
		"BoutiqueReprendre",
		function(player: Player, itemKey: string, quantity: number): any
			return exclusive(player, function()
				local town = townOf(player)
				local data = DataService.get(player)
				if data == nil then
					return nil
				elseif town == nil then
					return { ok = false, reason = "not_in_city" }
				end
				local ok, reason = BoutiqueLouee.withdraw(
					data,
					town,
					itemKey,
					quantity,
					room(data, itemKey),
					ClassData.maxBooksPerPlayer
				)
				if ok then
					AuditLog.record(
						"boutique_withdraw",
						{ userId = player.UserId, city = town, item = itemKey, quantity = quantity }
					)
					pushInventory(player)
				end
				return { ok = ok, reason = reason, vue = view(player, town) }
			end)
		end
	)

	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(function(player: Player)
		busy[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
end

return BoutiqueLoueeService
