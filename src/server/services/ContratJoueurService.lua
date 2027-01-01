--!strict
-- Contrats entre joueurs côté serveur (PD §16.4). Les règles sont dans logic/ContratJoueur ; ce service vérifie la
-- ville, sauvegarde le profil AVANT chaque écriture partagée, et reprend les opérations restées en route.
-- Un document DataStore par ville : deux serveurs qui écrivent en même temps passent l'un après l'autre.
-- Une panne du DataStore ne perd rien : l'engagement reste dans la boîte d'envoi du profil, renvoyée plus tard.
-- Drapeau : « contratsJoueurs » (éteint).

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClassData = require(Shared.data.ClassData)
local CoffresData = require(Shared.data.CoffresData)
local ConsumableData = require(Shared.data.ConsumableData)
local MarketData = require(Shared.data.MarketData)
local MaterialData = require(Shared.data.MaterialData)
local ProgressionData = require(Shared.data.ProgressionData)
local ServerConfig = require(Shared.data.ServerConfig)
local ServicesVilleData = require(Shared.data.ServicesVilleData)
local Coffres = require(Shared.logic.Coffres)
local ContratJoueur = require(Shared.logic.ContratJoueur)
local ItemStats = require(Shared.logic.ItemStats)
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
-- Drapeau `courrier` : les livraisons sont notées dans le document de la ville (lecture ailleurs).
local Courrier = require(Shared.logic.Courrier)
local NomMagasin = require(script.Parent.Parent.persistence.NomMagasin)
local CourrierService = if (ServerConfig.features :: any).courrier == true
	then require(script.Parent.CourrierService)
	else nil

local STORE_NAME = "ContratsJoueurs_v1"
local TAG = "ContratVille"
local PROMPT_DX = 9 -- à côté du coffre et du marché
local VIEW_SECONDS = 30
local SWEEP_SECONDS = 60
local SHOWN = 60

local maxBooks = ClassData.maxBooksPerPlayer
local transport = Transport.new(MarketData)
local stats =
	Stats.new(ProgressionData.stats, ProgressionData.advancements, ProgressionData.economy)

local itemFamilies: { [string]: boolean } = {}
for _, category in ContratJoueur.weaponFamilies do
	itemFamilies[category] = true
end
for _, slot in { "casque", "plastron", "bottes" } do
	itemFamilies["armure_" .. slot] = true
end
local consumableIds: { [string]: boolean } = {}
for _, consumable in ConsumableData.consumables do
	consumableIds[consumable.id] = true
end

local ContratJoueurService = {}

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
		views[town] = { doc = ContratJoueur.open(result), at = os.clock() }
		return true
	end
	AuditLog.record("contract_store_failed", { town = town, error = tostring(result) }, "warn")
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
	local doc = ContratJoueur.open(raw)
	views[town] = { doc = doc, at = os.clock() }
	return doc
end

local function idOf(player: Player): string
	return tostring(player.UserId)
end

local function mail(player: Player, town: string, doc: any)
	if CourrierService ~= nil and doc ~= nil and doc.courrier ~= nil then
		CourrierService.relever(player, "contrat:" .. town, doc.courrier[idOf(player)])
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

local function knownWant(want: ContratJoueur.Want): boolean
	if want.kind == "material" then
		local base, rarity = ItemStats.parseMaterialKey(want.id)
		return MaterialData.byId[base] ~= nil
			and want.id == ItemStats.materialKey(base, rarity)
			and table.find(ItemStats.rarityOrder, rarity) ~= nil
	elseif want.kind == "consumable" then
		return consumableIds[want.id] == true
	end
	return itemFamilies[want.id] == true
end

local function roomFor(data: any, itemKey: string): number
	local bonus = Transport.statBonus(
		StatsAuto.stats(data).Force,
		stats.maxPointsPerStat(data.level),
		MarketData.transport.maxStatBonus
	)
	return transport.acceptable(MarketLedger.goods(data), itemKey, data.classId, bonus)
end

local function frozenOf(player: Player): ContratJoueur.Frozen
	return {
		ecus = TradeGel.frozenEcus(player),
		quantity = function(itemKey: string): number
			return TradeGel.frozenQuantity(player, itemKey)
		end,
	}
