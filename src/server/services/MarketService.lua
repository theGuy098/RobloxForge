--!strict
-- Marché entre joueurs côté serveur. Les règles viennent de shared/logic (Market, Transport,
-- MarketLedger) ; ce service vérifie que le joueur est dans la ville, fournit identité, classe et
-- heure, applique le résultat au profil, fait expirer les ordres et journalise.
--
-- Persistance : les carnets sont en mémoire, propres à CE serveur. En revanche, tout ce que le marché
-- détient pour un joueur est recopié dans son profil (`data.market[ville]`) après chaque opération.
-- Quand il quitte (ou si le serveur s'arrête), ses ordres disparaissent et leur contenu se retrouve
-- dans son dépôt de la ville, sur n'importe quel serveur. Les frais d'annonce ne sont pas rendus.
--
-- Anti-duplication : aucun gestionnaire ne suspend l'exécution entre la lecture et l'écriture, et les
-- ordres d'un joueur dont la session est terminée sont retirés avant toute opération.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClassData = require(Shared.data.ClassData)
local ConsumableData = require(Shared.data.ConsumableData)
local NpcData = require(Shared.data.NpcData)
local WorldPlaces = require(Shared.logic.WorldPlaces)
local ItemStats = require(Shared.logic.ItemStats)
local Market = require(Shared.logic.Market)
local MarketData = require(Shared.data.MarketData)
local MarketLedger = require(Shared.logic.MarketLedger)
local MarketVilles = require(Shared.logic.MarketVilles)
local MaterialData = require(Shared.data.MaterialData)
local ProgressionData = require(Shared.data.ProgressionData)
local ServerConfig = require(Shared.data.ServerConfig)
local ServicesVilleData = require(Shared.data.ServicesVilleData)
local Textes = require(Shared.data.textes.Marche)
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
local SuccesEnvois = require(script.Parent.SuccesEnvois)
-- Drapeau `courrier` : un joueur présent est prévenu de ses ventes et commandes remplies.
local Courrier = require(Shared.logic.Courrier)
local CourrierService = if (ServerConfig.features :: any).courrier == true
	then require(script.Parent.CourrierService)
	else nil

local EXPIRY_PERIOD = 60

local profile = (ServerConfig.profiles :: any)[ServerConfig.profile]
local oldWorld = profile ~= nil and profile.oldWorld == true

local market = Market.new(MarketVilles.donnees(oldWorld))
local transport = Transport.new(MarketData)
local stats =
	Stats.new(ProgressionData.stats, ProgressionData.advancements, ProgressionData.economy)

-- Marchandises empilables qui existent réellement.
local catalogue: { string } = {}
local stackable: { [string]: boolean } = {}
for _, material in MaterialData.materials do
	for _, rarity in ItemStats.rarityOrder do
		table.insert(catalogue, "material:" .. ItemStats.materialKey(material.id, rarity))
	end
end
for _, consumable in ConsumableData.consumables do
	table.insert(catalogue, "consumable:" .. consumable.id)
end
for _, key in catalogue do
	stackable[key] = true
end

local books: { [string]: Market.Book } = {}
for _, cityId in MarketVilles.carnets(oldWorld) do
	books[cityId] = market.newBook(cityId)
end

-- Mode du monde : règle unique WorldPlaces.isContinent (sans World, aucune ville n'est chargée : rien à placer).
local function isContinent(): boolean
	return WorldPlaces.isContinent(workspace:FindFirstChild("World"))
end

-- Joueurs dont le dépôt sauvegardé est chargé dans les carnets.
local sessions: { [string]: Player } = {}

local MarketService = {}

local function idOf(player: Player): string
	return tostring(player.UserId)
end

-- Ville (avec marché) où se tient le personnage, d'après sa position côté serveur.
local function cityOf(player: Player): string?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid == nil or humanoid.Health <= 0 or root == nil then
		return nil
	end
	local position = (root :: BasePart).Position
	local villes = MarketVilles.villes(oldWorld, isContinent())
	return MarketVilles.villeDe(villes, books, position.X, position.Z)
end

-- Retire des carnets les joueurs dont le profil n'est plus chargé ici (session reprise ailleurs) :
-- leur profil sauvegardé contient déjà tout, personne ne doit plus échanger avec leurs ordres.
local function evictClosedSessions()
	for playerId, player in sessions do
		if DataService.get(player) == nil then
			for _, book in books do
				MarketLedger.remove(book, playerId)
			end
			sessions[playerId] = nil
			AuditLog.record("market_evicted", { userId = player.UserId }, "warn")
		end
	end
end

local function load(player: Player, data: DataService.PlayerData)
	local playerId = idOf(player)
	if sessions[playerId] == player then
		return
	end
	local saved = data.market
	for cityId, book in books do
		MarketLedger.remove(book, playerId)
		if saved ~= nil and saved[cityId] ~= nil then
			MarketLedger.restore(book, playerId, saved[cityId])
		end
	end
	sessions[playerId] = player
end

-- Recopie dans le profil tout ce que le marché détient pour ce joueur.
local function persist(playerId: string)
	local player = sessions[playerId]
	local data = if player then DataService.get(player) else nil
	if data == nil then
		return
	end
	local saved: any = data.market or {}
	for cityId, book in books do
		saved[cityId] = MarketLedger.holdings(book, playerId)
	end
	data.market = saved
end

local function carryStatus(data: DataService.PlayerData): (Transport.Status, number)
	local bonus = Transport.statBonus(
		StatsAuto.stats(data).Force,
		stats.maxPointsPerStat(data.level),
		MarketData.transport.maxStatBonus
	)
	return transport.status(MarketLedger.goods(data), data.classId, bonus), bonus
end

local function activeElsewhere(playerId: string, cityId: string): number
	local n = 0
	for otherId, book in books do
		if otherId ~= cityId then
			n += market.activeOrders(book, playerId)
		end
	end
	return n
end

local function totalOrders(playerId: string): number
	return activeElsewhere(playerId, "")
end

local function snapshot(player: Player, data: DataService.PlayerData): { [string]: any }
	local playerId = idOf(player)
	local cityId = cityOf(player)
	local elsewhere = {}
	for otherId, book in books do
		if otherId ~= cityId and MarketLedger.holdings(book, playerId) ~= nil then
			table.insert(elsewhere, otherId)
		end
	end
	table.sort(elsewhere)
	if cityId == nil then
		return { inCity = false, elsewhere = elsewhere }
	end
	local book = books[cityId]
	local now = os.time()
	local status, bonus = carryStatus(data)

	-- Meilleur prix et quantité proposés par les autres joueurs, par marchandise et par côté.
	local summary: { [string]: any } = {}
	local uniqueOffers = {}
	local function entry(itemKey: string): any
		local found = summary[itemKey]
		if found == nil then
			found = { sellQuantity = 0, buyQuantity = 0 }
			summary[itemKey] = found
		end
		return found
	end
	local mine = {}
	for _, order in book.orders do
		if order.owner == playerId then
			table.insert(mine, {
				id = order.id,
				seq = order.seq,
				side = order.side,
				itemKey = order.itemKey,
				remaining = order.remaining,
				unitPrice = order.unitPrice,
				expiresIn = math.max(0, order.expiresAt - now),
				detail = order.detail,
			})
		elseif order.expiresAt > now then
			local e = entry(order.itemKey)
			if order.side == "sell" then
				e.sellQuantity += order.remaining
				e.bestSell = math.min(e.bestSell or order.unitPrice, order.unitPrice)
				if not stackable[order.itemKey] then
					table.insert(uniqueOffers, {
						itemKey = order.itemKey,
						bestSell = order.unitPrice,
						sellQuantity = order.remaining,
						buyQuantity = 0,
						detail = order.detail,
					})
				end
			else
				e.buyQuantity += order.remaining
				e.bestBuy = math.max(e.bestBuy or order.unitPrice, order.unitPrice)
			end
		end
	end
	table.sort(mine, function(a, b)
		return a.seq < b.seq
	end)

	local function line(itemKey: string, count: number?, detail: any): any
		local e = summary[itemKey]
		return {
			itemKey = itemKey,
			count = count,
			detail = detail,
			bestSell = e and e.bestSell,
			bestBuy = e and e.bestBuy,
			sellQuantity = if e then e.sellQuantity else 0,
			buyQuantity = if e then e.buyQuantity else 0,
		}
	end

	local offers = {}
	for _, itemKey in catalogue do
		table.insert(offers, line(itemKey))
	end
	table.sort(uniqueOffers, function(a, b)
		return a.bestSell < b.bestSell
	end)
	for _, offer in uniqueOffers do
		table.insert(offers, offer)
	end

	local inventory = {}
	for itemKey, count in MarketLedger.goods(data) do
		table.insert(inventory, line(itemKey, count, MarketLedger.detail(data, itemKey)))
	end
	table.sort(inventory, function(a, b)
		return a.itemKey < b.itemKey
	end)

	local listings = {}
	for _, order in book.orders do
		if order.expiresAt > now and order.remaining > 0 then
			table.insert(listings, {
				id = order.id,
				seq = order.seq,
				side = order.side,
				owner = order.owner == playerId,
				itemKey = order.itemKey,
				detail = order.detail,
				remaining = order.remaining,
				unitPrice = order.unitPrice,
				expiresIn = math.max(0, order.expiresAt - now),
			})
		end
	end
	table.sort(listings, function(a, b)
		return a.seq > b.seq
	end)
	local claim = book.claims[playerId]
	local deposit = {}
	if claim ~= nil then
		local carried = MarketLedger.goods(data)
		for itemKey, count in claim.goods do
			table.insert(deposit, {
				itemKey = itemKey,
				count = count,
				detail = claim.details[itemKey],
				acceptable = math.min(
					count,
					transport.acceptable(carried, itemKey, data.classId, bonus)
				),
			})
		end
	end
	table.sort(deposit, function(a, b)
		return a.itemKey < b.itemKey
	end)

	return {
		inCity = true,
		cityId = cityId,
		elsewhere = elsewhere,
		ecus = data.ecus,
		load = status.load,
		capacity = status.capacity,
		classId = data.classId,
		vip = data.vip.active and data.vip.expiresAt > now,
		orderCount = totalOrders(playerId),
		maxOrders = MarketData.maxActiveOrdersPerPlayer,
		offers = offers,
		listings = listings,
		inventory = inventory,
		orders = mine,
		depositEcus = if claim then claim.ecus else 0,
		deposit = deposit,
	}
end

-- L'inventaire ou les écus ont changé : les autres pages doivent le voir.
local function pushInventory(player: Player)
	ProgressionService.pushInitial(player)
	ForgeService.pushInitial(player)
	CraftingService.pushInitial(player)
	ClassService.pushInitial(player)
end

-- Sauvegarde chaque joueur touché ; prévient ceux qui ne sont pas à l'origine de la demande.
local function settle(affected: { [string]: boolean }, actorId: string?)
	for playerId in affected do
		persist(playerId)
		local player = sessions[playerId]
		local data = if player then DataService.get(player) else nil
		if data ~= nil and playerId ~= actorId then
			local other = player :: Player
			RemoteService.push(other, "MarketChanged", snapshot(other, data))
		end
	end
end

local function expireAll(): { [string]: boolean }
	local affected: { [string]: boolean } = {}
	local now = os.time()
	for cityId, book in books do
		local owners: { [string]: string } = {}
		for id, order in book.orders do
			owners[id] = order.owner
		end
		for _, id in market.expire(book, now) do
			affected[owners[id]] = true
			AuditLog.record("market_expired", { userId = owners[id], city = cityId, orderId = id })
		end
	end
	return affected
end

-- Prépare une demande : profil chargé, carnets à jour, joueur présent dans une ville.
local function request(
	player: Player,
	action: (
		data: DataService.PlayerData,
		cityId: string
	) -> (boolean, string?, any)
): any
	local data = DataService.get(player)
	if data == nil then
		return nil
	end
	evictClosedSessions()
	load(player, data)
	settle(expireAll(), idOf(player))
	local cityId = cityOf(player)
	if cityId == nil then
		return { ok = false, reason = "not_in_city", state = snapshot(player, data) }
	end
	local ok, reason, extra = action(data, cityId)
	return { ok = ok, reason = reason, extra = extra, state = snapshot(player, data) }
end

local function trade(
	player: Player,
	action: string,
	itemKey: string,
	quantity: number,
	unitPrice: number
): any
	return request(player, function(data, cityId)
		local playerId = idOf(player)
		local kind, id = MarketLedger.split(itemKey)
		if kind == nil or (MarketData.stackableKinds[kind] and not stackable[itemKey]) then
			return false, "unknown_item", nil
		end
		local book = books[cityId]
		local now = os.time()
		-- Un livre d'une classe déjà possédée ne pourrait jamais être retiré du dépôt.
		if action == "buyNow" and kind == "book" then
			for _, order in book.orders do
				if order.itemKey == itemKey and order.detail ~= nil then
					for bookId, owned in data.books do
						if bookId ~= id and owned.classId == order.detail.classId then
							return false, "already_owned", nil
						end
					end
				end
			end
		end
		local trader: Market.Trader = {
			playerId = playerId,
			classId = data.classId,
			vip = data.vip.active and data.vip.expiresAt > now,
			activeElsewhere = activeElsewhere(playerId, cityId),
		}
		local operation: typeof(market.createSellOrder) = if action == "sell"
			then market.createSellOrder
			elseif action == "buyOrder" then market.createBuyOrder
			elseif action == "buyNow" then market.buyNow
			else market.sellNow
		local wallet = MarketLedger.wallet(data, itemKey)
		local before = wallet.ecus
		-- Ce qui est proposé dans un échange n'est ni vendable ni dépensable (zéro hors échange).
		local heldEcus, heldGoods = MarketLedger.hold(
			wallet,
			itemKey,
			TradeGel.frozenEcus(player),
			TradeGel.frozenQuantity(player, itemKey)
		)
		local sold: any = nil
		if CourrierService ~= nil then
			-- De quoi nommer un objet unique, avant qu'il ne change de mains.
			sold = MarketLedger.detail(data, itemKey)
			for _, order in book.orders do
				if order.itemKey == itemKey and order.detail ~= nil then
					sold = order.detail
				end
			end
		end
		local result = operation(book, wallet, trader, itemKey, quantity, unitPrice, now)
		if not result.ok then
			return false, result.reason, nil
		end
		MarketLedger.release(wallet, itemKey, heldEcus, heldGoods)
		MarketLedger.apply(data, wallet, itemKey)

		local affected = { [playerId] = true }
		for _, fill in result.fills do
			affected[fill.sellerId] = true
			affected[fill.buyerId] = true
		end
		settle(affected, playerId)
		pcall(SuccesEnvois.ventes, result.fills, sessions)
		if (ServerConfig.features :: any).experienceMetiers == true then
			local hub = (require :: any)(script.Parent.GameEvents)
			for _, fill in result.fills do
				local seller, buyer = sessions[fill.sellerId], sessions[fill.buyerId]
				if fill.sellerId ~= fill.buyerId then
					if buyer then
						pcall(hub.emit, buyer, "tradeBought", {
							seller = fill.sellerId,
							item = fill.itemKey,
						})
					end
					if seller then
						pcall(hub.emit, seller, "tradeSold", {
							buyer = fill.buyerId,
							item = fill.itemKey,
							value = fill.quantity * fill.unitPrice,
						})
					end
				end
			end
		end
		if CourrierService ~= nil then
			for _, note in Courrier.ventesHalles(result.fills, playerId, cityId, sold, now) do
				local other = sessions[note.pour]
				if other then
					CourrierService.recevoir(other, note.ligne)
				end
			end
		end
		AuditLog.record("market_" .. action, {
			userId = player.UserId,
			city = cityId,
			item = itemKey,
			quantity = quantity,
			unitPrice = unitPrice,
			filled = result.filled,
			fee = result.fee,
			ecusDelta = data.ecus - before,
			orderId = result.orderId,
			fills = result.fills,
		})
		pushInventory(player)
		return true,
			nil,
			{ filled = result.filled, fee = result.fee, posted = result.orderId ~= nil }
	end)
end

local function cancel(player: Player, orderId: string): any
	return request(player, function(_, cityId)
		local playerId = idOf(player)
		local ok, reason = market.cancel(books[cityId], playerId, orderId)
		if ok then
			persist(playerId)
			AuditLog.record(
				"market_cancel",
				{ userId = player.UserId, city = cityId, orderId = orderId }
			)
		end
		return ok, reason, nil
	end)
end

local function claimEcus(player: Player): any
	return request(player, function(data, cityId)
		local playerId = idOf(player)
		local wallet = MarketLedger.wallet(data, nil)
		local ok, reason, amount = market.claimEcus(books[cityId], wallet, playerId)
		if ok then
			MarketLedger.apply(data, wallet, nil)
			persist(playerId)
			AuditLog.record(
				"market_claim_ecus",
				{ userId = player.UserId, city = cityId, amount = amount }
			)
			pushInventory(player)
		end
		return ok, reason, nil
	end)
end

local function claimGoods(player: Player, itemKey: string, quantity: number): any
	return request(player, function(data, cityId)
		local playerId = idOf(player)
		local book = books[cityId]
		local claim = book.claims[playerId]
		if claim == nil or claim.goods[itemKey] == nil then
			return false, "nothing_to_claim", nil
		end
		local _, bonus = carryStatus(data)
		local room = transport.acceptable(MarketLedger.goods(data), itemKey, data.classId, bonus)
		if quantity > room then
			return false, "too_heavy", nil
		end
		local kind = MarketLedger.split(itemKey)
		if kind == "book" then
			local detail = claim.details[itemKey]
			local count = 0
			for _, owned in data.books do
				count += 1
				if detail ~= nil and owned.classId == detail.classId then
					return false, "already_owned", nil
				end
			end
			if count >= ClassData.maxBooksPerPlayer then
				return false, "book_limit", nil
			end
		end
		local wallet = MarketLedger.wallet(data, itemKey)
		local ok, reason = market.claimGoods(book, wallet, playerId, itemKey, quantity)
		if ok then
			MarketLedger.apply(data, wallet, itemKey)
			persist(playerId)
			AuditLog.record(
				"market_claim_goods",
				{ userId = player.UserId, city = cityId, item = itemKey, quantity = quantity }
			)
			pushInventory(player)
		end
		return ok, reason, nil
	end)
end

-- Matière qui manque au carnet d'une ville : la plus demandée par les autres joueurs et que personne ne vend.
-- Somme anonyme, la même que celle que montre le marché (marché des informations).
function MarketService.shortage(cityId: string, playerId: string): (string?, number)
	local book = books[cityId]
	if book == nil then
		return nil, 0
	end
	local now = os.time()
	local wanted: { [string]: number } = {}
	local sold: { [string]: boolean } = {}
	for _, order in book.orders do
		if order.remaining > 0 and order.expiresAt > now and order.owner ~= playerId then
			if order.side == "sell" then
				sold[order.itemKey] = true
			elseif string.sub(order.itemKey, 1, 9) == "material:" then
				wanted[order.itemKey] = (wanted[order.itemKey] or 0) + order.remaining
			end
		end
	end
	local best: string?, most = nil, 0
	for itemKey, quantity in wanted do
		if
			not sold[itemKey]
			and (quantity > most or (quantity == most and itemKey < (best :: string)))
		then
			best, most = itemKey, quantity
		end
	end
	return best, most
end

-- Départ du joueur : à appeler AVANT la libération de son profil. Ses ordres sont retirés et leur
-- contenu reste dans son profil.
function MarketService.forget(player: Player)
	local playerId = idOf(player)
	if sessions[playerId] ~= player then
		return
	end
	if DataService.get(player) ~= nil then
		persist(playerId)
		AuditLog.record("market_released_on_leave", { userId = player.UserId })
	end
	for _, book in books do
		MarketLedger.remove(book, playerId)
	end
	sessions[playerId] = nil
end

-- Bâtiment du marché : même modèle dans chaque ville. Le bouton « Ouvrir le marché » ouvre la page côté client.
local MARKET_OFFSET = Vector3.new(24, 0, 0)
-- Hauteur d'où part le rayon qui cherche le sol (studs) : au-dessus de tout relief du continent.
local MARKET_RAY_HEIGHT = 600
local INK = Color3.fromRGB(70, 48, 30)
local PARCHMENT = Color3.fromRGB(233, 220, 190)
local LEATHER = Color3.fromRGB(110, 72, 44)

local function buildMarketBuilding(ground: Vector3, cityId: string): Model
	local model = Instance.new("Model")
	model.Name = "MarcheBatiment"
	model:SetAttribute("CityId", cityId)
	local function part(
		size: Vector3,
		offset: Vector3,
		color: Color3,
		material: Enum.Material
	): Part
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = size
		p.CFrame = CFrame.new(ground + offset + Vector3.new(0, size.Y / 2, 0))
		p.Color = color
		p.Material = material
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = model
		return p
	end
	part(
		Vector3.new(16, 0.6, 10),
		Vector3.zero,
		Color3.fromRGB(128, 104, 80),
		Enum.Material.Cobblestone
	)
	for _, x in { -7, 7 } do
		for _, z in { -4, 4 } do
			part(Vector3.new(0.8, 6, 0.8), Vector3.new(x, 0.6, z), LEATHER, Enum.Material.Wood)
		end
	end
	part(
		Vector3.new(17, 0.4, 11),
		Vector3.new(0, 6.6, 0),
		Color3.fromRGB(170, 64, 48),
		Enum.Material.Fabric
	)
	part(Vector3.new(17, 0.4, 1.2), Vector3.new(0, 6.6, 5.4), PARCHMENT, Enum.Material.Fabric)
	local counter = part(
		Vector3.new(12, 3, 2.4),
		Vector3.new(0, 0.6, -2.5),
		Color3.fromRGB(96, 62, 40),
		Enum.Material.Wood
	)
	local sign =
		part(Vector3.new(7, 2, 0.4), Vector3.new(0, 4.2, -4.4), PARCHMENT, Enum.Material.Wood)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.Parent = sign
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Text = Textes.fr.marche_enseigne
		label.Font = Enum.Font.Fondamento
		label.TextScaled = true
		label.TextColor3 = INK
		label.Parent = gui
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "MarcheOuvrir"
	prompt.ActionText = Textes.fr.marche_ouvrir
	prompt.ObjectText = Textes.fr.marche_objet
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.Parent = counter
	return model
end

local function placeBuildings()
	local folder = workspace:FindFirstChild("MarcheVilles")
	if folder ~= nil then
		folder:Destroy()
	end
	folder = Instance.new("Folder")
	folder.Name = "MarcheVilles"
	folder.Parent = workspace
	local continent = isContinent()
	local params = RaycastParams.new()
	if not continent then
		-- Monde local : le sol seulement, pas les toits ni les arbres.
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { workspace.Terrain }
	end
	for _, city in WorldPlaces.cities(continent) do
		if city.kind == "ville" or city.kind == "capitale" then
			-- Monde local : emplacement dégagé relevé dans Studio (NpcData.marketSpots) ; sinon décalage fixe.
			local spot = if continent then nil else NpcData.marketSpots[city.id]
			local origin = if spot
				then Vector3.new(spot.x, MARKET_RAY_HEIGHT, spot.z)
				else Vector3.new(city.x, MARKET_RAY_HEIGHT, city.z) + MARKET_OFFSET
			local hit = workspace:Raycast(origin, Vector3.new(0, -2 * MARKET_RAY_HEIGHT, 0), params)
			local ground = if hit
				then hit.Position
				else Vector3.new(origin.X, city.y or 0, origin.Z)
			buildMarketBuilding(ground, city.id).Parent = folder
		end
	end
end

-- Carte réelle : aucun bâtiment assemblé ici, seulement une invite invisible près du coffre de chaque ville.
local function placeCounters()
	local def = ServicesVilleData.marche
	for cityId, ville in ServicesVilleData.villes do
		local at = ville.coffre
		local anchor =
			ServicesVilleService.poser(def.tag, cityId, at[1] + def.dx, at[2], at[3] + def.dz)
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "MarcheOuvrir"
		prompt.ActionText = Textes.fr.marche_ouvrir
		prompt.ObjectText = Textes.fr.marche_objet
		prompt.MaxActivationDistance = 9
		prompt.RequiresLineOfSight = false
		prompt.Parent = anchor
	end
end

-- Attente de Workspace.World au démarrage (s). init.server.lua le crée de façon synchrone avec son attribut
-- `Continent` quand le lieu n'en a pas : dès qu'il existe, le mode est définitif, aucun délai à deviner.
local WORLD_WAIT_SECONDS = 60

function MarketService.start()
	task.spawn(function()
		if not oldWorld then
			placeCounters()
		elseif workspace:WaitForChild("World", WORLD_WAIT_SECONDS) then
			placeBuildings()
		end
	end)
	if CourrierService ~= nil then
		-- Lecture seule : ce que les Halles doivent (carnet chargé), sinon ce que le profil en garde.
		CourrierService.inscrireHalles(function(player: Player): any
			local data: any = DataService.get(player)
			local playerId = idOf(player)
			if sessions[playerId] ~= player then
				return data and data.market
			end
			local claims = {}
			for cityId, book in books do
				claims[cityId] = book.claims[playerId]
			end
			return claims
		end)
	end
	RemoteService.on("GetMarketState", function(player: Player): any
		local data = DataService.get(player)
		if data == nil or player.Parent ~= Players then
			return nil
		end
		evictClosedSessions()
		load(player, data)
		settle(expireAll(), idOf(player))
		return snapshot(player, data)
	end)
	RemoteService.on("MarketTrade", trade)
	RemoteService.on("MarketCancel", cancel)
	RemoteService.on("MarketClaimEcus", claimEcus)
	RemoteService.on("MarketClaimGoods", claimGoods)

	task.spawn(function()
		while true do
			task.wait(EXPIRY_PERIOD)
			evictClosedSessions()
			settle(expireAll(), nil)
		end
	end)
end

return MarketService
