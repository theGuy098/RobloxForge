--!strict
-- Guildes de joueurs côté serveur (PD §17.3) : fondation, invitations, rangs, message et coffre commun, partagés par
-- tous les serveurs. Le client n'envoie que des intentions. Règles : logic/Guild ; coffre : logic/GuildeJoueurs.
-- À ne pas confondre avec GuildeService (la Tour des aventuriers). Drapeau « guildeJoueurs » (éteint).
--
-- Documents du magasin : « g/<id> » la guilde ; « p/<joueur> » sa guilde ; « n/<nom> » qui porte ce nom.
-- Une panne au milieu d'une adhésion laisse au pire une réservation orpheline, libérée après `claimGrace`.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClassData = require(Shared.data.ClassData)
local CoffresData = require(Shared.data.CoffresData)
local GuildeData = require(Shared.data.GuildeJoueursData)
local MarketData = require(Shared.data.MarketData)
local ProgressionData = require(Shared.data.ProgressionData)
local SocialConfig = require(Shared.data.SocialConfig)
local Coffres = require(Shared.logic.Coffres)
local ServerConfig = require(Shared.data.ServerConfig)
local Courrier = require(Shared.logic.Courrier)
local DataSchema = require(Shared.logic.DataSchema)
local Etage = require(Shared.logic.Etage)
local Guild = require(Shared.logic.Guild)
local Logic = require(Shared.logic.GuildeJoueurs)
local MarketDepot = require(Shared.logic.MarketDepot)
local MarketLedger = require(Shared.logic.MarketLedger)
local Stats = require(Shared.logic.Stats)
local StatsAuto = require(Shared.logic.StatsAuto)
local Transport = require(Shared.logic.Transport)
local AuditLog = require(script.Parent.AuditLog)
local ProgressionService = require(script.Parent.ProgressionService)
local TradeGel = require(script.Parent.TradeGel)
local ClassService = require(script.Parent.ClassService)
local CraftingService = require(script.Parent.CraftingService)
local DataService = require(script.Parent.Parent.persistence.DataService)
local ForgeService = require(script.Parent.ForgeService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)
local SuccesEnvois = require(script.Parent.SuccesEnvois)
local NomMagasin = require(script.Parent.Parent.persistence.NomMagasin)
-- Drapeau `courrier` : les dépôts sont notés dans le document de guilde (lecture ailleurs).
local CourrierService = if (ServerConfig.features :: any).courrier == true
	then require(script.Parent.CourrierService)
	else nil

export type Store = {
	get: (key: string) -> (boolean, any),
	-- `transform` renvoyant nil : rien n'est écrit (comme UpdateAsync).
	update: (key: string, transform: (any) -> any) -> (boolean, any),
}
export type Deps = {
	store: Store?,
	-- Texte filtré pour tous, ou nil si le filtre ne répond pas.
	filter: ((text: string, userId: number) -> string?)?,
	now: (() -> number)?,
	newId: (() -> string)?,
}

local GuildeJoueursService = {}

local transport = Transport.new(MarketData)
local stats =
	Stats.new(ProgressionData.stats, ProgressionData.advancements, ProgressionData.economy)

local store: Store
local filter: (text: string, userId: number) -> string?
local clock: () -> number
local newId: () -> string
local started = false

local busy: { [number]: boolean } = {}
local cache: { [string]: { doc: any, at: number } } = {}
local invites: { [number]: { [string]: { name: string, from: string, at: number } } } = {}
local known: { [number]: string } = {} -- joueur présent -> sa guilde (dernière lecture)
local shown: { [string]: string } = {} -- texte -> version filtrée
local seen: { [number]: boolean } = {} -- joueurs dont la guilde a déjà été cherchée

local function code(reason: any): string
	local value = tostring(reason)
	for _, pair in GuildeData.codes do
		if string.find(value, pair[1], 1, true) ~= nil then
			return pair[2]
		end
	end
	return value
end

local function read(key: string): (boolean, any)
	return store.get(key)
end

local function docKey(id: string): string
	return "g/" .. id
end

local function readGuild(id: string, fresh: boolean?): (boolean, any)
	local held = cache[id]
	if not fresh and held ~= nil and clock() - held.at < GuildeData.cacheSeconds then
		return true, held.doc
	end
	local ok, doc = read(docKey(id))
	if ok then
		cache[id] = { doc = doc, at = clock() }
	end
	return ok, doc