end

-- Ce que le joueur peut livrer à une commande.
local function deliverable(player: Player, data: any, want: ContratJoueur.Want): (number, { any })
	if want.kind ~= "item" then
		local key = ContratJoueur.wantKey(want)
		return math.max(0, MarketLedger.count(data, key) - TradeGel.frozenQuantity(player, key)), {}
	end
	local items = {}
	for uid, item in data.items do
		local key = "item:" .. uid
		if
			ContratJoueur.matches(want, item)
			and MarketLedger.count(data, key) == 1
			and TradeGel.frozenQuantity(player, key) == 0
		then
			table.insert(items, { uid = uid, detail = item })
		end
	end
	table.sort(items, function(a: any, b: any): boolean
		if a.detail.itemLevel ~= b.detail.itemLevel then
			return a.detail.itemLevel < b.detail.itemLevel
		end
		return a.uid < b.uid
	end)
	return #items, items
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
	local contracts = {}
	local all = ContratJoueur.list(doc, now)
	-- Les miens d'abord : ils restent visibles même sur un tableau plein.
	for _, mine in { true, false } do
		for _, contract in all do
			if (contract.owner == me) == mine and #contracts < SHOWN then
				local have, items = 0, {}
				if not mine then
					have, items = deliverable(player, data, contract.want)
				end
				table.insert(contracts, {
					id = contract.id,
					want = contract.want,
					total = contract.total,
					remaining = contract.remaining,
					unitPrice = contract.unitPrice,
					expiresIn = contract.expiresAt - now,
					mine = mine,
					have = have,
					items = items,
				})
			end
		end
	end
	local depot = {}
	local held = ContratJoueur.state(data).depot[town]
	if held ~= nil then
		for itemKey, count in held.goods do
			table.insert(depot, {
				itemKey = itemKey,
				count = count,
				detail = held.details[itemKey],
				-- 999 au plus par envoi : la borne du remote ContratRetirer.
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
		contracts = contracts,
		depot = depot,
		pending = #ContratJoueur.pending(data),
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
		local floor = ContratJoueur.floor(data)
		if DataService.get(player) == data and DataService.flush(player) then
			update(town, function(raw: any): any
				return ContratJoueur.confirm(raw, idOf(player), floor, os.time())
			end)
		end
	end)
end

-- Envoie une opération déjà sauvegardée. Sans réponse, elle reste dans le profil et repartira telle quelle.
local function send(player: Player, data: any, op: ContratJoueur.Op): (boolean, string?, any)
	local outcome: ContratJoueur.Outcome? = nil
	local transform = function(raw: any): any
		local doc, result = ContratJoueur.apply(raw, op, os.time())
		outcome = result
		return doc
	end
	if CourrierService ~= nil then
		local me = idOf(player)
		transform = Courrier.envelopper(transform, function(before: any, after: any)
			return Courrier.commandesRemplies(before, after, me, op.town, os.time())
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
	if ContratJoueur.settle(data, op.id, result, maxBooks) then
		AuditLog.record("contract_" .. op.kind, {
			userId = player.UserId,
			town = op.town,
			op = op.id,
			ok = result.ok,
			reason = result.reason,
			filled = result.filled,
			fee = result.fee,
			paid = result.claim.ecus,
		})
		refreshPages(player)
		confirmLater(player, data, op.town)
	end
	return result.ok, result.reason, result
end

-- Engage, sauvegarde, puis envoie. Une sauvegarde non confirmée défait tout : rien n'est parti.
local function commit(
	player: Player,
	data: any,
	request: ContratJoueur.Request
): (boolean, string?, any)
	local op, refusal =
		ContratJoueur.begin(data, idOf(player), request, frozenOf(player), os.time())
	if op == nil then
		return false, refusal, nil
	end
	local saved = DataService.flush(player)
	if DataService.get(player) ~= data then
		return false, "pending", nil
	end
	if not saved then
		ContratJoueur.undo(data, op.id, maxBooks)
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
		AuditLog.record("contract_error", { userId = player.UserId, error = tostring(ok) }, "warn")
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
		local pending = ContratJoueur.pending(data)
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
		local state = (data :: any).contratsJoueurs
		if state == nil then
			return true, nil
		end
		if ContratJoueur.collectEcus(data) then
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
			if doc ~= nil and ContratJoueur.owes(doc, idOf(player), os.time()) then
				local ok, _, outcome = commit(player, data, { kind = "collect", town = town })
				if ok and outcome ~= nil then
					news = news or outcome.claim.ecus > 0 or next(outcome.claim.goods) ~= nil
				end
			end
		end
		return true, nil
	end)
	if news and DataService.get(player) == data then
		RemoteService.push(player, "ContratNouvelle", { ecus = math.max(0, data.ecus - before) })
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

local function post(
	player: Player,
	town: string,
	kind: string,
	id: string,
	quantity: number,
	unitPrice: number,
	duration: number,
	minRarity: string,
	minLevel: number
): any
	return act(player, town, function(data)
		local want: ContratJoueur.Want = { kind = kind, id = id }
		if kind == "item" then
			-- « Objet à fabriquer » : il doit sortir d'une forge et porter le nom de son artisan.
			want.forged = true
			want.minRarity = if minRarity == "" then "commun" else minRarity
			want.minLevel = minLevel
		end
		if not knownWant(want) then
			return false, "unknown_item", nil
		end
		return commit(player, data, {
			kind = "create",
			town = town,
			want = want,
			quantity = quantity,
			unitPrice = unitPrice,
			duration = duration,
		})
	end)
end

local function fill(
	player: Player,
	town: string,
	contractId: string,
	quantity: number,
	itemId: string
): any
	return act(player, town, function(data)
		local doc = read(town)
		local contract = doc and doc.contracts[contractId]
		if contract == nil then
			doc = read(town, true)
			contract = doc and doc.contracts[contractId]
		end
		if contract == nil or contract.expiresAt <= os.time() then
			return false, "gone", nil
		end
		if contract.owner == idOf(player) then
			return false, "own_contract", nil
		end
		return commit(player, data, {
			kind = "fill",
			town = town,
			contractId = contractId,
			want = contract.want,
			quantity = math.min(quantity, contract.remaining),
			itemId = itemId,
			vip = data.vip.active and data.vip.expiresAt > os.time(),
		})
	end)
end

local function cancel(player: Player, town: string, contractId: string): any
	return act(player, town, function(data)
		return commit(player, data, { kind = "cancel", town = town, contractId = contractId })
	end)
end

-- Du dépôt des contrats vers le sac : tout est dans le même profil.
local function withdraw(player: Player, town: string, itemKey: string, quantity: number): any
	return act(player, town, function(data)
		local ok, reason =
			ContratJoueur.withdraw(data, town, itemKey, quantity, roomFor(data, itemKey), maxBooks)
		if ok then
			AuditLog.record(
				"contract_withdraw",
				{ userId = player.UserId, town = town, item = itemKey, quantity = quantity }
			)
			refreshPages(player)
		end
		return ok, reason, nil
	end)
end

function ContratJoueurService.start()
	if (ServerConfig.features :: any).contratsJoueurs ~= true then
		return
	end
	if RunService:IsStudio() and not ServerConfig.useLiveStoreInStudio then
		store = memoryStore()
	else
		store = DataStoreService:GetDataStore(NomMagasin(STORE_NAME))
	end
	for cityId, ville in ServicesVilleData.villes do
		local at = ville.coffre
		ServicesVilleService.poser(TAG, cityId, at[1] + PROMPT_DX, at[2], at[3])
	end
	if CourrierService ~= nil then
		CourrierService.inscrire(function(player: Player)
			local data: any = DataService.get(player)
			local state = data and data.contratsJoueurs
			local towns: { [string]: any } = state and state.towns or {}
			for town in table.clone(towns) do
				mail(player, town, read(town))
			end
		end)
	end
	RemoteService.on("ContratsJoueursEtat", function(player: Player): any
		resume(player)
		local data = DataService.get(player)
		return if data ~= nil then snapshot(player, data) else nil
	end)
	RemoteService.on("ContratPoster", post)
	RemoteService.on("ContratRemplir", fill)
	RemoteService.on("ContratAnnuler", cancel)
	RemoteService.on("ContratRetirer", withdraw)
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

return ContratJoueurService
