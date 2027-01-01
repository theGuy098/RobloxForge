--!strict
-- Liens d'un joueur : avis des villes, faction au grand jour, faction réservée, amitié avec les habitants.
-- Le serveur décide de tout ; les plafonds journaliers sont dans les données et la logique pure.
-- Les autres services n'appellent que ceci :
--   signal(player, acte, ville?, pnj?)   un acte accompli (ReputationData.acts), jamais un montant ;
--   receive(player, fait, charge)        un fait de jeu (GameEvents) ;
--   talk(player, pnj, langue?)           une conversation s'ouvre ;
--   terms / price / access / offers      effets sur les prix et les accès ;
--   tone(player, langue)                 phrase à glisser dans un accueil ;
--   shadowTask(player, service)          service rendu dans l'ombre.
-- SECRET D'AUTEUR : rien de server/factions ne part vers un joueur qui n'y a pas droit, et le soupçon jamais.
-- Éteint par défaut : drapeau ServerConfig.features.reputation.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Amitie = require(Shared.logic.Amitie)
local Crime = require(Shared.logic.Crime)
local DialogueFlow = require(Shared.logic.DialogueFlow)
local Factions = require(Shared.logic.Factions)
local FactionsData = require(Shared.data.FactionsData)
local MaterialData = require(Shared.data.MaterialData)
local RegionMap = require(Shared.data.RegionMap)
local Reputation = require(Shared.logic.Reputation)
local ReputationData = require(Shared.data.ReputationData)
local ServerConfig = require(Shared.data.ServerConfig)
local Textes = require(Shared.data.textes.Reputation)
local AmitieData = require(script.Parent.Parent.amitie.AmitieData)
local Ombre = require(script.Parent.Parent.factions.FactionsOmbre)
local DataService = require(script.Parent.Parent.persistence.DataService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)
local AuditLog = require(script.Parent.AuditLog)
local SuccesEnvois = require(script.Parent.SuccesEnvois)

-- Réglages injectés par le démarrage.
export type Options = {
	-- Le joueur est-il près de cet habitant ? Sans elle, adhésion et cadeau sont refusés.
	near: ((player: Player, npcId: string) -> boolean)?,
	-- Renvoyer au client son sac ou ses écus après une dépense.
	onInventory: ((player: Player) -> ())?,
	onEcus: ((player: Player) -> ())?,
	now: (() -> number)?,
}

local ReputationService = {}

-- Objets du sac proposés en cadeau, au plus.
local BAG_MAX = 40

local started = false
local options: Options = {}
-- Offre entendue de la bouche de quelqu'un et pas encore acceptée : joueur -> habitant. En mémoire seulement.
local offers: { [number]: string } = {}
local families: { [string]: string } = {}
for _, material in MaterialData.materials do
	families[material.id] = material.family
end

local function now(): number
	local clock = options.now
	return if clock ~= nil then clock() else os.time()
end

local function profileOf(player: Player): any
	return if started then DataService.get(player) else nil
end

local function langOf(lang: any): string
	return if lang == "en" then "en" else "fr"
end

local function say(line: any, lang: any): string
	return line[langOf(lang)]
end

local function changed(player: Player)
	RemoteService.push(player, "LiensChange", {})
end

local function done(data: any): (string) -> boolean
	local quests: { [string]: string } = DialogueFlow.contextOf(data).quests or {}
	return function(questId: string): boolean
		return quests[questId] == "done"
	end
end

local function wanted(data: any): boolean
	return Crime.effects(data).pricesRefused
end

local function angry(data: any, cityId: string): boolean
	return Reputation.opinion(ReputationData, data.reputation or {}, cityId, now())
		<= ReputationData.lowRanks[1].threshold
end

local function contextFor(data: any): (cityId: string) -> Amitie.Context
	local isDone = done(data)
	return function(cityId: string): Amitie.Context
		return { done = isDone, cityAngry = angry(data, cityId) }
	end