end

local function isMember(doc: any, userId: number): boolean
	return doc ~= nil
		and not doc.dead
		and doc.members ~= nil
		and doc.members[tostring(userId)] ~= nil
end

local function notify(doc: any, id: string)
	cache[id] = { doc = doc, at = clock() }
	for userId in (doc.members or {}) :: { [string]: any } do
		local member = Players:GetPlayerByUserId(tonumber(userId) or 0)
		if member ~= nil then
			RemoteService.push(member, "GuildeJoueursChanged", { guild = id })
		end
	end
end

-- Change une guilde d'un seul geste. `change` reçoit une copie fraîche et peut être rappelé.
local function mutate(
	id: string,
	change: (guild: Guild.Guild, doc: any, now: number) -> (boolean, any)
): (boolean, string?, any)
	local reason: string? = "dissoute"
	local written: any = nil
	local ok = store.update(docKey(id), function(raw: any): any
		reason, written = "dissoute", nil
		if raw == nil or raw.dead then
			return nil
		end
		local done, result = change(Logic.decode(raw), raw, clock())
		if not done then
			reason = code(result)
			return nil
		end
		reason = nil
		written = Logic.encode(result, raw)
		return written
	end)
	if not ok then
		cache[id] = nil
		return false, "indisponible", nil
	end
	if written ~= nil then
		notify(written, id)
	else
		cache[id] = nil
	end
	return reason == nil, reason, written
end

----------------------------------------------------------------------------------------------- Adhésion

local function claim(userId: number, id: string): (boolean, string?)
	local refused = false
	local ok = store.update("p/" .. userId, function(raw: any): any
		refused = raw ~= nil and raw.g ~= nil and raw.g ~= id
		return if refused then nil else { g = id, at = clock() }
	end)
	if not ok then
		return false, "indisponible"
	end
	return not refused, if refused then "deja" else nil
end

local function release(userId: number, id: string)
	store.update("p/" .. userId, function(raw: any): any
		return if raw ~= nil and raw.g == id then {} else nil
	end)
end

-- Guilde du joueur : (réponse sûre, id, document). Répare une adhésion restée sans guilde derrière elle.
local function lookup(userId: number, fresh: boolean?): (boolean, string?, any)
	local ok, pointer = read("p/" .. userId)
	if not ok then
		return false, nil, nil
	end
	local id = pointer and pointer.g
	if id == nil then
		known[userId] = nil
		return true, nil, nil
	end
	local readOk, doc = readGuild(id, fresh)
	if not readOk then
		return false, nil, nil
	end
	if not isMember(doc, userId) then
		-- La copie peut être en retard : on relit avant de libérer quoi que ce soit.
		readOk, doc = readGuild(id, true)
		if not readOk then
			return false, nil, nil
		end
	end
	if isMember(doc, userId) then
		known[userId] = id
		return true, id, doc
	end
	known[userId] = nil
	if clock() - (pointer.at or 0) >= GuildeData.claimGrace then
		release(userId, id)
		return true, nil, nil
	end
	-- Une adhésion est en train de s'écrire ailleurs.
	return false, nil, nil
end

local function reserveName(key: string, id: string): (boolean, string?)
	local ok, held = read("n/" .. key)
	if not ok then
		return false, "indisponible"
	end
	local stale: string? = nil
	if held ~= nil and held.g ~= nil then
		local readOk, doc = readGuild(held.g, true)
		if not readOk then
			return false, "indisponible"
		end
		local orphan = doc == nil and clock() - (held.at or 0) >= GuildeData.claimGrace
		if not orphan and (doc == nil or not doc.dead) then
			return false, "nom_pris"
		end
		stale = held.g
	end
	local taken = false
	ok = store.update("n/" .. key, function(raw: any): any
		taken = raw ~= nil and raw.g ~= nil and raw.g ~= stale
		return if taken then nil else { g = id, at = clock() }
	end)
	if not ok then
		return false, "indisponible"
	end
	return not taken, if taken then "nom_pris" else nil
end

----------------------------------------------------------------------------------------------- Textes

local function display(text: string, authorId: number): string
	if text == "" then
		return ""
	end
	local done = shown[text]
	if done == nil then
		local filtered = filter(text, authorId)
		if filtered == nil then
			return ""
		end
		done, shown[text] = filtered, filtered
	end
	return done :: string
