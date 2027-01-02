--!strict
-- Quêtes rares côté serveur (PD §12.1, §12.4). Ne fait rien tant que `start` n'est pas appelé (drapeau
-- « quetesRares »), ni tant que le profil n'a pas de champ `quetesRares` (créé par `prepare` au premier
-- chargement) : sans mémoire durable, une récompense pourrait être reprise, donc aucune quête n'est proposée.
--
-- Le budget de la semaine est commun à tous les serveurs : une clé de DataStore par semaine, écrite par
-- UpdateAsync (atomique). Magasin indisponible : aucune attribution, jamais une de trop. Le tirage, les
-- conditions et la progression viennent de logic/QueteRare ; le client ne reçoit que la quête déjà ouverte.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local QueteRare = require(Shared.logic.QueteRare)
local QuestFlow = require(Shared.logic.QuestFlow)
local ServerConfig = require(Shared.data.ServerConfig)
local AuditLog = require(script.Parent.AuditLog)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)
local Contenu = require(script.Parent.Parent.histoire.QuetesRares)
local NomMagasin = require(script.Parent.Parent.persistence.NomMagasin)

export type Store = {
	get: (key: string) -> (boolean, any),
	update: (key: string, transform: (old: any) -> any) -> (boolean, any),
}
export type Deps = {
	getData: ((player: Player) -> any)?,
	store: Store?,
	now: (() -> number)?,
	roll: (() -> number)?,
	places: ((player: Player) -> { [string]: boolean })?,
	hour: (() -> number)?,
}

local QueteRareService = {}

local STORE_NAME = "QuetesRares_v1"
-- Évènements du jeu qui font avancer une quête rare. « deliver » vient d'ici seulement (voir `followUp`).
local EVENTS = { talk = true, reach = true, kill = true, gather = true, craft = true }
local MAX_CHAIN = 6

local deps: Deps = {}
local started = false
-- Réservation en cours dans le registre commun : pas de second tirage pendant l'attente.
local busy: { [Player]: boolean } = {}

local function now(): number
	return if deps.now then deps.now() else os.time()
end

local random = Random.new()
local function roll(): number
	return if deps.roll then deps.roll() else random:NextNumber()
end

local function robloxStore(): Store
	local store = game:GetService("DataStoreService"):GetDataStore(NomMagasin(STORE_NAME))
	return {
		get = function(key)
			return pcall(function()
				return (store:GetAsync(key))
			end)
		end,
		update = function(key, transform)
			return pcall(function()
				return (store:UpdateAsync(key, transform))
			end)
		end,
	}
end

-- Premier passage d'un profil chargé : lui donne sa mémoire des quêtes rares. N'écrase jamais rien.
local function prepare(player: Player)
	local data = deps.getData and deps.getData(player)
	if data ~= nil and data.quetesRares == nil then
		data.quetesRares = QueteRare.blank()
	end
end

-- Profil et état des quêtes rares, ou nil si le profil n'est pas prêt ou n'a pas le champ.
local function stateOf(player: Player): (any, any)
	local data = deps.getData and deps.getData(player)
	if data == nil or type(data.quetesRares) ~= "table" then
		return nil, nil
	end
	return data, data.quetesRares
end

local function placesOf(player: Player): { [string]: boolean }
	if deps.places then
		return deps.places(player)
	end
	local NpcService = require(script.Parent.NpcService)
	return NpcService.placesOf(player)
end

local function hour(): number
	if deps.hour then
		return deps.hour()
	end
	local GameClock = require(Shared.logic.GameClock)
	return GameClock.hour(
		ServerConfig.features.dayNightWeather,
		workspace:GetServerTimeNow(),
		game:GetService("Lighting").ClockTime
	)
end

-- La quête ouverte, telle que le client peut la montrer.
local function view(state: any): any
	local active = state.active
	local quest = if active then Contenu.byId[active.id] else nil
	if quest == nil then
		return nil
	end
	local objective = quest.objectifs[active.index]
	return {
		titre = quest.titre,
		echec = quest.echec,
		objectif = if objective then { fr = objective.label, en = objective.en } else nil,
		compte = active.count,
		requis = if objective then objective.count or 1 else 1,
		etape = active.index,
		etapes = #quest.objectifs,
		reste = math.max(0, active.fin - now()),
	}
end

local function push(player: Player, payload: any)
	RemoteService.push(player, "QueteRareEvent", payload)