end

local function unwelcome(data: any): { [string]: boolean }
	local out: { [string]: boolean } = {}
	for _, id in FactionsData.order do
		out[id] = wanted(data) or angry(data, FactionsData.byId[id].city)
	end
	return out
end

-- Démasqué : le rang public vient de baisser, le mérite doit retomber avec lui.
local function capPublicMerit(data: any)
	local record = Factions.read(FactionsData, data)
	local id = record.public
	if id ~= "" then
		local rank = math.clamp(record.ranks[id] or 1, 1, #FactionsData.thresholds)
		record.merit[id] = math.min(record.merit[id] or 0, FactionsData.thresholds[rank])
		data.factions = record
	end
end

---------------------------------------------------------------------------------------------------
-- Ce que les autres services appellent.
---------------------------------------------------------------------------------------------------

-- Ville où se tient le joueur sur la nouvelle carte. L'ancien monde (Workspace.World) a d'autres coordonnées.
local function townOf(player: Player): string?
	if Workspace:FindFirstChild("World") ~= nil then
		return nil
	end
	local character = (player :: any).Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if root == nil then
		return nil
	end
	return Reputation.townAt(RegionMap.towns, root.Position.X, root.Position.Z)
end

-- Un acte accompli. Sans ville donnée : la dernière ville visitée.
function ReputationService.signal(
	player: Player,
	actId: string,
	cityId: string?,
	npcId: string?
): any
	local data = profileOf(player)
	if data == nil then
		return { counted = false, change = 0, reason = "no_profile" }
	end
	local city = cityId or data.lastPlace
	local at = now()
	local result = Reputation.act(ReputationData, data.reputation or {}, city :: any, actId, at)
	if not result.counted then
		return result
	end
	data.reputation = result.state
	local work = Factions.work(FactionsData, data, player.UserId, actId, city :: any, at)
	if work ~= nil then
		if work.merit > 0 then
			Ombre.daylight(data, at)
		end
		if work.rankUp ~= nil then
			AuditLog.record("faction_rank_up", { userId = player.UserId, rank = work.rankUp })
		end
	end
	Amitie.witness(ReputationData, AmitieData, data, actId, city :: any, npcId, at)
	if result.rankAfter ~= result.rankBefore then
		pcall(SuccesEnvois.allies, player, data.reputation)
		AuditLog.record(
			"reputation_rank_changed",
			{ userId = player.UserId, city = city, rank = result.rankAfter }
		)
	end
	changed(player)
	return result
end

function ReputationService.receive(player: Player, eventName: string, payload: any)
	-- Parler à un habitant : l'amitié avance.
	if eventName == "npcConversation" then
		if type(payload) == "table" and type(payload.target) == "string" then
			ReputationService.talk(player, payload.target)
		end
		return
	end
	local act = Reputation.fromEvent(ReputationData, eventName, payload)
	if act == nil then
		return
	end
	local fields: any = if type(payload) == "table" then payload else {}
	-- L'habitant à qui l'on remet ou rend quelque chose s'en souvient (`aide`).
	local named: any = nil
	if eventName == "deliveryDone" then
		named = fields.target
	elseif eventName == "questCompleted" then
		named = fields.npc
	end
	local person = if type(named) == "string" then AmitieData.people[named] else nil
	-- La ville : celle de la personne, sinon celle du fait, sinon là où l'on se tient (puis `lastPlace`, voir signal).
	local place: any = if eventName == "placeReached" then fields.target else fields.city
	local city: string?
	if person ~= nil then
		city = person.city
	elseif type(place) == "string" and ReputationData.towns[place] ~= nil then
		city = place
	else
		city = townOf(player)
	end
	ReputationService.signal(player, act, city, if person ~= nil then named else nil)
end

-- Une conversation s'ouvre avec un habitant : l'amitié avance (une fois par jour) et une offre peut être faite.
function ReputationService.talk(player: Player, npcId: string, lang: string?): any
	local data = profileOf(player)
	if data == nil then
		return nil
	end
	local person = AmitieData.people[npcId]
	local out: { [string]: any } = {}
	if person ~= nil then
		local talk = Amitie.talk(
			ReputationData,
			AmitieData,
			data,
			npcId,
			now(),
			contextFor(data)(person.city)
		)
		if talk.scene ~= nil then
			out.scene = say(talk.scene, lang)
		end
	end
	local offered = Ombre.offerFrom(data, npcId, done(data)(Ombre.opensAfter))
	if offered ~= nil then
		offers[player.UserId] = npcId
		out.offer = true
	end
	if next(out) ~= nil then
		changed(player)
	end
	return out
end

-- Avis, prix et accès d'une ville pour ce joueur. nil quand le service est éteint ou le profil absent.
function ReputationService.terms(
	player: Player,
	cityId: string,
	kind: string?,
	npcId: string?
): Reputation.Terms?
	local data = profileOf(player)
	if data == nil then
		return nil
	end
	local record = Factions.read(FactionsData, data)
	return Reputation.terms(ReputationData, data.reputation or {}, cityId, now(), {
		kind = kind,
		shift = Factions.shift(FactionsData, record, cityId),
		discount = Factions.discount(FactionsData, record, kind) + Ombre.discount(data, kind),
		friend = npcId ~= nil and Amitie.tier(data, npcId) >= 3,
		wanted = wanted(data),
	})
end

-- Prix à payer (ou à recevoir si `selling`). nil : le vendeur refuse. Éteint : le prix de base.
function ReputationService.price(
	player: Player,
	cityId: string,
	kind: string,
	base: number,
	selling: boolean?,
	npcId: string?
): number?
	local terms = ReputationService.terms(player, cityId, kind, npcId)
	if terms == nil then
		return base
	end
	return Reputation.price(terms, base, selling)
end

-- Cet accès (ReputationData.access) est-il ouvert ? Éteint : oui, rien n'est verrouillé.
function ReputationService.access(player: Player, cityId: string, accessId: string): boolean
	local terms = ReputationService.terms(player, cityId)
	return terms == nil or terms.access[accessId] == true
end

-- Offres réservées au rang atteint dans cette ville.
function ReputationService.offers(player: Player, cityId: string): { string }
	local terms = ReputationService.terms(player, cityId)
	if terms == nil or terms.access.reserve ~= true and terms.access.commandes ~= true then
		return {}
	end
	return Reputation.exclusiveOffers(ReputationData, math.max(0, terms.opinion))
end

-- Phrase de doute à glisser dans un accueil, ou nil.
function ReputationService.tone(player: Player, lang: string?): string?
	local data = profileOf(player)
	if data == nil then
		return nil
	end
	local line = Ombre.tone(data, math.random())
	return if line ~= nil then say(line, lang) else nil
end

function ReputationService.shadowTask(player: Player, taskId: string): boolean
	local data = profileOf(player)
	if data == nil then
		return false
	end
	local result = Ombre.task(data, taskId, now())
	if result == nil then
		return false
	end
	if result.exposed then
		capPublicMerit(data)
	end
	changed(player)
	return true
end

---------------------------------------------------------------------------------------------------
-- La page.
---------------------------------------------------------------------------------------------------

local function townsView(player: Player, data: any): { any }
	local list = {}
	for _, cityId in ReputationData.cities do
		if (data.reputation or {})[cityId] ~= nil then
			local terms = ReputationService.terms(player, cityId, "boutique") :: Reputation.Terms
			local open, closed = {}, {}
			for _, id in ReputationData.access.closedByGrudge do
				table.insert(if terms.access[id] then open else closed, id)
			end
			table.insert(list, {
				id = cityId,
				rank = terms.rank,
				-- Signé : négatif, c'est moins cher.
				percent = math.floor((terms.buy - 1) * 100 + 0.5),
				open = open,
				closed = if terms.opinion < 0 or terms.mood == "recherche" then closed else {},
				greeting = terms.greeting,
				memory = terms.memory,
			})
		end
	end
	return list
end

-- Ce qu'on a proposé à ce joueur, et à lui seul : textes déjà écrits dans sa langue.
local function cardsOf(player: Player, data: any, lang: any): { any }
	local cards = {}
	local function choicesOf(source: { any }): { any }
		local out = {}
		for _, choice in source do
			table.insert(out, { id = choice.id, text = say(choice.text, lang) })
		end
		return out
	end
	local pack = if lang == "en" then Textes.en else Textes.fr
	local offerNpc = offers[player.UserId]
	if offerNpc ~= nil then
		local id, line = Ombre.offerFrom(data, offerNpc, done(data)(Ombre.opensAfter))
		if id ~= nil and line ~= nil then
			table.insert(cards, {
				id = "offre",
				title = say(Ombre.byId[id].name, lang),
				text = say(line, lang),
				choices = {
					{ id = "accepter", text = pack.liens_accepter },
					{ id = "refuser", text = pack.liens_plus_tard },
				},
			})
		else
			offers[player.UserId] = nil
		end
	end
	local record: any = data.factions
	if type(record) ~= "table" then
		return cards
	end
	if record.trial == true then
		table.insert(cards, {
			id = "proces",
			title = "",
			text = say(Ombre.trial, lang),
			choices = choicesOf(Ombre.trialChoices),
		})
	end
	local double = Ombre.double(data, player.UserId, now())
	if double ~= nil then
		table.insert(cards, {
			id = "double",
			title = "",
			text = say(double.day, lang) .. "\n\n" .. say(double.night, lang),
			choices = choicesOf(Ombre.doubleChoices),
		})
	end
	return cards
end

local function circleOf(data: any, lang: any): any
	local record: any = data.factions
	local faction = if type(record) == "table" then Ombre.byId[record.hidden] else nil
	if faction == nil then
		return nil
	end
	return {
		name = say(faction.name, lang),
		creed = say(faction.creed, lang),
		rank = record.ranks[record.hidden] or 1,
	}
end

local function bagOf(data: any): { any }
	local bag = {}
	for id, count in data.materials or {} do
		if families[id] ~= nil and type(count) == "number" and count >= 1 then
			table.insert(bag, { id = id, count = count })
		end
	end
	table.sort(bag, function(a, b)
		return a.id < b.id
	end)
	while #bag > BAG_MAX do
		table.remove(bag)
	end
	return bag
end

-- Tout ce que la page affiche. Rien d'autre que ceci ne part vers le joueur.
function ReputationService.view(player: Player, lang: string): any
	local data = profileOf(player)
	if data == nil then
		return nil
	end
	local factions = Factions.view(FactionsData, data, player.UserId, now(), {
		opened = done(data)(FactionsData.opensAfter),
		unwelcome = unwelcome(data),
	})
	return {
		towns = townsView(player, data),
		factions = factions,
		friends = Amitie.view(AmitieData, data, langOf(lang), contextFor(data)),
		bag = bagOf(data),
		cards = cardsOf(player, data, lang),
		circle = circleOf(data, lang),
	}
end

local function nearby(player: Player, npcId: string): boolean
	local near = options.near
	return near ~= nil and near(player, npcId) == true
end

local function onFaction(player: Player, action: string, factionId: string): any
	local data = profileOf(player)
	local faction = FactionsData.byId[factionId]
	if data == nil or faction == nil then
		return { ok = false, reason = "unknown" }
	end
	local ok, reason
	if action == "entrer" then
		if not nearby(player, faction.npc) then
			return { ok = false, reason = "far" }
		end
		ok, reason = Factions.join(FactionsData, data, factionId, now(), {
			opened = done(data)(FactionsData.opensAfter),
			unwelcome = unwelcome(data)[factionId],
		})
	elseif action == "quitter" and data.factions ~= nil and data.factions.public == factionId then
		ok, reason = Factions.leave(FactionsData, data, now())
	else
		return { ok = false, reason = "no_faction" }
	end
	if ok then
		AuditLog.record("faction_" .. action, { userId = player.UserId, faction = factionId })
		changed(player)
	end
	return { ok = ok, reason = reason }
end

local function onGift(player: Player, npcId: string, itemId: string): any
	local data = profileOf(player)
	if data == nil or AmitieData.people[npcId] == nil then
		return { ok = false, reason = "unknown" }
	end
	if not nearby(player, npcId) then
		return { ok = false, reason = "far" }
	end
	local gift = Amitie.gift(
		ReputationData,
		AmitieData,
		data,
		npcId,
		itemId,
		families[itemId],
		now(),
		function(item: string): boolean
			local held = data.materials[item]
			if type(held) ~= "number" or held < 1 then
				return false
			end
			data.materials[item] = if held > 1 then held - 1 else nil
			return true
		end
	)
	if gift.reaction == "refus" then
		return { ok = false, reason = gift.reason }
	end
	if gift.kept and options.onInventory ~= nil then
		options.onInventory(player)
	end
	changed(player)
	return { ok = true, reaction = gift.reaction }
end

local function onAnswer(player: Player, cardId: string, choice: string, lang: string): any
	local data = profileOf(player)
	if data == nil then
		return { ok = false, reason = "unknown" }
	end
	local at = now()
	local text: string? = nil
	if cardId == "offre" then
		local npcId = offers[player.UserId]
		local opened = done(data)(Ombre.opensAfter)
		local id = if npcId ~= nil then Ombre.offerFrom(data, npcId, opened) else nil
		if id == nil or (choice ~= "accepter" and choice ~= "refuser") then
			return { ok = false, reason = "unknown" }
		end
		offers[player.UserId] = nil
		if choice == "accepter" then
			local ok, reason = Ombre.join(data, id, opened, at)
			if not ok then
				return { ok = false, reason = reason }
			end
			text = say(Ombre.byId[id].welcome, lang)
		end
	elseif cardId == "double" then
		local result = Ombre.answerDouble(data, player.UserId, choice, at)
		if result == nil then
			return { ok = false, reason = "unknown" }
		end
		local record = Factions.read(FactionsData, data)
		local id = record.public
		if result.publicMerit > 0 and id ~= "" then
			record.merit[id] = (record.merit[id] or 0) + result.publicMerit
			record.ranks[id] =
				math.max(record.ranks[id] or 1, Factions.rankFor(FactionsData, record.merit[id]))
			data.factions = record
		end
		if result.exposed then
			capPublicMerit(data)
		end
	elseif cardId == "proces" then
		local level = if type(data.level) == "number" then data.level else 1
		local result, reason = Ombre.answerTrial(data, choice, Crime.hourly(level), at)
		if result == nil then
			return { ok = false, reason = reason }
		end
		if result.leavePublic then
			Factions.leave(FactionsData, data, at)
		end
		if result.paid > 0 and options.onEcus ~= nil then
			options.onEcus(player)
		end
	else
		return { ok = false, reason = "unknown" }
	end
	changed(player)
	return { ok = true, text = text }
end

function ReputationService.forget(player: Player)
	offers[player.UserId] = nil
end

function ReputationService.start(config: Options?)
	if started or (ServerConfig.features :: any).reputation ~= true then
		return
	end
	started = true
	options = config or {}
	RemoteService.on("LiensEtat", function(player: Player, lang: string): any
		local view = ReputationService.view(player, lang)
		return { ok = view ~= nil, view = view }
	end)
	RemoteService.on("LiensFaction", onFaction)
	RemoteService.on("LiensCadeau", onGift)
	RemoteService.on("LiensRepondre", onAnswer)
	Players.PlayerRemoving:Connect(ReputationService.forget)
end

return ReputationService