end

----------------------------------------------------------------------------------------------- Vue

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

local function atChest(player: Player): boolean
	local town = townOf(player)
	return town ~= nil and GuildeData.chestTowns[town] == true
end

-- `prefix` : logic/Guild range les objets du coffre sous « item:<clé> » ; la page ne voit que la clé.
local function lines(
	goods: { [string]: number },
	detailOf: (string) -> any,
	prefix: string?
): { any }
	local list = {}
	for held, count in goods do
		local key = if prefix then string.sub(held, #prefix + 1) else held
		if held ~= "ecus" and count > 0 and string.match(key, "^book:") == nil then
			table.insert(list, { key = key, count = count, detail = detailOf(key) })
		end
	end
	table.sort(list, function(a: any, b: any): boolean
		return a.key < b.key
	end)
	return list
end

local function viewOf(player: Player, id: string?, doc: any): any
	local data: any = DataService.get(player)
	local now = clock()
	if id == nil then
		local offers = {}
		for guildId, offer in (invites[player.UserId] or {}) :: { [string]: any } do
			if now - offer.at < SocialConfig.invite.ttlSeconds then
				table.insert(offers, { guild = guildId, name = offer.name, from = offer.from })
			end
		end
		return { enGuilde = false, invites = offers }
	end
	local guild = Logic.decode(doc)
	local rank = Guild.rankOf(guild, player.UserId) :: string
	local rights = SocialConfig.guild.ranks[rank]
	local members = {}
	for userId, member in guild.members do
		table.insert(members, {
			userId = userId,
			name = (doc.names or {})[tostring(userId)] or "?",
			rank = member.rank,
			level = SocialConfig.guild.ranks[member.rank].level,
			online = Players:GetPlayerByUserId(userId) ~= nil,
			me = userId == player.UserId,
		})
	end
	table.sort(members, function(a: any, b: any): boolean
		if a.level ~= b.level then
			return a.level > b.level
		end
		return a.userId < b.userId
	end)
	local invitable = {}
	if rights.canInvite then
		for _, other in Players:GetPlayers() do
			if
				other ~= player
				and guild.members[other.UserId] == nil
				and known[other.UserId] == nil
			then
				table.insert(invitable, { userId = other.UserId, name = other.DisplayName })
			end
		end
	end
	local used: any = guild.withdrawals[player.UserId]
	if used ~= nil and used.day ~= math.floor(now / 86400) then
		used = nil
	end
	local chest = atChest(player)
	local details = doc.details or {}
	local bag: { any } = {}
	if chest and data ~= nil then
		bag = lines(MarketLedger.goods(data, true), function(key: string): any
			return MarketLedger.detail(data, key)
		end)
	end
	return {
		enGuilde = true,
		id = id,
		name = display(guild.name, player.UserId),
		level = Guild.level(guild),
		max = Guild.maxMembers(guild),
		motd = display(guild.motd, doc.motdBy or player.UserId),
		rank = rank,
		rights = {
			invite = rights.canInvite,
			kick = rights.canKick,
			promote = rights.canPromote,
			bank = rights.canUseBank,
			motd = rights.canEditMotd,
		},
		members = members,
		invitable = invitable,
		chest = chest,
		bankEcus = guild.bank.ecus or 0,
		bank = lines(guild.bank, function(key: string): any
			return details[key]
		end, "item:"),
		bag = bag,
		ecus = data and data.ecus or 0,
		leftEcus = math.max(0, rights.dailyEcuWithdraw - (used and used.ecus or 0)),
		leftItems = math.max(0, rights.dailyItemWithdraw - (used and used.items or 0)),
		pending = data and #Logic.pending(data) or 0,
	}
end

local function view(player: Player): any
	local sure, id, doc = lookup(player.UserId)
	if not sure then
		return nil
	end
	return viewOf(player, id, doc)
end

local function reply(player: Player, ok: boolean, reason: string?): any
	return { ok = ok, reason = reason, vue = view(player) }
end

----------------------------------------------------------------------------------------------- Coffre

local function refreshPages(player: Player)
	ProgressionService.pushInitial(player)
	ForgeService.pushInitial(player)
	CraftingService.pushInitial(player)
	ClassService.pushInitial(player)
end

local function townOrHome(player: Player): string
	return townOf(player) or DataSchema.HOME_TOWN
end

-- Ce que la guilde a reçu depuis la dernière fois : pas ses propres dépôts, rien d'avant son arrivée.
local function mail(player: Player, id: string, doc: any)
	local member = doc and doc.members and doc.members[tostring(player.UserId)]
	if CourrierService ~= nil and member ~= nil and doc.courrier ~= nil then
		local me = tostring(player.UserId)
		local bloc = doc.courrier[Courrier.GUILDE]
		CourrierService.relever(player, "guilde:" .. id, bloc, function(line: any): boolean
			return line.par ~= me and line.at >= (member.joinedAt or 0)
		end)
	end
end

-- Envoie une opération déjà sauvegardée et range la réponse. nil : sans réponse, elle reste en attente.
local function send(player: Player, data: any, op: any): Logic.Outcome?
	local outcome: Logic.Outcome? = nil
	local written: any = nil
	local ok = store.update(docKey(op.guild), function(raw: any): any
		local doc, result = Logic.apply(raw, op, player.UserId, GuildeData, clock())
		outcome, written = result, doc
		if CourrierService ~= nil and doc ~= nil and result.ok and op.kind == "deposit" then
			local line = Courrier.depotGuilde(op, tostring(player.UserId), player.DisplayName)
			pcall(Courrier.noter, doc, Courrier.GUILDE, line, clock())
		end
		return doc
	end)
	-- Profil libéré pendant l'attente : la prochaine connexion relira l'opération et la renverra.
	if not ok or outcome == nil or DataService.get(player) ~= data then
		cache[op.guild] = nil
		return nil
	end
	Logic.settle(data, op.id, outcome, townOrHome(player), ClassData.maxBooksPerPlayer)
	if written ~= nil then
		notify(written, op.guild)
		for _, other in Players:GetPlayers() do
			mail(other, op.guild, written)
		end
	else
		cache[op.guild] = nil
	end
	AuditLog.record("guild_bank_" .. op.kind, {
		userId = player.UserId,
		guild = op.guild,
		op = op.id,
		ok = outcome.ok,
		reason = outcome.reason,
		item = op.itemKey,
		quantity = op.quantity,
		ecus = op.ecus,
	})
	refreshPages(player)
	return outcome
end

local function replay(player: Player)
	local data = DataService.get(player)
	if data == nil then
		return
	end
	-- Rien ne part d'un profil pas encore écrit (sinon : bien au coffre ET au sac après une panne).
	if #Logic.pending(data) == 0 or not DataService.flush(player) then
		return
	end
	for _, op in Logic.pending(data) do
		if DataService.get(player) ~= data or send(player, data, op) == nil then
			return
		end
	end
end

-- Une seule action à la fois par joueur : la sauvegarde et le magasin font attendre.
local function alone(player: Player, action: () -> any): any
	local userId = player.UserId
	if busy[userId] then
		return { ok = false, reason = "occupe" }
	end
	busy[userId] = true
	local ok, result = pcall(action)
	busy[userId] = nil
	if not ok then
		warn("[RobloxForge] GuildeJoueursService : " .. tostring(result))
		return { ok = false, reason = "indisponible" }
	end
	return result
end

local function withdrawRefusal(data: any, doc: any, key: string, quantity: number): string?
	if key == "ecus" then
		return if data.ecus + quantity > DataSchema.LIMITS.counter then "quantite" else nil
	end
	local detail = (doc.details or {})[key]
	local refusal = MarketDepot.bagRefusal(data, key, detail, ClassData.maxBooksPerPlayer)
	if refusal ~= nil then
		return refusal
	end
	local bonus = Transport.statBonus(
		StatsAuto.stats(data).Force,
		stats.maxPointsPerStat(data.level),
		MarketData.transport.maxStatBonus
	)
	local room = transport.acceptable(MarketLedger.goods(data), key, data.classId, bonus)
	return if quantity > room then "trop_lourd" else nil
end

local function frozen(player: Player, data: any, key: string, quantity: number): boolean
	if key == "ecus" then
		local held = TradeGel.frozenEcus(player)
		return held > 0 and data.ecus - held < quantity
	end
	local held = TradeGel.frozenQuantity(player, key)
	return held > 0 and MarketLedger.count(data, key) - held < quantity
end

local function bank(player: Player, kind: string, key: string, quantity: number): any
	local data: any = DataService.get(player)
	if data == nil then
		return { ok = false, reason = "indisponible" }
	end
	if not atChest(player) then
		return reply(player, false, "loin")
	end
	replay(player)
	local sure, id, doc = lookup(player.UserId, true)
	if not sure then
		return { ok = false, reason = "indisponible" }
	end
	if id == nil then
		return reply(player, false, "pas_membre")
	end
	local rank = doc.members[tostring(player.UserId)].rank
	if kind == "withdraw" then
		if not SocialConfig.guild.ranks[rank].canUseBank then
			return reply(player, false, "rang")
		end
		local refusal = withdrawRefusal(data, doc, key, quantity)
		if refusal ~= nil then
			return reply(player, false, refusal)
		end
	elseif frozen(player, data, key, quantity) then
		return reply(player, false, "in_trade")
	end
	local request = {
		kind = kind,
		guild = id,
		ecus = if key == "ecus" then quantity else nil,
		itemKey = if key == "ecus" then nil else key,
		quantity = if key == "ecus" then nil else quantity,
	}
	local op, refusal = Logic.begin(data, player.UserId, request, GuildeData, clock())
	if op == nil then
		return reply(player, false, refusal)
	end
	refreshPages(player)
	-- Rien ne part tant que l'intention n'est pas écrite dans le profil.
	if not DataService.flush(player) then
		if DataService.get(player) == data then
			Logic.undo(data, op.id, townOrHome(player), ClassData.maxBooksPerPlayer)
			refreshPages(player)
		end
		return reply(player, false, "sauvegarde")
	end
	if DataService.get(player) ~= data then
		return { ok = false, reason = "indisponible" }
	end
	local outcome = send(player, data, op)
	if outcome == nil then
		return reply(player, false, "en_attente")
	end
	return reply(player, outcome.ok, if outcome.ok then nil else code(outcome.reason))
end

----------------------------------------------------------------------------------------------- Actions

local function found(player: Player, name: string): any
	local userId = player.UserId
	local valid, why = Guild.validateName(name)
	if not valid then
		return reply(player, false, code(why))
	end
	if filter(name, userId) ~= name then
		return reply(player, false, "nom_filtre")
	end
	local sure, current = lookup(userId, true)
	if not sure then
		return { ok = false, reason = "indisponible" }
	end
	if current ~= nil then
		return reply(player, false, "deja")
	end
	local id = newId()
	local claimed, reason = claim(userId, id)
	if not claimed then
		return reply(player, false, reason)
	end
	local key = Guild.comparisonKey(name)
	local reserved, taken = reserveName(key, id)
	if not reserved then
		release(userId, id)
		return reply(player, false, taken)
	end
	local ok, guild = Guild.create(name, userId, clock())
	assert(ok, "nom déjà vérifié")
	local doc = Logic.encode(guild :: Guild.Guild, nil)
	doc.key = key
	doc.names[tostring(userId)] = player.DisplayName
	local written = store.update(docKey(id), function(raw: any): any
		return if raw == nil then doc else nil
	end)
	cache[id] = nil
	if not written then
		-- Écrit ou non, on ne sait pas : les réservations orphelines se libèrent seules.
		return { ok = false, reason = "indisponible" }
	end
	known[userId] = id
	AuditLog.record("guild_found", { userId = userId, guild = id })
	pcall(SuccesEnvois.envoyer, player, "guildJoined")
	return reply(player, true)
end

local function invite(player: Player, targetId: number): any
	local target = Players:GetPlayerByUserId(targetId)
	if target == nil or target == player then
		return reply(player, false, "absent")
	end
	local sure, id = lookup(player.UserId, true)
	local targetSure, targetGuild = lookup(targetId, true)
	if not sure or not targetSure then
		return { ok = false, reason = "indisponible" }
	end
	if id == nil then
		return reply(player, false, "pas_membre")
	end
	local ok, reason, doc = mutate(id, function(guild, _, now)
		return Guild.invite(guild, player.UserId, targetId, now, targetGuild ~= nil)
	end)
	if ok then
		local offers = invites[targetId] or {}
		invites[targetId] = offers
		offers[id] = { name = doc.name, from = player.DisplayName, at = clock() }
		local invited = target :: Player
		RemoteService.push(invited, "GuildeJoueursInvite", {
			guild = id,
			name = display(doc.name, player.UserId),
			from = player.DisplayName,
		})
	end
	return reply(player, ok, reason)
end

local function answer(player: Player, id: string, accept: boolean): any
	local userId = player.UserId
	local offers = invites[userId]
	if offers == nil or offers[id] == nil then
		return reply(player, false, "invitation")
	end
	offers[id] = nil
	if not accept then
		mutate(id, function(guild, _, now)
			return Guild.declineInvite(guild, userId, now)
		end)
		return reply(player, true)
	end
	local sure, current = lookup(userId, true)
	if not sure then
		return { ok = false, reason = "indisponible" }
	end
	if current ~= nil then
		return reply(player, false, "deja")
	end
	local claimed, why = claim(userId, id)
	if not claimed then
		return reply(player, false, why)
	end
	local ok, reason = mutate(id, function(guild, doc, now)
		local done, result = Guild.acceptInvite(guild, userId, now)
		if done then
			doc.names = doc.names or {}
			doc.names[tostring(userId)] = player.DisplayName
		end
		return done, result
	end)
	if not ok then
		if reason ~= "indisponible" then
			release(userId, id)
		end
		return reply(player, false, reason)
	end
	known[userId] = id
	AuditLog.record("guild_join", { userId = userId, guild = id })
	pcall(SuccesEnvois.envoyer, player, "guildJoined")
	return reply(player, true)
end

local function leave(player: Player): any
	local userId = player.UserId
	replay(player)
	local sure, id = lookup(userId, true)
	if not sure then
		return { ok = false, reason = "indisponible" }
	end
	if id == nil then
		return reply(player, false, "pas_membre")
	end
	local ok, reason, doc = mutate(id, function(guild, raw, now)
		local sole = next(guild.members) == userId and next(guild.members, userId) == nil
		if sole then
			for _, amount in guild.bank do
				if amount > 0 then
					return false, "coffre_non_vide"
				end
			end
			-- Les meubles de l'étage et du carton partiraient avec la guilde : même refus (drapeau `etageGuilde`).
			if (ServerConfig.features :: any).etageGuilde == true and Etage.furnished(raw) then
				return false, "etage_non_vide"
			end
		end
		return Guild.leave(guild, userId, now)
	end)
	if ok then
		release(userId, id)
		known[userId] = nil
		if doc.dead and doc.key ~= nil then
			store.update("n/" .. doc.key, function(raw: any): any
				return if raw ~= nil and raw.g == id then {} else nil
			end)
		end
		AuditLog.record("guild_leave", { userId = userId, guild = id })
	end
	return reply(player, ok, reason)
end

local ACTIONS: { [string]: (Guild.Guild, number, number, number) -> (boolean, any) } = {
	promote = Guild.promote,
	demote = Logic.demote,
	kick = Guild.kick,
	transfer = Guild.transferLeadership,
}

local function manage(player: Player, action: string, targetId: number): any
	local act = ACTIONS[action]
	local sure, id = lookup(player.UserId, true)
	if not sure then
		return { ok = false, reason = "indisponible" }
	end
	if id == nil or act == nil then
		return reply(player, false, "pas_membre")
	end
	local ok, reason = mutate(id, function(guild, _, now)
		return act(guild, player.UserId, targetId, now)
	end)
	if ok then
		if action == "kick" then
			release(targetId, id)
			known[targetId] = nil
			local target = Players:GetPlayerByUserId(targetId)
			if target ~= nil then
				RemoteService.push(target, "GuildeJoueursChanged", { guild = id })
			end
		end
		AuditLog.record(
			"guild_" .. action,
			{ userId = player.UserId, target = targetId, guild = id }
		)
	end
	return reply(player, ok, reason)
end

local function message(player: Player, text: string): any
	local userId = player.UserId
	local trimmed = string.match(text, "^%s*(.-)%s*$") or ""
	if trimmed ~= "" and filter(trimmed, userId) ~= trimmed then
		return reply(player, false, "texte_filtre")
	end
	local sure, id = lookup(userId, true)
	if not sure then
		return { ok = false, reason = "indisponible" }
	end
	if id == nil then
		return reply(player, false, "pas_membre")
	end
	local ok, reason = mutate(id, function(guild, doc, now)
		local done, result = Guild.setMotd(guild, userId, trimmed, now)
		if done then
			doc.motdBy = userId
		end
		return done, result
	end)
	return reply(player, ok, reason)
end

-- À l'ouverture de la page : renvoie ce qui attend, marque le membre actif et passe la main d'un chef disparu.
local function state(player: Player): any
	replay(player)
	local sure, id, doc = lookup(player.UserId)
	if not sure then
		return { ok = false, reason = "indisponible" }
	end
	local member = id and doc.members[tostring(player.UserId)]
	if id ~= nil and member and clock() - member.lastActiveAt >= 43200 then
		mutate(id, function(guild, raw, now)
			local done, touched = Guild.touch(guild, player.UserId, now)
			if not done then
				return false, touched
			end
			raw.names = raw.names or {}
			raw.names[tostring(player.UserId)] = player.DisplayName
			return Guild.succession(touched :: Guild.Guild, now)
		end)
	end
	return reply(player, true)
end

-- Pour le chat de guilde et les autres services : la guilde connue d'un joueur présent, sans attendre.
function GuildeJoueursService.guildIdOf(userId: number): string?
	return known[userId]
end

-- Pour les Chroniques : nom et expérience de la guilde connue d'un joueur présent (copie en cache).
function GuildeJoueursService.summaryOf(userId: number): { id: string, name: string, xp: number }?
	local id = known[userId]
	if id == nil then
		return nil
	end
	local ok, doc = readGuild(id)
	if not ok or doc == nil then
		return nil
	end
	return { id = id, name = doc.name, xp = doc.xp or 0 }
end

-- Pour chaque joueur présent : sa guilde est cherchée une fois (chat de guilde), et ses opérations restées sans
-- réponse repartent.
function GuildeJoueursService.replayAll()
	-- Les copies périmées ne servent plus : sans ce ménage, une par guilde vue resterait tant que le serveur vit.
	for id, held in cache do
		if clock() - held.at >= GuildeData.cacheSeconds then
			cache[id] = nil
		end
	end
	for _, player in Players:GetPlayers() do
		local data = DataService.get(player)
		local userId = player.UserId
		if data ~= nil and (not seen[userId] or #Logic.pending(data) > 0) then
			alone(player, function(): any
				replay(player)
				seen[userId] = (lookup(userId))
				return nil
			end)
		end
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

local function robloxFilter(text: string, userId: number): string?
	local ok, result = pcall(function(): string
		local service = game:GetService("TextService")
		return service:FilterStringAsync(text, userId):GetNonChatStringForBroadcastAsync()
	end)
	return if ok then result else nil
end

function GuildeJoueursService.start(injected: Deps?)
	if started then
		return
	end
	started = true
	local deps: Deps = injected or {}
	store = deps.store or dataStore()
	filter = deps.filter or robloxFilter
	clock = deps.now or function(): number
		return os.time()
	end
	newId = deps.newId
		or function(): string
			return game:GetService("HttpService"):GenerateGUID(false)
		end
	if CourrierService ~= nil then
		CourrierService.inscrire(function(player: Player)
			local sure, id, doc = lookup(player.UserId)
			if sure and id ~= nil then
				mail(player, id, doc)
			end
		end)
	end
	local function on(name: string, handler: (player: Player, ...any) -> any)
		RemoteService.on(name, function(player: Player, ...: any): any
			local args = table.pack(...)
			return alone(player, function(): any
				return handler(player, table.unpack(args, 1, args.n))
			end)
		end)
	end
	on("GuildeJoueursEtat", state)
	on("GuildeJoueursFonder", found)
	on("GuildeJoueursInviter", invite)
	on("GuildeJoueursRepondre", answer)
	on("GuildeJoueursPartir", leave)
	on("GuildeJoueursMembre", manage)
	on("GuildeJoueursMessage", message)
	on("GuildeJoueursDeposer", function(player: Player, key: string, quantity: number): any
		return bank(player, "deposit", key, quantity)
	end)
	on("GuildeJoueursRetirer", function(player: Player, key: string, quantity: number): any
		return bank(player, "withdraw", key, quantity)
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		local userId = player.UserId
		invites[userId] = nil
		known[userId] = nil
		seen[userId] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(GuildeData.replaySeconds)
			GuildeJoueursService.replayAll()
		end
	end)
end

return GuildeJoueursService