end

local function finished(player: Player, quest: any, issue: string, reward: any?)
	AuditLog.record("rare_quest_" .. issue, { userId = player.UserId, quest = quest.id })
	push(player, {
		kind = issue,
		titre = quest.titre,
		texte = if issue == "reussie" then quest.fin else quest.echec,
		xp = reward and reward.xp,
		ecus = reward and reward.ecus,
	})
end

-- Livre de classe, très rarement : une classe de la rareté tirée que le joueur n'a pas encore.
local function giveBook(player: Player)
	local rarity = QueteRare.book(roll(), roll(), {})
	if rarity == nil then
		return
	end
	local ClassData = require(Shared.data.ClassData)
	local ClassService = require(script.Parent.ClassService)
	local choices = {}
	for _, class in ClassData.classes do
		if class.rarity == rarity then
			table.insert(choices, class.id)
		end
	end
	while #choices > 0 do
		local id = table.remove(choices, 1 + math.floor(roll() * #choices)) :: string
		if ClassService.grantBook(player, id) then
			AuditLog.record("rare_quest_book", { userId = player.UserId, classId = id })
			return
		end
	end
end

-- La quête vient d'être fermée dans le profil : la récompense est versée dans le même pas, sans attente, pour
-- qu'une sauvegarde contienne les deux ou aucune.
local function pay(player: Player, data: any, quest: any)
	local reward = QueteRare.reward(quest, data.level)
	local QuestService = require(script.Parent.QuestService)
	QuestService.reward(player, reward)
	giveBook(player)
	finished(player, quest, "reussie", reward)
end

local apply: (Player, string, { [string]: any }, number, number?) -> ()

-- Ce qu'un pas rend possible : remise au PNJ qui écoute, lieu où l'on est déjà.
local function followUp(player: Player, eventName: string, payload: any, depth: number)
	local data, state = stateOf(player)
	if data == nil or state.active == nil or depth > MAX_CHAIN then
		return
	end
	local quest = Contenu.byId[state.active.id]
	local objective = quest and QueteRare.objective(state, quest)
	if objective == nil then
		return
	end
	-- Une seule heure pour le retrait et la remise : sinon l'échéance peut tomber entre les deux.
	local at = now()
	if at >= state.active.fin then
		return
	end
	local due = QuestFlow.deliveryDue(objective, state.active.count, {
		materials = data.materials,
		talkingTo = if eventName == "talk" then payload.target else nil,
	})
	if due ~= nil then
		if QuestFlow.takeMaterial(data.materials, due.item, due.amount) then
			local ForgeService = require(script.Parent.ForgeService)
			ForgeService.pushInitial(player)
			apply(
				player,
				"deliver",
				{ target = objective.target, item = due.item, amount = due.amount },
				depth + 1,
				at
			)
		end
		return
	end
	local name, standing = QuestFlow.standingEvent(objective, { places = placesOf(player) })
	if name ~= nil then
		apply(player, name, standing, depth + 1, at)
	end
end

function apply(
	player: Player,
	eventName: string,
	payload: { [string]: any },
	depth: number,
	at: number?
)
	local data, state = stateOf(player)
	if data == nil or state.active == nil then
		return
	end
	local quest = Contenu.byId[state.active.id]
	if quest == nil then
		state.active = nil
		return
	end
	local result = QueteRare.advance(state, quest, eventName, payload, data.level, at or now())
	if result == "reussie" then
		pay(player, data, quest)
	elseif result == "ratee" or result == "expiree" then
		finished(player, quest, result)
	else
		if result ~= "rien" then
			push(player, { kind = "suivi", vue = view(state) })
		end
		followUp(player, eventName, payload, depth)
	end
end

-- Reçu de GameEvents (même forme que QuestService.receive).
function QueteRareService.receive(player: Player, eventName: string, payload: any)
	if started and EVENTS[eventName] and type(payload) == "table" then
		apply(player, eventName, payload, 0)
	end
end

-- Ouvre la quête tirée : place réservée dans le registre commun d'abord, profil ensuite.
local function attribute(player: Player, data: any, quest: any)
	local store = deps.store :: Store
	local at = now()
	local week = QueteRare.week(at)
	busy[player] = true
	local ok, previous = store.get(`semaine_{week - 1}`)
	local granted = false
	if ok then
		ok = store.update(`semaine_{week}`, function(old)
			local ledger, claimed =
				QueteRare.claim(old, player.UserId, quest.id, at, QueteRare.ledger(previous).actifs)
			granted = claimed
			return if claimed then ledger else nil
		end)
	end
	busy[player] = nil
	if not ok or not granted then
		return
	end
	-- Parti ou reconnecté pendant l'attente : la place est perdue, rien n'est écrit dans un autre profil.
	local current, state = stateOf(player)
	if current ~= data or not QueteRare.start(state, quest, now()) then
		return
	end
	AuditLog.record("rare_quest_opened", { userId = player.UserId, quest = quest.id, week = week })
	push(player, {
		kind = "annonce",
		titre = quest.titre,
		appel = quest.appel,
		echec = quest.echec,
		xp = QueteRare.reward(quest, data.level).xp,
		ecus = QueteRare.reward(quest, data.level).ecus,
		vue = view(state),
	})
	-- Rumeur sans nom pour les autres joueurs du serveur.
	for _, other in Players:GetPlayers() do
		if other ~= player then
			push(other, { kind = "rumeur" })
		end
	end
	followUp(player, "", {}, 0)
end

-- Un contrôle d'un joueur : jours d'activité, inscription hebdomadaire, expiration, tirage.
function QueteRareService.check(player: Player)
	local data, state = stateOf(player)
	if data == nil or busy[player] then
		return
	end
	local at = now()
	local week = QueteRare.week(at)
	state.jours = QueteRare.noteDay(state.jours, QueteRare.day(at))
	if state.semaine ~= week and QueteRare.isRegular(state.jours, QueteRare.day(at)) then
		-- Marqué AVANT l'écriture : un départ ou une réponse perdue ferait compter le même actif deux fois
		-- (budget gonflé). Une écriture ratée le compte en moins, jamais en trop.
		state.semaine = week
		busy[player] = true
		(deps.store :: Store).update(`semaine_{week}`, QueteRare.register)
		busy[player] = nil
		data, state = stateOf(player)
		if data == nil then
			return
		end
	end
	local open = state.active
	if open ~= nil then
		local quest = Contenu.byId[open.id]
		if quest == nil then
			state.active = nil
		elseif QueteRare.expire(state, at) then
			finished(player, quest, "expiree")
		else
			followUp(player, "", {}, 0)
		end
		return
	end
	local quest = QueteRare.draw(
		player.UserId,
		state,
		Contenu.quetes,
		data.level,
		{ places = placesOf(player), moment = QueteRare.moment(hour()), materials = data.materials },
		Contenu.pools,
		QuestFlow.countMaterial,
		at,
		roll(),
		roll()
	)
	if quest ~= nil then
		attribute(player, data, quest)
	end
end

local function current(player: Player): any
	prepare(player)
	local _, state = stateOf(player)
	if state == nil then
		return { ok = false }
	end
	return { ok = true, vue = view(state) }
end

function QueteRareService.start(injected: Deps?)
	if started then
		return
	end
	started = true
	deps = if injected then table.clone(injected) else {}
	if deps.getData == nil then
		local DataService = require(script.Parent.Parent.persistence.DataService)
		deps.getData = DataService.get
	end
	if deps.store == nil then
		local ok, store = pcall(robloxStore)
		-- Sans magasin (Studio sans accès aux API) : aucune attribution.
		deps.store = if ok
			then store
			else {
				get = function()
					return false, nil
				end,
				update = function()
					return false, nil
				end,
			}
	end
	RemoteService.on("QueteRareState", current)
	Players.PlayerRemoving:Connect(function(player: Player)
		busy[player] = nil
	end)
	-- Les quêtes visent les lieux du monde construit dans la place ; rien sur le continent généré.
	local WorldPlaces = require(Shared.logic.WorldPlaces)
	task.spawn(function()
		while true do
			task.wait(QueteRare.CONFIG.checkSeconds)
			if not WorldPlaces.isContinent(workspace:FindFirstChild("World")) then
				for _, player in Players:GetPlayers() do
					task.spawn(function()
						local ok, err = pcall(function(): any
							prepare(player)
							QueteRareService.check(player)
							return nil
						end)
						if not ok then
							busy[player] = nil
							warn("[RobloxForge] QueteRareService : " .. tostring(err))
						end
					end)
				end
			end
		end
	end)
end

return QueteRareService
